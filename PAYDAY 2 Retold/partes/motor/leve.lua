dofile(ModPath .. "base.lua")
local M, L = MotorLeve, MotorLeve.L
local S = RequiredScript:lower()
local function troca(classe, nome, nova)
	local orig = classe and classe[nome] and Hooks:GetFunction(classe, nome)
	if type(orig) ~= "function" then log("[Motor Leve] funcao ausente: " .. nome) return end
	Hooks:OverrideFunction(classe, nome, nova(orig))
end

if S == "lib/managers/achievmentmanager" then
	-- O jogo percorre todas as conquistas com progresso a cada quadro, so para saber se uma barra mudou. Medido: 0,47 ms por quadro. Duas vezes por segundo basta.
	troca(AchievmentManager, "update", function(orig)
		local prox = 0
		return function(self, ...)
			if L.conquistas then
				local t = TimerManager:wall_running():time()
				if t < prox and prox - t < 1 then return end
				prox = t + 0.5
			end
			return orig(self, ...)
		end
	end)

elseif S == "lib/managers/enemymanager" then
	-- Fila da IA: para cada tarefa o jogo relia a lista desde o comeco e criava uma tabela nova. Aqui uma passada so, na mesma ordem e com o mesmo limite por segundo.
	troca(EnemyManager, "_update_queued_tasks", function(orig) return function(self, t, dt, ...)
		if not L.fila then return orig(self, t, dt, ...) end
		self._queue_buffer = self._queue_buffer + dt
		local tick, fila, urgente = self._tick_rate, self._queued_tasks, nil
		if tick <= self._queue_buffer then
			local i = 1
			while true do
				local x = fila[i]
				if not x then break end
				if t > x.t then
					self._queue_buffer = self._queue_buffer - tick
					self:_execute_queued_task(i) -- sai da lista: o proximo passa a ser o mesmo i
					if self._queue_buffer <= 0 then break end
				else
					if x.asap and not urgente then urgente = x end
					i = i + 1
				end
			end
		end
		if urgente and not self._queued_task_executed then
			for i, x in ipairs(fila) do if x == urgente then self._queue_buffer = self._queue_buffer - tick self:_execute_queued_task(i) break end end
		end
		self._queue_buffer = #fila == 0 and 0 or math.min(self._queue_buffer, tick * #fila)
		local d = self._delayed_clbks
		local x = d[#d]
		if x and t > x[2] then table.remove(d)[3]() end
	end end)

elseif S == "lib/units/beings/player/playerdamage" then
	-- A cada quadro o jogo refaz a conta das pericias duas vezes para saber se a vida ou o colete maximo mudou. Aqui, 10 vezes por segundo.
	-- So vale para a conferencia de rotina: dano e cura continuam conferindo na hora.
	local rotina, prox = 0, 0
	troca(PlayerDamage, "update", function(orig) return function(self, unit, t, dt, ...)
		if not L.vida then return orig(self, unit, t, dt, ...) end
		local pula = t < prox and prox - t < 1
		if not pula then prox = t + 0.1 end
		rotina = pula and 2 or 0
		orig(self, unit, t, dt, ...)
		rotina = 0
	end end)
	for _, n in ipairs({ "_check_update_max_health", "_check_update_max_armor" }) do
		troca(PlayerDamage, n, function(orig) return function(self, ...)
			if rotina > 0 then rotina = rotina - 1 return end -- as duas primeiras chamadas do update sao as de rotina
			return orig(self, ...)
		end end)
	end

elseif S == "lib/units/enemies/cop/copmovement" then
	-- Ritmo: o jogo ja poupa policial longe ou fora da vista, mas conta em QUADROS (a 30 FPS ele anda aos pulos e atira 3 vezes menos que a 105).
	-- Aqui conta em TEMPO, com o ritmo que se ve a 105 FPS para atirar, e o resto da conta tambem descansa.
	local ANDA = { [2] = 0.02, [3] = 0.03, [4] = 0.05 }
	local ATIRA = { [2] = 0.057, [3] = 0.086, [4] = 0.115 }
	troca(CopMovement, "update", function(orig) return function(self, unit, t, dt, ...)
		if L.ritmo and not self._pre_destroyed then
			local b = self._ext_base
			local a = self._active_actions
			local lod = b and b.lod_stage and b:lod_stage()
			-- so quem anda, atira ou esta parado; golpe, queda e ataque de cloaker seguem quadro a quadro
			if b and b.lod_stage and lod ~= 1 and not (a[1] and not a[1]._skipped_frames) then
				lod = lod or 4
				local ant = self.leve_t
				if ant and t >= ant and t - ant < ANDA[lod] and not self._force_head_upd then return end
				self.leve_t = t
				for i = 1, 4 do
					local x = a[i]
					if x and x._skipped_frames then
						if i == 3 and x._shoot_from_pos then
							local at = x.leve_t
							if not at or t < at or t - at >= ATIRA[lod] - 0.005 then x.leve_t = t x._skipped_frames = 99 else x._skipped_frames = -99 end
						else x._skipped_frames = 99 end
					end
				end
			end
		end
		return orig(self, unit, t, dt, ...)
	end end)

	-- Chao: andando, cada policial solta dois raios por vez para achar o piso. Visivel de longe, um basta; fora da vista, a malha de navegacao ja da a altura.
	local de, ate = Vector3(), Vector3()
	troca(CopMovement, "upd_ground_ray", function(orig) return function(self, pos, ...)
		local b = L.chao and pos and self._ext_base
		local lod = b and b.lod_stage and b:lod_stage()
		local tr = self._nav_tracker
		if not b or not b.lod_stage or lod == 1 or lod == 2 or not tr or tr:lost() then return orig(self, pos, ...) end
		local z = tr:field_z()
		if lod == 3 then
			mvector3.set(de, pos) mvector3.set_z(de, z + 100)
			mvector3.set(ate, pos) mvector3.set_z(ate, z - 140)
			local r = self._unit:raycast("ray", de, ate, "slot_mask", self._slotmask_gnd_ray, "ray_type", "walk")
			if not r then return orig(self, pos, ...) end
			z = math.lerp(r.position.z, self._m_pos.z, 0.5)
		end
		local f = self._fake_ray_data
		f.unit = false
		mvector3.set_static(f.position, pos.x, pos.y, z)
		self._gnd_ray = f
		self._action_common_data.gnd_ray = f
	end end)
end
