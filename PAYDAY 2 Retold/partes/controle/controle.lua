dofile(ModPath .. "base.lua")
local M = ControlePro
local S = RequiredScript:lower()

if S == "lib/managers/localizationmanager" then
	-- O jogo mostra os icones do Xbox para qualquer controle. No PlayStation, escreve o nome do botao.
	local PS = { a = "[CRUZ]", b = "[BOLA]", x = "[QUADRADO]", y = "[TRIANGULO]", back = "[SHARE]", start = "[OPTIONS]", left_shoulder = "[L1]", right_shoulder = "[R1]", left_trigger = "[L2]", right_trigger = "[R2]", left_thumb = "[L3]", right_thumb = "[R3]" }
	local NOMES = { cross = "a", circle = "b", square = "x", triangle = "y", select = "back", start = "start", share = "back", options = "start", l1_trigger = "left_shoulder", r1_trigger = "right_shoulder", l2_trigger = "left_trigger", r2_trigger = "right_trigger" }
	local function quer_ps(tipo) local b = M.cfg.botoes return M:ativo() and (b == 3 or b == 1 and tipo == "ps4") end
	local o = LocalizationManager.key_to_btn_text
	function LocalizationManager:key_to_btn_text(key, maiuscula, tipo, ...)
		tipo = tipo or managers.controller:get_default_wrapper_type()
		if tipo ~= "pc" and key and quer_ps(tipo) then local r = PS[NOMES[tostring(key)] or tostring(key)] if r then return r end end
		return o(self, key, maiuscula, tipo, ...)
	end
	-- Textos do menu usam macros fixas (BTN_ACCEPT...). Troca o simbolo do Xbox pelo nome na hora de escrever.
	local glifo = { [57344] = "a", [57345] = "b", [57346] = "x", [57347] = "y", [57348] = "back", [57349] = "start", [57352] = "left_shoulder", [57353] = "right_shoulder", [57354] = "left_trigger", [57355] = "right_trigger", [57356] = "left_thumb", [57357] = "right_thumb" }
	local t = LocalizationManager.text
	function LocalizationManager:text(...)
		local r = t(self, ...)
		if type(r) == "string" and r:find("\238\128", 1, true) and managers.controller and quer_ps(managers.controller:get_default_wrapper_type()) then
			r = r:gsub("\238\128([\128-\191])", function(c) local k = glifo[57344 + c:byte() - 128] return k and PS[k] or nil end)
		end
		return r
	end

