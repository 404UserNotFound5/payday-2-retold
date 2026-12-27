-- MIRA FRIA (1.5.0): especialistas em longa distancia. Pedido do usuario: precisao do sniper do jogo, laser azul-claro, tiro que atravessa a armadura.
-- Vale no dono e no amigo: cada PC calcula os tiros que levam no proprio jogador, entao a arma precisa ser trocada nos dois.
local M = IATatica
if M.mira_fichas then return end
local DE = { mira = { m14_sniper_npc = "atirador", dmr_npc = "dmrmira", scar_npc = "fuzilmira" }, fornalha = { m249_npc = "muro" }, muralha = {},
	matilha = { mac11_npc = "enxamemac", sr2_smg_npc = "enxamesr" }, turno = { asval_smg_npc = "noiteval", svdsil_snp_npc = "noitesvd", scar_npc = "noitefuzil" } }
local LASER = "units/payday2/weapons/wpn_npc_upg_fl_ass_smg_sho_peqbox/wpn_npc_upg_fl_ass_smg_sho_peqbox"
local COR = { 0.35, 0.8, 1 } -- azul-claro
local APAGA = 1.2 -- segundos aceso depois de parar de apontar: sem isso pisca

-- A ficha do sniper no Mayhem, caso a do jogo nao esteja la
local RESERVA = { aim_delay = { 0, 0.1 }, focus_delay = 7, focus_dis = 200, spread = 30, miss_dis = 250, FALLOFF = {
	{ r = 700, dmg_mul = 10, acc = { 0.7, 1 }, recoil = { 3, 5 } }, { r = 4000, dmg_mul = 10, acc = { 0.6, 0.95 }, recoil = { 3, 5 } }, { r = 10000, dmg_mul = 5, acc = { 0.2, 0.8 }, recoil = { 3, 5 } } } }
