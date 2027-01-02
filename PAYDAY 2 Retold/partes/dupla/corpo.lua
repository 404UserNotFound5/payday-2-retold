-- O CORPO DO OUTRO JOGADOR, como no online. O jogo so da corpo inteiro a quem esta em outra maquina; aqui cada jogador ganha o mesmo corpo de rede, movido pelas mensagens que ele ja mandaria, sem sair do computador
local D = Retold.j2
if not D or D.corpos then return end
D.corpos = {} -- 1 e 2: o corpo que o OUTRO ve
-- o corpo de JOGADOR de cada personagem (o "remote_unit" do arquivo do jogo); o "_husk" comum e o de bot e nao entende estas mensagens
local C1 = "units/payday2/characters/npc_criminals_suit_1/player_criminals_suit_1_husk"
D.CORPO = {
	fps_mover = C1, fps_female_1_mover = "units/payday2/characters/npc_criminal_female_1/player_criminal_female_1_husk", fps_bonnie_mover = "units/pd2_dlc_bonnie/characters/npc_criminal_bonnie/player_criminal_bonnie_husk",
	fps_sydney_mover = "units/pd2_dlc_opera/characters/npc_criminals_fem_3/player_criminal_sydney_husk", fps_wild_mover = "units/pd2_dlc_wild/characters/npc_criminals_wild_1/player_criminal_wild_husk",
	fps_terry_mover = "units/pd2_dlc_chico/characters/npc_criminals_terry/player_criminal_terry_husk", fps_max_mover = "units/pd2_dlc_max/characters/npc_criminals_max/player_criminal_max_husk",
	fps_joy_mover = "units/pd2_dlc_joy/characters/npc_criminals_joy_1/player_criminal_joy_husk", fps_myh_mover = "units/pd2_dlc_myh/characters/npc_criminals_myh/player_criminal_myh_husk",
	fps_ecp_female_mover = "units/pd2_dlc_ecp/characters/npc_criminals_ecp_female/player_criminal_ecp_female_husk", fps_ecp_male_mover = "units/pd2_dlc_ecp/characters/npc_criminals_ecp_male/player_criminal_ecp_male_husk"
}
D.ATRAS = 80 -- cm atras da camera do dono. Medido: a 60 ele ve a propria arma ao olhar para baixo; a 15 ve o corpo por dentro; a 80 nada, nem correndo, agachado ou atirando
local IM = Idstring("model")
local function dir(yaw, pitch) return Rotation(360 * yaw / 255, math.lerp(-85, 85, pitch / 127), 0) end
-- mensagem de rede -> o que o corpo faz. As mesmas funcoes que a outra maquina chamaria
local FAZ = {
	set_look_dir = function(m, y, p) local r = dir(y, p) m:sync_look_dir(r:y(), 360 * y / 255, math.lerp(-85, 85, p / 127)) end,
	player_action_walk_nav_point = function(m, pos, v) m:sync_action_walk_nav_point(D.recua(m, pos), v) end,
	action_walk_nav_point = function(m, pos) m:sync_action_walk_nav_point(pos and D.recua(m, pos)) end,
	action_change_run = function(m, x) m:sync_action_change_run(x) end,
	action_change_speed = function(m, x) m:sync_action_change_speed(x) end,
	action_change_pose = function(m, c, pos) m:sync_action_change_pose(c, D.recua(m, pos)) end,
	action_jump = function(m, pos, v) m:sync_action_jump(D.recua(m, pos), v) end,
	action_teleport = function(m, pos) m:sync_action_teleport(D.recua(m, pos)) end,
	set_pose = function(m, c) m:sync_pose(c) end,
	set_stance = function(m, a, b, c) m:sync_stance(a, b, c) end,
	shot_blank = function(m, a, b) m:sync_shot_blank(a, b) end,
	shot_blank_reliable = function(m, a, b) m:sync_shot_blank(a, b) end,
	sync_start_auto_fire_sound = function(m, a) m:sync_start_auto_fire_sound(a) end,
	sync_stop_auto_fire_sound = function(m, a) m:sync_stop_auto_fire_sound(a) end,
	reload_weapon = function(m, a, b) m:sync_reload_weapon(a, b) end,
	reload_weapon_interupt = function(m) m:sync_reload_weapon_interupt() end,
	switch_weapon = function(m, a, b) m:sync_switch_weapon(a, b) end,
	set_equipped_weapon = function(m, i, b, c, u, par) u:inventory():synch_equipped_weapon(i, b, c, par) end,
	sync_player_movement_state = function(m, s, t) m:sync_movement_state(s, t) end,
	sync_melee_start = function(m, h) m:sync_melee_start(h) end,
	sync_melee_discharge = function(m) m:sync_melee_discharge() end,
	sync_interaction_anim = function(m, x, t) if x then m:sync_interaction_anim_start(t) else m:sync_interaction_anim_end() end end,
	set_weapon_gadget_state = function(m, g, _, _, u) if u:inventory().synch_weapon_gadget_state then u:inventory():synch_weapon_gadget_state(g) end end
}
D.FAZ = FAZ
function D.recua(m, pos) -- o ponto do corpo: um passo atras do dono
	local n = D.dono[m._unit:key()] local u = D.unidade(n)
	if not u or not alive(u) then return pos end
	local f = u:camera():rotation():y() mvector3.set_z(f, 0) mvector3.normalize(f)
	return pos - f * D.ATRAS
