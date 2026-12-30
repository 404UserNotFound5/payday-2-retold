-- PARTE 53, SEGURANCA PARTICULAR (1.10, escolha do usuario em 29/12/2026). Nos bancos, quem chega primeiro e a seguranca da GenSec: poucos, e so para segurar um lugar
-- entre voces e o dinheiro. Nao entram em assalto, nao cacam e nao contam como esquadrao. Corpo, arma e vida sao os do proprio jogo, em qualquer dificuldade.
local M = IATatica
if M.gensec_passo then return end
local BANCO = { branchbank = true, firestarter_3 = true, roberts = true, red2 = true, big = true, brb = true }
local GENSEC, COMUM = "units/pd2_dlc1/characters/ene_security_gensec_", "units/payday2/characters/ene_security_" -- a farda da GenSec; onde o mapa nao a traz, os guardas do proprio banco
local QUANTOS = { [4] = 4, [5] = 5 } -- do Mayhem em diante, 6
local ESPERA = 6 -- segundos depois do alarme

local function corpos()
	local function acha(pasta, n)
		local l = {}
		for i = 1, n do local u = Idstring(pasta .. i .. "/" .. pasta:match("([^/]+)$") .. i) if PackageManager:has(Idstring("unit"), u) then l[#l + 1] = u end end
		return l[1] and l
	end
	return acha(GENSEC, 2) or acha(COMUM, 8) or nil -- so o que o mapa trouxe: carregar por fora fecharia o jogo de um amigo
end
-- a furadeira ligada; sem ela, a sala segura de 9 a 24 m da equipe, no mesmo andar
function M:gensec_onde(gs)
	local p = self:onde()
	if not p then return end
	for g in pairs(self.brocas or {}) do if alive(g._unit) and not g._done then local s = self:segmento(g._unit:position()) local a = s and gs._nav_seg_to_area_map[s] if a and not next(a.criminal.units) then return a end end end
	local m, d
	for _, a in pairs(gs._area_data or {}) do
		local x = mvector3.distance(a.pos, p)
		if x > 900 and x < 2400 and math.abs(a.pos.z - p.z) < 250 and not next(a.criminal.units) and gs:is_area_safe(a) and (not d or x < d) then m, d = a, x end
	end
	return m
end
-- de onde saem: uma sala de dentro do predio, perto do posto, que ninguem da equipe esta vendo. Medido nos bancos dele: a policia so abre as portas de 55 a 107 s depois do alarme
function M:gensec_visto(gs, p)
	for _, c in pairs(gs._criminals or {}) do
		if alive(c.unit) and not c.is_deployable and c.status ~= "dead" then
			if mvector3.distance(c.m_pos, p) < 1200 then return true end
			local h = c.unit:movement():m_head_pos()
			for _, z in ipairs({ 30, 120, 180 }) do if not World:raycast("ray", h, p + math.UP * z, "slot_mask", managers.slot:get_mask("world_geometry"), "report") then return true end end
		end
	end
	return false
end
function M:gensec_saida(gs, posto)
	local l = {}
	for _, a in pairs(gs._area_data or {}) do
		local d = mvector3.distance(a.pos, posto.pos)
		if d < 3500 and math.abs(a.pos.z - posto.pos.z) < 450 and not next(a.criminal.units) and not self:gensec_visto(gs, a.pos) then l[#l + 1] = { a = a, d = d } end
	end
	table.sort(l, function(x, y) return x.d < y.d end)
	for i = 1, math.min(6, #l) do
		local c = managers.navigation:search_coarse({ id = "iat_gensec", from_seg = l[i].a.pos_nav_seg, to_seg = posto.pos_nav_seg, access_pos = "swat" })
		if c and #c <= 6 then return l[i].a end -- longe demais pelo caminho: chegariam junto com a policia
	end
end
function M:gensec_nasce(gs, G)
	local p = G.casa.pos
	if self:gensec_visto(gs, p) then G.casa = nil return end
	local u = World:spawn_unit(G.l[math.random(#G.l)], p, Rotation(math.random(360), 0, 0))
	if not u or not alive(u) then return end
	-- TRAVA (1.9.1): o time vem ANTES da ordem. Quem precisa andar ate o posto ja consulta o time ao receber a ordem; sem ele a ordem falhava no meio e sobrava no mapa um
	-- guarda sem time: o primeiro tiro nele fechava o jogo. Se algo falhar aqui, o guarda sai do mapa e a parte para: nunca fica um pela metade
	local ok, e = pcall(function()
		gs:set_char_team(u, tweak_data.levels:get_default_team_ID("combatant")) -- avulsos, como os guardas do mapa: nenhum grupo de assalto manda neles
		assert(u:movement():team(), "guarda sem time")
		-- 1.10.x: morriam com um tiro em qualquer dificuldade (vida 4), sem segurar posto nenhum. Agora aguentam o mesmo que o policial leve da propria dificuldade
		local cd, leve = u:character_damage(), tweak_data.character and tweak_data.character.fbi_swat
		if cd and cd._HEALTH_INIT and leve and leve.HEALTH_INIT and self.esq_vida then local v = leve.HEALTH_INIT if v > cd._HEALTH_INIT then self:esq_vida(u, v) end end
		u:base().unintimidateable = true -- TRAVA: seis segurancas nao viram refens nem coringas de graca
		u:base().iat_gensec = true
		u:brain():set_spawn_ai({ init_state = "idle", params = { scan = true }, objective = { type = "defend_area", nav_seg = G.posto.pos_nav_seg, area = G.posto, attitude = "avoid", stance = "hos", pose = "stand", haste = "run", interrupt_dis = 200, interrupt_suppression = true, scan = true } })
	end)
	if not ok then
		G.foi, G.porque = true, "falhou"
		if alive(u) then u:set_slot(0) end
		error(e, 0)
	end
	G.u[#G.u + 1] = u
	G.falta = G.falta - 1
end
function M:gensec_passo(gs, t)
	local G = self.GS
	if not G then
		G = { u = {} } self.GS = G
		G.nao = not BANCO[Global.level_data and Global.level_data.level_id or ""] or managers.skirmish and managers.skirmish:is_skirmish()
	end
	if G.nao or G.foi then return end
	if gs:whisper_mode() or not gs._police_called then return end
	G.t = G.t or t
	if t - G.t < ESPERA then return end
	if t - G.t > 45 and not G.falta or t - G.t > 70 then G.foi = true return end -- a policia de sempre ja esta entrando: segurancas atrasados nao fariam sentido
	if G.prox and t < G.prox then return end
	if not G.falta then
		G.prox = t + 1.5
		G.l = G.l or corpos()
		if not G.l then G.foi, G.porque = true, "sem corpo" return end
		G.posto = self:gensec_onde(gs)
		if not G.posto then G.porque = "sem lugar" return end
		G.casa = self:gensec_saida(gs, G.posto)
		if not G.casa then G.porque = "sem saida escondida" return end
		G.falta = QUANTOS[self:dif()] or self:dif() < 4 and 3 or 6
		self:conta("gensec")
	end
	G.prox = t + 0.8
	G.casa = G.casa or self:gensec_saida(gs, G.posto)
	if G.casa then self:gensec_nasce(gs, G) end
	if G.falta <= 0 then G.foi = true end
end
