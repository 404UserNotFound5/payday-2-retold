-- RUMO DA BUILD (1.10, pedido do usuario em 30/12/2026): quem esta montando critico recebe mais coisa de critico. Nada e garantido, e sempre sobra espaco para o que vem de fora.
-- Medido antes: a pericia de critico por ocultacao rendia ZERO em 90% dos heists e a de esquiva em 92%, porque o sorteio de arma, colete e acessorio nunca olhava a ocultacao.
-- Regras: 1) pericia que nao faria nada nesta build nao e oferecida; 2) a PRIMEIRA pericia oferecida puxa para o rumo, a segunda e livre; 3) arma, colete e baralho novos puxam com chance de 30% a 70%;
-- 4) os acessorios servem ao rumo, e sem rumo consertam o ponto fraco da arma (precisao ou estabilidade).
local S = Retold.seq
local function tem(l, v) for _, x in ipairs(l or {}) do if x == v then return true end end return false end
local function rnd(n) return math.random(n) end
local function lim(a, x, b) return math.max(a, math.min(b, x)) end

-- ---------- o que a arma faz ----------
local function W(a) return a and tweak_data.weapon[type(a) == "table" and a.id or a] end
function S:cat(a, ...) local w = W(a) for _, c in ipairs(w and w.categories or {}) do for _, q in ipairs({ ... }) do if c == q then return true end end end return false end
function S:tem_auto(a) local w = W(a) return w and (w.FIRE_MODE == "auto" or w.CAN_TOGGLE_FIREMODE == true) and not self:so_tiro() or false end
function S:tem_unico(a) local w = W(a) return w and (w.FIRE_MODE == "single" or w.CAN_TOGGLE_FIREMODE == true) or false end
local function alguma(s, f) for _, q in ipairs({ "prim", "sec" }) do local a = s:atual(q) if a and f(a) then return true end end return false end

