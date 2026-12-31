-- O HUD DE CADA JOGADOR (pedido do usuario, 31/12/2026): e o MESMO HUD que ele ja usa (do jogo ou do VanillaHUD Plus), nada redesenhado. O do jogador 1 passa a caber na metade dele;
-- o do jogador 2 e outra copia da mesma classe, na outra metade. O que e dos dois (relogio, objetivo, aviso do assalto, esquadrao) aparece UMA vez, no meio da tela inteira: uma terceira copia, so com isso.
-- O que ficava nos cantos vai para o meio de cada metade. Quando o segundo jogador sai, tudo volta ao tamanho normal
local D = Retold.j2
if not D or D.tela then return end
local T = {}
D.tela = T
local function nada() end
local MUDO = setmetatable({}, { __index = function() return nada end })
local SR, WS = "saferect", "workspace"

-- ---------- TAMANHO ----------
T.ESCALA = 0.85 -- pontos por unidade, em relacao a tela cheia: a metade tem metade da largura, e o texto continua legivel
local function medida(n, qual) -- onde fica o espaco de desenho de cada metade
	local r = RenderSettings.resolution
	local s = r.x * 0.95 / 1280 * T.ESCALA
	if n == 3 then local m = qual == SR and 0.025 or 0 return math.round(r.x * (1 - 2 * m) / s), math.round(r.y * (1 - 2 * m) / s), r.x * m, r.y * m, r.x * (1 - 2 * m) end
	local m = qual == SR and 0.025 or 0
	local on, alto = r.x / 2 * (1 - 2 * m), r.y * (1 - 2 * m)
	return math.round(on / s), math.round(alto / s), (n - 1) * r.x / 2 + r.x / 2 * m, r.y * m, on
end
local function deita(ws, n, qual) ws:set_screen(medida(n, qual)) end
local function dono_ws(ws) for n = 1, 3 do local h = T.aberta and T["h" .. n] if h and h._workspaces then for _, q in ipairs({ SR, WS }) do if h._workspaces.overlay[q] == ws then return n, q end end end end end
local function liga_medidas() -- o jogo e o HUD remedem o espaco em varios momentos: com a tela dividida, vale a metade
	if T.med then return end
	T.med = true
	local G = managers.gui_data
	for _, k in ipairs({ "layout_scaled_fullscreen_workspace", "layout_corner_saferect_1280_workspace", "layout_fullscreen_workspace" }) do
		local o = G[k] if o then G[k] = function(self, ws, ...) local n, q = dono_ws(ws) if n then return deita(ws, n, q) end return o(self, ws, ...) end end
	end
end
-- a escolha "no canto" do HUD vira "no meio" enquanto a tela esta dividida. So a leitura muda: a opcao salva fica como esta
local function liga_opcoes()
	local V = rawget(_G, "VHUDPlus")
	if T.opc or not V or type(V.getSetting) ~= "function" then return end
	T.opc = true
	local o = V.getSetting
	function V:getSetting(t, d, ...)
		if T.aberta and type(t) == "table" and t[1] == "CustomHUD" and t[2] == "PLAYER" and t[3] == "POSITION" then return 2 end
		return o(self, t, d, ...)
	end
end

-- ---------- DUAS COPIAS DO MESMO HUD ----------
local vira
function vira(h, f, ...) -- roda com este HUD no lugar do outro
	if h == T.h3 and D.pm and D.vez == 2 then return D.com1(vira, h, f, ...) end
	if h == T.h3 then local a = managers.hud managers.hud = h local r = { pcall(f, ...) } managers.hud = a if not r[1] then error(r[2], 0) end return unpack(r, 2) end
	if D.pm then return D.com(h == T.h2 and 2 or 1, f, ...) end
	local a = managers.hud managers.hud = h
	local r = { pcall(f, ...) }
	managers.hud = a
	if not r[1] then error(r[2], 0) end
	return unpack(r, 2)
