-- EFEITOS das combinacoes e reliquias dentro do heist, e o CONTRATO dos heists comuns (1.7). Tudo so para o proprio jogador; a municao sai sempre da reserva dele.
if not Retold then return end
if not (Retold.seq and Retold.seq.pronta) then dofile(ModPath .. "sequencia.lua") dofile(ModPath .. "premios.lua") dofile(ModPath .. "extras.lua") Retold.seq.pronta = true end
local S, R = Retold.seq, RequiredScript:lower()
local function L(pt, en) return Retold:L(pt, en) end
local function agora() return TimerManager:game():time() end
local function eu() local u = managers.player and managers.player:player_unit() return u and alive(u) and u or nil end

-- o que esta valendo agora: montado uma vez por heist (a build nao muda no meio)
function S:poderes()
	if not self.E or not self.E.jogando or not self:vale() then self.pw = nil return end
	local p = self.pw
	if not p or p.E ~= self.E or p.h ~= self.E.h then
		p = { E = self.E, h = self.E.h, c = {}, r = {}, ate = {}, k3 = {} }
		for _, c in ipairs(self:combos()) do p.c[c.k] = true end
		for _, k in ipairs(self.E.B.rel or {}) do p.r[k] = true end
		self.pw = p
	end
	return p
end
local function vale_ate(p, k) local t, a = agora(), p.ate[k] return a and t < a[1] and t >= a[2] or false end
local function liga(p, k, s) local t = agora() p.ate[k] = { t + s, t } end
local function vida(d) local ok, v = pcall(function() return d:get_real_health() / math.max(0.01, d:_max_health() * (d._max_health_reduction or 1)) end) return ok and v or 1 end -- com Frenesi, a metade do teto que ele deixa
function S:mult_dano(b) -- chamado a cada tiro do jogador
	local p = self:poderes()
	if not p then return 1 end
	local m = 1
	if p.r.pente and b.get_ammo_remaining_in_clip and b.get_ammo_max_per_clip then
		local c, x = b:get_ammo_remaining_in_clip() or 0, b:get_ammo_max_per_clip() or 0
		if c > 0 and x > 1 and c <= math.max(1, math.floor(x * 0.2)) then m = m * 1.5 end
	end
	if p.r.frias then m = m * 1.1 end
	if p.r.cacador then m = m * (1 + math.min(0.15, 0.03 * (self.E.lideres or 0))) end
	local u = eu()
	if p.r.febre and u and vida(u:character_damage()) < 0.5 then m = m * 1.2 end
	if p.c.rajada and vale_ate(p, "rajada") then m = m * 1.1 end
	return m
end
-- passa n balas da reserva para o pente. O total nao muda: nao cria municao
function S:enche(b, n)
	local ok = pcall(function()
		local c, t, x = b:get_ammo_remaining_in_clip(), b:get_ammo_total(), b:get_ammo_max_per_clip()
		local v = math.min(c + n, t, x)
		if v > c then b:set_ammo_remaining_in_clip(v) managers.hud:set_ammo_amount(b:selection_index(), b:ammo_info()) end
	end)
	return ok
