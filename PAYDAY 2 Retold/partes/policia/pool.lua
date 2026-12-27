-- PARTE 27, armas pelo lugar (0.8). Segue os fluxogramas 8 e 27: o lugar escolhe o TEMA do grupo, o tema escolhe a arma de cada um.
-- Tambem aqui: 28 gas e 29 dozer azul. So entra arma com modelo pronto no mapa e que a tropa sabe usar.
local M = IATatica
if M.escolhe_arma then return end
local COMUM = { swat = true, heavy_swat = true, fbi_swat = true, fbi_heavy_swat = true, city_swat = true, zeal_swat = true, zeal_heavy_swat = true } -- zeal: os do Death Sentence, com nome proprio
local U, X = "units/payday2/weapons/", "units/pd2_dlc_"
-- uso = ficha do jogo exigida; base = tabela copiada; muda = diferencas; max = vivos ao mesmo tempo
M.POOL = {
	doze = { unit = U .. "wpn_npc_r870/wpn_npc_r870", uso = "is_shotgun_pump", base = "r870_npc", id = "iat_r870_npc", muda = { usage = "iat_doze", anim_usage = "is_shotgun_pump" } },
	benelli = { unit = U .. "wpn_npc_benelli/wpn_npc_benelli", uso = "is_shotgun_mag", base = "benelli_npc", id = "iat_benelli_npc", muda = { DAMAGE = 5, usage = "iat_benelli", anim_usage = "is_shotgun_mag" } },
	serrada = { unit = U .. "wpn_npc_sawnoff_shotgun/wpn_npc_sawnoff_shotgun", uso = "is_shotgun_pump", max = 6, cheio = 12, base = "mossberg_npc", id = "iat_mossberg_npc", muda = { usage = "iat_doze", anim_usage = "is_shotgun_pump" } },
	conc = { unit = X .. "usm2/weapons/wpn_npc_sko12_conc/wpn_npc_sko12_conc", uso = "is_shotgun_mag", max = 2, cheio = 4 },
	smg = { unit = U .. "wpn_npc_ump/wpn_npc_ump", uso = "is_smg", base = "ump_npc", id = "iat_ump_npc", muda = { DAMAGE = 1.5 } },
	smg2 = { unit = U .. "wpn_npc_mp5/wpn_npc_mp5", uso = "is_smg", base = "mp5_npc", id = "iat_mp5_npc", muda = { DAMAGE = 1.5 } },
	mac = { unit = U .. "wpn_npc_mac11/wpn_npc_mac11", uso = "is_smg", base = "mac11_npc", id = "iat_mac11_npc", muda = { DAMAGE = 1.3 } },
	sr2 = { unit = X .. "mad/weapons/wpn_npc_sr2/wpn_npc_sr2", uso = "is_smg", base = "sr2_smg_npc", id = "iat_sr2_npc", muda = { DAMAGE = 1.4 } },
	val = { unit = X .. "mad/weapons/wpn_npc_asval/wpn_npc_asval", uso = "is_smg", max = 3, cheio = 8, base = "asval_smg_npc", id = "iat_asval_npc", muda = { DAMAGE = 1.6 } },
	aks = { unit = X .. "mad/weapons/wpn_npc_akmsu/wpn_npc_akmsu", uso = "is_smg", max = 3, cheio = 8, base = "akmsu_smg_npc", id = "iat_akmsu_npc", muda = { DAMAGE = 1.6 } },
	-- G18 dupla: nao existe modelo de inimigo; usa o corpo da C45 dupla com cadencia, som e rajada da G18
	g18 = { unit = U .. "wpn_npc_c45/wpn_npc_x_c45", uso = "akimbo_pistol", max = 10, cheio = 20, base = "x_c45_npc", id = "iat_x_g18_npc",
		muda = { DAMAGE = 2.2, CLIP_AMMO_MAX = 40, FIRE_MODE = "auto", auto = { fire_rate = 0.08 }, sounds = { prefix = "g18c_npc" }, suppression = 0.8, usage = "iat_g18", anim_usage = "akimbo_pistol" } },
	ak = { unit = U .. "wpn_npc_ak47/wpn_npc_ak47", uso = "is_rifle" },
	scar = { unit = U .. "wpn_npc_scar_murkywater/wpn_npc_scar_murkywater", uso = "is_rifle", base = "scar_npc", id = "iat_scar_npc", muda = { DAMAGE = 3 } },
	lmg = { unit = U .. "wpn_npc_lmg_m249/wpn_npc_lmg_m249", uso = "is_lmg", max = 4, cheio = 8, junto = "pesada" },
	rpk = { unit = X .. "mad/weapons/wpn_npc_rpk/wpn_npc_rpk", uso = "is_lmg", max = 4, cheio = 8, junto = "pesada" },
	pesado = { unit = U .. "wpn_npc_raging_bull/wpn_npc_raging_bull", uso = "is_revolver", max = 6, cheio = 14 },
	-- DMR: lenta e forte de longe, com rastro que mostra de onde veio
	dmr = { unit = X .. "usm1/weapons/wpn_npc_dmr/wpn_npc_dmr", uso = "is_rifle", max = 6, cheio = 14, base = "dmr_npc", id = "iat_dmr_npc", muda = { DAMAGE = 4, usage = "iat_dmr", anim_usage = "is_rifle" } },
	-- so o dozer azul usa. Voce so sofre um golpe a cada 0,35 s: com 0.3 eram 4 de dano por segundo e o colete voltava antes. Agora 14 por segundo de perto, pouco acima do minigun quando acerta
	fogo = { unit = X .. "pent/weapons/wpn_npc_flamethrower/wpn_npc_flamethrower", uso = "is_flamethrower", max = 1, parte = "fogo", base = "flamethrower_npc", id = "iat_fogo_npc", muda = { DAMAGE = 1, usage = "iat_fogo", flame_max_range = 1000 } },
	deagle = { unit = X .. "usm2/weapons/wpn_npc_deagle/wpn_npc_deagle", uso = "is_pistol", base = "deagle_npc", id = "iat_deagle_npc", muda = { DAMAGE = 2.5 } },
	svd = { unit = X .. "mad/weapons/wpn_npc_svd/wpn_npc_svd", uso = "is_rifle" },
	-- MIRA FRIA (mira.lua): so ela usa. As tres atravessam a armadura, como o sniper do jogo. atirador = a arma dele, dano incluido
	atirador = { unit = U .. "wpn_npc_sniper/wpn_npc_sniper", uso = "is_rifle", base = "m14_sniper_npc", id = "iat_atirador_npc", muda = { usage = "iat_atirador", anim_usage = "is_rifle", armor_piercing = true } },
	dmrmira = { unit = X .. "usm1/weapons/wpn_npc_dmr/wpn_npc_dmr", uso = "is_rifle", base = "dmr_npc", id = "iat_dmr_mira_npc", muda = { DAMAGE = 4, usage = "iat_dmr_mira", anim_usage = "is_rifle", armor_piercing = true } },
	-- ASSINATURAS (assinatura.lua): so os esquadroes usam. Nome sem sublinhado: a mensagem entre os PCs nao aceita
	dragao = { unit = U .. "wpn_npc_benelli/wpn_npc_benelli", uso = "is_shotgun_mag", base = "benelli_npc", id = "iat_dragao_npc", queima = true, muda = { DAMAGE = 4, usage = "iat_benelli", anim_usage = "is_shotgun_mag" } },
	muro = { unit = U .. "wpn_npc_lmg_m249/wpn_npc_lmg_m249", uso = "is_lmg", base = "m249_npc", id = "iat_muro_npc", mul = 0.75, muda = { usage = "iat_muro", anim_usage = "is_lmg", suppression = 2 } },
	lobog18 = { unit = U .. "wpn_npc_c45/wpn_npc_x_c45", uso = "akimbo_pistol", base = "x_c45_npc", id = "iat_lobo_g18_npc",
		muda = { DAMAGE = 2.4, CLIP_AMMO_MAX = 40, FIRE_MODE = "auto", auto = { fire_rate = 0.08 }, sounds = { prefix = "g18c_npc" }, suppression = 0.8, usage = "iat_lobo_g18", anim_usage = "akimbo_pistol" } },
	loboserrada = { unit = U .. "wpn_npc_sawnoff_shotgun/wpn_npc_sawnoff_shotgun", uso = "is_shotgun_pump", base = "mossberg_npc", id = "iat_lobo_serrada_npc", muda = { usage = "iat_lobo_serrada", anim_usage = "is_shotgun_pump" } },
	noiteval = { unit = X .. "mad/weapons/wpn_npc_asval/wpn_npc_asval", uso = "is_smg", base = "asval_smg_npc", id = "iat_noite_val_npc", muda = { DAMAGE = 2.6, usage = "iat_noite", anim_usage = "is_smg" } },
	noitefuzil = { unit = U .. "wpn_npc_scar_murkywater/wpn_npc_scar_murkywater", uso = "is_rifle", base = "scar_npc", id = "iat_noite_fuzil_npc", silencio = true, muda = { DAMAGE = 3, usage = "iat_noite_fuzil", anim_usage = "is_rifle" } },
	enxamemac = { unit = U .. "wpn_npc_mac11/wpn_npc_mac11", uso = "is_smg", base = "mac11_npc", id = "iat_enxame_mac_npc", muda = { DAMAGE = 1.5, usage = "iat_enxame", anim_usage = "is_smg" } },
	enxamesr = { unit = X .. "mad/weapons/wpn_npc_sr2/wpn_npc_sr2", uso = "is_smg", base = "sr2_smg_npc", id = "iat_enxame_sr_npc", muda = { DAMAGE = 1.6, usage = "iat_enxame", anim_usage = "is_smg" } },
	noitesvd = { unit = X .. "spa/weapons/wpn_npc_svd_silenced/wpn_npc_svd_silenced", uso = "is_rifle", base = "svdsil_snp_npc", id = "iat_noite_svd_npc", muda = { DAMAGE = 4, usage = "iat_dmr", anim_usage = "is_rifle", armor_piercing = false } },
	fuzilmira = { unit = U .. "wpn_npc_scar_murkywater/wpn_npc_scar_murkywater", uso = "is_rifle", base = "scar_npc", id = "iat_fuzil_mira_npc", muda = { DAMAGE = 3, usage = "iat_fuzil_mira", anim_usage = "is_rifle", armor_piercing = true } }
}
-- Cada posicao do grupo: a primeira opcao que puder. "fuzil" = arma de origem. Mais gente que posicoes: repete da segunda em diante.
-- 0.9.1: SMG e silenciosa ninguem distingue de fuzil jogando. Sobram as que voce percebe pelo som, pelo rastro ou pela mao: escopeta, dupla, revolver, precisao e metralhadora.
M.TEMAS = {
	entrada = { { "conc", "benelli", "doze" }, { "doze" }, { "serrada", "doze" }, { "benelli", "doze" }, { "benelli", "doze" } },
	escolta = { { "doze" }, { "benelli", "doze" }, { "serrada", "doze" } }, -- atras de escudo ou dozer
	flanco = { { "g18", "mac" }, { "benelli", "doze" }, { "g18", "mac" }, { "g18", "pesado", "mac" }, { "serrada", "doze" } },
	silencio = { { "val", "aks" }, { "aks", "val" }, { "val", "aks" }, { "aks", "val" } },
	base = { { "fuzil" }, { "ak", "fuzil" }, { "dmr", "fuzil" }, { "scar", "fuzil" }, { "pesado", "fuzil" } },
	supressao = { { "lmg", "rpk", "fuzil" }, { "ak", "fuzil" }, { "fuzil" }, { "dmr", "fuzil" } },
	vigia = { { "dmr", "fuzil" }, { "fuzil" }, { "dmr", "ak", "fuzil" }, { "pesado", "fuzil" } }
}
-- ARSENAL DO ASSALTO (0.8.5). Medido no Diamond Heist: 61% das armas ja eram novas, mas cada grupo trazia 3 familias e todo assalto tinha a mesma mistura; ninguem notava.
-- Agora cada assalto tem uma cara: a maioria dos grupos comuns vem inteira com a mesma familia. O resto segue o lugar, como antes. cheio = vivos ao mesmo tempo quando e a arma do assalto.
M.ARSENAIS = {
	entrada = { nome = "escopetas", vagas = { { "benelli", "doze" }, { "doze" }, { "serrada", "doze" }, { "conc", "benelli", "doze" }, { "benelli", "doze" } } },
	flanco = { nome = "pistolas duplas", vagas = { { "g18", "mac" }, { "g18", "mac" }, { "g18", "pesado", "mac" }, { "g18", "mac" } } },
	pesado = { nome = "revolveres", vagas = { { "pesado", "benelli" }, { "pesado", "ak" }, { "pesado", "benelli" }, { "pesado", "ak" } } },
	supressao = { nome = "metralhadoras", vagas = { { "lmg", "rpk", "ak" }, { "ak", "fuzil" }, { "rpk", "lmg", "ak" }, { "ak", "fuzil" } } },
	vigia = { nome = "fuzis de precisao", vagas = { { "dmr", "scar" }, { "scar", "fuzil" }, { "dmr", "scar" }, { "scar", "fuzil" } } }
}
local ARSENAL_LUGAR = { sala = { entrada = 3, flanco = 3, pesado = 2, supressao = 1.5, vigia = 0.5 }, corredor = { entrada = 2, flanco = 2, pesado = 1.5, supressao = 2, vigia = 1.5 }, aberto = { entrada = 0.3, flanco = 1, pesado = 0.3, supressao = 2.5, vigia = 3 } }
local PARTE_ARSENAL = 0.65
M.LUGARES = {
	sala = { entrada = 38, flanco = 34, base = 24, silencio = 4 },
	corredor = { base = 32, flanco = 20, entrada = 16, supressao = 14, vigia = 16, silencio = 2 },
	aberto = { base = 58, supressao = 18, vigia = 24 }
}
-- a sua arma so inclina a balanca: nunca tira um tema do lugar dele
local AJUSTE = { longe = { entrada = 1.5, flanco = 1.5, silencio = 1.5, base = 0.8 }, perto = { base = 1.4, supressao = 1.5, vigia = 1.3, entrada = 0.7, flanco = 0.9 } }
local PAUSA, PAUSA_AZUL = { silencio = 75 }, 120
local AVISO = { entrada = "equipe de arrombamento, escopetas neste assalto", flanco = "equipes leves, pistolas duplas neste assalto", pesado = "revolveres neste assalto, cada tiro pesa", silencio = "grupo silencioso indo pelo flanco", vigia = "atirador com rastro cobrindo de longe", supressao = "metralhadora vai fechar uma passagem" }