end
function D.par_de(n) if n == 2 then return D.par end return D.par1 end
function D.eco(u, msg, ...) -- chamado por tudo que um jogador local manda para a rede
	local n = D.de(u) local c = n and D.corpos[n]
	local f = c and FAZ[msg]
	if not f or not alive(c) then return end
	local a = { ... }
	-- o corpo e do cenario: nada nele fala com a tela nem com as pericias de ninguem
	local ok, e
	if msg == "set_equipped_weapon" then ok, e = pcall(f, c:movement(), a[1], a[2], a[3], c, D.par_de(n)) elseif msg == "set_weapon_gadget_state" then ok, e = pcall(f, c:movement(), a[1], nil, nil, c) else ok, e = pcall(f, c:movement(), ...) end
	if not ok then D.diz("corpo " .. msg .. ": " .. tostring(e)) end
end

function D.liga_rede() -- uma vez por carregamento, so com segundo jogador
	if D.rede then return end
	D.rede = true
	local o = NetworkBaseExtension.send
	function NetworkBaseExtension:send(msg, ...) if D.pm and self._unit and (self._unit == D.u2 or self._unit == D.unidade(1)) then D.eco(self._unit, msg, ...) return end return o(self, msg, ...) end
	-- quem e o dono deste corpo?
	local S = BaseNetworkSession
	local p = S.peer_by_unit function S:peer_by_unit(u) local n = u and D.dono[u:key()] if n then return D.par_de(n) end return p(self, u) end
	local C = CriminalsManager
	for _, k in ipairs({ "character_name_by_unit", "character_data_by_unit", "character_static_data_by_unit", "character_color_id_by_unit", "character_peer_id_by_unit", "character_by_unit" }) do
		local f = C[k] if f then C[k] = function(self, u, ...) local n = u and D.dono[u:key()] if n then u = D.unidade(n) end return f(self, u, ...) end end
	end
	-- a policia e o jogo conhecem o jogador, nunca o corpo dele
	local G = GroupAIStateBase
	for _, k in ipairs({ "register_criminal", "unregister_criminal", "on_criminal_recovered", "on_criminal_disabled", "on_criminal_neutralized", "on_criminal_nav_seg_change", "criminal_hurt_drama", "report_criminal_downed", "on_criminal_suspicion_progress" }) do
		for _, T in ipairs({ G, rawget(_G, "GroupAIStateBesiege"), rawget(_G, "GroupAIStateStreet"), rawget(_G, "GroupAIStateEmpty") }) do
			local f = T and rawget(T, k)
			if f then T[k] = function(self, u, ...) if D.fazendo or type(u) == "userdata" and alive(u) and D.dono[u:key()] then return end return f(self, u, ...) end end
		end
	end
	-- levantar o parceiro: o corpo caido e quem mostra o botao, como no online
	local r = ReviveInteractionExt.interact
	function ReviveInteractionExt:interact(quem, ...)
		local n = self._unit and D.dono[self._unit:key()]
		if not n then return r(self, quem, ...) end
		self:remove_interact() self:set_active(false)
		if self.end_interact then pcall(self.end_interact, self) end
		local u = D.unidade(n)
		D.com(n, function() if alive(u) and u:character_damage():need_revive() or u:character_damage():arrested() then u:character_damage():revive() end end)
		return true
	end
end