end
function S:abateu(morto, tipo, cabeca, id)
	local p, u = self:poderes(), eu()
	if not p or not next(p.c) or not u or tipo ~= "bullet" then return end
	local inv = u:inventory()
	local w = inv:equipped_unit()
	local b = w and alive(w) and w:base()
	if not b or not b.get_name_id or id and b:get_name_id() ~= id then return end
	local cat = {}
	for _, c in ipairs(b:categories() or {}) do cat[c] = true end
	if p.c.fecha and cat.shotgun and alive(morto) and mvector3.distance(morto:movement():m_pos(), u:movement():m_pos()) < 800 then self:enche(b, 1) end
	if p.c.divida and cat.snp and cabeca then liga(p, "divida", 5) end
	if p.c.chumbo and (cat.lmg or cat.minigun) then self:enche(b, 4) end
	if p.c.danca and cat.smg then liga(p, "danca", 4) end
	if p.c.pistola and cat.pistol then local o = inv:unit_by_selection(b:selection_index() == 1 and 2 or 1) if o and alive(o) then self:enche(o:base(), 2) end end
	if p.c.rajada and cat.assault_rifle then
		local t, l = agora(), p.k3
		l[#l + 1] = t
		while l[1] and (t - l[1] > 5 or t < l[1]) do table.remove(l, 1) end
		if #l >= 3 then liga(p, "rajada", 5) p.k3 = {} end
	end
	if p.c.plantao and not vale_ate(p, "plantao") then
		local d = u:character_damage()
		if vida(d) < 0.5 then liga(p, "plantao", 0.5) d:restore_health(0.01) end
	end
end

-- ---------- CONTRATO NO HEIST COMUM ----------
-- TRAVAS: um contrato fica guardado ate um heist terminar com vitoria (recomecar ou sair nao sorteia outro); so paga com a policia atacando; paga 20% do que o heist pagou, entao heist curto rende pouco.
S.COMUM_PAGA, S.COMUM = 0.2, { "granada", "equip", "secundaria", "cabeca", "especiais" }
function S:comum_vale()
	if Retold.tela.contrato == false then return false end
	if managers.crime_spree and managers.crime_spree:is_active() or managers.skirmish and managers.skirmish:is_skirmish() then return false end
	local j = managers.job and managers.job:has_active_job() and managers.job:current_job_id()
	return j and j ~= "chill" and j ~= "chill_combat" and not j:find("safehouse") and not j:find("^short") and true or false
end
function S:comum_comeca()
	self.cc = nil
	if not self:comum_vale() then return end
	self:le_arquivo()
	if not self.M.comum then self.M.comum = self.COMUM[math.random(#self.COMUM)] self:guarda_arquivo() end
	self.cc = { k = self.M.comum, hoje = {} }
	return self:contrato(self.cc.k)
end
function S:fez_comum(k) local c = self.cc if c then c.hoje[k] = (c.hoje[k] or 0) + 1 end end
function S:comum_fim(total, x) -- devolve quanto pagou
	local c = self.cc
	if not c then return 0 end
	self.cc = nil
	self.M.comum = nil
	self:guarda_arquivo()
	local q = self:contrato(c.k)
	local ok, v = pcall(q.v, c.hoje, x)
	if not ok or not v or x.assalto == false or x.parte and x.parte < 0.5 then return 0 end
	return math.floor(math.max(0, total or 0) * self.COMUM_PAGA)
end
function S:numeros() -- o que os contratos perguntam no fim do heist
	local x = {}
	pcall(function()
		local e = managers.statistics
		x.assalto = not managers.groupai:state():whisper_mode()
		x.mortes, x.cabeca, x.especiais = e:session_total_kills(), e:session_total_head_shots(), e:session_total_specials_kills()
		local fim = managers.game_play_central:get_heist_timer()
		if fim > 60 and self.entrou then x.parte = 1 - self.entrou / fim end
	end)
	return x
end
local function recado(t) -- some sozinho; em sala, so na sua tela
	if managers.hud and managers.hud.show_hint then pcall(managers.hud.show_hint, managers.hud, { text = t, time = 6 }) end
end

-- O jogo pede alguns destes scripts mais de uma vez, e o gancho roda de novo a cada pedido: sem esta trava, a cura e o dano entravam tres vezes (medido no motor, 29/12/2026)
S.ligado = S.ligado or {}
if S.ligado[R] then return end
S.ligado[R] = true
if R == "lib/units/weapons/raycastweaponbase" and RaycastWeaponBase then
	local f = RaycastWeaponBase.fire
	function RaycastWeaponBase:fire(de, para, mul, ...)
		if S.E and S.E.jogando and self._setup and self._setup.user_unit and self._setup.user_unit == eu() then
			local ok, m = pcall(S.mult_dano, S, self)
			if ok and m ~= 1 then mul = (mul or 1) * m end
		end
		return f(self, de, para, mul, ...)
	end
elseif R == "lib/units/weapons/newraycastweaponbase" and NewRaycastWeaponBase then
	local o = NewRaycastWeaponBase.reload_speed_multiplier
	function NewRaycastWeaponBase:reload_speed_multiplier(...)
		local v = o(self, ...)
		if self._current_reload_speed_multiplier or not S.E or not S.E.jogando or not self._setup or self._setup.user_unit ~= eu() then return v end
		local p = S:poderes()
		if not p then return v end
		if p.r.pente then v = v / 1.2 end
		if p.c.divida and vale_ate(p, "divida") then v = v * 1.35 end
		return v
	end
elseif R == "lib/units/beings/player/playerdamage" and PlayerDamage then
	local o = PlayerDamage.restore_health
	function PlayerDamage:restore_health(v, ...)
		local p = v and S.E and S.E.jogando and S:poderes()
		return o(self, p and p.r.febre and v * 0.7 or v, ...)
	end
	-- no heist 5 (Overkill) as armas do esquadrao batem menos: o dano delas foi medido para o Mayhem
	Hooks:PreHook(PlayerDamage, "damage_bullet", "Retold_seq_chefe5", function(_, a)
		if not a or not a.damage or not S.E or not S.E.jogando or S:heist_da_vez() ~= 5 then return end
		local u = a.attacker_unit
		if u and alive(u) and u:base() and u:base().iat_papel and S:vale() then a.damage = a.damage * 0.65 end
	end)
elseif R == "lib/managers/playermanager" and PlayerManager then
	Hooks:PostHook(PlayerManager, "on_killshot", "Retold_seq_abate", function(_, u, tipo, cabeca, id)
		if not S.E or not S.E.jogando then return end
		local ok, e = pcall(S.abateu, S, u, tipo, cabeca, id)
		if not ok and not S.erro_abate then S.erro_abate = true log("[Retold] combinacao: " .. tostring(e)) end
	end)
	local d = PlayerManager.damage_reduction_skill_multiplier
	function PlayerManager:damage_reduction_skill_multiplier(...)
		local v = d(self, ...)
		local p = S.E and S.E.jogando and S:poderes()
		if p then
			if p.r.leve then v = v * 1.08 end
			if p.c.parede then local u = eu() if u and (u:character_damage():get_real_armor() or 0) > 0 then v = v * 0.92 end end
		end
		return v
	end
	local m = PlayerManager.movement_speed_multiplier
	function PlayerManager:movement_speed_multiplier(...)
		local v = m(self, ...)
		local p = S.E and S.E.jogando and S:poderes()
		if p then v = v * (p.r.leve and 1.08 or 1) * (p.c.danca and vale_ate(p, "danca") and 1.08 or 1) end
		return v
	end
	local g = PlayerManager.can_throw_grenade
	function PlayerManager:can_throw_grenade(...) if S.E and S.E.jogando and S:sem_granada() and S:vale() then return false end return g(self, ...) end
elseif R == "lib/managers/moneymanager" and MoneyManager then
	Hooks:PostHook(MoneyManager, "on_mission_completed", "Retold_contrato_paga", function(self)
		if not S.cc then return end
		local p, soma = self:get_payouts(), 0
		for _, k in ipairs({ "stage_payout", "job_payout", "bag_payout", "vehicle_payout", "small_loot_payout", "crew_payout" }) do soma = soma + (tonumber(p[k]) or 0) end
		local q = S:contrato(S.cc.k)
		local v = S:comum_fim(soma, S:numeros())
		if v > 0 then
			self:_set_job_payout((tonumber(p.job_payout) or 0) + v) -- aparece somado na tela do fim
			self:_add_to_total(v) -- pelo mesmo caminho do heist: 20% na mao, 80% na offshore. Tudo na mao dobraria o dinheiro vivo de cada heist
		end
		if managers.chat then pcall(managers.chat.feed_system_message, managers.chat, ChatManager.GAME, L("Contrato ", "Contract ") .. S:t(q.t) .. (v > 0 and L(" cumprido: ", " done: ") .. managers.experience:cash_string(v) or L(" não cumprido", " not met"))) end
	end)
elseif R == "lib/states/ingamewaitingforplayers" and IngameWaitingForPlayersState then
	Hooks:PostHook(IngameWaitingForPlayersState, "at_exit", "Retold_contrato_comeca", function()
		S.entrou = S.entrou or managers.game_play_central and managers.game_play_central:get_heist_timer() or 0
		local ok, c = pcall(S.comum_comeca, S)
		if ok and c then DelayedCalls:Add("Retold_contrato_diz", 4, function() recado(L("Contrato: ", "Contract: ") .. S:t(c.d) .. L(" Paga 20% a mais.", " Pays 20% more.")) end) end
	end)
end
