-- EFEITOS das combinacoes e reliquias dentro do heist, e o CONTRATO dos heists comuns (1.7). Tudo so para o proprio jogador; a municao sai sempre da reserva dele.
if not Retold then return end
if not (Retold.seq and Retold.seq.pronta) then dofile(ModPath .. "sequencia.lua") dofile(ModPath .. "premios.lua") dofile(ModPath .. "extras.lua") dofile(ModPath .. "gente.lua") dofile(ModPath .. "rumo.lua") Retold.seq.pronta = true end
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
		local q = self:ref_quem(self.E.quem)
		p.b = {} -- o que os bots ensinaram
		for _, k in ipairs(self.E.bots or {}) do p.b[k] = self:bot_tem(k) end
		p.j = q.j or {} -- jeito do assaltante
		self.pw = p
	end
	return p
end
local function aliados(p) -- companheiros de pe, bots ou jogadores; contado uma vez por segundo
	local t = agora()
	if not p.al_t or t - p.al_t > 1 or t < p.al_t then p.al_t, p.al = t, 0 for _, c in pairs(managers.groupai:state()._char_criminals or {}) do if alive(c.unit) and c.unit ~= eu() and not c.status then p.al = p.al + 1 end end end
	return math.min(3, p.al)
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
	if p.c.curto and vale_ate(p, "curto") then m = m * 1.15 end
	if p.c.esquiva and vale_ate(p, "esquiva") then m = m * 1.1 end
	if p.c.frieza and vale_ate(p, "frieza") then m = m * 1.15 end
	if p.b.s_folego and vale_ate(p, "folego") then m = m * 1.08 end
	if p.c.pobreza then m = m * 1.1 end
	if p.c.fartura and b.get_ammo_total and b.get_ammo_max and (b:get_ammo_total() or 0) > 0.8 * (b:get_ammo_max() or 1e9) then m = m * 1.08 end
	local j = p.j
	if j.equipe then m = m * (1 + j.equipe * aliados(p)) end
	if j.dano then m = m * j.dano end
	if j.cat then local v = j.resto or 1 for _, c in ipairs(b.categories and b:categories() or {}) do if j.cat[c] then v = j.cat[c] end end m = m * v end
	if j.quebra and vale_ate(p, "quebra") then m = m * j.quebra end
	if j.tres and vale_ate(p, "tres") then m = m * j.tres end
	if j.baixa and u and vida(u:character_damage()) < 0.5 then m = m * j.baixa end
	if m > 1.6 then m = 1.6 + (m - 1.6) * 0.5 end -- FREIO (1.10): tudo multiplica tudo e chegava a 3,6 vezes o dano. Passou de +60%, o resto entra pela metade: o momento forte continua, sem ganhar sozinho
	return m