function D.faz_corpo(n)
	local u = D.unidade(n)
	if not u or not alive(u) or D.corpos[n] then return end
	local par = D.par_de(n)
	local ch = tweak_data.blackmarket.characters[par:character_id()] or tweak_data.blackmarket.characters.locked
	local base = D.CORPO[ch.fps_unit:match("[^/]+$")] or C1
	if not DB:has(Idstring("unit"), Idstring(base)) then base = C1 end
	local nome = Idstring(base)
	D.segura(nome)
	D.fazendo = n
	local ok, c = pcall(function() return World:spawn_unit(nome, u:position() - u:rotation():y() * D.ATRAS, u:rotation()) end)
	if not ok or not c then D.fazendo = nil D.diz("corpo " .. tostring(c)) return end
	D.corpos[n], D.dono[c:key()] = c, n
	D.teve_corpo = true
	c:unit_data().mugshot_id = -1
	-- bala, golpe e policia atravessam: quem apanha e o jogador
	for i = 0, c:num_bodies() - 1 do local b = c:body(i) if b then b:set_enabled(false) end end
	if c:character_damage().set_invulnerable then pcall(function() c:character_damage():set_invulnerable(true) end) end
	local m = c:movement()
	pcall(function() m:set_team(managers.groupai:state():team_data(tweak_data.levels:get_default_team_ID("player"))) end)
	-- a policia nao pode mirar nele: medido, metade dela atirava no corpo, que nao sente nada. Ele muda a propria atencao a cada estado, entao a porta fica fechada de vez
	local at = m._attention_handler
	if at then
		pcall(function() at:set_attention(nil) end)
		for _, k in ipairs({ "set_attention", "add_attention", "override_attention", "set_settings_set", "_register" }) do if at[k] then at[k] = function() end end end
		pcall(function() managers.groupai:state():unregister_AI_attention_object(c:key()) end)
	end
	D.fazendo = nil
	D.roupa(n)
	D.com(n, function() -- o que ele ja tem na mao e como ele esta
		pcall(function() u:inventory():_send_equipped_weapon() end)
		pcall(function() u:network():send("sync_player_movement_state", u:movement():current_state_name(), 30, u:id()) end)
		pcall(function() u:camera()._sync_dir.yaw = -999 end)
	end)
	return c
end
-- rede de seguranca: se uma mensagem se perder, o corpo fica com a arma, o estado ou o lugar errado. Confere duas vezes por segundo e so corrige o que continua errado na conferencia seguinte
local torto = {}
function D.confere_corpos(t)
	if D.t_conf and t >= D.t_conf and t - D.t_conf < 0.5 then return end
	D.t_conf = t
	for n = 1, 2 do
		local u, c = D.unidade(n), D.corpos[n]
		if u and alive(u) and c and alive(c) then
			local function ve(nome, errado, f) local k = n .. nome if not errado then torto[k] = nil return end torto[k] = (torto[k] or 0) + 1 if torto[k] >= 2 then torto[k] = nil D.com(n, function() local ok, e = pcall(f) if not ok then D.diz("conferir " .. nome .. ": " .. tostring(e)) end end) end end
			local m, e = c:movement(), u:movement():current_state_name()
			ve("lugar", mvector3.distance(c:position(), u:position()) > 500, function() -- apaga o caminho velho e poe o corpo no lugar: com uma mensagem so, ele ainda terminava o caminho antigo antes
				m._movement_path, m._movement_history = {}, {}
				if m._perform_movement_action_teleport_end then m:set_position(D.recua(m, u:position())) end
				u:network():send("action_teleport", u:position())
			end)
			ve("estado", m._state ~= e and m["_sync_movement_state_" .. tostring(e)], function() u:network():send("sync_player_movement_state", e, u:character_damage():down_time(), u:id()) end)
			local a, b = u:inventory():equipped_unit(), c:inventory():equipped_unit()
			ve("arma", a and alive(a) and a:base()._factory_id and not (b and alive(b) and (b:base()._factory_id or ""):gsub("_npc$", "") == a:base()._factory_id), function() u:inventory():_send_equipped_weapon() end)
		end
	end
end
function D.roupa(n) -- mascara, terno e colete do dono
	local c, par, u = D.corpos[n], D.par_de(n), D.unidade(n)
	pcall(function()
		local nome = managers.criminals:character_name_by_unit(u)
		local s = managers.blackmarket:character_sequence_by_character_name(nome)
		if c:damage() and c:damage():has_sequence(s) then c:damage():run_sequence_simple(s) end
		local o = par:blackmarket_outfit()
		pcall(function() CriminalsManager.set_character_visual_state(c, nome, { is_local_peer = false, visual_seed = 1, player_style = "none", suit_variation = "default", glove_id = "default", mask_id = o.mask.mask_id, armor_id = o.armor, armor_skin = "none" }) end)
		local a = o.armor local q = tweak_data.blackmarket.armors[a] and tweak_data.blackmarket.armors[a].sequence
		if q and c:damage():has_sequence(q) then c:damage():run_sequence_simple(q) end
	end)