end
local function calado(f, ...) -- a copia nao repete musica, fala nem som
	local m, g, mu = managers.music, managers.dialog, T.mudo
	local e = managers.groupai and managers.groupai:state() local w = e and e._wave_counter
	managers.music, managers.dialog, T.mudo = MUDO, MUDO, true
	local ok, x = pcall(f, ...)
	managers.music, managers.dialog, T.mudo = m, g, mu
	if e then e._wave_counter = w end
	if not ok then D.diz("hud copia: " .. tostring(x)) end
	return x
end
-- o que e da partida, e nao de um jogador: as marcas no mundo aparecem nas duas metades; o resto, uma vez so, no meio (o HUD 1 tambem ouve, escondido, porque outras partes do jogo perguntam a ele)
local MARCA, SO_MEIO, METADES = {}, { present = true, present_mid_text = true }, { set_disabled = true, set_enabled = true }
for k in ([[add_waypoint remove_waypoint change_waypoint_icon change_waypoint_icon_alpha change_waypoint_arrow_color set_waypoint_timer_pause clear_waypoints add_vehicle_name_label set_vehicle_label_carry_info update_vehicle_label_by_id
	remove_hud_info_by_unit]]):gmatch("%S+") do MARCA[k] = true end
local AMBOS = {}
for k in ([[add_waypoint remove_waypoint change_waypoint_icon change_waypoint_icon_alpha change_waypoint_arrow_color set_waypoint_timer_pause clear_waypoints
	add_mugshot_by_unit add_mugshot_without_unit remove_hud_info_by_unit remove_mugshot_by_character_name remove_mugshot set_mugshot_weapon set_mugshot_damage_taken set_mugshot_armor set_mugshot_health set_mugshot_talk
	set_mugshot_voice set_mugshot_normal set_mugshot_downed set_mugshot_custody set_mugshot_cuffed set_mugshot_tased set_mugshot_timer
	activate_objective complete_sub_objective update_amount_objective remind_objective complete_objective
	sync_start_assault sync_end_assault sync_assault_number start_assault end_assault show_casing hide_casing sync_set_assault_mode set_buff_enabled set_control_info
	feed_point_of_no_return_timer show_point_of_no_return_timer hide_point_of_no_return_timer flash_point_of_no_return_timer feed_heist_time modify_heist_time
	present present_mid_text add_buff remove_buff set_ai_stopped loot_value_updated set_alt_ammo set_disabled set_enabled
	add_vehicle_name_label set_vehicle_label_carry_info update_vehicle_label_by_id]]):gmatch("%S+") do AMBOS[k] = true end
local COM_INDICE = {} -- a mesma coisa, quando o quadro e de um companheiro
for k in ([[set_teammate_weapon_firemode set_teammate_ammo_amount set_teammate_health set_teammate_custom_radial set_teammate_ability_radial activate_teammate_ability_radial set_teammate_armor set_teammate_name
	set_teammate_callsign set_teammate_state add_teammate_special_equipment remove_teammate_special_equipment set_teammate_special_equipment_amount set_teammate_condition set_teammate_carry_info remove_teammate_carry_info
	start_teammate_timer pause_teammate_timer stop_teammate_timer increment_teammate_kill_count increment_teammate_kill_count_detailed reset_teammate_kill_count]]):gmatch("%S+") do COM_INDICE[k] = true end
local function espelha(h)
	for k in pairs(AMBOS) do if HUDManager[k] then h[k] = function(self, ...) return T.dois(self, k, ...) end end end
	for k in pairs(COM_INDICE) do if HUDManager[k] then h[k] = function(self, i, ...) if i == HUDManager.PLAYER_PANEL then return HUDManager[k](self, i, ...) end return T.dois(self, k, i, ...) end end end
end
function T.dois(h, k, ...)
	local f = HUDManager[k]
	if T.eco or not T.aberta then return f(h, ...) end
	T.eco = true
	local r
	if SO_MEIO[k] then r = { pcall(vira, T.h3, f, T.h3, ...) }
	else
		r = { pcall(vira, T.h1, f, T.h1, ...) }
		if MARCA[k] or METADES[k] then calado(vira, T.h2, f, T.h2, ...) end
		if not MARCA[k] then calado(vira, T.h3, f, T.h3, ...) end
		if k == "add_mugshot_by_unit" then T.rotulo_2(...) end
	end
	T.eco = nil
	if not r[1] then error(r[2], 0) end
	return unpack(r, 2)
