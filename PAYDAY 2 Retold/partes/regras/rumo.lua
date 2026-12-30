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
-- pericias que mudam o risco, como em visibility_modifiers e get_silencer_concealment_modifiers: Inner Pockets (2 na arma branca; em ace, 4 nos coletes balisticos) e Optical Illusions em ace (3 no maximo por arma silenciada)
function S:tem_sk(k) for _, y in ipairs(self.E and self.E.B.sk or {}) do if y.k == k then return y.ace and 2 or 1 end end return 0 end
function S:some_deck() -- o que as cartas do baralho escondem. Faltava ate a 1.10: a tela mostrava risco pior que o do jogo
	local E, dk = self.E, self:atual("deck")
	if not E or not dk then return 0 end
	local n = E.fase ~= "comeco" and dk ~= E.B.deck and 5 or math.min(9, E.B.cartas or 1) -- baralho trocado volta para 5 cartas
	self._sd = self._sd or {}
	local c = dk .. "." .. n
	if self._sd[c] then return self._sd[c] end
	local niv, v = {}, 0
	for i = 1, n do for _, u in ipairs((((tweak_data.skilltree.specializations or {})[dk] or {})[i] or {}).upgrades or {}) do
		local d = tweak_data.upgrades.definitions[u] local g = d and d.upgrade
		if g and g.category == "player" and (g.upgrade == "passive_concealment_modifier" or g.upgrade == "concealment_modifier") then niv[g.upgrade] = (niv[g.upgrade] or 0) + 1 end
	end end
	for k, q in pairs(niv) do local t = (tweak_data.upgrades.values and tweak_data.upgrades.values.player or {})[k] or {} v = v + (t[math.min(q, #t)] or 0) end
	self._sd[c] = v
	return v
end
function S:some(prim, sec, colete, bolso) -- quanto elas escondem nesta roupa. bolso = nivel de Inner Pockets, para perguntar "e se eu pegar?"
	bolso = bolso or self:tem_sk("thick_skin")
	local v = self:some_deck() + (bolso > 0 and 2 or 0)
	if bolso > 1 and tem({ "level_2", "level_3", "level_4" }, colete) then v = v + 4 end
	if self:tem_sk("optic_illusions") > 1 then for _, a in ipairs({ prim, sec }) do if self:calada(a) then
		local st = managers.weapon_factory:get_perk_stats("silencer", self:fabrica(a.id), self:planta(a))
		v = v + 1 + (st and st.concealment and math.min(2, math.abs(st.concealment)) or 0)
	end end end
	return v
end
function S:risco_de(prim, sec, colete, melee, bolso)
	local ok, v = pcall(function()
		local B, C = managers.blackmarket, tweak_data.weapon.stats.concealment
		local function q(a) return #C - B:_calculate_weapon_concealment({ factory_id = self:fabrica(a.id), weapon_id = a.id, blueprint = self:planta(a) }) end
		local soma = q(prim) + q(sec) + #C - B:_calculate_armor_concealment(colete) + #C - B:_calculate_melee_weapon_concealment(melee or "weapon") - self:some(prim, sec, colete, bolso)
		return math.floor(B:_calculate_suspicion_offset(lim(1, #C - soma, #C - 1), tweak_data.player.SUSPICION_OFFSET_LERP or 0.75) * 100 + 0.5)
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
	local chave = p.id .. #(p.mods or {}) .. s.id .. #(s.mods or {}) .. c .. tostring(m) .. self:tem_sk("thick_skin") .. self:tem_sk("optic_illusions") .. "." .. self:some_deck()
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
	local c = a.id .. tostring(self:alvo_pecas()) .. tostring(self:calada(a))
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
	thick_skin = function(s) -- so serve a quem tem critico ou esquiva, e so se render mais um passo
		if s:tem_sk("backstab") + s:tem_sk("jail_diet") == 0 then return true end
		local p, q, c, m, n = s:atual("prim"), s:atual("sec"), s:atual("colete"), s:atual("melee"), s:tem_sk("thick_skin")
		if not p or not q or not c or n > 1 then return true end
		local r0, r1 = s:risco_de(p, q, c, m), s:risco_de(p, q, c, m, n + 1)
		if not r0 or not r1 then return true end
		for k in pairs(OCULTA) do local t = s:tem_sk(k) if t > 0 and s:passos(r1, t > 1) > s:passos(r0, t > 1) then return false end end
		return true
	end,
	optic_illusions = function(s) return s:tem_sk("optic_illusions") == 1 and not alguma(s, function(a) return s:calada(a) end) end, -- o ace so vale com silenciador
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
	{ k = "critico", t = { "crítico", "critical" }, pecas = "ocultar", colete = { "level_1", "level_2" }, arma = leve, deck = "dodge", sk = { backstab = 2, unseen_strike = 2, jail_diet = 1, thick_skin = 1, optic_illusions = 1, silence_expert = 0.5, sprinter = 0.25 } },
	{ k = "esquiva", t = { "esquiva", "dodge" }, pecas = "ocultar", colete = { "level_1", "level_2" }, arma = leve, deck = "dodge", sk = { jail_diet = 2, sprinter = 0.75, optic_illusions = 1, backstab = 1, thick_skin = 1, scavenger = 0.5, running_from_death = 0.5 } },
	{ k = "colete", t = { "colete", "armor" }, pecas = "rajada", colete = { "level_5", "level_6", "level_7" }, deck = "armor", sk = { juggernaut = 2, iron_man = 1.5, prison_wife = 1.5, oppressor = 1, show_of_force = 1, awareness = 1, dire_need = 0.5 } },
	{ k = "rajada", t = { "rajada", "full auto" }, pecas = "rajada", arma = function(s, a) return s:tem_auto(a) and s:cat(a, "smg", "assault_rifle", "lmg", "minigun") end, sk = { fast_fire = 2, shock_and_awe = 2, body_expertise = 2, ammo_reservoir = 1, bandoliers = 0.5, steady_grip = 0.5, fire_control = 0.5, stable_shot = 0.5, silence_expert = 0.5 } },
	{ k = "precisao", t = { "precisão", "precision" }, pecas = "precisao", arma = function(s, a) local w = W(a) return s:cat(a, "snp") or s:cat(a, "assault_rifle") and w.FIRE_MODE == "single" end, sk = { single_shot_ammo_return = 2, spotter_teamwork = 2, sharpshooter = 1, speedy_reload = 1, hitman = 1, rifleman = 0.5, stable_shot = 0.5, silence_expert = 0.5 } },
	{ k = "escopeta", t = { "escopeta", "shotgun" }, pecas = "perto", arma = function(s, a) return s:cat(a, "shotgun") end, sk = { overkill = 2, shotgun_impact = 1.5, shotgun_cqb = 1.5, close_by = 1.5, far_away = 1, underdog = 0.5 } },
	{ k = "pistola", t = { "pistola", "pistol" }, pecas = "precisao", arma = function(s, a) return s:cat(a, "pistol", "akimbo") end, sk = { trigger_happy = 2, gun_fighter = 1.5, expert_handling = 1.5, dance_instructor = 1.5, equilibrium = 1, akimbo = 1.5 } },
	{ k = "fio", t = { "no fio da navalha", "on the edge" }, colete = { "level_1", "level_6", "level_7" }, deck = "armor", sk = { wolverine = 2, frenzy = 2, feign_death = 1, messiah = 1, perseverance = 0.5, nine_lives = 0.5 } },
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
-- ---------- DUAS CAMADAS (1.11, estudo de 98 builds dos guias do KevKild) ----------
-- critico, esquiva, colete, fio e corpo sao CAMADAS por cima do jeito de atirar: 98% das builds de critico dele tem pericia da arma; aqui eram 34%, porque so o rumo mais forte puxava
S.ESTILO = { rajada = true, precisao = true, escopeta = true, pistola = true }
function S:dupla() -- o rumo mais forte, o que anda junto e quanto o segundo pesa (0 a 0,5)
	local r, x, f = self:rumos()
	if not x then return end
	local y, fy = nil, -1
	if self.ESTILO[x.k] then
		for _, z in ipairs(self.RUMO) do if not self.ESTILO[z.k] and r[z.k] > 0 and r[z.k] > fy then y, fy = z, r[z.k] end end
		return x, y, y and lim(0, fy / (f + fy), 0.5) or 0, fy
	end
	for _, q in ipairs({ "prim", "sec" }) do local a = self:atual(q) if a then for _, z in ipairs(self.RUMO) do -- so conta estilo de arma que esta na mao; empate fica com a principal
		if self.ESTILO[z.k] and z.arma(self, a) and r[z.k] > fy then y, fy = z, r[z.k] end
	end end end
	return x, y, y and 0.5 or 0, fy
end
function S:alvo_pecas() -- o que os acessorios procuram. Quem ja tem critico ou esquiva continua escondido, mesmo com a arma mandando no rumo
	for k in pairs(OCULTA) do if self:tem_sk(k) > 0 then return "ocultar" end end
	local x, y = self:dupla()
	return x and (x.pecas == "ocultar" and x.pecas or y and self.ESTILO[y.k] and y.pecas or x.pecas) or nil
end

-- ---------- O QUE BRIGA E O QUE ANDA JUNTO ----------
-- Berserker (wolverine) so rende com a vida baixa: nas 25 builds dele nenhuma tem estas curas. Nao e proibido, so fica raro, e o rumo nunca puxa
local CURA = { black_marketeer = true, tea_cookies = true, tea_time = true }
function S:briga(k)
	if CURA[k] then return self:tem_sk("wolverine") > 0 end
	if k == "wolverine" then for c in pairs(CURA) do if self:tem_sk(c) > 0 then return true end end end
	return false
end
S.PAR = { { "joker", "control_freak" } } -- quem tem a primeira ve mais a segunda
function S:par_aberto(fora) for _, p in ipairs(self.PAR) do local x = self:pericias()[p[2]] if x and p[2] ~= fora and self:tem_sk(p[1]) > 0 and self:tem_sk(p[2]) == 0 and self:combina(x) > 0 then return p[2] end end end

function S:peso_rumo(k) -- quanto esta pericia puxa para onde a build ja vai
	local m = 1
	local r = self:rumos()
	for _, x in ipairs(self.RUMO) do local v = x.sk[k] if v and r[x.k] > 0 then m = math.max(m, 1 + 4 * r[x.k] * math.min(1, v)) end end
	return self:briga(k) and m * 0.2 or m
end
function S:chance_rumo() local _, x, f = self:rumos() return x and 0.3 + 0.5 * f or 0, x end -- de 30% a 70%
function S:do_rumo(x, fora, centro) -- as pericias deste rumo que ainda servem; nil se sobrarem menos de duas. centro = so as que definem o estilo (peso 1 ou mais)
	local r, n = {}, 0
	for k, peso in pairs(x.sk) do
		local p, minha = self:pericias()[k], nil
		for _, y in ipairs(self.E.B.sk) do if y.k == k then minha = y end end
		if p and (not centro or peso >= 1) and k ~= fora and not (minha and minha.ace) and not self:briga(k) and self:combina(p) > 0 then r[k] = true n = n + 1 end
	end
	return n >= 2 and r or nil
end
function S:pericias_do_rumo(fora, chance) -- as que o sorteio puxa desta vez: metade das vezes do estilo da arma, metade da camada. chance = de virem so as centrais: cresce com os heists, senao as baratas e genericas tomam o lugar
	local x, y, parte = self:dupla()
	if not x then return end
	if y and math.random() < parte then x, y = y, x end
	return math.random() < (chance or 0) and self:do_rumo(x, fora, true) or self:do_rumo(x, fora) or y and self:do_rumo(y, fora) or nil
end
function S:puxa(r, lista, serve) -- r = o que saiu no sorteio. Com a chance do rumo, uma das opcoes vira uma que combina
	local ch, x = self:chance_rumo()
	if not x or #r == 0 or math.random() > ch then return r end
	local _, y, _, fy = self:dupla()
	if y and fy > 0 then local algum for _, v in ipairs(lista) do algum = algum or serve(x, v) end if not algum then x = y end end -- o estilo da arma nao pede colete nem baralho: quem pede e a camada
	for _, v in ipairs(r) do if serve(x, v) then return r end end
	local l = {} for _, v in ipairs(lista) do if serve(x, v) and v ~= self.E.B.colete and v ~= self.E.B.deck then l[#l + 1] = v end end
	if l[1] then r[1] = l[rnd(#l)] end
	return r
end
function S:arma_do_rumo(slot, l) -- l = as que podem sair. Devolve so as que combinam, ou l
	local ch, x = self:chance_rumo()
	if not x or math.random() > ch then return l end
	local _, y, _, fy = self:dupla()
	if y and (fy <= 0 or not y.arma) then y = nil end
	local function so(f, g) local r = {} for _, id in ipairs(l) do if f(self, id) and (not g or g(self, id)) then r[#r + 1] = id end end return #r >= 2 and r or nil end
	if x.arma then return y and so(x.arma, y.arma) or so(x.arma) or l end -- leve E do estilo; se nao houver duas, vale o rumo mais forte
	return y and so(y.arma) or l
end

-- ---------- ACESSORIOS ----------
S.PECAS = { -- peso de cada status
	ocultar = { concealment = 4, damage = 1, spread = 0.5, recoil = 0.5 },
	rajada = { damage = 2, recoil = 2, spread = 1, extra_ammo = 1.5, total_ammo_mod = 1, reload = 1, concealment = 0.2 },
	precisao = { damage = 3, spread = 2.5, recoil = 1, total_ammo_mod = 1, reload = 1, concealment = 0.2 },
	perto = { damage = 3, extra_ammo = 2, reload = 2, recoil = 1, spread = 0.5, concealment = 0.2 }
}
function S:gosto_pecas(id, alvo) -- pesos para esta arma
	alvo = alvo or self:alvo_pecas()
	if alvo and self.PECAS[alvo] then return self.PECAS[alvo], alvo end
	local st = (W(id) or {}).stats or {}
	return { damage = 3, spread = (st.spread or 20) <= 12 and 2.5 or 1, recoil = (st.recoil or 20) <= 12 and 2 or 1, extra_ammo = 1, total_ammo_mod = 1, reload = 1, concealment = 0.2 }, nil
end