-- ---------- OCULTACAO: a mesma conta do jogo, para a build da sequencia ----------
-- risco de deteccao de 3 (nada a vista) a 75. Critico (backstab) e esquiva (jail_diet) so rendem abaixo de 35: 1 passo a cada 3 pontos, ou a cada 1 em ace; o maximo e em 25 ou menos
function S:risco_de(prim, sec, colete, melee)
	local ok, v = pcall(function()
		local B, C = managers.blackmarket, tweak_data.weapon.stats.concealment
		local function q(a) return #C - B:_calculate_weapon_concealment({ factory_id = self:fabrica(a.id), weapon_id = a.id, blueprint = self:planta(a) }) end
		local soma = q(prim) + q(sec) + #C - B:_calculate_armor_concealment(colete) + #C - B:_calculate_melee_weapon_concealment(melee or "weapon")
		return math.floor(B:_calculate_suspicion_offset(lim(1, #C - soma, #C), tweak_data.player.SUSPICION_OFFSET_LERP or 0.75) * 100 + 0.5)
	end)
	return ok and v or nil
end
function S:risco() if not self.E or not self:atual("prim") or not self:atual("sec") or not self:atual("colete") then return end return self:risco_de(self:atual("prim"), self:atual("sec"), self:atual("colete"), self:atual("melee")) end
function S:passos(risco, ace) return lim(0, math.floor((35 - (risco or 75)) / (ace and 1 or 3)), 10) end -- de 0 a 10; cada um vale 3% de critico ou 1% de esquiva
function S:discreta(a) -- a mesma arma com pecas de ocultacao; quem nao tinha nenhuma ganha duas
	local n = math.max(2, #(a.mods or {}))
	return { id = a.id, mods = self:acessorios(a.id, n, self:calada(a), "ocultar") }
end
function S:risco_min() -- ate onde esta build desce trocando so os acessorios
	local p, s, c, m = self:atual("prim"), self:atual("sec"), self:atual("colete"), self:atual("melee")
	if not p or not s or not c then return end
	local chave = p.id .. #(p.mods or {}) .. s.id .. #(s.mods or {}) .. c .. tostring(m)
	if self._rmin and self._rmin[1] == chave then return self._rmin[2] end
	local v
	for _ = 1, 3 do local r = self:risco_de(self:discreta(p), self:discreta(s), c, m) if r and (not v or r < v) then v = r end end
	self._rmin = { chave, v }
	return v
end
local OCULTA = { backstab = true, jail_diet = true }
function S:afina() -- pegou critico ou esquiva: os acessorios das duas armas viram os de ocultacao, uma vez. Sem isto a pericia nasceria morta
	local E, B = self.E, self.E.B
	local quer = false for _, y in ipairs(B.sk) do quer = quer or OCULTA[y.k] end
	if not quer or not B.prim or not B.sec then return false end
	local antes = self:risco_de(B.prim, B.sec, B.colete, B.melee)
	if not antes or antes <= 25 then return false end
	local mudou = false
	for _, q in ipairs({ "prim", "sec" }) do
		local melhor, r = nil, self:risco_de(B.prim, B.sec, B.colete, B.melee)
		for _ = 1, 4 do
			local n = self:discreta(B[q])
			local v = self:risco_de(q == "prim" and n or B.prim, q == "sec" and n or B.sec, B.colete, B.melee)
			if v and v < r then melhor, r = n, v end
		end
		if melhor then
			B[q] = melhor mudou = true
			local o = E.O[q] if o and o[1] and o[1].id == melhor.id then o[1] = melhor end
		end
	end
	if mudou then self.montada, self._rmin = nil, nil end
	return mudou
end

function S:max_pecas(a) -- quantas pecas do rumo cabem nesta arma
	local _, x = self:rumos()
	local c = a.id .. tostring(x and x.pecas) .. tostring(self:calada(a))
	self._maxp = self._maxp or {}
	if not self._maxp[c] then self._maxp[c] = #self:acessorios(a.id, 99, self:calada(a)) end
	return self._maxp[c]
end

-- ---------- PERICIA MORTA: nesta build ela nao faria nada ----------
S.MORTA = {
	backstab = function(s) local r = s:risco_min() return r and s:passos(r) < 1 end,
	jail_diet = function(s) local r = s:risco_min() return r and s:passos(r) < 1 end,
	overkill = function(s) return not alguma(s, function(a) return s:cat(a, "shotgun", "saw") end) end, -- so escopeta e serra ligam
	ammo_reservoir = function(s) return s:atual("equip") ~= "ammo_bag" end, -- so a bolsa de municao liga
	control_freak = function(s) for _, y in ipairs(s.E.B.sk) do if y.k == "joker" then return false end end return true end, -- melhora o policial convertido
	silence_expert = function(s) return not alguma(s, function(a) return s:calada(a) end) end,
	sharpshooter = function(s) return not alguma(s, function(a) return s:tem_unico(a) end) end,
	spotter_teamwork = function(s) return not alguma(s, function(a) return s:tem_unico(a) and s:cat(a, "smg", "assault_rifle", "snp") end) end,
	shock_and_awe = function(s) return not alguma(s, function(a) return s:tem_auto(a) or s:cat(a, "bow", "flamethrower") end) end,
	fast_fire = function(s) return not alguma(s, function(a) return s:tem_auto(a) and s:cat(a, "smg", "assault_rifle", "lmg") end) end,
	body_expertise = function(s) return not alguma(s, function(a) return s:tem_auto(a) and s:cat(a, "smg", "assault_rifle", "lmg", "minigun") end) end
}
function S:morta(k) local f = self.MORTA[k] if not f then return false end local ok, v = pcall(f, self) return ok and v and true or false end
local combina = S.combina
function S:combina(x) if self:morta(x.k) then return 0 end return combina(self, x) end

-- ---------- OS RUMOS ----------
-- sk = quanto cada pericia aponta para o rumo; arma, colete e baralho tambem contam. pecas = o que os acessorios procuram
local function leve(s, a) local w = W(a) local c = w and w.stats and w.stats.concealment return c and c >= (w.use_data and w.use_data.selection_index == 2 and 20 or 26) or false end
S.RUMO = {
	{ k = "critico", t = { "crítico", "critical" }, pecas = "ocultar", colete = { "level_1", "level_2" }, arma = leve, deck = "dodge", sk = { backstab = 2, unseen_strike = 2, jail_diet = 1, optic_illusions = 1, silence_expert = 0.5, sprinter = 0.25 } },
	{ k = "esquiva", t = { "esquiva", "dodge" }, pecas = "ocultar", colete = { "level_1", "level_2" }, arma = leve, deck = "dodge", sk = { jail_diet = 2, sprinter = 0.75, optic_illusions = 1, backstab = 1, awareness = 0.5, scavenger = 0.5, running_from_death = 0.5 } },
	{ k = "colete", t = { "colete", "armor" }, pecas = "rajada", colete = { "level_5", "level_6", "level_7" }, deck = "armor", sk = { juggernaut = 2, iron_man = 1.5, prison_wife = 1.5, oppressor = 1, show_of_force = 1, dire_need = 0.5 } },
	{ k = "rajada", t = { "rajada", "full auto" }, pecas = "rajada", arma = function(s, a) return s:tem_auto(a) and s:cat(a, "smg", "assault_rifle", "lmg", "minigun") end, sk = { fast_fire = 2, shock_and_awe = 2, body_expertise = 2, ammo_reservoir = 1, bandoliers = 0.5, steady_grip = 0.5, fire_control = 0.5, stable_shot = 0.5 } },
	{ k = "precisao", t = { "precisão", "precision" }, pecas = "precisao", arma = function(s, a) local w = W(a) return s:cat(a, "snp") or s:cat(a, "assault_rifle") and w.FIRE_MODE == "single" end, sk = { single_shot_ammo_return = 2, spotter_teamwork = 2, sharpshooter = 1, speedy_reload = 1, hitman = 1, rifleman = 0.5, stable_shot = 0.5 } },
	{ k = "escopeta", t = { "escopeta", "shotgun" }, pecas = "perto", arma = function(s, a) return s:cat(a, "shotgun") end, sk = { overkill = 2, shotgun_impact = 1.5, shotgun_cqb = 1.5, close_by = 1.5, far_away = 1, underdog = 0.5 } },
	{ k = "pistola", t = { "pistola", "pistol" }, pecas = "precisao", arma = function(s, a) return s:cat(a, "pistol", "akimbo") end, sk = { trigger_happy = 2, gun_fighter = 1.5, expert_handling = 1.5, dance_instructor = 1.5, equilibrium = 1, akimbo = 1.5 } },
	{ k = "fio", t = { "no fio da navalha", "on the edge" }, sk = { wolverine = 2, frenzy = 2, feign_death = 1, messiah = 1, perseverance = 0.5, nine_lives = 0.5 } },
	{ k = "corpo", t = { "corpo a corpo", "melee" }, sk = { bloodthirst = 1.5, steroids = 1.5, martial_arts = 1, drop_soap = 1, wolverine = 0.5 } }
}
function S:deck_da(i, palavra) -- pelo que o baralho da, e nao pelo nome
	self._dk = self._dk or {}
	local c = tostring(i) .. palavra
	if self._dk[c] == nil then
		local n = 0
		for _, x in ipairs(tweak_data.skilltree.specializations[i] or {}) do for _, u in ipairs(x.upgrades or {}) do if tostring(u):find(palavra, 1, true) then n = n + 1 end end end
		self._dk[c] = n >= 2
	end
	return self._dk[c]
end
function S:rumos() -- forca de cada rumo, de 0 a 0,8, e o mais forte
	local E = self.E
	if not E or not E.B then return {}, nil end
	local r, topo, ft = {}, nil, 0
	for _, x in ipairs(self.RUMO) do
		local sinal, corpo = 0, 0
		for _, y in ipairs(E.B.sk or {}) do sinal = sinal + (x.sk[y.k] or 0) * (y.ace and 1.5 or 1) end
		if x.arma then for _, q in ipairs({ "prim", "sec" }) do local a = E.B[q] if a and x.arma(self, a) then corpo = corpo + 0.5 end end end
		if x.colete and tem(x.colete, E.B.colete) then corpo = corpo + 0.5 end
		if x.deck and E.B.deck and self:deck_da(E.B.deck, x.deck) then corpo = corpo + 0.5 end
		if x.pecas == "ocultar" and E.B.um_tiro then corpo = corpo + 0.5 end -- o kit Fantasma ja nasce leve
		local f = sinal > 0 and lim(0, (sinal + corpo - 0.9) / 4, 0.8) or 0 -- arma e colete sozinhos nao escolhem o rumo: quem escolhe e a pericia
		r[x.k] = f
		if f > ft + 0.001 then topo, ft = x, f end
	end
	return r, topo, ft
end
function S:peso_rumo(k) -- quanto esta pericia puxa para onde a build ja vai
	local m = 1
	local r = self:rumos()
	for _, x in ipairs(self.RUMO) do local v = x.sk[k] if v and r[x.k] > 0 then m = math.max(m, 1 + 4 * r[x.k] * math.min(1, v)) end end
	return m
end
function S:chance_rumo() local _, x, f = self:rumos() return x and 0.3 + 0.5 * f or 0, x end -- de 30% a 70%
function S:do_rumo(x, fora) -- as pericias deste rumo que ainda servem; nil se sobrarem menos de duas
	local r, n = {}, 0
	for k in pairs(x.sk) do
		local p, minha = self:pericias()[k], nil
		for _, y in ipairs(self.E.B.sk) do if y.k == k then minha = y end end
		if p and k ~= fora and not (minha and minha.ace) and self:combina(p) > 0 then r[k] = true n = n + 1 end
	end
	return n >= 2 and r or nil
end
function S:puxa(r, lista, serve) -- r = o que saiu no sorteio. Com a chance do rumo, uma das opcoes vira uma que combina
	local ch, x = self:chance_rumo()
	if not x or #r == 0 or math.random() > ch then return r end
	for _, v in ipairs(r) do if serve(x, v) then return r end end
	local l = {} for _, v in ipairs(lista) do if serve(x, v) and v ~= self.E.B.colete and v ~= self.E.B.deck then l[#l + 1] = v end end
	if l[1] then r[1] = l[rnd(#l)] end
	return r
end
function S:arma_do_rumo(slot, l) -- l = as que podem sair. Devolve so as que combinam, ou l
	local ch, x = self:chance_rumo()
	if not x or not x.arma or math.random() > ch then return l end
	local r = {} for _, id in ipairs(l) do if x.arma(self, id) then r[#r + 1] = id end end
	return #r >= 2 and r or l
end

-- ---------- ACESSORIOS ----------
S.PECAS = { -- peso de cada status
	ocultar = { concealment = 4, damage = 1, spread = 0.5, recoil = 0.5 },
	rajada = { damage = 2, recoil = 2, spread = 1, extra_ammo = 1.5, total_ammo_mod = 1, reload = 1, concealment = 0.2 },
	precisao = { damage = 3, spread = 2.5, recoil = 1, total_ammo_mod = 1, reload = 1, concealment = 0.2 },
	perto = { damage = 3, extra_ammo = 2, reload = 2, recoil = 1, spread = 0.5, concealment = 0.2 }
}
function S:gosto_pecas(id, alvo) -- pesos para esta arma
	if not alvo then local _, x = self:rumos() alvo = x and x.pecas end
	if alvo and self.PECAS[alvo] then return self.PECAS[alvo], alvo end
	local st = (W(id) or {}).stats or {}
	return { damage = 3, spread = (st.spread or 20) <= 12 and 2.5 or 1, recoil = (st.recoil or 20) <= 12 and 2 or 1, extra_ammo = 1, total_ammo_mod = 1, reload = 1, concealment = 0.2 }, nil
end
