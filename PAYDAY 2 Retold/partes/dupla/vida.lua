-- NASCER, SAIR, CUSTODIA E O RELOGIO DO JOGADOR 2
local D = Retold.j2
if not D or D.nasce then return end
local function nada() end

-- ---------- PECAS QUE SO ELE USA ----------
function D.pecas()
	local I = managers.interaction
	D.int = setmetatable({ _close_units = {}, _update_index = 0, _close_index = 0, _close_freq = 1 }, { __index = I })
	D.int._active_unit, D.int._active_locator = nil, nil
	function D.int:add_unit(...) return I:add_unit(...) end
	function D.int:remove_unit(u, ...) if self._active_unit == u then self._active_unit = nil D.tela.solta(2) end return I:remove_unit(u, ...) end
	D.abre_ambiente()
	D.hud = D.tela.h2
end

-- ---------- NASCER ----------
local BASE = { american = true, german = true, russian = true, spanish = true } -- os quatro da casa: o boneco deles ja esta carregado em todo mapa
local function nome_livre() -- toma o lugar de um bot da casa; depois qualquer da casa vago; por fim outro bot
	local bot, vago, outro
	for _, c in pairs(managers.criminals:characters()) do
		local ia = c.taken and c.data and c.data.ai
		if BASE[c.name] then if ia then bot = bot or c.name elseif not c.taken then vago = vago or c.name end elseif ia then outro = outro or c.name end
	end
	return bot or vago or outro or managers.criminals:get_free_character_name()
end
-- Uma peca so fica carregada enquanto alguem a segura. "Ja esta carregada" nao basta: era de um bot ou do menu, que a soltava depois, e o jogo caia ao cria-la (mascara do Wolf, 1/1/2027)
Global.retold_seguras = Global.retold_seguras or {} D.seguras = Global.retold_seguras -- o jogo tambem guarda a lista dele entre partidas
function D.segura(n)
	if not n then return end
	local U, i, R = Idstring("unit"), type(n) == "string" and Idstring(n) or n, managers.dyn_resource
	if D.seguras[i:key()] or not DB:has(U, i) then return end
	D.seguras[i:key()] = true
	R:load(U, i, R.DYN_RESOURCES_PACKAGE, nil)
end
function D.carrega() -- tudo o que as animacoes em primeira pessoa criam para os dois. Cada bloco separado: uma falha num nao pode deixar os outros por carregar
	local um = D.segura
	local function bloco(nome, f) local ok, e = pcall(f) if not ok then D.diz("carregar " .. nome .. ": " .. tostring(e)) end end
	for n = 1, 2 do D.com(n, function()
		local B = managers.blackmarket
		bloco("mascara", function() local m = B:equipped_mask() if m then um(B:mask_unit_name_by_mask_id(B:get_real_mask_id(m.mask_id, n), n)) end end)
		bloco("arma branca", function() local w = tweak_data.blackmarket.melee_weapons[B:equipped_melee_weapon()] if w then um(w.unit) um(w.third_unit) end end)
		bloco("arremessavel", function() local g = tweak_data.blackmarket.projectiles[B:equipped_grenade()] if g then um(g.unit) um(g.sprint_unit) um(g.unit_dummy) um(g.local_unit) end end)
		bloco("cartucho", function() for _, a in ipairs({ B:equipped_primary(), B:equipped_secondary() }) do
			local t = a and tweak_data.weapon[a.weapon_id] local r = t and t.animations and t.animations.reload_shell_data
			if r then um(r.unit_name) for _, x in ipairs(r.ammo_units or {}) do um(x) end end
		end end)
	end) end
	for _, x in ipairs({ "units/payday2/masks/msk_fps_back_straps/msk_fps_back_straps", "units/payday2/weapons/wpn_fps_shell/wpn_fps_shell", "units/payday2/weapons/wpn_fps_taser_hooks/wpn_fps_taser_hooks", "units/equipment/handcuffs_first_person/handcuffs_first_person" }) do um(x) end