-- De que distancia a policia tem visto voce no ultimo minuto (metade do peso some a cada 30 s)
function M:mede_vista(gs)
	local t, V = self:agora(), self.dist_vista
	if not V or t < V.t then V = { t = t, n = 0, perto = 0 } self.dist_vista = V end
	local k = 0.5 ^ ((t - V.t) / 30)
	V.n, V.perto, V.t = V.n * k, V.perto * k, t
	local eu = managers.player:player_unit()
	eu = eu and alive(eu) and eu:key()
	if not eu then return end
	for _, c in pairs(gs._police) do
		local ld = alive(c.unit) and c.unit:brain() and c.unit:brain()._logic_data
		local at = ld and ld.detected_attention_objects and ld.detected_attention_objects[eu]
		if at and at.verified and at.verified_dis then V.n = V.n + 1 if at.verified_dis < 1200 then V.perto = V.perto + 1 end end
	end
end
-- sala: ha paredes e te veem de perto; corredor: ha paredes e te veem de longe; aberto: sem paredes. Segundo valor: alvo bem acima da policia
function M:lugar(gs)
	local a = self:alvos(gs)[1]
	if not a then return "aberto", false end
	local z, n = 0, 0
	for _, c in pairs(gs._police) do z = z + c.m_pos.z n = n + 1 end
	local alto = n > 3 and a.pos.z - z / n > 400
	local V = self.dist_vista
	if V and V.n >= 10 then return V.perto / V.n >= 0.5 and "sala" or "corredor", alto end
	return "corredor", alto