end
function D.tira_corpo(n) local c = D.corpos[n] if c then D.corpos[n] = nil if alive(c) then D.dono[c:key()] = nil D.fazendo = n local ok, e = pcall(function() World:delete_unit(c) end) if not ok then D.diz("apagar corpo: " .. tostring(e)) end D.fazendo = nil end end end

-- ---------- BRACOS E ARMA SO NA METADE DO DONO ----------
-- A engine desenha tudo com o estado do fim do quadro: nao ha "esconder nesta metade". Mas ela corta, POR CAMERA, o que ocupa pouco espaco na tela. O mundo inteiro fica isento; os bracos nunca. Para o dono eles sao
-- enormes; para o outro, pequenos. O corte e recalculado a cada quadro para ficar logo acima do tamanho dos bracos na tela do OUTRO. As pecas da arma que o dono perderia com esse corte ficam isentas naquele quadro
D.CORTE_MAX = 2.5 -- acima de 3 o dono comeca a perder os proprios bracos
local function isenta(u, v) for _, m in ipairs(u:get_objects_by_type(IM)) do m:set_skip_detail_distance_culling(v) end end
local LISTA
local function presos(u, visto, f) -- a peca e tudo o que esta preso nela: manga, luva, mascara na mao, pecas da arma, faca
	if not u or not alive(u) or visto[u:key()] or f > 6 then return end
	visto[u:key()] = true
	if LISTA then LISTA[#LISTA + 1] = u end
	for _, x in ipairs(u.children and u:children() or {}) do presos(x, visto, f + 1) end
	local g = u.spawn_manager and u:spawn_manager() for _, e in pairs(g and g.spawned_units and g:spawned_units() or {}) do if type(e) == "table" then presos(e.unit, visto, f + 1) end end
end
function D.bracos(visto, so, lista) -- maos, arma e pecas em primeira pessoa dos dois (ou so de um)
	LISTA = lista
	for n = so or 1, so or 2 do
		local u = D.unidade(n)
		if u and alive(u) then
			local c = u:camera():camera_unit() presos(c, visto, 1)
			for _, x in pairs(u:inventory():available_selections()) do presos(x.unit, visto, 1) if alive(x.unit) then for _, p in pairs(x.unit:base()._parts or {}) do presos(p.unit, visto, 2) end end end
			local b = c and alive(c) and c:base()
			for _, k in ipairs(b and { "_melee_item_units", "_grenade_unit", "_mask_unit", "_deployable_unit" } or {}) do local e = b[k] if type(e) == "table" then for _, x in pairs(e) do presos(x, visto, 2) end elseif e then presos(e, visto, 2) end end
		end
	end
	LISTA = nil
	return visto
end
-- As armas na mao: ao montar, o jogo liga nelas "ignorar oclusao", que tambem pula o corte por camera e nao tem volta. Com a tela dividida, a arma fica sem essa marca (ela nunca e tapada mesmo: esta colada na camera)
function D.liga_armas()
	if D.armas_ok then return end
	D.armas_ok = true
	local o = WeaponFactoryManager._spawn_and_link_unit
	function WeaponFactoryManager:_spawn_and_link_unit(...)
		if not D.tela.aberta then return o(self, ...) end
		local O = managers.occlusion
		O.remove_occlusion = function() end
		local r = { pcall(o, self, ...) }
		O.remove_occlusion = nil
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2)
	end
end
-- Os bracos nunca podem ser marcados: a lista deles e feita ANTES de cada passada
-- A busca do motor nao devolve tudo (medido: 95 das 2677 pecas do mapa faltavam: caixas, lixo, cornijas), e essas sumiam e voltavam conforme a distancia entre os jogadores. A lista do proprio mapa completa
function D.isenta_mundo()
	D.liga_salas()
	D.vistos = {} D.isenta_novos()
	local v, W = D.vistos, managers.worlddefinition
	for _, u in pairs(W and W._all_units or {}) do if alive(u) and not v[u:key()] then v[u:key()] = true isenta(u, true) end end
