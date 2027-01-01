-- EFEITOS DE TELA E APARELHO DE CADA UM. Dor, clarao, queda e foco sao desenhados por metade: o jogador 2 tem o proprio "ambiente". E cada um le na tela os botoes do aparelho que tem na mao
local D = Retold.j2
if not D or D.liga_olhos then return end
local function vp_de(n)
	local u = D.unidade(n)
	if u and alive(u) then return u:camera():viewport() end
	if n == 2 then return D.espia and D.espia.vp end
	local e = game_state_machine and game_state_machine:current_state()
	return e and e._viewport or nil
end
D.vp_de = vp_de
function D.liga_olhos() -- uma vez por carregamento
	if D.olhos then return end
	D.olhos = true
	local V = managers.viewport
	local f = V.first_active_viewport
	V.first_active_viewport = function(self, ...) local v = D.pm and vp_de(D.vez) if v and v.camera and v:camera() then return v end return f(self, ...) end -- "a tela" e a metade de quem esta na vez
	local r = V._all_really_active -- o jogador 1 e sempre o primeiro da lista, mesmo voltando da custodia depois do outro
	V._all_really_active = function(self, ...)
		local l = r(self, ...)
		local v = D.pm and #l > 1 and vp_de(1)
		if v and l[1] ~= v then for i, x in ipairs(l) do if x == v then local q = {} q[1] = v for j, y in ipairs(l) do if j ~= i then q[#q + 1] = y end end return q end end end
		return l
	end
	local C = managers.controller
	local g = C.get_default_wrapper_type
	C.get_default_wrapper_type = function(self, ...)
		if D.menu_de and managers.menu and managers.menu:is_active() then local c = self._wrapper_class_map[D.menu_de] if c then return c.TYPE end end -- quem abriu o menu manda nele
		if D.pm and (D.vez == 2 or not (managers.menu and managers.menu:is_active())) then local t = D.tipo(D.vez) if t then return t end end
		return g(self, ...)
	end
	local cc = C.create_controller
	C.create_controller = function(self, nome, i, ...) if i == nil and D.menu_de and type(nome) == "string" and (nome == "dialog" or nome:find("^menu_input_")) then i = D.menu_de end return cc(self, nome, i, ...) end
	local M = managers.menu
	if M and M.is_pc_controller then local p = M.is_pc_controller M.is_pc_controller = function(self, ...) if D.pm and D.vez == 2 then return D.tipo(2) == "pc" end return p(self, ...) end end
end
function D.dialogo() local s = managers.system_menu if s and s.changed_controller_index and not s:is_active() then pcall(s.changed_controller_index, s) end end -- as perguntas "sim ou nao" tambem
function D.pausa(i) -- Esc, ou Start de qualquer controle. O menu passa a obedecer a quem apertou, senao ele abriria e nao poderia mexer
	if not managers.menu or managers.controller:get_default_wrapper_index() == i then return end -- o aparelho principal ja abre pelo proprio jogo
	if not managers.menu:is_active() then D.menu_de = i D.dialogo() end
	managers.menu:toggle_menu_state()
end
function D.tipo(n) -- "pc", "xb1", "ps4"
	local i = D.aparelho and D.aparelho[n]
	local c = i and managers.controller._wrapper_class_map[i]
	return c and c.TYPE
end
-- O material desses efeitos e um so para a tela inteira (medido: as duas metades devolvem o mesmo objeto). Entao, com a tela dividida, o original fica neutro e cada jogador guarda os proprios valores, desenhados na metade dele
local MEUS = { "set_health_effect_value", "set_last_life", "set_downed_value", "set_hurt_value", "set_buff_effect", "set_taser_value", "hit_feedback_front", "hit_feedback_back", "hit_feedback_right", "hit_feedback_left", "hit_feedback_up", "hit_feedback_down",
	"set_flashbang", "set_concussion_grenade", "set_flashbang_value", "set_concussion_value", "set_flashbang_multiplier", "set_concussion_multiplier" }
local ZERO = { "_hit_right", "_hit_left", "_hit_up", "_hit_down", "_hit_front", "_hit_back", "_hit_some", "_current_flashbang", "_current_flashbang_flash", "_current_concussion", "_downed_value", "_health_effect_value_diff" }
local function limpa(A) for _, k in ipairs(ZERO) do A[k] = 0 end A._health_effect_value, A._old_health_effect_value, A._last_life = 1, 1, false end
function D.abre_ambiente()
	local E = managers.environment_controller
	if D.amb_n or not E then return end
	D.amb_n = {}
	for n = 1, 2 do local A = setmetatable({}, { __index = E }) for _, k in ipairs({ "_flashbang_multiplier", "_flashbang_duration", "_concussion_multiplier", "_concussion_duration" }) do A[k] = E[k] or 1 end limpa(A) D.amb_n[n] = A end
	D.amb_n[1]._downed_value, D.amb_n[1]._health_effect_value, D.amb_n[1]._old_health_effect_value = E._downed_value or 0, E._health_effect_value or 1, E._health_effect_value or 1
	limpa(E)
	for _, k in ipairs(MEUS) do local o = E[k] if o then E[k] = function(self, ...) return o(D.amb_n[D.vez] or self, ...) end end end
end
function D.fecha_ambiente()
	local E = managers.environment_controller
	if not D.amb_n then return end
	for _, k in ipairs(MEUS) do rawset(E, k, nil) end
	local a = D.amb_n[1] D.amb_n = nil
	E._health_effect_value, E._old_health_effect_value, E._downed_value = a._health_effect_value, a._health_effect_value, a._downed_value
end
function D.anda_ambiente(t, dt)
	for n, A in ipairs(D.amb_n or {}) do
		-- os mesmos tempos do jogo
		local h = dt * 1.5 for _, k in ipairs({ "_hit_some", "_hit_right", "_hit_left", "_hit_up", "_hit_down", "_hit_front", "_hit_back" }) do A[k] = math.max(0, A[k] - h) end
		local fb, ff, cc = 0, 0, 0
		if A._current_flashbang > 0 then
			A._current_flashbang = math.max(A._current_flashbang - dt * 0.08 * A._flashbang_multiplier * A._flashbang_duration, 0) fb = math.min(A._current_flashbang, 1)
			A._current_flashbang_flash = math.max(A._current_flashbang_flash - dt * 0.9, 0) ff = math.min(A._current_flashbang_flash, 1)
		end
		if A._current_concussion > 0 then A._current_concussion = math.max(A._current_concussion - dt * 0.08 * A._concussion_multiplier * A._concussion_duration, 0) cc = math.min(A._current_concussion, 1) end
		local v = A._health_effect_value
		local caiu = math.clamp((A._old_health_effect_value - v) * 4, 0, 1) A._old_health_effect_value = v
		A._health_effect_value_diff = math.max(math.max(caiu, A._health_effect_value_diff) - dt * 0.5, 0)
		local luz = math.clamp(math.pow(fb, 16) + ff + fb * 0.3 + math.pow(cc, 0.4) * 0.35, 0, 1)
		local dor = math.clamp(A._health_effect_value_diff * 0.1 + A._hit_some * 0.05 + math.max(0, 0.35 - v) * 0.2, 0, 0.15)
		D.tela.efeito(n, luz, dor, math.clamp(A._downed_value / 100, 0, 1) * 0.35)
	end
end
-- o controle do jogador 2 caiu no meio do heist: avisa e pausa, em vez de deixar ele parado apanhando
function D.vigia_controle(t)
	if D.teste or not D.aparelho or (D.t_vig and t - D.t_vig < 1 and t >= D.t_vig) then return end
	D.t_vig = t
	for n = 1, 2 do
		local i = D.aparelho[n]
		local q = i and managers.controller._wrapper_to_controller_list[i]
		local c = q and q[1] and Input:controller(q[1])
		if c and D.tipo(n) ~= "pc" and i ~= managers.controller:get_default_wrapper_index() then -- o principal o jogo ja avisa
			local ok = c:connected()
			if not ok and not D.caiu then
				D.caiu = n
				if not managers.menu:is_active() then managers.menu:toggle_menu_state() end
				managers.system_menu:show({ title = D.L("Controle do jogador ", "Player ") .. n .. D.L("", "'s controller"), text = D.L("O controle desligou. Ligue de novo e continue.", "The controller disconnected. Reconnect it and carry on."), id = "retold_controle", button_list = { { text = managers.localization:text("dialog_ok") } } })
			elseif ok and D.caiu == n then D.caiu = nil end
		end
	end
end