end

local function idu() return Idstring("unit") end
local function pacote() return DynamicResourceManager and DynamicResourceManager.DYN_RESOURCES_PACKAGE end
-- Ficha de tiro nova a partir de uma do jogo. Os modos ja vao somados (cumulativos), como o jogo deixa ao carregar.
local function ficha(w, de, para, rajada, F)
	if not w[de] or w[para] then return end
	local f = deep_clone(w[de])
	f.autofire_rounds = rajada or f.autofire_rounds
	if F then f.FALLOFF = F F.normalized = true end
	w[para] = f
	return f
end
local GAS = "units/weapons/cs_grenade_quick/cs_grenade_quick"
M.GAS = GAS
-- Copia da arma do jogo com as diferencas do mod
function M:cria_arma(k)
	local a = self.POOL[k]
	if not a.base or not tweak_data.weapon[a.base] or tweak_data.weapon[a.id] then return end
	-- No Death Sentence o fuzil da policia bate 5 em vez de 3. As armas novas sobem na mesma proporcao; o lanca-chamas nao, porque ja queima forte
	local g36 = tweak_data.weapon.g36_npc
	local sobe = g36 and type(g36.DAMAGE) == "number" and math.max(1, math.min(2, g36.DAMAGE / 3)) or 1
	local n = deep_clone(tweak_data.weapon[a.base])
	for c, v in pairs(a.muda) do if type(v) == "table" and type(n[c]) == "table" then for x, y in pairs(v) do n[c][x] = y end else n[c] = type(v) == "table" and deep_clone(v) or v end end
	if k ~= "fogo" and type(n.DAMAGE) == "number" then n.DAMAGE = n.DAMAGE * (a.muda.DAMAGE and sobe or 1) * (a.mul or 1) end
	tweak_data.weapon[a.id] = n