end
-- Peca escondida e mostrada de novo (salas do mapa, portas, vidros) perde a isencao: estantes inteiras sumiam quando os jogadores se aproximavam. As salas avisam na hora; o resto e refeito aos poucos
function D.liga_salas()
	if D.salas then return end
	D.salas = true
	local function olha(_, u) if D.tela.aberta and alive(u) and D.vistos and D.vistos[u:key()] and u:visible() then isenta(u, true) end end
	if PortalUnitGroup then Hooks:PostHook(PortalUnitGroup, "_change_visibility", "Retold_dupla_sala", olha) end
	if managers.portal then local o = managers.portal.change_visibility managers.portal.change_visibility = function(self, u, ...) local r = o(self, u, ...) olha(self, u) return r end end
end
function D.refaz_isencao() -- uma volta completa a cada poucos segundos
	local L = D.volta
	if not L or D.volta_i > #L then
		if not D.vistos then return end
		L = World:find_units_quick("all") for _, u in pairs(managers.worlddefinition and managers.worlddefinition._all_units or {}) do L[#L + 1] = u end
		D.volta, D.volta_i = L, 1
		D.volta_meus = D.bracos({})
	end
	if D.volta_i % 120 == 1 then D.volta_meus = D.bracos({}) end
	for i = D.volta_i, math.min(#L, D.volta_i + 11) do local u = L[i] if alive(u) and not D.volta_meus[u:key()] and D.vistos[u:key()] then isenta(u, true) end end
	D.volta_i = D.volta_i + 12
end
function D.isenta_novos(t) -- o que nasce depois: policia, arma largada, bolsa, porta quebrada. Aos poucos, sem pesar
	if t and D.t_novos and t - D.t_novos < 0.25 and t > D.t_novos then return end
	D.t_novos = t
	local v = D.vistos
	local meus = D.bracos({})
	for _, u in ipairs(World:find_units_quick("all")) do local k = u:key() if not v[k] and not meus[k] then v[k] = true isenta(u, true) end end
end
local function pecas_da_mao(n) -- tudo da mao menos os bracos: lista de modelos, refeita a cada meio segundo
	local u = D.unidade(n) if not u or not alive(u) then return {} end
	local c = u:camera():camera_unit()
	D.modelos = D.modelos or {}
	local M, arma = D.modelos[n], u:inventory():equipped_unit()
	local t = Application:time()
	if M and M.c == c and M.arma == arma and t - M.t < 0.25 and t >= M.t then return M end
	M = { c = c, arma = arma, t = t, l = {} }
	local todos = {} D.bracos({}, n, todos)
	for _, x in ipairs(todos) do if x ~= c and alive(x) then for _, m in ipairs(x:get_objects_by_type(IM)) do M.l[#M.l + 1] = { m = m, u = x } end end end
	D.modelos[n] = M
	return M
end
local function zoom(cam) return math.tan(37.5) / math.max(0.02, math.tan(cam:fov() / 2)) end
function D.corta()
	local T = 0.02
	local c1, c2 = D.tela.camera(1), D.tela.camera(2)
	if D.espia then c2 = nil end -- quem esta preso ve pelos olhos do outro: os bracos sao os mesmos
	for n = 1, 2 do -- os bracos de n na tela do outro
		local u, v = D.unidade(n), n == 1 and c2 or c1
		if u and alive(u) and v then
			local c = u:camera()
			local d = mvector3.distance(v:position(), c:position() + c:rotation():y() * 35)
			T = math.max(T, 1.9 * 56 / math.max(20, d) * math.max(1, zoom(v)))
		end
	end
	T = math.min(D.CORTE_MAX, T)
	if T ~= D.corte then D.corte = T World:set_min_allowed_projected_size(T) end
	for n = 1, 2 do
		local u, M = D.unidade(n), pecas_da_mao(n)
		if M.l then
			local eu = u:camera():position()
			for _, x in ipairs(M.l) do if alive(x.u) then
				local b = x.m:oobb()
				local s = 1.5 * b:size():length() / 2 / math.max(5, mvector3.distance(b:center(), eu))
				local v = s < T
				if x.v ~= v then x.v = v x.m:set_skip_detail_distance_culling(v) end
			end end
		end
	end
end
function D.cameras(sim)
	local u1, u2 = D.unidade(1), D.u2
	local function poe(u, x, w, n) if not u or not alive(u) then return end
		D.com(n, function() u:camera():setup_viewport({ dimensions = { x = x, y = 0, w = w, h = 1 } }) u:camera()._vp:set_active(true) end) end
	if sim then poe(u1, 0, 0.5, 1) poe(u2, 0.5, 0.5, 2) D.corte = nil
	else poe(u1, 0, 1, 1) World:set_min_allowed_projected_size(0) end
end