end
function S:cura_vale() -- quanto vale cada cura agora: reliquia, pacto e jeito
	local p = self.E and self.E.jogando and self:poderes()
	if not p then return 1 end
	return (p.r.febre and 0.7 or 1) * (1 - 0.25 * (self:pac("vencido") or 0)) * (p.j.cura or 1)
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
local function em_janela(l, t, s) l[#l + 1] = t while l[1] and (t - l[1] > s or t < l[1]) do table.remove(l, 1) end return #l end
function S:abateu(morto, tipo, cabeca, id)
	local p, u = self:poderes(), eu()
	if p and u then
		local d, t = u:character_damage(), agora()
		if p.j.tres then p.k4 = p.k4 or {} if em_janela(p.k4, t, 6) >= 3 then liga(p, "tres", 6) p.k4 = {} end end
		if p.b.s_folego and cabeca then liga(p, "folego", 4) end
		if p.b.e_porta and alive(morto) and d:get_real_armor() < d:_max_armor() and mvector3.distance(morto:movement():m_pos(), u:movement():m_pos()) < 800 then d:restore_armor(d:_max_armor() * 0.05) end
		if tipo == "melee" then
			if p.j.mcura then d:restore_health(p.j.mcura) end
			if p.c.lamina and d:get_real_armor() < d:_max_armor() then d:restore_armor(d:_max_armor() * 0.2) end
		end
		-- lamina de arremesso: so a que matou na cabeca volta, e nunca duas de uma vez
		if p.c.volta and cabeca and id and id == self:atual("granada") and (not p.volta_t or t - p.volta_t > 1.5 or t < p.volta_t) and not managers.player:got_max_grenades() then p.volta_t = t managers.player:add_grenade_amount(1, true) end
		if p.c.frieza and tipo == "bullet" then
			p.frio = cabeca and (p.frio or 0) + 1 or 0
			if p.frio >= 3 then liga(p, "frieza", 5) p.frio = 0 end
		end
	end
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
	if p.c.duas and cat.akimbo then liga(p, "duas", 5) end
	if p.c.pistola and cat.pistol then local o = inv:unit_by_selection(b:selection_index() == 1 and 2 or 1) if o and alive(o) then self:enche(o:base(), 2) end end
	if p.c.rajada and cat.assault_rifle then
		local t, l = agora(), p.k3
		l[#l + 1] = t
		while l[1] and (t - l[1] > 6 or t < l[1]) do table.remove(l, 1) end
		if #l >= 3 then liga(p, "rajada", 5) p.k3 = {} end
	end
	if p.c.plantao and not vale_ate(p, "plantao") then
		local d = u:character_damage()
		if vida(d) < 0.5 then liga(p, "plantao", 0.5) d:restore_health(0.02) end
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
	local am = RaycastWeaponBase.add_ammo
	function RaycastWeaponBase:add_ammo(q, exato, ...)
		local p = not exato and S.E and S.E.jogando and self._setup and self._setup.user_unit == eu() and S:poderes()
		return am(self, p and (p.j.municao or p.b.f_muni) and (q or 1) * (p.j.municao or 1) * (p.b.f_muni and 1.15 or 1) or q, exato, ...)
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
		if p.c.duas and vale_ate(p, "duas") then v = v * 1.2 end
		if p.b.f_ritmo then v = v * 1.1 end
		if p.j.recarga then v = v * p.j.recarga end
		return v
	end
elseif R == "lib/units/beings/player/playerdamage" and PlayerDamage then
	local o = PlayerDamage.restore_health
	function PlayerDamage:restore_health(v, ...)
		local f = v and S:cura_vale() or 1
		return o(self, v and v * f or v, ...)
	end
	-- bolsa medica: enche tudo de uma vez, por outro caminho. Aqui ela enche so a parte que a sua cura vale
	local rec = PlayerDamage.recover_health
	function PlayerDamage:recover_health(...)
		local f, h0 = S:cura_vale(), self:get_real_health()
		local r = rec(self, ...)
		if f < 1 then local x = self:_max_health() self:set_health(math.max(h0, h0 + (x - h0) * f)) self:_send_set_health() managers.hud:set_player_health({ current = self:get_real_health(), total = x, revives = Application:digest_value(self._revives, false) }) end
		return r
	end
	-- 1.9: MAPA MEDIDO e a derrota explicada. O que cada golpe tirou de vida e colete, e de quem veio
	local function culpado(a, n)
		local u = a and a.attacker_unit
		local b = u and alive(u) and u:base()
		if n:find("fire") or n == "damage_killzone" then return "fogo" end
		if not b then return "outros" end
		if b.iat_esq then return "esquadrao" end
		local k = tostring(b._tweak_table or "")
		if k:find("^tank") then return "dozer" elseif k:find("spooc") then return "cloaker" elseif k:find("taser") then return "taser" elseif k:find("shield") or k == "phalanx_minion" then return "escudo" elseif k:find("sniper") then return "sniper" end
		local ok, d = pcall(function() return mvector3.distance(u:movement():m_pos(), eu():movement():m_pos()) end)
		return ok and d < 1200 and "perto" or "longe"
	end
	for _, n in ipairs({ "damage_bullet", "damage_melee", "damage_explosion", "damage_fire", "damage_fire_hit", "damage_killzone", "damage_simple" }) do
		local f = PlayerDamage[n]
		if f then PlayerDamage[n] = function(self, a, ...)
			if not S.med or self.ret_dentro or not S.E or not S.E.jogando then return f(self, a, ...) end
			local ok, q = pcall(culpado, a, n)
			local p = S:poderes()
			if p and n == "damage_bullet" and type(a) == "table" and a.damage and a.attacker_unit and alive(a.attacker_unit) and (p.j.perto or p.j.longe or p.b.e_peito) then
				local d = mvector3.distance(a.attacker_unit:position(), self._unit:position())
				a.damage = a.damage * (d < 800 and p.j.perto or d > 2500 and p.j.longe or 1) * (d < 800 and p.b.e_peito and 0.92 or 1)
			end
			local h, c = self:get_real_health(), self:get_real_armor()
			self.ret_dentro = true
			local r = { pcall(f, self, a, ...) }
			self.ret_dentro = nil
			if not r[1] then error(r[2], 0) end
			local h1, c1 = self:get_real_health(), self:get_real_armor()
			S:levou(ok and q or "outros", math.max(0, h - h1) + math.max(0, c - c1))
			if p and p.j.quebra and c > 0 and c1 <= 0 and (not p.queb_t or agora() - p.queb_t >= 12 or agora() < p.queb_t) then p.queb_t = agora() liga(p, "quebra", 6) end -- sem a espera, de terno o bonus nunca apagava
			return unpack(r, 2)
		end end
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
			if p.r.leve then v = v * 1.05 end
			if p.c.cheia then v = v * 0.9 end
			if p.j.leva then v = v * p.j.leva end
			if p.c.leveza then local u = eu() if u and u:movement():running() then v = v * 0.88 end end
			if p.c.parede then local u = eu() if u and (u:character_damage():get_real_armor() or 0) > 0 then v = v * 0.92 end end
		end
		return v
	end
	local m = PlayerManager.movement_speed_multiplier
	function PlayerManager:movement_speed_multiplier(...)
		local v = m(self, ...)
		local p = S.E and S.E.jogando and S:poderes()
		if p then v = v * (p.r.leve and 1.1 or 1) * (p.c.danca and vale_ate(p, "danca") and 1.08 or 1) * (p.j.vel or 1) end
		return v
	end
	for _, x in ipairs({ { "health_skill_multiplier", "vida" }, { "body_armor_regen_multiplier", "colete" } }) do
		local f = PlayerManager[x[1]]
		PlayerManager[x[1]] = function(self, ...) local v, p = f(self, ...), S.E and S.E.jogando and S:poderes() return p and p.j[x[2]] and v * p.j[x[2]] or v end
	end
	Hooks:PostHook(PlayerManager, "_setup", "Retold_seq_desvio", function(self)
		if Message and Message.OnPlayerDodge and self.register_message then self:register_message(Message.OnPlayerDodge, "Retold_esquiva", function() local p = S.E and S.E.jogando and S:poderes() if p and p.c.esquiva then liga(p, "esquiva", 3) end end) end
	end)
	local g = PlayerManager.can_throw_grenade
	function PlayerManager:can_throw_grenade(...) if S.E and S.E.jogando and S:sem_granada() and S:vale() then return false end return g(self, ...) end
elseif R == "lib/units/enemies/cop/copdamage" and CopDamage then
	-- o que muda no alvo: jeito do assaltante, golpe de arma branca e o que os bots ensinaram
	local function especial(u) local gs = managers.groupai:state() return gs.is_enemy_special and gs:is_enemy_special(u) and true or false end
	Hooks:PreHook(CopDamage, "damage_bullet", "Retold_seq_alvo", function(self, a)
		if not S.E or not S.E.jogando or not a or type(a.damage) ~= "number" then return end
		local u, p = a.attacker_unit, S:poderes()
		if not p or not u or not alive(u) then return end
		if u ~= eu() then return end
		local esp, d, m = especial(self._unit), mvector3.distance(u:movement():m_pos(), self._unit:movement():m_pos()), 1
		if p.j.esp then m = m * (esp and p.j.esp or p.j.resto_esp or 1) end
		if p.b.f_medio and d >= 1000 and d <= 2500 then m = m * 1.08 end
		if p.b.e_perto and d < 800 then m = m * 1.1 end
		if esp and p.b.s_esp then m = m * 1.1 end
		if esp and p.b.s_marca then m = m * 1.05 end
		if esp and p.b.s_marca and self._unit:contour() and not self._dead then self._unit:contour():add("mark_enemy", true) end
		a.damage = a.damage * m
	end)
	Hooks:PreHook(CopDamage, "damage_melee", "Retold_seq_golpe", function(self, a)
		local p = S.E and S.E.jogando and a and a.attacker_unit and a.attacker_unit == eu() and S:poderes()
		if not p or self._dead then return end
		if p.j.melee and type(a.damage) == "number" then a.damage = a.damage * p.j.melee end
		if p.c.curto and not CopDamage.is_civilian(self._unit:base()._tweak_table) then liga(p, "curto", 5) end
	end)
elseif R == "lib/units/interactions/interactionext" and BaseInteractionExt then
	local o = BaseInteractionExt._get_timer
	function BaseInteractionExt:_get_timer(...)
		local t, p = o(self, ...), S.E and S.E.jogando and S:poderes()
		if not p or type(t) ~= "number" then return t end
		local k = tostring(self.tweak_data or "")
		if p.j.inter then t = t * p.j.inter end
		if p.j.conserto and (k:find("jammed", 1, true) or k:find("_fix_", 1, true)) then t = t * p.j.conserto end
		if p.j.levanta and k == "revive" then t = t * p.j.levanta end
		return t
	end
elseif R == "lib/units/beings/player/states/playercarry" and PlayerCarry then
	local o = PlayerCarry._get_max_walk_speed
	function PlayerCarry:_get_max_walk_speed(...)
		local v, p = o(self, ...), S.E and S.E.jogando and S:poderes()
		if not p or not p.j.bolsa or managers.player:has_category_upgrade("carry", "movement_penalty_nullifier") then return v end
		local t = tweak_data.carry.types[self._tweak_data_name]
		local m = t and t.move_speed_modifier or 1
		if m <= 0 or m >= 1 then return v end
		return v * (m + (1 - m) * p.j.bolsa) / m
	end
elseif R == "lib/units/beings/player/states/playerstandard" and PlayerStandard then
	local o = PlayerStandard._get_swap_speed_multiplier
	function PlayerStandard:_get_swap_speed_multiplier(...)
		local v, p = o(self, ...), S.E and S.E.jogando and S:poderes()
		return p and v * (p.c.par and 1.4 or 1) * (p.j.troca or 1) or v
	end
elseif R == "lib/managers/group_ai_states/groupaistatebase" and GroupAIStateBase then
	Hooks:PostHook(GroupAIStateBase, "on_police_called", "Retold_seq_barulho", function() if S.E and S.E.jogando then S:barulho() end end)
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