end
M.TROPA_COMUM, M.ficha_de_tiro = COMUM, ficha
function M:prepara_pool()
	if self.pool_ok then return end
	self.pool_ok = {}
	local function busca(k, ids)
		if self:do_mapa(k, ids) then self.pool_ok[k] = "mapa"
		elseif managers.dyn_resource and (not DB or not DB.has or DB:has(idu(), ids)) then self:pediu(k) managers.dyn_resource:load(idu(), ids, pacote(), function(certo) if certo ~= false then self.pool_ok[k] = "pedido" end end) end
	end
	for k, a in pairs(self.POOL) do
		a.ids = Idstring(a.unit)
		self:cria_arma(k)
		busca(k, a.ids)
	end
	local w = tweak_data.character.tank and tweak_data.character.tank.weapon
	if w then
		local f = ficha(w, "is_flamethrower", "iat_fogo", { 15, 30 }, { -- chega a 10 m; pausa entre jatos para voce passar
			{ r = 100, dmg_mul = 6, acc = { 1, 1 }, recoil = { 0.8, 1.2 }, mode = { 0, 0, 0, 1 } },
			{ r = 500, dmg_mul = 5, acc = { 1, 1 }, recoil = { 0.9, 1.3 }, mode = { 0, 0, 0, 1 } },
			{ r = 1000, dmg_mul = 2.5, acc = { 1, 1 }, recoil = { 1.2, 1.8 }, mode = { 0, 0, 0, 1 } },
			{ r = 1200, dmg_mul = 0, acc = { 0, 0 }, recoil = { 2, 3 }, mode = { 1, 1, 1, 1 } } })
		if f then f.range = { close = 900, optimal = 700, far = 1000 } end -- close: ate onde ele queima CORRENDO. Com 500, chegava a 9 m, passava por voce e nao acendia
	end
	self.gas_ids = Idstring(GAS)
	busca("gas", self.gas_ids)
	for n in pairs(COMUM) do
		local w = tweak_data.character[n] and tweak_data.character[n].weapon
		if w then
			-- a tabela de tiro do Death Sentence nao tem pistola dupla: usa a do SWAT comum
			local c = tweak_data.character.city_swat
			if not w.akimbo_pistol and c and c.weapon and c.weapon.akimbo_pistol then w.akimbo_pistol = deep_clone(c.weapon.akimbo_pistol) end
			ficha(w, "akimbo_pistol", "iat_g18", { 5, 12 }, { -- rajada de perto, um a um de longe
				{ r = 100, dmg_mul = 3, acc = { 0.6, 0.85 }, recoil = { 0.2, 0.35 }, mode = { 0, 0.1, 0.5, 1 } },
				{ r = 500, dmg_mul = 2, acc = { 0.5, 0.75 }, recoil = { 0.25, 0.4 }, mode = { 0, 0.1, 0.5, 1 } },
				{ r = 1000, dmg_mul = 1.5, acc = { 0.35, 0.55 }, recoil = { 0.35, 0.6 }, mode = { 0.1, 0.3, 0.7, 1 } },
				{ r = 2000, dmg_mul = 1, acc = { 0.2, 0.35 }, recoil = { 0.5, 0.9 }, mode = { 0.4, 0.7, 0.95, 1 } },
				{ r = 3000, dmg_mul = 0.7, acc = { 0.05, 0.2 }, recoil = { 0.8, 1.2 }, mode = { 0.8, 1, 1, 1 } } })
			ficha(w, "is_rifle", "iat_dmr", nil, { -- um tiro a cada 1 a 1,8 s; de perto rende pouco
				{ r = 100, dmg_mul = 1, acc = { 0.4, 0.7 }, recoil = { 1.2, 1.8 }, mode = { 1, 1, 1, 1 } },
				{ r = 1000, dmg_mul = 1.6, acc = { 0.5, 0.8 }, recoil = { 1, 1.6 }, mode = { 1, 1, 1, 1 } },
				{ r = 2000, dmg_mul = 2.2, acc = { 0.55, 0.85 }, recoil = { 1, 1.6 }, mode = { 1, 1, 1, 1 } },
				{ r = 4000, dmg_mul = 2.2, acc = { 0.4, 0.75 }, recoil = { 1.3, 1.9 }, mode = { 1, 1, 1, 1 } } })
			local b = ficha(w, "is_shotgun_mag", "iat_benelli")
			if b then for _, r in ipairs(b.FALLOFF or {}) do r.recoil = { r.recoil[1] * 0.55, r.recoil[2] * 0.55 } end end
			local d = ficha(w, "is_shotgun_pump", "iat_doze") -- davam 2 a 3 tiros por vida: quase ninguem percebia
			if d then for _, r in ipairs(d.FALLOFF or {}) do r.recoil = { r.recoil[1] * 0.65, r.recoil[2] * 0.65 } end end
		end
	end
	if self.mira_fichas then self:mira_fichas() end
	if self.assina_fichas then self:assina_fichas() end