end
local function nasce(pos, rot, estado)
	local s = managers.network:session()
	if not D.pm then
		local i = D.perfil()
		local kit = i and D.kit_de(i)
		if not kit or not kit.prim or not kit.sec then D.diz("sem kit para o jogador 2") return false end
		local veio = D.tela.aberta if not D.tela.abre() then return false end
		D.tarde = not veio
		D.liga_olhos() D.prepara() D.troca_inventario() D.liga_rede() D.liga_estado()
		D.par1 = s:local_peer()
		if not D.cria_gerente(kit) then return false end
		D.pecas()
		local nome = nome_livre()
		D.par = NetworkPeer:new(D.L("Jogador 2", "Player 2"), nil, 2, false, true, false, nome, "2", D.par1._account_type_str, "2")
		-- a protecao contra trapaca compara com o que a outra maquina mandou; aqui nao ha outra, e ela expulsava os dois ao usar uma bolsa
		for _, k in ipairs({ "verify_bag", "verify_deployable", "verify_grenade", "verify_outfit", "verify_job", "verify_character" }) do D.par[k] = function() return true end end
		D.par.mark_cheater, D.par.is_cheater = nada, function() return false end
		s._peers_all[2] = D.par
		D.com2(function() D.veste(kit.p) managers.player:check_skills() end)
		D.com2(function() D.par._profile.outfit_string = managers.blackmarket:outfit_string() end)
		D.nome = nome
		D.carrega()
	end
	local cr = managers.criminals
	local meu = cr._local_character
	local x = cr:character_by_name(D.nome)
	if x and x.taken then
		if x.data.ai then local _, u = managers.groupai:state():remove_one_teamAI(D.nome) if alive(u) then World:delete_unit(u) end end
		if cr:is_taken(D.nome) then cr:remove_character_by_name(D.nome) end
	end
	D.carrega()
	D.nascendo = true
	D.pm._current_state = nil
	local ch = tweak_data.blackmarket.characters[D.par:character_id()] or tweak_data.blackmarket.characters.locked
	local fps = Idstring(ch.fps_unit)
	D.segura(fps)
	local u = D.com2(function() return World:spawn_unit(fps, pos, rot) end)
	D.u2 = u
	D.pm._players = { u }
	D.par._unit = u
	D.com2(function()
		cr:add_character(D.nome, u, 2, false)
		local x = cr:character_data_by_name(D.nome) if x then x.panel_id, x.mugshot_id = nil, nil end -- sobra do bot que saiu: a bolsa dele apareceria no HUD do outro
		D.pm:_internal_load()
		u:inventory():set_melee_weapon_by_peer(D.par)
		u:movement():set_team(managers.groupai:state():team_data(tweak_data.levels:get_default_team_ID("player")))
		pcall(function() u:movement():set_character_anim_variables() end)
	end)
	cr._local_character = meu
	D.nascendo = nil
	D.com2(function() D.pm:set_player_state(estado or "standard") end)
	D.preso = nil
	D.isenta_mundo()
	D.cameras(true)
	D.faz_corpo(1) D.faz_corpo(2)
	if D.tarde then D.tarde = nil D.tela.enche(D.tela.h1, 1) end
	return true
end
function D.nasce(pos, rot, estado) local ok, e = pcall(nasce, pos, rot, estado) D.zera() D.nascendo = nil if not ok then D.diz("nascer: " .. tostring(e)) D.falhou = true return false end return e end
function D.lugar() -- ao lado do jogador 1, onde couber
	local u = D.unidade(1)
	local p, r = u:position(), u:rotation()
	for _, v in ipairs({ r:x() * 110, r:x() * -110, r:y() * -110, r:y() * 110 }) do
		local a = p + v + math.UP * 60
		if not World:raycast("ray", p + math.UP * 60, a, "slot_mask", managers.slot:get_mask("world_geometry"), "sphere_cast_radius", 30) then
			local chao = World:raycast("ray", a, a - math.UP * 260, "slot_mask", managers.slot:get_mask("world_geometry"))
			if chao then return chao.position + math.UP * 3, r end
		end
	end
	return p, r
end

-- ---------- SAIR ----------
function D.tira_unidade()
	local u = D.u2
	if not u then return end
	D.tira_corpo(2)
	if alive(u) then
		local s, meu = D.par1, managers.criminals._local_character
		s.set_unit = nada -- o jogo apagaria a unidade do par local, que e o jogador 1
		D.par.set_unit = function(p, x) p._unit = x end
		D.com2(function() pcall(function() managers.groupai:state():unregister_criminal(u) end) u:base()._unregistered = true World:delete_unit(u) end)
		s.set_unit = nil
		managers.criminals._local_character = meu
	end
	D.u2 = nil D.pm._players = {} D.par._unit = nil