elseif S == "lib/units/cameras/fpcameraplayerbase" then
	local ORIG = FPCameraPlayerBase._gamepad_look_function_ctl
	local ESTADO = { standard = true, carry = true, bipod = true, player_turret = true }
	local v = Vector3()
	local mult = Vector3()
	local function volta180(a) a = (a + 180) % 360 - 180 return a end

	-- Zona morta redonda com escala: mexer pouco ja responde, e a borda do analogico vale 100%
	function M:entrada(x, y)
		local n = math.sqrt(x * x + y * y)
		local z = self.cfg.zona / 100
		if n <= z then return 0, 0, 0 end
		local m = math.min(1, (n - z) / (0.97 - z)) ^ self.CURVAS[self.cfg.curva]
		return x / n * m, y / n * m, math.min(1, n)
	end
	-- Alvo da ajuda: o mesmo que o jogo escolheria (inclui a checagem de parede), procurado 20 vezes por segundo
	function M:procura(cam, t)
		if self.pt and t >= self.pt and t - self.pt < 0.05 then return end
		self.pt = t
		local pl = cam._parent_unit
		local arma, est = pl:inventory():equipped_unit(), pl:movement():current_state()
		local r = arma and est and est.get_fire_weapon_position and arma:base():get_aim_assist(est:get_fire_weapon_position(), est:get_fire_weapon_direction(), nil, true)
		local u = r and r.unit
		if u ~= self.alvo then self.alvo, self.ang = u, nil end
	end
	-- Freio perto do alvo e giro que acompanha o movimento dele. So com o jogador mexendo em algum analogico; nunca procura a cabeca.
	function M:ajuda(cam, dt, mexe)
		local u = self.alvo
		if not u or not alive(u) or not u:movement() or not u:movement().m_com or u:character_damage():dead() then self.alvo, self.ang = nil, nil return 1, 0, 0 end
		mvector3.set(v, u:movement():m_com())
		mvector3.subtract(v, cam._parent_unit:camera():position())
		local d = mvector3.normalize(v)
		local p = v:to_polar()
		local pr = cam._camera_properties
		local ex, ey = volta180(p.spin - pr.spin), p.pitch - pr.pitch
		local cone = math.max(1.6, math.min(6, math.deg(math.atan(70 / math.max(1, d)))) * 1.3)
		local f = math.max(0, 1 - math.sqrt(ex * ex + ey * ey) / cone) * self.cfg.ajuda / 100
		local ang, gx, gy = self.ang, 0, 0
		if ang and dt > 0 and dt < 0.1 and mexe and f > 0 then
			local dx, dy = volta180(p.spin - ang[1]), p.pitch - ang[2]
			if math.abs(dx) < 6 and math.abs(dy) < 6 then gx, gy = dx * 0.6 * f, dy * 0.35 * f end
		end
		self.ang = self.ang or {}
		self.ang[1], self.ang[2] = p.spin, p.pitch
		return 1 - 0.5 * f, gx, gy
	end

	function M:olha(cam, stick_mult, dt, cru)
		local tw = cam._tweak_data
		local st = managers.player:current_state()
		local est = cam._parent_unit:movement():current_state()
		local x, y, forca = self:entrada(cru.x, cru.y)
		mvector3.set(mult, stick_mult)
		local faixa = (tweak_data.player.camera.MAX_SENSITIVITY - tweak_data.player.camera.MIN_SENSITIVITY) * 0.5
		if mult.x - 1 > 0.001 then mvector3.set_x(mult, 1 + 1.6 * (mult.x - 1) / faixa) end
		if mult.y - 1 > 0.001 then mvector3.set_y(mult, 1 + 1.6 * (mult.y - 1) / faixa) end
		local mira = est and est.in_steelsight and est:in_steelsight()
		local vx, vy
		if mira then
			vx = tw.look_speed_steel_sight * self.cfg.mirando / 100
			-- com luneta, a mesma forca no dedo anda a mesma distancia NA TELA
			if self.cfg.zoom then vx = vx * math.max(0.2, math.min(1.15, (cam._fov and cam._fov.fov or 55) / 55)) end
			vy, self.carga = vx, 0
		else
			vx = tw.look_speed_standard * self.cfg.geral / 100
			vy = vx
			-- giro rapido com o analogico na borda. No jogo ele some quando voce vira na diagonal; aqui depende so do quanto e para o lado
			if self.cfg.giro then
				local lado = math.max(0, (math.abs(cru.x) - 0.6) / 0.4)
				self.carga = forca > 0.93 and lado > 0 and math.min(1, (self.carga or 0) + dt / 0.22) or math.max(0, (self.carga or 0) - dt / 0.08)
				vx = vx + (tw.look_speed_fast - tw.look_speed_standard) * self.cfg.geral / 100 * self.carga * self.carga * math.min(1, lado)
			end
		end
		local freio, gx, gy = 1, 0, 0
		if self.cfg.ajuda > 0 and ESTADO[st] and managers.user:get_setting("sticky_aim") then
			local anda = est and est._stick_move
			self:procura(cam, TimerManager:game():time())
			freio, gx, gy = self:ajuda(cam, dt, forca > 0 or anda and math.abs(anda.x) > 0.15)
		else self.alvo, self.ang = nil, nil end
		return x * dt * vx * mult.x * freio - gx, y * dt * vy * mult.y * freio + gy
	end

	function FPCameraPlayerBase:_gamepad_look_function_ctl(stick, stick_mult, dt, cru, ...)
		if not M:ativo() then return ORIG(self, stick, stick_mult, dt, cru, ...) end
		local ok, a, b = pcall(M.olha, M, self, stick_mult, dt, cru)
		if ok then return a, b end
		M.erros = M.erros + 1
		log("[Controle Pro] " .. tostring(a))
		return ORIG(self, stick, stick_mult, dt, cru, ...)
	end
	-- A ajuda antiga (puxao so para os lados) sai de cena quando esta e usada
	local U = FPCameraPlayerBase._update_aim_assist_sticky
	function FPCameraPlayerBase:_update_aim_assist_sticky(...) if M:ativo() then return end return U(self, ...) end
end