end

local function conta_vivos(self, gs)
	local v = {}
	for _, c in pairs(gs._police) do
		local k = alive(c.unit) and c.unit:base() and c.unit:base().iat_arma
		if k then v[k] = (v[k] or 0) + 1 local j = self.POOL[k].junto if j then v[j] = (v[j] or 0) + 1 end end
	end
	return v
end
-- 1.9: a partir de que dificuldade cada arma nova aparece (4 Muito Dificil, 5 Overkill, 6 Mayhem). Medido no Muito Dificil: o M4 do jogo tira 8 e o DMR do mod tirava 74, a M249 37, o AK 41
local DESDE = { doze = 3, benelli = 4, serrada = 4, smg = 4, smg2 = 4, mac = 4, sr2 = 5, ak = 5, scar = 5, g18 = 5, pesado = 5, deagle = 5, conc = 6, val = 6, aks = 6, lmg = 6, rpk = 6, dmr = 6, svd = 6, fogo = 6 }
function M:cedo(k) return self:dif() < (DESDE[k] or 0) end
-- O tema so vale se a arma que da nome a ele ja aparece nesta dificuldade
local function tema_cabe(self, T)
	local tem = false
	for _, k in ipairs(T[1]) do if k ~= "fuzil" then tem = true if not self:cedo(k) then return true end end end
	return not tem
end
local function pode(self, k, tropa, vivos, cheio)
	if k == "fuzil" then return true end
	if self:cedo(k) then return false end
	local a = self.POOL[k]
	local c = tweak_data.character[tropa]
	return a and self:pool_seguro(k) and (not a.parte or self:ativo(a.parte)) and c and c.weapon and c.weapon[a.uso] and (vivos[a.junto or k] or 0) < (cheio and a.cheio or a.max or 99) or false