end
function D.vai_embora(acaba) -- acaba: a partida esta sendo desmontada, nao ha HUD para refazer
	 -- fim do heist, saida ou o jogador 2 larga o controle
	if not D.pm then return end
	D.zera()
	if acaba then D.tela.aberta, D.pm, D.u2 = nil, nil, nil pcall(D.fecha_ambiente) return end -- a engine ja levou tudo: mexer aqui derruba o jogo
	pcall(D.tira_unidade)
	D.tira_corpo(1)
	if D.espia then D.espia.vp:destroy() World:delete_camera(D.espia.cam) D.espia = nil end
	if D.nome and managers.criminals and managers.criminals:is_taken(D.nome) and managers.criminals:character_peer_id_by_name(D.nome) == 2 then managers.criminals:remove_character_by_name(D.nome) end
	local s = managers.network:session() if s then s._peers_all[2] = nil end
	D.fecha_ambiente()
	D.cameras(false)
	pcall(D.tela.tira_parceiro, 1) D.tela.fecha(acaba)
	D.pm, D.g, D.par, D.int, D.hud, D.amb = nil, nil, nil, nil, nil, nil
end

-- ---------- CUSTODIA ----------
function D.custodia()
	if D.preso or not D.u2 then return end
	D.preso = Application:time()
	D.a_tirar = true -- a unidade ainda esta rodando o proprio codigo: sai no proximo quadro
end
function D.espiona() -- a metade dele acompanha o jogador 1
	local u = D.unidade(1)
	if not u or not alive(u) then return end
	if not D.espia then
		local c = World:create_camera() c:set_near_range(3) c:set_far_range(250000) c:set_fov(75)
		local v = managers.viewport:new_vp(0.5, 0, 0.5, 1, "retold_espia") v:set_camera(c) v:set_active(true)
		D.espia = { cam = c, vp = v }
	end
	local c = u:camera()._camera_object -- pelos olhos dele: por tras, os bracos e as paredes tapavam tudo
	D.espia.cam:set_position(c:position()) D.espia.cam:set_rotation(c:rotation()) D.espia.cam:set_fov(c:fov())
end
function D.volta_da_custodia(pos, rot)
	if D.espia then D.espia.vp:destroy() World:delete_camera(D.espia.cam) D.espia = nil end
	return D.nasce(pos, rot, "standard") and D.u2 or nil
end

-- ---------- O RELOGIO ----------
function D.vivo_e_jogando() -- da para o jogador 2 entrar?
	local e = game_state_machine and game_state_machine:current_state_name() or ""
	return e:find("^ingame_") and not e:find("waiting_for_players") and not e:find("lobby") and not e:find("access")
end
function D.passo(t, dt)
	D.zera()
	if D.menu_de and not (managers.menu and managers.menu:is_active()) then D.menu_de = nil D.dialogo() end
	if not D.pm then
		if D.falhou or not D.ligado() or not D.vivo_e_jogando() then D.espera = nil return end
		if not D.tela.aberta and not D.pronto_para_dois() then -- so olha uma vez por heist
			D.falhou = true
			if D.sem_controle and managers.hud then managers.hud:show_hint({ text = D.L("Tela dividida: nenhum controle ligado. Este heist é só seu.", "Split screen: no controller connected. This heist is just yours."), time = 6 }) end
			return
		end
		local u = managers.player:player_unit()
		if not u or not alive(u) or not u:movement():current_state_name() then return end
		D.espera = D.espera or t + 1
		if t > D.espera then local p, r = D.lugar_de_1() D.nasce(p, r, managers.player:current_state()) end
		return
	end
	if D.a_tirar then D.a_tirar = nil D.tira_unidade() D.tela.solta(2) D.tela.estado("preso") end
	if D.u2 and not alive(D.u2) then D.u2 = nil end
	if D.pm then D.com2(function() D.pm:update(t, dt) end) D.anda_ambiente(t, dt) D.vigia_controle(t) D.confere_corpos(t) end
	if D.u2 then D.com2(function() ObjectInteractionManager.update(D.int, t, dt) end) D.solto(D.u2) end
	-- quem nasceu de novo (o jogador 1 voltou da custodia) precisa da metade e do corpo dele
	local u1 = D.unidade(1)
	if u1 and alive(u1) then if D.k1 ~= u1:key() then if D.k1 then D.tira_corpo(1) D.cameras(true) end D.k1 = u1:key() if not D.corpos[1] then D.faz_corpo(1) end end
	elseif D.corpos[1] then D.tira_corpo(1) end
	if D.preso and not D.u2 then
		D.espiona()
		local v = tweak_data.player.damage.automatic_respawn_time
		if v and Application:time() - D.preso > v and u1 and alive(u1) then local p, r = D.lugar_de_1() pcall(function() managers.trade:remove_from_trade(D.nome) end) D.volta_da_custodia(p, r) end
	end
	D.isenta_novos(t) D.refaz_isencao() D.corta()
	D.bolsas()
	D.tela.pinta(t, dt)