end
function T.rotulo_2(u) -- o nome em cima do bot, tambem na metade do 2 (o quadro dele fica no meio). O rotulo do meio nao aparece
	if not alive(u) or u:base().is_local_player then return end
	calado(vira, T.h2, function() T.h2:_add_name_label({ name = u:base():nick_name(), unit = u }) end)
end
local function nova_copia(n)
	local h = setmetatable({}, getmetatable(T.h1) or HUDManager)
	T["h" .. n] = h
	h._component_map, h._updators, h._visible_huds_states, h._waiting_index, h._teammate_panels = {}, {}, {}, {}, {}
	h._workspace_size, h._saferect_size = T.h1._workspace_size, T.h1._saferect_size
	h._crosshair_visible, h._crosshair_enabled, h._chat_focus, h._disabled = false, false, false, Global.hud_disabled
	h._controller = MUDO
	h._chatinput_changed_callback_handler = T.h1._chatinput_changed_callback_handler
	local som = T.h1._sound_source
	h._sound_source = setmetatable({}, { __index = function(_, k) return function(_, ...) if T.mudo or not som[k] then return end return som[k](som, ...) end end })
	h._create_hud_chat = nada -- uma conversa so
	h.show_stats_screen = function(_, ...) return D.com1(T.h1.show_stats_screen, T.h1, ...) end
	h.hide_stats_screen = function(_, ...) return D.com1(T.h1.hide_stats_screen, T.h1, ...) end
	h:_init_player_hud_values()
	h:_setup_workspaces()
	deita(h._saferect, n, SR) deita(h._workspace, n, WS)
	-- os avisos do VanillaHUD Plus (contadores, listas) tem um ouvinte so, e e o do jogador 1
	local gi, lista = managers.gameinfo, managers.hudlist
	managers.gameinfo = nil
	local ok, e = pcall(vira, h, function()
		h:load_hud(PlayerBase.PLAYER_DOWNED_HUD, false, false, true, {})
		h:load_hud(PlayerBase.PLAYER_CUSTODY_HUD, false, false, true, {})
		h:load_hud(PlayerBase.PLAYER_INFO_HUD_FULLSCREEN_PD2, false, false, false, {})
		h:load_hud(PlayerBase.PLAYER_INFO_HUD_PD2, false, false, true, {})
		h:load_hud(PlayerBase.PLAYER_HUD, false, false, true, {})
	end)
	managers.gameinfo, managers.hudlist = gi, lista
	if not ok then error(e, 0) end
	return h