end
function M:pode_arma(k, tropa) return pode(self, k, tropa, conta_vivos(self, managers.groupai:state()), true) end
-- Sorteia a cara do assalto pelo lugar, sem repetir a do anterior. So entra arsenal com pelo menos uma arma carregada.
function M:arsenal(gs, lugar)
	local n, A = gs._assault_number or 0, self.ars or {}
	if A.n == n and A.t and self:agora() >= A.t then return A.k end
	local novo = A.t == nil or self:agora() < A.t
	local ant = not novo and A.k or nil
	local soma, l = 0, {}
	for k, v in pairs(ARSENAL_LUGAR[lugar]) do
		local tem = false
		if not self:cedo(self.ARSENAIS[k].vagas[1][1]) then
		for _, x in ipairs(self.ARSENAIS[k].vagas[1]) do if x ~= "fuzil" and x ~= "ak" and x ~= "scar" and pode(self, x, "city_swat", {}, true) then tem = true end end
		end
		if tem and k ~= ant then soma = soma + v l[#l + 1] = { k, v } end
	end
	table.sort(l, function(a, b) return a[1] < b[1] end)
	local x, k = math.random() * soma, nil
	for _, e in ipairs(l) do x = x - e[2] if x <= 0 then k = e[1] break end end
	self.ars = { n = n, t = self:agora(), k = k }
	if k then self:conta("arsenal_" .. k) self:radio(AVISO[k], "tema_" .. k) end
	return k
end
-- Tema do grupo, decidido uma vez. Escudo e dozer trazem escolta de escopeta; taser anda com SMG; grupo de fuzil segue o lugar.
function M:tema(gs, g)
	if g.iat_tema then return g.iat_tema end
	local tipo, t, lugar, alto = tostring(g.type or ""), self:agora(), self:lugar(gs)
	local tema
	if tipo:find("shield") then tema = lugar == "aberto" and "base" or "escolta"
	elseif tipo:find("bull_rush") then
		tema = lugar == "aberto" and "supressao" or "escolta"
		if not g.iat_caveira and lugar ~= "aberto" and not alto and (t - (self.azul_t or -999) >= PAUSA_AZUL or t < self.azul_t) and pode(self, "fogo", "tank", conta_vivos(self, gs)) then g.iat_azul = "vem" end
	elseif tipo:find("tazer") then tema = lugar == "aberto" and "base" or "flanco"
	else
		local ars = self:arsenal(gs, lugar)
		g.iat_ars = ars and math.random() < PARTE_ARSENAL and ars or nil
		tema = g.iat_ars
	end
	if not tema then
		self.tema_t = self.tema_t or {}
		local vivos, aj, soma, l = conta_vivos(self, gs), AJUSTE[self:ativo("armas") and self:usa_arma(g.iat_para) or ""] or {}, 0, {}
		for k, v in pairs(self.LUGARES[lugar]) do
			local livre = not PAUSA[k] or t - (self.tema_t[k] or -999) >= PAUSA[k] or t < self.tema_t[k]
			local chave = self.TEMAS[k][1][1]
			livre = livre and tema_cabe(self, self.TEMAS[k])
			if k == "silencio" or k == "vigia" then livre = livre and (pode(self, chave, "city_swat", vivos) or k == "silencio" and pode(self, "aks", "city_swat", vivos)) end
			if livre then
				if alto then v = v * (k == "entrada" and 0.3 or k == "vigia" and 2 or 1) end
				v = v * (aj[k] or 1) soma = soma + v l[#l + 1] = { k, v }
			end
		end
		table.sort(l, function(a, b) return a[1] < b[1] end)
		local x = math.random() * soma
		for _, e in ipairs(l) do x = x - e[2] if x <= 0 then tema = e[1] break end end
		tema = tema or "base"
		self.tema_t[tema] = t
	end
	if not tema_cabe(self, self.TEMAS[tema] or self.ARSENAIS[tema].vagas) then tema = "base" end
	g.iat_tema, g.iat_vaga = tema, 0
	self:conta("tema_" .. lugar .. "_" .. tema)
	if AVISO[tema] and not g.iat_ars and tema ~= "entrada" and tema ~= "flanco" and t - (self.tema_av and self.tema_av[tema] or -999) > 60 then self.tema_av = self.tema_av or {} self.tema_av[tema] = t self:radio(AVISO[tema], "tema_" .. tema) end
	return tema
end
-- Devolve a chave do pool, ou nil para ficar com a arma de origem
function M:escolhe_arma(gs, tropa, g)
	local vivos = conta_vivos(self, gs)
	if tropa == "shield" then return pode(self, "deagle", tropa, vivos) and math.random() < 0.25 and "deagle" or nil end
	if tropa == "sniper" then return pode(self, "svd", tropa, vivos) and math.random() < 0.4 and "svd" or nil end
	g = g or {}
	if tropa == "tank" then -- PARTE 29, dozer azul: um dozer do grupo troca a arma pelo lanca-chamas
		self:tema(gs, g)
		if g.iat_azul ~= "vem" then return end
		g.iat_azul, self.azul_t = "foi", self:agora()
		self:conta("dozer_azul")
		self:radio("lanca-chamas a caminho. Fiquem fora da linha dele", "dozer_azul")
		return "fogo"
	end
	if not COMUM[tropa] then return end
	local L = self:limite()
	if L and math.random() > L.arma then self:tema(gs, g) return end
	local T = self.TEMAS[self:tema(gs, g)]
	if g.iat_ars then T = self.ARSENAIS[g.iat_ars].vagas end
	g.iat_vaga = g.iat_vaga + 1
	local i = g.iat_vaga
	if i > #T then i = g.iat_ars and 1 + (i - 1) % #T or 2 + (i - 2) % (#T - 1) end
	for _, k in ipairs(T[i]) do if pode(self, k, tropa, vivos, g.iat_ars) then self:conta("arma_" .. k) return k ~= "fuzil" and k or nil end end
end
-- Chamado pelo jogo ao nascer. Devolve o modelo, ou nil para a arma normal.
function M:arma_ao_nascer(base)
	if base.iat_visto then return base.iat_arma and self.POOL[base.iat_arma].ids end
	base.iat_visto = true
	local gs = managers.groupai and managers.groupai:state()
	if not gs or not gs._task_data or not gs._task_data.assault or not gs._task_data.assault.active then return end
	local k
	if base.iat_esq then k = self:esq_arma(base, self.nasce_g) else k = self:escolhe_arma(gs, base._tweak_table, self.nasce_g) end
	if not k then return end
	base.iat_arma = k
	-- o jogo solta uma carga do modelo a cada policial que morre; aqui cada um traz a sua
	if self.pool_ok[k] == "pedido" then managers.dyn_resource:load(idu(), self.POOL[k].ids, pacote(), false) end
	return self.POOL[k].ids
end
-- A arma acabou de ser criada: passa a usar a tabela alterada
function M:veste_arma(base, inv)
	local a = base.iat_arma and self.POOL[base.iat_arma]
	local s = a and a.id and inv._available_selections[inv._latest_addition]
	local w = s and alive(s.unit) and s.unit:base()
	local td = w and tweak_data.weapon[a.id]
	if not td or w._name_id ~= a.base then return end
	w._name_id = a.id
	w._damage = td.DAMAGE
	w._suppression = td.suppression
	if a.queima and self.assina_fogo then self:assina_fogo(w) end
	if a.silencio and self.assina_silencio then self:assina_silencio(w) end
	w:set_ammo_max_per_clip(td.CLIP_AMMO_MAX)
	w:set_ammo_remaining_in_clip(td.CLIP_AMMO_MAX)
	if td.auto and w.AKIMBO and w._second_gun and alive(w._second_gun) and w._second_gun:base().mute_firing then w._second_gun:base():mute_firing() end
	return true
end
-- Luz azul no peito do dozer: marca quem ele e e aparece na parede antes dele. Apaga quando ele morre.
function M:acende(unit)
	self:vira_cacador(unit)
	self.luzes = self.luzes or {}
	local o = unit:get_object(Idstring("Spine2")) or unit:orientation_object()
	local l = World:create_light("omni|specular")
	l:set_color(Vector3(0.1, 0.35, 1))
	l:set_far_range(450)
	l:set_multiplier(3)
	l:link(o)
	l:set_enable(true)
	self.luzes[#self.luzes + 1] = { u = unit, l = l }
	self:tenta("pintura", self.pinta, self, unit, l)
end

-- Pintura do dozer azul: a mesma armadura com textura propria (arte/). So nos dozers que usam o molde comum;
-- cada outra faccao (Zeal, Murkywater, russos, federais) tem a sua. Marcado, o jogo troca para o material de contorno: ha um azul tambem.
local ARTE = M.pasta .. "arte/"
local AZUL = "units/iat/dozer_azul/dozer_azul"
local MOLDE = {
	"units/payday2/characters/ene_bulldozer_1", "units/payday2/characters/ene_bulldozer_2", "units/payday2/characters/ene_bulldozer_3",
	"units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_1", "units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_2", "units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_3",
	"units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_m249", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_minigun",
	"units/pd2_dlc_drm/characters/ene_bulldozer_minigun_classic"
}
-- 1.0: cada faccao com pintura propria. tex = texturas alem do material; "" usa a do dozer azul comum
local FACCOES = {
	zeal = { tex = { "zeal", "" }, un = { "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer", "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer_2", "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer_3" } },
	murky = { tex = { "murky" }, un = { "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_2", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_3", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_4" } },
	akan = { tex = { "akan", "akan_capacete" }, un = { "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_r870", "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_saiga", "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_rpk_lmg" } },
	federal = { tex = { "federal", "federal_capacete" }, un = { "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_r870", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_saiga" } }
}
function M:molde(unit)
	if not self.moldes then
		self.moldes = {}
		local function poe(p, f)
			local c = p .. "/" .. p:match("[^/]+$")
			self.moldes[tostring(Idstring(c):key())] = f
			self.moldes[tostring(Idstring(c .. "_contour"):key())] = f
		end
		for _, p in ipairs(MOLDE) do poe(p, "") end
		for f, x in pairs(FACCOES) do for _, p in ipairs(x.un) do poe(p, f) end end
	end
	return self.moldes[tostring(unit:material_config():key())]
end
local function azul(f) return f == "" and AZUL or AZUL .. "_" .. f end
-- Registra no jogo os arquivos de uma pintura, uma vez. Falso se faltar algum. "" = molde comum
function M:tinta(f)
	self.tintas = self.tintas or {}
	if self.tintas[f] ~= nil then return self.tintas[f] end
	self.tintas[f] = false
	local n = f == "" and "" or "_" .. f
	local L = { { "material_config", azul(f), "dozer_azul" .. n .. ".material_config" }, { "material_config", azul(f) .. "_contour", "dozer_azul" .. n .. "_contour.material_config" } }
	for _, x in ipairs(f == "" and { "" } or FACCOES[f].tex) do L[#L + 1] = { "texture", azul(x) .. "_df", "dozer_azul" .. (x == "" and "" or "_" .. x) .. "_df.dds" } end
	if f == "" then L[#L + 1] = { "material_config", AZUL .. "_peca", "dozer_azul_peca.material_config" } end
	for _, x in ipairs(L) do if not io.file_is_readable(ARTE .. x[3]) then return false end end
	for _, x in ipairs(L) do
		local e, c = Idstring(x[1]), Idstring(x[2])
		if not DB:has(e, c) then
			if blt and blt.ignoretweak then blt.ignoretweak(c, e) end
			BLT.AssetManager:CreateEntry(c, e, ARTE .. x[3])
		end
	end
	local n1, n2 = Idstring(azul(f)), Idstring(azul(f) .. "_contour")
	CopBase._material_translation_map[tostring(n1:key())] = n2
	CopBase._material_translation_map[tostring(n2:key())] = n1
	self.tintas[f] = L
	return L
end
local CORPOS = { body_helmet_plate = "helmet_plate", body_armor_chest = "chest", body_armor_stomache = "stomache", body_armor_back = "back", body_armor_throat = "throat", body_armor_neck = "neck" }
function M:pinta(unit, luz)
	local f = (self.erros.pintura or 0) < 3 and self:molde(unit)
	local L = f and self:tinta(f)
	if not L then return end
	local R, falta = managers.dyn_resource, #L
	local function chegou()
		falta = falta - 1
		if falta > 0 then return end
		self:tenta("pintura", function()
			if not alive(unit) then return end
			local b = unit:base()
			local m = Idstring(b._is_in_original_material == false and azul(f) .. "_contour" or azul(f))
			b._loading_material_key = m:key()
			unit:set_material_config(m, true, function()
				self:tenta("pintura", function()
					if not alive(unit) then return end
					b:on_material_applied()
					if unit:contour() then unit:contour():update_materials() end
					b.iat_pintado = true
					self:conta("azul_pintado_" .. (f == "" and "comum" or f))
					if f ~= "" then return end -- as pecas soltas das outras faccoes ja nascem pretas ou metalicas
					local x = { u = unit, tem = {}, falta = {}, feitas = {} }
					for c in pairs(CORPOS) do local k = unit:body(c) x.tem[c] = k and k:enabled() or nil end
					self.azuis = self.azuis or {}
					self.azuis[#self.azuis + 1] = x
				end)
			end, 100)
			if alive(luz) then luz:set_multiplier(1.2) end -- com a pintura, a luz vira so um halo
		end)
	end
	for _, x in ipairs(L) do
		R:load(Idstring(x[1]), Idstring(x[2]), R.DYN_RESOURCES_PACKAGE, chegou)
	end
end
-- As pecas que se soltam (placa do rosto, peitoral, costas, gola) nascem com a cor de fabrica: pinta as do dozer azul tambem.
local PECAS
local function pecas()
	if PECAS then return PECAS end
	PECAS = {}
	local function poe(dlc, meio, tipo, fim)
		local n = "ene_acc_bulldozer_" .. meio .. tipo .. fim
		PECAS["units/" .. dlc .. "/characters/" .. n .. "/" .. n] = tipo
	end
	for _, tipo in pairs(CORPOS) do
		for _, fim in ipairs({ "", "_2", "_3" }) do poe("payday2", "", tipo, fim) poe("pd2_dlc_bex", "", tipo, fim) end
		poe("pd2_dlc_bex", "minigun_classic_", tipo, "") poe("pd2_dlc_drm", "minigun_classic_", tipo, "")
	end
	local L = {}
	for n, tipo in pairs(PECAS) do L[tostring(Idstring(n):key())] = tipo end
	PECAS = L
	return L
end
function M:cuida_azuis(t)
	for i = #(self.azuis or {}), 1, -1 do
		local x = self.azuis[i]
		if not alive(x.u) then table.remove(self.azuis, i)
		else
			for c, tipo in pairs(CORPOS) do
				local b = x.u:body(c)
				if x.tem[c] and not (b and b:enabled()) then x.tem[c] = nil x.falta[tipo] = t + 0.5 end
			end
			for tipo, ate in pairs(x.falta) do if t > ate then x.falta[tipo] = nil end end
			if next(x.falta) then
				for _, p in ipairs(World:find_units_quick("sphere", x.u:position(), 300, 18)) do
					local tipo = pecas()[tostring(p:name():key())]
					if tipo and x.falta[tipo] and not x.feitas[tostring(p:key())] then
						x.feitas[tostring(p:key())] = true
						x.falta[tipo] = nil
						p:set_material_config(Idstring(AZUL .. "_peca"), true)
					end
				end
			end
		end
	end
end
function M:apaga(tudo)
	for i = #(self.luzes or {}), 1, -1 do
		local x = self.luzes[i]
		if tudo or not alive(x.u) or x.u:character_damage():dead() then World:delete_light(x.l) table.remove(self.luzes, i) end
	end
end

-- Fluxograma 8: escudo e medico pelo lugar. Peso de cada especie de grupo e chance de escudo / medico no grupo de fuzil.
M.ESPECIE = { sala = { escudo = 1.6 }, corredor = { escudo = 1.2 }, aberto = { escudo = 0.7, pesado = 1.3 } }
local APOIO = { sala = { 0.5, 0.88 }, corredor = { 0.4, 0.75 }, aberto = { 0.2, 0.55 } }
function M:apoio(gs)
	local a = APOIO[self:ativo("pool") and self:lugar(gs) or "corredor"]
	if self:furo(self:para_ja()) == "principal" then return a[1] * 0.25, a[2] - a[1] * 0.75 end -- a sua arma principal atravessa: um escudo por grupo de fuzil era vida jogada fora
	return a[1], a[2]
end

-- PARTE 28, gas: voce parado ha 15 s no mesmo lugar fechado, com gente por perto. Avisa, espera 1,5 s e joga onde te viram.
function M:gas(gs)
	local t, A, G = self:agora(), gs._task_data and gs._task_data.assault, self.gasE or {}
	self.gasE = G
	if G.ult and t < G.ult then G.t, G.cai, G.seg = nil, nil, nil end -- partida nova
	G.ult = t
	if not A or not A.active or A.phase ~= "sustain" then G.seg, G.cai = nil, nil return end
	if G.cai then
		if t < G.cai then return end
		G.cai = nil
		if self:indefeso(G.k) or not self:pool_seguro("gas") then return end
		local p = G.p
		local m = managers.slot:get_mask("world_geometry")
		local r = World:raycast("ray", p + math.UP * 100, p - math.UP * 400, "slot_mask", m)
		if not r then return end
		gs:detonate_cs_grenade(mvector3.copy(r.position), G.de, 8, false)
		self:conta("gas")
		return
	end
	local eu, quem = self:alvo_gas(gs)
	local espera, pausa = self:ritmo_gas(eu)
	local a
	for _, x in ipairs(self:alvos(gs)) do if x.k == eu then a = x end end
	if not a then G.seg = nil return end
	if G.seg ~= a.seg then G.seg, G.des = a.seg, t return end
	if self:folego(eu) or t - G.des < espera or t < (G.t or 0) or not self:pool_seguro("gas") or gs:is_cs_grenade_active() or gs:is_smoke_grenade_active() or self:indefeso(eu) then return end
	if not next(self:testemunhas(quem)) then return end -- alguem precisa estar vendo
	local n, d, de = 0
	for _, c in pairs(gs._police) do if alive(c.unit) and c.group then local x = mvector3.distance(c.m_pos, a.pos) if x < 2000 then n = n + 1 if x > 500 and (not d or x < d) then d, de = x, c.m_pos end end end end
	if n < 4 or not de then return end
	local p = mvector3.copy(quem:movement():m_pos())
	G.p, G.de, G.cai, G.t, G.des = p, mvector3.copy(de), t + 1.5, t + pausa, t
	G.k = eu
	if self:varios(gs) then self:ficha(eu).gas_t = t end
	self:radio("GAS lancado. Segurem as saidas e aguardem", "gas")
end