end
function D.lugar_de_1() D.pm1 = D.pm1 or managers.player return D.lugar() end
function D.bolsas() -- a bolsa nas costas do corpo e no nome, como no online
	for n = 1, 2 do local c = D.corpos[n]
		if c and alive(c) then
			local k = D.g1.synced_carry[n] local id = k and k.carry_id or nil
			if D.nas_costas[n] ~= (id or false) or D.nas_costas["c" .. n] ~= c then
				D.nas_costas[n], D.nas_costas["c" .. n] = id or false, c
				pcall(function() c:movement():set_visual_carry(id) end)
			end
		end
	end
end
D.nas_costas = {}
function D.solto(u) -- o corpo acompanha quem esta parado e so gira a camera (a rede so manda quando anda)
	for n = 1, 2 do local c, x = D.corpos[n], D.unidade(n)
		if c and alive(c) and x and alive(x) then
			local q = x:position() - x:rotation():y() * D.ATRAS
			local m = c:movement()
			-- virou rapido: o corpo ficaria na frente da propria camera ate andar para tras. Aqui ele pula direto para o lugar
			local f = x:camera():rotation():y() mvector3.set_z(f, 0) mvector3.normalize(f)
			q = x:position() - f * D.ATRAS
			if mvector3.dot(c:position() - x:position(), f) > -50 and x:movement():current_state_name() ~= "bleed_out" then m:set_position(q)
			elseif mvector3.distance(c:position(), q) > 250 then m:sync_action_teleport(q)
			elseif x:movement():current_state_name() ~= "bleed_out" and mvector3.length(x:sampled_velocity()) < 20 and mvector3.distance(c:position(), q) > 12 and (not m._movement_path or #m._movement_path == 0) then m:sync_action_walk_nav_point(q, 1) end
		end
	end
end

-- ---------- LIGACOES COM O JOGO ----------
function D.liga_estado() -- o estado da partida e do jogador 1. Pedido na vez do 2 nao passa
	if D.estado then return end
	D.estado = true
	local o = game_state_machine.change_state_by_name
	game_state_machine.change_state_by_name = function(self, n, ...) if D.vez == 2 then
			if n == "ingame_waiting_for_respawn" then D.custodia() return end
			if tostring(n):find("^ingame_") then return end
			return D.com1(o, self, n, ...) -- vitoria e derrota sao da partida, venham de quem vierem
		end
		return o(self, n, ...)
	end
end
function D.liga_jogo()
	if D.jogo then return end
	D.jogo = true
	Hooks:PostHook(GameSetup, "update", "Retold_dupla_passo", function(_, t, dt) if D.pm or D.ligado() then if not D.classes then D.classes = true D.liga_classes() end local ok, e = pcall(D.passo, t, dt) if not ok then D.zera() D.diz("passo: " .. tostring(e)) end end end)
	Hooks:PreHook(GameSetup, "destroy", "Retold_dupla_fim", function() D.vai_embora(true) end)
end
function D.liga_classes() -- no primeiro quadro da partida: antes disso algumas ainda nao foram carregadas
	local certo, erro = pcall(D.liga_mundo) if not certo then D.diz("ligar o mundo: " .. tostring(erro)) end
	local sp = BaseNetworkSession.spawn_member_by_id
	if sp then function BaseNetworkSession:spawn_member_by_id(id, ponto, drop, ...) if id == 2 and D.par then local p = managers.network:spawn_point(ponto) local q = p and p.pos_rot if q then return D.com1(D.volta_da_custodia, q[1], q[2]) end return end return sp(self, id, ponto, drop, ...) end end
	Hooks:PostHook(IngameWaitingForRespawnState, "_setup_camera", "Retold_dupla_espectador", function(self) if D.pm and self._viewport then self._viewport:destroy() self._viewport = managers.viewport:new_vp(0, 0, 0.5, 1, "spectator", CoreManagerBase.PRIO_DEFAULT) self._viewport:set_camera(self._camera_object) self._viewport:set_active(true) end end)
	-- o jogo escurece a tela inteira quando o jogador 1 e preso: o parceiro ficaria cego no meio do tiroteio
	local ae = IngameWaitingForRespawnState.at_enter
	function IngameWaitingForRespawnState:at_enter(...)
		if not D.pm then return ae(self, ...) end
		local O = managers.overlay_effect
		local C = managers.controller
		O.play_effect = function() end
		C.get_default_wrapper_index = function(...) return D.aparelho and D.aparelho[1] or getmetatable(C).get_default_wrapper_index(...) end -- quem esta preso troca de camera com o proprio aparelho
		local r = { pcall(ae, self, ...) }
		O.play_effect, C.get_default_wrapper_index = nil, nil
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2)
	end
	-- o HUD muda de tamanho antes de alguem nascer: assim o proprio jogo o preenche
	Hooks:PreHook(BaseNetworkSession, "spawn_players", "Retold_dupla_tela", function() if D.pronto_para_dois() and D.perfil() then D.pm1 = D.pm1 or managers.player D.tela.abre() end end)
	-- bonus e golpes do jogador 2 nao entram nas listas do HUD do 1
	if rawget(_G, "GameInfoManager") and GameInfoManager.event then local ev = GameInfoManager.event function GameInfoManager:event(o, ...) if D.vez == 2 and (o == "buff" or o == "player_action" or o == "timed_buff") then return end return ev(self, o, ...) end end
	for _, C in ipairs({ rawget(_G, "VictoryState"), rawget(_G, "GameOverState") }) do Hooks:PreHook(C, "at_enter", "Retold_dupla_acabou", function() D.vai_embora() end) end
	local q = GameSetup.quit
	function GameSetup:quit(...) if D.teve_corpo and not Global.retold_fecha then Global.retold_fecha = true return self:load_start_menu() end return q(self, ...) end
	-- menu, pergunta ou conversa aberta: o jogo so desligava o controle do jogador 1, e o 2 continuava andando e atirando
	local sc = GameStateMachine._set_controller_enabled
	function GameStateMachine:_set_controller_enabled(v, ...)
		local r = sc(self, v, ...)
		if D.pm then for n = 1, 2 do local u = D.unidade(n) local c = u and alive(u) and u:base():controller() if c then c:set_enabled(self:is_controller_enabled()) end end end
		return r
	end
	-- caixa-preta: poucas linhas no registro do jogo. Se cair na casa de alguem, da para saber o que cada um fazia (testa.py coleta)
	function D.nota(n, t) if D.pm then log("[Retold] dupla ev j" .. tostring(n) .. " " .. tostring(t)) end end
	Hooks:PostHook(PlayerMovement, "change_state", "Retold_dupla_nota", function(self, e) local n = D.de(self._unit) if n then D.nota(n, e) end end)
	local ii = BaseInteractionExt.interact_start
	function BaseInteractionExt:interact_start(quem, ...) local n = D.pm and D.de(quem) if n then D.nota(n, "usa " .. tostring(self.tweak_data)) end return ii(self, quem, ...) end
	-- um ouvido so: o do jogador 1. A camera do 2 nao pega o som para ela
	local so, sr = PlayerCamera._setup_sound_listener, PlayerCamera.remove_sound_listener
	function PlayerCamera:_setup_sound_listener() if D.nascendo then self._ret_surda = true return end return so(self) end
	function PlayerCamera:remove_sound_listener() if self._ret_surda then return end return sr(self) end
	-- cada um com o seu aparelho
	local c = PlayerBase._setup_controller
	function PlayerBase:_setup_controller()
		if not D.ligado() or not D.pode() then return c(self) end
		local a, b = D.divide()
		if not a then return c(self) end
		local dois = D.nascendo == true
		D.aparelho = { a, b }
		self._controller = managers.controller:create_controller("player_" .. tostring(self._id), dois and b or a, false)
		managers.rumble:register_controller(self._controller, self._rumble_pos_callback)
		managers.controller:set_ingame_mode("main")
		-- Esc no teclado e Start em qualquer controle abrem a pausa
		self._controller:add_trigger("toggle_menu", function() D.pausa(dois and b or a) end)
	end
end