-- Precisao e reacao vem da ficha do sniper nesta dificuldade. Muda o ritmo e a forca: com o dano do sniper nas oito armas, ninguem reagiria.
function M:mira_fichas()
	if self.mira_ok then return end
	local s = tweak_data.character.sniper and tweak_data.character.sniper.weapon and tweak_data.character.sniper.weapon.is_rifle
	if not s or not s.FALLOFF or not s.FALLOFF[1] or not s.FALLOFF[1].acc then s = RESERVA end -- outro mod mexeu: arma sem ficha fecharia o jogo
	self.mira_ok = true
	local function tabela(forca, ritmo, modo)
		local F = {}
		for i, r in ipairs(s.FALLOFF) do
			F[i] = { r = r.r, acc = { r.acc[1], r.acc[2] }, dmg_mul = forca and forca[math.min(i, #forca)] or r.dmg_mul, recoil = ritmo and { ritmo[1], ritmo[2] } or { r.recoil[1], r.recoil[2] }, mode = modo or { 1, 1, 1, 1 } }
		end
		return F
	end
	for _, k in ipairs({ "atirador", "dmrmira", "fuzilmira" }) do self:cria_arma(k) end
	for n in pairs(self.TROPA_COMUM) do
		local w = tweak_data.character[n] and tweak_data.character[n].weapon
		if w and w.is_rifle then
			for _, x in ipairs({
				{ "iat_atirador", tabela() },
				{ "iat_dmr_mira", tabela({ 1.5, 1.5, 1 }, { 1.8, 2.6 }) },
				{ "iat_fuzil_mira", tabela({ 1.2, 1, 0.7 }, { 1.6, 2.4 }, { 0, 0, 1, 1 }) } -- rajadas de 3
			}) do
				local f = self.ficha_de_tiro(w, "is_rifle", x[1], nil, x[2])
				if f then
					f.aim_delay, f.focus_delay, f.focus_dis, f.spread, f.miss_dis = { s.aim_delay and s.aim_delay[1] or 0, s.aim_delay and s.aim_delay[2] or 0.1 }, s.focus_delay or 7, s.focus_dis or 200, s.spread or 30, s.miss_dis or 250
					f.range = { close = 2000, optimal = 3500, far = 10000 }
				end
			end
		end
	end
end

-- O respiro (parte 12) deixa so alguns policiais mirarem de verdade em voce. O sniper do jogo e isento; a Mira Fria nao era, e por isso quase nao acertava.
-- Voce mal: so os dois snipers continuam isentos.
function M:mira_livre(b)
	if not b or b.iat_esq ~= "mira" then return false end
	return b.iat_papel == "atirador" or self:pressao() <= 0.45
end

-- O jogo prefere quem esta atirando, e os tiros iam quase todos nos bots. Atirador de elite escolhe: se enxerga um jogador de pe, e nele.
-- Snipers e Norte, sempre. DMR e fuzil, dois em cada tres: com os oito em cima de um so, nao daria tempo de reagir.
function M:mira_escolhe(data, lista)
	local b = data.unit:base()
	if b.iat_solto == nil then b.iat_solto = b.iat_papel ~= "atirador" and b.iat_papel ~= "lider" and math.random() < 0.35 end
	if b.iat_solto then return end
	local so
	for k, a in pairs(lista) do if a.is_human_player and a.identified and a.verified and not (a.criminal_record and a.criminal_record.status) then so = so or {} so[k] = a end end
	return so
end

-- AMIGO: a arma chegou com a ficha comum; passa a usar a da Mira Fria
function M:mira_cliente(u) if not DE[u:base().iat_esq] then return end self.mira_falta = self.mira_falta or {} self.mira_falta[#self.mira_falta + 1] = { u = u, t = self:agora() } end
local function troca_arma(self, u)
	local b, inv = u:base(), u:inventory()
	local s = inv and inv._available_selections and inv._available_selections[inv._latest_addition]
	local w = s and alive(s.unit) and s.unit:base()
	local k = w and (DE[b.iat_esq] or {})[w._name_id]
	if not k then return false end
	self:mira_fichas()
	self:assina_fichas()
	b.iat_arma = k
	return self:veste_arma(b, inv) or false
end

-- ---------- LASER ----------
local function tema()
	local L = WeaponLaser
	if not L or not L._themes then return end
	if not L._themes.iat_mira then
		local r, g, b = COR[1], COR[2], COR[3]
		if L._set_colors then L._themes.iat_mira = { light = Vector3(r, g, b), glow = Vector3(r, g, b), brush = Vector3(r, g, b), alpha = { dot = 1, glow = 0.02, beam = 0.25 } } -- VanillaHUD Plus guarda as cores de outro jeito
		else L._themes.iat_mira = { light = Vector3(r * 10, g * 10, b * 10), glow = Vector3(r * 0.2, g * 0.2, b * 0.2), brush = Color(0.25, r, g, b) } end
	end
	return true
end
function M:mira_aponta(acao)
	local u, w = acao._unit, acao._weapon_base
	if not w or not w.set_laser_enabled or not alive(acao._weapon_unit) then return end
	self.lasers = self.lasers or {}
	local x = self.lasers[u:key()]
	if x and x.arma == acao._weapon_unit then x.fim = nil return end
	if not tema() or not self:garante(Idstring(LASER)) then return end
	w:set_laser_enabled(true)
	if not alive(w._laser_unit) then return end
	w._laser_unit:base():set_color_by_theme("iat_mira")
	u:base():prevent_main_bones_disabling(true) -- de longe o jogo para de mover os ossos e o laser sairia torto
	self.lasers[u:key()] = { u = u, arma = acao._weapon_unit }
	self:conta("mira_laser")
end
function M:mira_baixa(acao)
	local x = self.lasers and self.lasers[acao._unit:key()]
	if x and not x.fim then x.fim = self:agora() end
end
function M:mira_passo(t)
	for k, x in pairs(self.lasers or {}) do
		local v = alive(x.u)
		local morto = not v or x.u:character_damage():dead()
		if morto or not alive(x.arma) or x.fim and (t - x.fim > APAGA or t < x.fim) then
			if alive(x.arma) then x.arma:base():set_laser_enabled(false) end
			if v then x.u:base():prevent_main_bones_disabling(false) end
			self.lasers[k] = nil
		end
	end
	for i = #(self.mira_falta or {}), 1, -1 do
		local x = self.mira_falta[i]
		if not alive(x.u) or t - x.t > 20 or t < x.t or troca_arma(self, x.u) then table.remove(self.mira_falta, i) end
	end
end