end
local function refaz_1() -- o HUD do jogador 1, montado de novo no espaco que ele tem agora
	local h, L = T.h1, managers.hudlist
	if L and L.lists then for n in pairs(clone(L:lists())) do pcall(L.unregister_list, L, n, true) end end
	T.carros = {} for _, x in ipairs(h._hud.name_labels) do if x.vehicle and alive(x.vehicle) then T.carros[#T.carros + 1] = x end end
	h._hud.name_labels = {} -- o jogo limpa esta camada inteira ao remontar
	local S = h:script(PlayerBase.PLAYER_INFO_HUD_PD2) -- o quadro do objetivo nao se apaga sozinho ao ser refeito
	for _ = 1, 4 do local v = S.panel:child("objectives_panel") if v then S.panel:remove(v) end end
	h:_setup_player_info_hud_pd2()
	if managers.hud._hud_statsscreen then pcall(h._setup_stats_screen, h) end
end
local function repoe(h, so_nome) -- o que ja estava valendo na partida
	if so_nome then for _, c in pairs(managers.criminals:characters()) do if c.taken and c.data and c.data.ai and alive(c.unit) then T.rotulo_2(c.unit) end end return end
	for _, x in pairs(managers.objectives and managers.objectives._active_objectives or {}) do
		if type(x) == "table" and x.text then HUDManager.activate_objective(h, { id = x.id, text = x.text, sub_objectives = x.sub_objectives, amount = x.amount, current_amount = x.current_amount, amount_text = x.amount_text }) end
	end
	for _, c in pairs(managers.criminals:characters()) do
		if c.taken and c.data and c.data.ai and alive(c.unit) then
			for i, d in ipairs(h._hud.mugshots) do if d.character_name_id == c.name then table.remove(h._hud.mugshots, i) break end end
			HUDManager.add_mugshot_by_unit(h, c.unit)
		end
	end
end
function T.abre()
	if T.aberta then return true end
	liga_medidas() liga_opcoes() D.liga_armas()
	T.h1 = managers.hud
	T.aberta = true
	local ok, e = pcall(function()
		nova_copia(2) nova_copia(3)
		deita(T.h1._saferect, 1, SR) deita(T.h1._workspace, 1, WS)
		vira(T.h1, refaz_1)
		T.eco = true
		calado(vira, T.h1, repoe, T.h1) calado(vira, T.h3, repoe, T.h3) calado(vira, T.h2, repoe, T.h2, true)
		T.eco = nil
		for id, d in pairs(T.h1._hud.waypoints) do if d.init_data then calado(vira, T.h2, HUDManager.add_waypoint, T.h2, id, d.init_data) end end
		espelha(T.h1) espelha(T.h2) espelha(T.h3)
		-- o aviso "peguei a bolsa" do VanillaHUD Plus termina numa animacao, fora da vez de alguem: quem recebe e quem esta com a bolsa
		if HUDManager.set_player_carry_info then T.h1.set_player_carry_info = function(self, id, ...)
			local k = Global.player_manager.synced_carry or {}
			for n = 1, 2 do if T["h" .. n] and k[n] and k[n].carry_id == id then vira(T["h" .. n], HUDManager.set_player_carry_info, T["h" .. n], id, ...) end end
		end end
		T.h1.update = function(_, ...) return T.anda(...) end
		T.meio(T.h1) T.meio(T.h2) T.meio(T.h3)
		vira(T.h3, function() T.h3:show(PlayerBase.PLAYER_INFO_HUD_PD2) end)
	end)
	T.eco = nil
	if not ok then D.diz("abrir o HUD: " .. tostring(e)) T.fecha() return false end
	local r = RenderSettings.resolution
	T.ws = Overlay:newgui():create_screen_workspace()
	local q = T.ws:panel()
	q:rect({ color = Color.black, layer = 50, x = q:w() / 2 - 1, y = 0, w = 2, h = q:h() })
	T.ef = {}
	for n = 1, 2 do local function f(cor, camada) return q:rect({ color = cor, alpha = 0, visible = false, layer = camada, x = (n - 1) * q:w() / 2, y = 0, w = q:w() / 2, h = q:h() }) end T.ef[n] = { luz = f(Color.white, 40), dor = f(Color(0.75, 0.05, 0.03), -4), sombra = f(Color.black, -5) } end
	return true
end
function T.fecha(acaba) -- volta a tela inteira
	if not T.aberta then return end
	T.aberta = nil
	local h1, h2 = T.h1, T.h2
	if T.ws then Overlay:newgui():destroy_workspace(T.ws) T.ws = nil end
	for k in pairs(AMBOS) do h1[k] = nil end for k in pairs(COM_INDICE) do h1[k] = nil end h1.update, h1.arrange_teammate_panels, h1.set_player_carry_info = nil, nil, nil
	for _, h in pairs({ h2, T.h3 }) do if h._workspaces then for _, w in pairs(h._workspaces.overlay) do w:hide() end end end
	T.h2, T.h3 = nil, nil
	if acaba then return end
	local ok, e = pcall(function()
		managers.gui_data:layout_fullscreen_workspace(h1._workspace) managers.gui_data:layout_corner_saferect_1280_workspace(h1._saferect)
		refaz_1() T.eco = true calado(repoe, h1) T.eco = nil
		T.enche(h1, 1)
	end)
	T.eco = nil
	if not ok then D.diz("fechar o HUD: " .. tostring(e)) end
end
function T.meio(h) -- o que a classe deixa no canto, no meio da metade
	local S = h:script(PlayerBase.PLAYER_INFO_HUD_PD2)
	local p = S and S.panel if not p then return end
	h.arrange_teammate_panels = function(self) -- os companheiros numa fila so, logo acima do quadro do jogador
		if HUDManager.arrange_teammate_panels then HUDManager.arrange_teammate_panels(self) end
		T.fila(self, p)
	end
	h:arrange_teammate_panels()
	local d = h._hud_hint
	if d and d._hint_panel then d.show = function(self, x, ...) -- a dica comprida diminui a letra ate caber
		local t = self._hint_panel:child("clip_panel") t = t and t:child("hint_text")
		if t and x and x.text then
			t:set_font_size(28) t:set_text(utf8.to_upper(x.text)) local _, _, w = t:text_rect() t:set_text("")
			if w > p:w() - 60 then t:set_font_size(math.max(12, 28 * (p:w() - 60) / w)) end
		end
		return HUDHint.show(self, x, ...)
	end end
end
function T.fila(h, p)
	local eu = h._teammate_panels[HUDManager.PLAYER_PANEL]
	local function q(m) return m.panel and m:panel() or m._panel end
	if not eu then return end
	local base = q(eu)
	if h ~= T.h3 then for i, m in ipairs(h._teammate_panels) do if i ~= HUDManager.PLAYER_PANEL then q(m):set_alpha(0) end end -- o esquadrao esta no meio
		if not HUDManager.CUSTOM_TEAMMATE_PANELS then local f = p:child("teammates_panel") if f then f:set_shape(0, 0, p:w(), p:h()) end base:set_center_x(p:w() / 2) base:set_bottom(p:h()) end
		return
	end
	base:set_alpha(0)
	if not HUDManager.CUSTOM_TEAMMATE_PANELS then -- HUD original: a faixa dos quadros passa a ocupar a metade inteira
		local f = p:child("teammates_panel") if f then f:set_shape(0, 0, p:w(), p:h()) end
	end
	local l, w, V = {}, 0, 14
	for i, m in ipairs(h._teammate_panels) do if i ~= HUDManager.PLAYER_PANEL and q(m):visible() then l[#l + 1] = q(m) w = w + q(m):w() + V end end
	local x, y = (p:w() - w + V) / 2, p:h()
	if w > p:w() / 2 then x = 0 for _, m in ipairs(l) do m:set_x(math.round(x)) m:set_bottom(y) y = y - m:h() - 4 end return end
	for _, m in ipairs(l) do m:set_x(math.round(x)) m:set_bottom(y) x = x + m:w() + V end
end
local DOS_DOIS = { "heist_timer_panel", "objectives_panel", "assault_panel", "casing_panel", "point_of_no_return_panel", "hostages_panel", "wave_panel", "buffs_panel", "present_panel" }
local function centra(h) -- relogio, objetivo e aviso do assalto: em cima, no meio, uma vez so
	local S = h:script(PlayerBase.PLAYER_INFO_HUD_PD2) local p = S and S.panel if not p then return end
	if h ~= T.h3 then for _, k in ipairs(DOS_DOIS) do local x = p:child(k) if x then x:set_alpha(0) end end return end
	T.fila(h, p)
	local r, o = p:child("heist_timer_panel"), p:child("objectives_panel")
	local tt, b = h._hud_heist_timer and h._hud_heist_timer._timer_text, h._hud_objectives and h._hud_objectives._bg_box
	local tw = 0
	if r and tt and alive(tt) then local _, _, a = tt:text_rect() tw = a end
	local bw = b and alive(b) and b:visible() and b:w() or 0
	local x = (p:w() - tw - (bw > 0 and bw + 14 or 0)) / 2
	if r and tt and alive(tt) then local tx = tt:text_rect() r:set_x(math.round(r:x() + x - (tx - p:world_x()))) end
	if o and bw > 0 then o:set_x(math.round(o:x() + x + (tw > 0 and tw + 14 or 0) - (b:world_x() - p:world_x()))) end
	local c = h._hud_assault_corner
	if c then for k, b2 in pairs({ assault_panel = c._bg_box, casing_panel = c._casing_bg_box, point_of_no_return_panel = c._noreturn_bg_box }) do
		local a = p:child(k)
		if a and alive(b2) and b2:w() > 1 then a:set_y(46) a:set_x(math.round(a:x() + p:w() / 2 - (b2:world_center_x() - p:world_x()))) end
	end end
end

-- ---------- CAMERA E MARCAS ----------
local function camera(n)
	local u = D.unidade(n)
	if u and alive(u) then return u:camera()._camera_object end
	if n == 2 then return D.espia and D.espia.cam end
	local e = game_state_machine and game_state_machine:current_state() local c = e and e._camera_object
	return c and alive(c) and c or nil
end
T.camera = camera
local function proxy(ws, n, q) -- "onde isto esta na tela?" respondido dentro da metade
	return setmetatable({ world_to_screen = function(_, cam, pos)
		local a = cam:world_to_screen(pos)
		local W, _, x, y, on = medida(n, q)
		local r, s = RenderSettings.resolution, on / W
		return Vector3(((n - 1) * r.x / 2 + (a.x + 1) / 2 * r.x / 2 - x) / s, ((a.y + 1) / 2 * r.y - y) / s, a.z)
	end }, { __index = function(_, k) local v = ws[k] if type(v) ~= "function" then return v end return function(_, ...) return v(ws, ...) end end })
end
local function um(h, n, t, dt)
	local V, c = managers.viewport, n < 3 and camera(n) or nil
	local g = { V._current_camera, V._current_camera_position, V._current_camera_position_updated, V._current_camera_rotation, h._saferect, h._workspace }
	local L = managers.hudlist
	if n > 1 then managers.hudlist = nil end
	local semcam = not c
	if c then V._current_camera, V._current_camera_position, V._current_camera_position_updated, V._current_camera_rotation = c, c:position(), true, c:rotation()
	else h._update_name_labels, h._update_waypoints = nada, nada end
	h._saferect, h._workspace = proxy(g[5], n, SR), proxy(g[6], n, WS)
	local ok, e = pcall(HUDManager.update, h, t, dt)
	h._saferect, h._workspace = g[5], g[6]
	if semcam then h._update_name_labels, h._update_waypoints = nil, nil end
	V._current_camera, V._current_camera_position, V._current_camera_position_updated, V._current_camera_rotation = g[1], g[2], g[3], g[4]
	managers.hudlist = L
	if not ok then D.diz("hud " .. n .. ": " .. tostring(e)) end
end
function T.anda(t, dt)
	if not T.aberta then return HUDManager.update(managers.hud, t, dt) end
	for n = 1, 3 do local ok, e = pcall(centra, T["h" .. n]) if not ok then D.diz("centro " .. n .. ": " .. tostring(e)) end end
	vira(T.h1, um, T.h1, 1, t, dt)
	if T.h2 then vira(T.h2, um, T.h2, 2, t, dt) end
	if T.h3 then vira(T.h3, um, T.h3, 3, t, dt) end
end

-- ---------- O QUE CADA UM TEM ----------
function T.enche(h, n) -- vida, armas e itens de quem ja estava jogando quando o HUD foi montado
	local u = D.unidade(n) if not u or not alive(u) then return end
	D.com(n, function()
		local P = HUDManager.PLAYER_PANEL
		h:reset_player_hpbar()
		local d, inv = u:character_damage(), u:inventory()
		h:set_player_health({ current = d:get_real_health(), total = d:_max_health(), revives = d:get_revives() }) h:set_player_armor({ current = d:get_real_armor(), total = d:_max_armor(), max = d:_max_armor() })
		for i, x in pairs(inv:available_selections()) do
			if alive(x.unit) then
				h:add_weapon({ is_equip = i == inv:equipped_selection(), unit = x.unit, inventory_index = i })
				h:set_teammate_ammo_amount(P, i, x.unit:base():ammo_info())
			end
		end
		h:set_weapon_selected_by_inventory_index(inv:equipped_selection())
	end)
end
function T.parceiro(v) -- o nome do outro em cima dele, como no online. A vida dele ja esta na outra metade
	local h, o = T["h" .. v], 3 - v
	local c = D.corpos[o]
	if not T.aberta or not h then return end
	h._ret = h._ret or {}
	local R = h._ret
	if R.corpo ~= c then
		if R.rotulo then vira(h, function() h:_remove_name_label(R.rotulo) end) R.rotulo = nil end
		R.corpo = c
		if c and alive(c) then vira(h, function() R.rotulo = h:_add_name_label({ name = D.par_de(o):name(), unit = c }) end) end
	end
end
function T.tira_parceiro(v)
	local h = T["h" .. v] local R = h and h._ret
	if not R then return end
	T.eco = true
	vira(h, function() if R.rotulo then h:_remove_name_label(R.rotulo) end end)
	T.eco = nil
	h._ret = nil
end
-- ---------- ESTADO DO JOGADOR 2 ----------
local CAIDO = { bleed_out = true, fatal = true, arrested = true, incapacitated = true }
function T.estado(e) -- o que os estados do jogo mostram e escondem, para a metade dele. "preso" = custodia
	local h = T.h2 if not T.aberta or not h then return end
	vira(h, function()
		local function mostra(n, v) if h:exists(n) then if v then h:show(n) else h:hide(n) end end end
		mostra(PlayerBase.PLAYER_INFO_HUD_PD2, true) mostra(PlayerBase.PLAYER_INFO_HUD_FULLSCREEN_PD2, true)
		mostra(PlayerBase.PLAYER_HUD, e == "standard" or e == "carry" or e == "bipod")
		mostra(PlayerBase.PLAYER_DOWNED_HUD, CAIDO[e] == true)
		mostra(PlayerBase.PLAYER_CUSTODY_HUD, e == "preso")
		local m = Idstring("guis/mask_off_hud")
		if (e == "mask_off" or e == "clean") and not h:exists(m) then h:load_hud(m, false, false, true, {}) h:script(m).mask_on_text:set_text(utf8.to_upper(managers.localization:text("hud_instruct_mask_on", { BTN_USE_ITEM = managers.localization:btn_macro("use_item") }))) end
		mostra(m, e == "mask_off")
		if e == "preso" then
			h:set_custody_can_be_trade_visible(false) h:set_custody_negotiating_visible(false) h:set_custody_trade_delay_visible(false) h:set_custody_timer_visibility(false)
			h:set_player_health({ current = 0, total = 100, no_hint = true }) h:set_player_armor({ current = 0, total = 100, max = 100, no_hint = true })
			h:remove_interact()
		end
	end)
end
function T.efeito(n, luz, dor, sombra) -- clarao, dor e queda, so na metade de quem sentiu
	local e = T.ws and T.ef and T.ef[n] if not e then return end
	for k, v in pairs({ luz = luz, dor = dor, sombra = sombra }) do local o = e[k] if v < 0.004 then if o:visible() then o:set_visible(false) end else o:set_visible(true) o:set_alpha(v) end end
end
function T.solta(n) local h = T["h" .. n] if T.aberta and h and h._hud_interaction then vira(h, function() h:remove_interact() h:hide_interaction_bar(false) end) end end
function T.pinta(t)
	if not T.aberta or not T.h2 then return end
	if T.q and t - T.q < 0.12 and t >= T.q then return end
	T.q = t
	for v = 1, 2 do local ok, e = pcall(function() T.parceiro(v) end) T.eco = nil if not ok then D.diz("parceiro " .. v .. ": " .. tostring(e)) end end
end
