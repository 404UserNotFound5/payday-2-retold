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

elseif S == "lib/managers/menu/menuinput" then
	-- MENUS: o jogo le os dois eixos do analogico em separado, e um empurrao meio torto mandava "lado" e "baixo" no mesmo quadro.
	-- Aqui vale uma direcao por vez: a mais forte. Para trocar sem soltar o analogico, a outra precisa passar bem dela.
	local EIXO = MenuInput.menu_axis_move
	function MenuInput:menu_axis_move(...)
		local m = EIXO(self, ...)
		if not M:ativo() or not m then return m end
		local x, y = math.abs(m.x), math.abs(m.y)
		if math.max(x, y) < 0.4 then self._cp_eixo = nil return m end
		local e = self._cp_eixo
		if not e then if math.max(x, y) > (self._move_axis_limit or 0.5) then e = x > y and "x" or "y" end
		elseif e == "x" and y > x * 1.4 then e = "y"
		elseif e == "y" and x > y * 1.4 then e = "x" end
		self._cp_eixo = e
		return { x = e == "x" and m.x or 0, y = e == "y" and m.y or 0 }
	end

elseif S == "lib/units/cameras/fpcameraplayerbase" then
	local ORIG = FPCameraPlayerBase._gamepad_look_function_ctl
	local ESTADO = { standard = true, carry = true, bipod = true, player_turret = true }
	local v = Vector3()
	local mult = Vector3()
	local function volta180(a) a = (a + 180) % 360 - 180 return a end
	local function passo(a, b, d) if a < b then return math.min(b, a + d) end return math.max(b, a - d) end
	local function suave(p) p = math.max(0, math.min(1, p)) return p * p * (3 - 2 * p) end
	-- Quanto o zoom encolhe a mira: a mesma forca no dedo anda a mesma distancia NA TELA (o "visuomotor gain" que o Rainbow Six adotou)
	local function meia(f) return math.tan(math.rad(f / 2)) end
	if math.tan(45) > 0.99 and math.tan(45) < 1.01 then meia = function(f) return math.tan(f / 2) end end -- no jogo a trigonometria e em graus
	function M:na_tela(cam)
		return meia(cam._fov and cam._fov.fov or 55) / meia(self.fov_livre or 75)
	end

	-- Zona morta redonda com escala: mexer pouco ja responde, e a borda do analogico vale 100%
	function M:entrada(x, y)
		local n = math.sqrt(x * x + y * y)
		local z = self.cfg.zona / 100
		if n <= z then return 0, 0, 0 end
		local m = self.CURVAS[self.cfg.curva](math.min(1, (n - z) / (0.95 - z))) -- 0.95: analogico gasto nao chega a 1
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
	function M:ajuda(cam, dt, mexe, x, y, forca)
		local u = self.alvo
		if not u or not alive(u) or not u:movement() or not u:movement().m_com or u:character_damage():dead() then self.alvo, self.ang = nil, nil self.preso = passo(self.preso or 0, 0, dt / 0.12) return 1 - 0.35 * self.preso, 0, 0 end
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
		-- O freio entra e sai aos poucos, some quando voce empurra forte e cede quando voce puxa para longe do alvo: ele ajuda a parar, nunca segura
		local q = f * (1 - suave(((forca or 0) - 0.5) / 0.4))
		if (x or 0) * -ex + (y or 0) * ey < 0 then q = q * 0.35 end
		self.preso = passo(self.preso or 0, q, dt / 0.12)
		return 1 - 0.35 * self.preso, gx, gy
	end

	function M:olha(cam, stick_mult, dt, cru)
		local tw = cam._tweak_data
		local st = managers.player:current_state()
		local est = cam._parent_unit:movement():current_state()
		local x, y, forca = self:entrada(cru.x, cru.y)
		local n = math.sqrt(cru.x * cru.x + cru.y * cru.y)
		mvector3.set(mult, stick_mult)
		local faixa = (tweak_data.player.camera.MAX_SENSITIVITY - tweak_data.player.camera.MIN_SENSITIVITY) * 0.5
		if mult.x - 1 > 0.001 then mvector3.set_x(mult, 1 + 1.6 * (mult.x - 1) / faixa) end
		if mult.y - 1 > 0.001 then mvector3.set_y(mult, 1 + 1.6 * (mult.y - 1) / faixa) end
		-- mirar troca de velocidade aos poucos (0,15 s), junto com a arma subindo, e nao num quadro so
		local mira = est and est.in_steelsight and est:in_steelsight()
		self.mirada = passo(self.mirada or 0, mira and 1 or 0, dt / 0.15)
		if self.mirada == 0 and cam._fov then self.fov_livre = cam._fov.fov end -- o campo de visao de verdade, ja com a opcao do jogador
		-- 1,25: com a zona morta e a curva, os 110 graus/s do jogo ficavam mais lentos que a mira original no meio do curso (medido no motor, 29/12/2026)
		local cheia = tw.look_speed_standard * 1.25
		local livre, visada = cheia * self.cfg.geral / 100, cheia * self.cfg.mirando / 100
		if self.cfg.zoom then visada = visada * math.max(0.15, math.min(1, self:na_tela(cam))) else visada = visada * 0.68 end
		local base = livre + (visada - livre) * self.mirada
		-- giro da borda: comeca em 75% do analogico e cresce junto com ele, sem degrau. Sobe em 0,2 s e solta em 0,1 s
		local vx, vy = base, base
		if self.cfg.giro then
			local alvo = suave((forca - 0.75) / 0.22)
			self.carga = passo(self.carga or 0, alvo, dt / (alvo > (self.carga or 0) and 0.2 or 0.1))
			local lado = n > 0 and math.abs(cru.x) / n or 0
			local extra = self.carga * ((tw.look_speed_fast - cheia) * self.cfg.geral / 100 * (1 - self.mirada) + visada * 0.3 * self.mirada)
			vx, vy = vx + extra * lado * lado, vy + extra * 0.3 * (1 - lado * lado) -- para cima e para baixo quase nao acelera
		else self.carga = 0 end
		local freio, gx, gy = 1, 0, 0
		if self.cfg.ajuda > 0 and ESTADO[st] and managers.user:get_setting("sticky_aim") then
			local anda = est and est._stick_move
			self:procura(cam, TimerManager:game():time())
			freio, gx, gy = self:ajuda(cam, dt, forca > 0 or anda and math.abs(anda.x) > 0.15, x, y, forca)
		else self.alvo, self.ang, self.preso = nil, nil, 0 end
		return x * dt * vx * mult.x * freio - gx, y * dt * vy * mult.y * freio + gy
	end

	M.POR_CAMERA = { "pt", "alvo", "ang", "preso", "mirada", "carga", "fov_livre" }
	function FPCameraPlayerBase:_gamepad_look_function_ctl(stick, stick_mult, dt, cru, ...)
		if not M:ativo() then return ORIG(self, stick, stick_mult, dt, cru, ...) end
		-- cada camera guarda o proprio estado: com dois jogadores no mesmo PC, o giro, a mirada e o alvo de um nao passam para o outro
		if M.cam ~= self then
			if M.cam then local g = {} for _, k in ipairs(M.POR_CAMERA) do g[k] = M[k] end M.cam._cp = g end
			local g = self._cp
			if g or M.cam then g = g or {} for _, k in ipairs(M.POR_CAMERA) do M[k] = g[k] end end
			M.cam = self
		end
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
