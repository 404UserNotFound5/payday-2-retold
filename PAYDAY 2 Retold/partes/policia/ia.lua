dofile(ModPath .. "base.lua")
local M = IATatica
local S = RequiredScript:lower()

-- Troca uma funcao do jogo mantendo os ganchos de outros mods.
local function troca(classe, nome, nova)
	local orig = classe and classe[nome] and Hooks:GetFunction(classe, nome)
	if type(orig) ~= "function" then log("[IA Tatica] funcao ausente: " .. nome) M.ausentes = (M.ausentes or "") .. nome .. " " return end
	Hooks:OverrideFunction(classe, nome, nova(orig))
end

if S == "lib/setups/gamesetup" then
	Hooks:PostHook(GameSetup, "update", "IATatica_quadro", function()
		M:tenta("quadro", function()
			if (M.erros.quadro or 0) >= 3 then return end
			local t = M:agora()
			if not M.t0 or t < M.t0 then M.t0 = t M.erros = {} M.cont = {} M.abates = {} M.vagas = {} M.miram = {} M.vt = nil M.perdas = {} M.visto = nil M.tiro_t = nil M.pauta = nil M:nova_central() M:nova_invasao() M:nova_rota() M.em_assalto = false M.num = 0 M.rel = nil end
			local gs = managers.groupai and managers.groupai:state()
			if gs and gs._groups and Network:is_server() then
				if (M.erros.relatorio or 0) < 3 then M:tenta("relatorio", M.vira_assalto, M, gs) end
				if t >= (M.tav or 0) or M.tav - t > 5 then M.tav = t + 1 M:tenta("aprender", M.avalia, M, gs._groups) end
			end
			if M.azuis and M.azuis[1] and (M.erros.pintura or 0) < 3 then M:tenta("pintura", M.cuida_azuis, M, t) end
			if M.luzes and M.luzes[1] and t >= (M.luz_t or 0) then M.luz_t = t + 0.3 pcall(M.apaga, M) end
			if gs and gs._groups and M:ativo("pool") and (t >= (M.pool_t or 0) or M.pool_t - t > 5) then M.pool_t = t + 1 M:tenta("pool", M.prepara_pool, M) M:tenta("sala", M.chama_sala, M, t) M:tenta("pool", M.mede_vista, M, gs) if M:ativo("gas") then M:tenta("gas", M.gas, M, gs) end end
			if gs and gs._groups and M.cfg.ligado and M.cfg.voz and (M.erros.voz or 0) < 3 and M:vale() and (t >= (M.rad_t or 0) or M.rad_t - t > 5) then M.rad_t = t + 1 M:tenta("voz", M.prepara_som, M) M:tenta("voz", M.radio_perto, M, gs) end
			if gs and gs._groups and M.cacadores and M.cacadores[1] and M:ativo("fogo") and (t >= (M.caca_t or 0) or M.caca_t - t > 5) then M.caca_t = t + 0.5 M:tenta("fogo", M.caca, M, gs) end
			if gs and gs._groups and M:ativo("agua") and (t >= (M.agua_t or 0) or M.agua_t - t > 5) then M.agua_t = t + 0.5 M:tenta("agua", M.escorre, M, gs) end
			if (M.erros.central or 0) < 3 then M:tenta("central", M.ronda, M) end
			if M.cfg.ligado and M.cfg.lideres and (M.erros.lideres or 0) < 3 then M:tenta("lideres", M.esq_passo, M, gs, t) end
			if gs and gs._groups and M:ativo("perfil") then M:tenta("perfil", M.fichas, M, gs) end
			if gs and gs._groups and M:ativo("medico") and (t >= (M.med_t or 0) or M.med_t - t > 5) then M.med_t = t + 1 M:tenta("medico", M.medicos, M, gs) end
			if gs and gs._groups and M:ativo("sabota") then M:tenta("sabota", M.sabota, M, gs, t) end
			if gs and gs._groups and Network:is_server() and (t >= (M.rede_t or 0) or M.rede_t - t > 5) then M.rede_t = t + 0.5 M:tenta("rede", M.rede_time, M, gs) end
			if gs and gs._groups and M:ativo("gensec") then M:tenta("gensec", M.gensec_passo, M, gs, t) end
			if gs and gs._groups and Retold and Retold.seq then M:tenta("disputa", M.abre_ficha, M, gs) M:tenta("disputa", M.cerco_fuga, M, gs, t) M:tenta("disputa", M.guarda_jeito, M) end
			if gs and gs._groups and M:ativo("estilo") then M:tenta("estilo", M.estilos, M, gs) end
			if M.combo and M.combo ~= M.combo_dito and M:ativo("combo") then
				M.combo_dito = M.combo
				M:conta("combos")
				M:tenta("combo", function() for _, c in pairs(gs._police or {}) do if alive(c.unit) and c.group and not c.unit:sound():speaking(gs._t) then gs:chk_say_enemy_chatter(c.unit, c.m_pos, "incomming_spooc") break end end end)
			end
			if (M.erros.letreiro or 0) < 3 then M:tenta("letreiro", M.desenha, M) end
			if (M.erros.faixa or 0) < 3 then M:tenta("faixa", M.faixa_passo, M, t) end
			if not M.reg_esq and Message and managers.player and managers.player.register_message then
				M.reg_esq = true
				pcall(function() managers.player:register_message(Message.OnPlayerDodge, "IATatica_esquiva", function() M.esquivou = true end) end)
			end
			local kb = Input:keyboard()
			if kb and not M.LIMPA and kb:pressed(Idstring("f9")) then M.cfg.letreiros = not M.cfg.letreiros M.ld = nil M:salva() end
			if kb and kb:pressed(Idstring("f8")) then
				M.cfg.ligado = not M.cfg.ligado
				M:salva()
				M:aviso(M.cfg.ligado and "IA Tatica LIGADA" or "IA Tatica DESLIGADA: policia original", 3)
				if MedidorIA then MedidorIA:grava("iat", { chave = M.cfg.ligado and 1 or 0 }) end
			end
			if t < (M.tm or 0) and M.tm - t < 20 then return end
			M.tm = t + 10
			if MedidorIA and MedidorIA.arq then
				local c = {}
				for k, v in pairs(M.cont) do c[k] = v end
				local r, n = M:ritmo()
				MedidorIA:grava("iat", { cfg = M.cfg, vale = M:vale() and 1 or 0, cont = c, abates60 = n, ausentes = M.ausentes, central = M:resumo() })
			end
			if not M.avisou and managers.player:player_unit() then
				M.avisou = true
				if M.LIMPA then -- a copia limpa entra calada
				elseif not M:vale() then M:aviso("IA Tatica: inativa nesta partida", 5)
				elseif M.cfg.ligado then local n = 0 for _, p in ipairs(M.partes) do if M.cfg[p] then n = n + 1 end end M:aviso("IA Tatica " .. M.versao .. ": " .. n .. " de " .. #M.partes .. " partes" .. ", nivel " .. M.nomes_nivel[M.cfg.nivel] .. "  |  F8 desliga", 6) end
			end
		end)
	end)

elseif S == "lib/managers/enemymanager" then
	-- PARTE 1, fila: o jogo faz no maximo 60 tarefas de IA por segundo e vive no limite. Triplica o limite.
	Hooks:PreHook(EnemyManager, "_update_queued_tasks", "IATatica_fila", function(self)
		local base = tweak_data.group_ai.ai_tick_rate
		self._tick_rate = M:ativo("fila") and base / 3 or base
	end)
	Hooks:PostHook(EnemyManager, "on_enemy_died", "IATatica_abate", function(_, morto, info)
		if M.E and alive(morto) then M.E.mortes[#M.E.mortes + 1] = M:agora() M:tenta("lideres", M.esq_morreu, M, morto, info and info.attacker_unit) end
		M:tenta("abates", function() -- bots tambem contam: se um deles mata escudo de frente, quem viu o bot avisa
			local a = info and info.attacker_unit
			local gs = managers.groupai:state()
			if a and alive(a) and a ~= managers.player:player_unit() and alive(morto) and gs._criminals and gs._criminals[a:key()] and (morto:base()._tweak_table or ""):find("shield") and info.variant == "bullet" then
				local d = a:movement():m_pos() - morto:movement():m_pos()
				mvector3.normalize(d)
				if mvector3.dot(morto:movement():m_fwd(), d) > 0.5 then M:observa("fura", 1, a) M:conta("escudo_furado_bot") end
			end
		end)
		if info and info.attacker_unit and alive(info.attacker_unit) and M:ativo("estilo") then M:tenta("estilo", M.estilo_abate, M, managers.groupai:state(), info.attacker_unit) end
		if info and info.attacker_unit and alive(info.attacker_unit) and alive(morto) and M:ativo("perfil") then M:tenta("perfil", M.anota_abate, M, managers.groupai:state(), info.attacker_unit, morto, info) end
		if info and info.attacker_unit and alive(info.attacker_unit) and alive(morto) then M:tenta("premio", M.dozer_caiu, M, managers.groupai:state(), morto, info.attacker_unit) end
		M:tenta("abates", function() if info and info.attacker_unit and info.attacker_unit == managers.player:player_unit() then M.abates[#M.abates + 1] = M:agora() M.abate_t = M:agora() if (M.erros.central or 0) < 3 and alive(info.weapon_unit) then
				local b = info.weapon_unit:base()
				M:viu_arma(b, 1.5, alive(morto) and mvector3.distance(morto:movement():m_pos(), info.attacker_unit:movement():m_pos()) / 100 or nil)
				if alive(morto) then
					M:observa("dist", mvector3.distance(morto:movement():m_pos(), info.attacker_unit:movement():m_pos()) / 100)
					if (morto:base()._tweak_table or ""):find("shield") and b.can_shoot_through_shield and b._fire_mode_data and b:can_shoot_through_shield() then M.C.fura_meu = true M:observa("fura", 1.5) end
				end
				local t = M:agora()
				if M.abate_ant and t - M.abate_ant < 0.08 and t >= M.abate_ant then M:observa("graze", 1) end
				M.abate_ant = t
			end end end)
	end)
	-- PARTE 44, medico: guarda a cura para quem vale mais
	troca(EnemyManager, "get_nearby_medic", function(orig) return function(self, quem, ...)
		local m = orig(self, quem, ...)
		if m and M:ativo("medico") and Network:is_server() and M:tenta("medico", M.triagem, M, m, quem) then M:conta("cura_guardada") return end
		return m
	end end)
	Hooks:PostHook(EnemyManager, "on_enemy_registered", "IATatica_enviado", function(_, u)
		M:tenta("rede", M.rede_nasce, M, u)
		M:tenta("abates", function() local k = M:especie(u:base()._tweak_table) M.C.enviados[k] = (M.C.enviados[k] or 0) + 1 end)
	end)

elseif S == "lib/managers/group_ai_states/groupaistatebesiege" then
	local B = GroupAIStateBesiege
	troca(B, "sync_cs_grenade", function(orig) return function(self, ...) -- 1.1.1: no cliente, garante o gas antes de criar
		if not Network:is_server() then pcall(function() M:garante(Idstring(M.GAS), "gas") end) end
		return orig(self, ...)
	end end)

	-- PARTE 2, grupos: o jogo so da ordem nova quando o ULTIMO policial chega. Libera com 60% (muda com o nivel).
	-- Se o alvo esta em outro andar, exige 80%, para subirem juntos.
	local function alvo_perto(self, a)
		if next(a.criminal.units) then return a end
		for _, v in pairs(a.neighbours) do if next(v.criminal.units) then return v end end
	end
	local function outro_andar(self, g)
		local a = g.objective.area and alvo_perto(self, g.objective.area)
		return a and math.abs(a.pos.z - g.objective.area.pos.z) > 200 or false
	end
	local function destrava(self)
		local t = self._t
		for _, g in pairs(self._groups) do
			local o = g.objective
			if g.has_spawned and o and o.type == "assault_area" and o.moving_out then
				if g.iat_obj ~= o then g.iat_obj = o g.iat_ini = t end
				local n, la = 0, 0
				for _, u in pairs(g.units) do
					local b = u.unit:brain():objective()
					if b and b.grp_objective == o then n = n + 1 if b.in_place then la = la + 1 end end
				end
				local passou = t - g.iat_ini
				local nv = M:nv()
				local sobe = outro_andar(self, g)
				if passou > 1 and not g.iat_cerebro and M:ativo("chegada") and M:tenta("chegada", M.longe_de_todos, M, self, o.area.pos, 4000) then -- PARTE 51: a primeira ordem sai agora, sem esperar a volta do comando
					o.moving_out = nil g.in_place_t = t la = 0
					local fase = self._task_data.assault.active and self._task_data.assault.phase
					if (fase == "build" or fase == "sustain") and t - (g.iat_saiu or -99) > 6 and not g.iat_guarda then g.iat_saiu = t M:conta("saiu_logo") self:_set_assault_objective_to_group(g, fase) end
				end
				if n > 1 and la > 0 and la < n and (passou > nv.calma and la >= n * (sobe and 0.8 or nv.quorum) or passou > 25) then
					o.moving_out = nil
					o.moving_in = nil
					g.in_place_t = t
					M:conta(sobe and "subidas_juntas" or "destravados")
				end
			end
		end
	end
	local function tem(g, nome) for _, u in pairs(g.units) do if alive(u.unit) and (u.unit:base()._tweak_table or ""):find(nome) then return true end end return false end
	-- PARTES 13 e 17: lider que cai deixa o grupo sem comando; grupo que perdeu mais da metade volta e se junta a outro.
	local PAUSA_LIDER = { 5, 3.5, 0 }
	local function acompanha(self)
		local t = self._t
		for _, g in pairs(self._groups) do
			local o = g.objective
			if g.has_spawned and not g.iat_cerebro and o and o.type == "assault_area" and (g.size or 0) > 0 then
				g.iat_max = math.max(g.iat_max or 0, g.size)
				if g.iat_lider and not g.units[g.iat_lider] and g.size >= 2 and not o.moving_in and PAUSA_LIDER[M:nivel()] > 0 and M:ativo("moral") then g.iat_hesita = t + PAUSA_LIDER[M:nivel()] M:conta("lider_caiu") end
				-- PARTE 39: sem lider no meio da invasao, recua uma vez, em qualquer nivel
				local solto = M:ativo("semlider") and g.iat_lider and not g.units[g.iat_lider] and g.size >= 2 and o.moving_in and o.pushed and not g.iat_recuou and g.iat_entrada and not tem(g, "tank") and not M:brecha(g.iat_para)
				g.iat_lider = self._determine_group_leader(g.units)
				if solto or M:ativo("recuar") and M:nivel() < 3 and not g.iat_recuou and o.moving_in and o.pushed and g.iat_max >= 3 and g.size <= g.iat_max * 0.4 and g.iat_entrada and not tem(g, "tank") and not M:brecha(g.iat_para) then
					local a = g.iat_entrada
					if a == o.area or a.pos.z - o.area.pos.z > 150 or next(a.criminal.units) then -- entrou caindo do teto: nao da para voltar, procura um vizinho no mesmo piso
						a = nil
						for _, v in pairs(o.area.neighbours) do if math.abs(v.pos.z - o.area.pos.z) < 150 and not next(v.criminal.units) and self:is_area_safe(v) then a = v break end end
					end
					if a and not next(a.criminal.units) and self:is_area_safe(a) then
						g.iat_recuou = true
						if solto then g.iat_hesita = t + 5 M:conta("sem_lider") end
						g.is_chasing = nil
						self:_set_objective_to_enemy_group(g, { attitude = "avoid", pose = "crouch", stance = "hos", type = "assault_area", area = a, iat_fixo = true, coarse_path = { { a.pos_nav_seg, mvector3.copy(a.pos) } } })
						if M:ativo("moral") then self:_voice_delay_assault(g) end
						M:conta("recuos")
					end
				end
			end
		end
	end
	-- PARTE 15, alvo novo: voce parou no mesmo lugar por 50 s, entao um grupo vai atras de refens ou bolsas.
	local function outro_alvo(self)
		local t, fase = self._t, self._task_data.assault.phase
		local u = managers.player:player_unit()
		local reg = u and alive(u) and self._criminals[u:key()]
		if not reg or not reg.area then return end
		if M.parado_em ~= reg.area or not M.parado_t or M.parado_t > t then M.parado_em, M.parado_t = reg.area, t end
		local indo
		for _, g in pairs(self._groups) do if g.iat_roubo then
			if t - g.iat_roubo > 60 or fase == "fade" then
				g.iat_roubo = nil
				M.prox_roubo = t + 45
				if g.objective and g.objective.type == "recon_area" then self:_set_objective_to_enemy_group(g, { attitude = "avoid", pose = "crouch", stance = "hos", type = "assault_area", area = g.objective.area, iat_fixo = true }) end
			else indo = true end
		end end
		if M.roubando and not indo then M.roubando = false if fase == "build" or fase == "sustain" then self:_set_rescue_state(false) end end
		if indo or t - M.parado_t < 50 or t < (M.prox_roubo or 0) and M.prox_roubo - t < 60 or fase ~= "build" and fase ~= "sustain" then return end
		M.prox_roubo = t + 45
		local alvo
		for _, a in pairs(self._area_data or {}) do if (a.hostages and next(a.hostages) or a.loot and next(a.loot)) and a ~= reg.area and not next(a.criminal.units) and self:is_area_safe(a) then alvo = a break end end
		if not alvo then return end
		local melhor, dist
		for _, g in pairs(self._groups) do local o = g.objective
			if g.has_spawned and o and o.type == "assault_area" and not o.moving_in and not o.pushed and o.area and (g.size or 0) >= 2 and not g.iat_sela and not tem(g, "tank") then local d = mvector3.distance(o.area.pos, alvo.pos) if not dist or d < dist then melhor, dist = g, d end end
		end
		if not melhor then return end
		melhor.iat_roubo = t
		M.roubando = true
		self:_set_objective_to_enemy_group(melhor, { attitude = "avoid", pose = "stand", scan = true, stance = "hos", type = "recon_area", area = melhor.objective.area, target_area = alvo })
		melhor.objective.moving_out = nil -- parte ja; o jogo calcula o caminho seguro
		self:_set_rescue_state(true)
		M:conta("troca_alvo")
	end
	-- Segurar um lugar: vai ate a area e fica, ate o tempo acabar ou voce chegar perto.
	local function manda_guardar(self, g, area, dura, motivo)
		local c = managers.navigation:search_coarse({ id = "IATatica_guarda", from_seg = g.objective.area.pos_nav_seg, to_seg = area.pos_nav_seg, access_pos = self._get_group_acces_mask(g), verify_clbk = callback(self, self, "is_nav_seg_safe") })
		if not c then return false end
		self:_merge_coarse_path_by_area(c)
		g.iat_guarda = { area = area, ate = self._t + dura, motivo = motivo }
		self:_set_objective_to_enemy_group(g, { attitude = "engage", pose = "crouch", stance = "hos", type = "assault_area", area = area, coarse_path = c, iat_fixo = true })
		return true
	end
	local function livre(g) local o = g.objective return g.has_spawned and o and o.type == "assault_area" and o.area and not o.moving_in and not o.pushed and not o.charge and not o.follow_unit and (g.size or 0) >= 2 and not g.iat_guarda and not g.iat_sela and not g.iat_ate and not g.iat_roubo and not g.iat_cerebro end
	local function mais_perto(self, pos, n, evita, so)
		local l = {}
		for _, g in pairs(self._groups) do if g ~= evita and (not so or g.iat_para == so) and livre(g) and not tem(g, "tank") then l[#l + 1] = { g = g, d = mvector3.distance(g.objective.area.pos, pos) } end end
		table.sort(l, function(a, b) return a.d < b.d end)
		local r = {}
		for i = 1, math.min(n, #l) do r[i] = l[i].g end
		return r
	end
	local function guardas(self, motivo) local n = 0 for _, g in pairs(self._groups) do if g.iat_guarda and (not motivo or g.iat_guarda.motivo == motivo) then n = n + 1 end end return n end
	-- PARTE 22, objetivo: marcador da missao longe de voce ganha gente esperando. Luz cortada, serra e furadeira valem dois grupos.
	local function vigia_objetivo(self)
		local t, fase, p = self._t, self._task_data.assault.phase, M:onde()
		if not p or fase ~= "build" and fase ~= "sustain" or (M.R.tobj or 0) > t and M.R.tobj - t < 5 then return end
		M.R.tobj = t + 2
		if guardas(self, "objetivo") >= 3 then return end
		for _, w in ipairs(M:marcadores()) do
			local longe = mvector3.distance(w.p, p)
			local s = longe > 1500 and M:segmento(w.p)
			local a = s and self._nav_seg_to_area_map[s]
			local pt = M.R.pontos[w.id]
			if a and not next(a.criminal.units) and self:is_area_safe(a) and (not pt or t > pt or pt - t > 90) then
				local foi = 0
				for _, g in ipairs(mais_perto(self, w.p, w.v >= 3 and 2 or 1)) do if manda_guardar(self, g, a, 60, "objetivo") then foi = foi + 1 end end
				if foi > 0 then M.R.pontos[w.id] = t + 45 M:conta("guardou_objetivo", foi) if w.v >= 3 then M:radio("segurem o objetivo antes que ele chegue", "objetivo") end return end
			end
		end
	end
	-- PARTE 24, refugio: quando te empurram, ja tem gente a caminho do lugar para onde voce costuma fugir.
	local function toma_refugio(self, evita)
		if not M:ativo("refugio") or evita and M:outro(evita.iat_para) or guardas(self, "refugio") >= 1 then return end
		local u = managers.player:player_unit()
		local reg = u and alive(u) and self._criminals[u:key()]
		local melhor, n
		for s, v in pairs(M.R.refugio) do local a = self._nav_seg_to_area_map[s] if a and reg and a ~= reg.area and not next(a.criminal.units) and self:is_area_safe(a) and (not n or v > n) then melhor, n = a, v end end
		if not melhor then return end
		local g = mais_perto(self, melhor.pos, 1, evita)[1]
		if g and manda_guardar(self, g, melhor, 25, "refugio") then M:conta("refugio_tomado") end
	end
	-- PARTE 23, posto da ancora: lugar de 8 a 20 m com linha de tiro ate voce, para o minigun negar espaco de verdade.
	local function posta_minigun(self)
		local t, p = self._t, M:onde()
		if not p or (M.R.tposto or 0) > t and M.R.tposto - t < 5 then return end
		M.R.tposto = t + 2
		for _, g in pairs(self._groups) do
			local o = g.objective
			if g.has_spawned and o and o.type == "assault_area" and o.area and tem(g, "tank_mini") and (not g.iat_posto or t - g.iat_posto > 12) and not (M.ancora and M.ancora.g == g and t - M.ancora.t < 4) then
				g.iat_posto = t
				local vi = M:outro(g.iat_para) and M:visto_de(g.iat_para)
				local p = vi and vi.pos or p -- o minigun do grupo de um amigo procura vista para o amigo
				local e = M:ativo("estilo") and M:tenta("estilo", M.emboscada, M, self, g) -- PARTE 46
				if e and manda_guardar(self, g, e, 25, "ancora") then M:avisa_emboscada(self) return end
				local l = {}
				for id, s in pairs(managers.navigation._nav_segments) do
					local d = mvector3.distance(s.pos, p)
					if not s.disabled and d > 800 and d < 2000 and math.abs(s.pos.z - p.z) < 350 then l[#l + 1] = { id = id, pos = s.pos, c = mvector3.distance(s.pos, o.area.pos) } end
				end
				table.sort(l, function(a, b) return a.c < b.c end)
				local mascara = managers.slot:get_mask("world_geometry")
				for i = 1, math.min(10, #l) do
					local a = self._nav_seg_to_area_map[l[i].id]
					if a and not next(a.criminal.units) and not World:raycast("ray", l[i].pos + math.UP * 150, p + math.UP * 120, "slot_mask", mascara) then
						if manda_guardar(self, g, a, 20, "ancora") then M:conta("minigun_posto") return end
					end
				end
			end
		end
	end
	-- PARTE 46: contra o cauteloso, dozers e tasers param nas saidas do lugar dele e entram sem esperar a onda
	local function aperta(self)
		local t = self._t
		if (M.R.taperta or 0) > t and M.R.taperta - t < 15 then return end
		M.R.taperta = t + 10
		local usadas = {}
		for _, g in pairs(self._groups) do if g.iat_guarda then usadas[g.iat_guarda.area] = true end end
		local n = 0
		for _, g in pairs(self._groups) do
			local k = g.iat_para or managers.player:player_unit() and managers.player:player_unit():key()
			if n < 2 and M:estilo(k) == "cauteloso" and not M:folego(k) and livre(g) and (tem(g, "taser") or tem(g, "tank") and not tem(g, "tank_mini")) then
				local f = M.FI[k]
				local c = self._player_criminals[k]
				local alvo = f.visto and f.visto.area or M.visto and M.visto.area or c and c.area
				local a, d
				for _, v in pairs(alvo and M:entradas(self, alvo) or {}) do
					if not usadas[v] and not next(v.criminal.units) and math.abs(v.pos.z - alvo.pos.z) < 250 then local x = mvector3.distance(v.pos, g.objective.area.pos) if not d or x < d then a, d = v, x end end
				end
				if a and d < 4000 and a ~= g.objective.area and manda_guardar(self, g, a, 14, "aperto") then g.iat_aperto = t usadas[a] = true n = n + 1 M:conta("aperto") end
			end
		end
	end
	-- Quem nao anda ha 25 s sem ver ninguem recebe a ordem de novo; aos 60 s sai de cena, para outro nascer.
	local function encalhados(self)
		local t = self._t
		if (M.R.tenc or 0) > t and M.R.tenc - t < 5 then return end
		M.R.tenc = t + 3
		local p = M:onde()
		for _, c in pairs(self._police) do
			local g = c.group
			if g and not g.iat_cerebro and g.objective and g.objective.type == "assault_area" and not g.iat_guarda and not g.iat_sela and alive(c.unit) and c.m_pos then
				local tw = c.unit:base()._tweak_table or ""
				if not c.iat_p or mvector3.distance(c.iat_p, c.m_pos) > 150 or c.iat_viu and t - c.iat_viu < 10 or t < c.iat_pt then c.iat_p, c.iat_pt, c.iat_re = mvector3.copy(c.m_pos), t, nil
				elseif t - c.iat_pt > 60 and p and mvector3.distance(p, c.m_pos) > 1200 and not tw:find("phalanx") then c.iat_pt = t c.unit:base():set_slot(c.unit, 0) M:conta("tirou_encalhado")
				elseif t - c.iat_pt > 25 and not c.iat_re and c.unit:brain():objective() then c.iat_re = true c.unit:brain():set_objective(nil) M:conta("reordenou_encalhado") end
			end
		end
	end
	troca(B, "_assign_recon_groups_to_retire", function(orig) return function(self, ...)
		local marcados = {}
		for _, g in pairs(self._groups) do if g.iat_roubo and g.objective and g.objective.type == "recon_area" then g.objective.type = "iat_roubo" marcados[#marcados + 1] = g.objective end end
		local ok, erro = pcall(orig, self, ...)
		for _, o in ipairs(marcados) do o.type = "recon_area" end
		if not ok then error(erro, 0) end
	end end)
	-- PARTE 19, formacao: o medico entra por ultimo e se guarda.
	troca(B, "_create_objective_from_group_objective", function(orig) return function(go, unidade, ...)
		local o = orig(go, unidade, ...)
		if o and unidade and go.type == "assault_area" and M:ativo("chegada") and not go.follow_unit then M:tenta("chegada", function() if M:longe_de_todos(managers.groupai:state(), unidade:movement():m_pos(), 3500) then o.pose, o.haste, o.forced = "stand", "run", true end end) end
		if o and unidade and go.moving_in and M:ativo("formacao") then M:tenta("formacao", function()
			if unidade:base()._tweak_table == "medic" then o.attitude = "avoid" o.pose = "crouch" M:conta("medico_guardado") end
		end) end
		return o
	end end)

	-- PARTE 9, posicao estimada: sem ver nem ouvir voce, os grupos vao para onde voce foi visto por ultimo, por ate 12 s.
	local function lembra(self)
		local u = managers.player:player_unit()
		if not u or not alive(u) then return end
		local k, t = u:key(), self._t
		local reg = self._criminals[k]
		if not reg or not reg.area then return end
		local v = M.visto
		if not v or v.t > t or (M.olhou or 0) > t or t - (M.olhou or 0) >= 0.5 then
			M.olhou = t
			local sabe = not v or v.t > t or t - v.t > M:nv().esquece or (M.tiro_t and t - M.tiro_t < 2)
			if not sabe then
				for _, c in pairs(self._police) do
					local ld = alive(c.unit) and c.unit:brain() and c.unit:brain()._logic_data
					local at = ld and ld.detected_attention_objects and ld.detected_attention_objects[k]
					if at and at.verified then sabe = true break end
				end
			end
			if sabe then local nt = u.movement and u:movement() and u:movement():nav_tracker() local p = nt and nt:field_position() M.visto = { t = t, area = reg.area, pos = p and mvector3.copy(p) or nil } return end
		end
		v = M.visto
		if v.area ~= reg.area and not v.area.criminal.units[k] and reg.area.criminal.units[k] then return k, { reg = reg, de = reg.area, para = v.area } end
	end
	-- Respiro: no recuo todos vao embora. O jogo so encerra o assalto com 10 ou menos lutando; sem isso, a pausa levava 1 min.
	local function retira(self)
		if self._hunt_mode then return end
		local n = 0
		for _, g in pairs(self._groups) do
			local o = g.objective
			if g.has_spawned and o and (o.type == "assault_area" or o.type == "recon_area") and not g.iat_foi and not g.iat_cerebro and not tem(g, "phalanx") then
				g.iat_foi = true
				g.iat_guarda, g.iat_sela, g.iat_ate, g.iat_roubo = nil, nil, nil, nil
				self:_assign_group_to_retire(g)
				n = n + 1
			end
		end
		if n > 0 then M:conta("retirada", n) end
	end
	-- 0.9: quem ainda estava indo embora do assalto anterior volta a lutar. No Diamond Heist, metade dos grupos que apareceram nas ordens passou parte do assalto seguinte recuando, alguns por mais de 1 min, ocupando vaga.
	local function volta_a_lutar(self, phase)
		if phase ~= "build" and phase ~= "sustain" then return end
		for _, g in pairs(self._groups) do
			local o = g.objective
			if g.iat_foi and g.has_spawned and o and (g.size or 0) > 0 then
				if o.type == "retire" then
					local a
					for _, u in pairs(g.units) do a = alive(u.unit) and self:get_area_from_nav_seg_id(u.tracker:nav_segment()) or a if a then break end end
					if a then
						g.iat_foi, g.is_chasing, g.in_place_t = nil, nil, nil
						self:_set_objective_to_enemy_group(g, { attitude = "avoid", pose = "stand", stance = "hos", type = "assault_area", area = a, iat_fixo = true, coarse_path = { { a.pos_nav_seg, mvector3.copy(a.pos) } } })
						M:conta("voltou_a_lutar")
					end
				else g.iat_foi = nil end
			end
		end
	end
	troca(B, "_assign_enemy_groups_to_assault", function(orig) return function(self, phase, ...)
		if M:ativo("moral") then M:tenta("moral", volta_a_lutar, self, phase) end
		if phase == "fade" and M:ativo("moral") then M:tenta("moral", retira, self) return orig(self, phase, ...) end
		M:tenta("recuar", acompanha, self)
		if M:ativo("alvo") then M:tenta("alvo", outro_alvo, self) end
		if (M:ativo("cacada") or M:ativo("sufoco")) and (phase == "build" or phase == "sustain") then M:tenta("cacada", function() -- PARTES 40 e 43
			M:olheiro(self)
			if M.premio_t and M:agora() < M.premio_t and M:ativo("premio") then return end
			local onde, quem = M:hora_cacada()
			if not onde then return end
			local foi = 0
			for _, g in ipairs(mais_perto(self, onde.pos, 2, nil, quem)) do
				local a, d
				for _, v in pairs(onde.neighbours) do
					if not next(v.criminal.units) and math.abs(v.pos.z - onde.pos.z) < 250 then local x = mvector3.distance(v.pos, g.objective.area.pos) if not d or x < d then a, d = v, x end end
				end
				if a and a ~= g.objective.area and manda_guardar(self, g, a, 4, "cacada") then foi = foi + 1 end
			end
			if foi > 0 then M:conta("cacando", foi) end
		end) end
		if M:ativo("disputa") then if phase == "build" or phase == "sustain" then M:tenta("disputa", M.disputa_limpa, M, self, self._t) M:tenta("disputa", M.disputa, M, self, self._t) end
		elseif M:ativo("guarda") then M:tenta("guarda", vigia_objetivo, self) end
		if M:ativo("reposicao") then M:tenta("reposicao", encalhados, self) end
		if M:ativo("ancora") then M:tenta("ancora", posta_minigun, self) end
		if M:ativo("estilo") and (phase == "build" or phase == "sustain") then M:tenta("estilo", aperta, self) end
		local k, m
		if M:ativo("estimada") then k, m = M:tenta("estimada", lembra, self) end
		local L = M:ativo("estimada") and M:ativo("perfil") and M:tenta("perfil", M.lembra_outros, M, self) or {}
		if k then L[#L + 1] = { k = k, reg = m.reg, de = m.de, para = m.para } end
		if not L[1] then
			if M:ativo("grupos") then M:tenta("grupos", destrava, self) end
			return orig(self, phase, ...)
		end
		M:conta("procuras")
		for _, x in ipairs(L) do x.de.criminal.units[x.k] = nil x.para.criminal.units[x.k] = x.reg end
		if M:ativo("grupos") then M:tenta("grupos", destrava, self) end
		local ok, erro = pcall(orig, self, phase, ...)
		for _, x in ipairs(L) do x.para.criminal.units[x.k] = nil x.de.criminal.units[x.k] = x.reg end
		if not ok then error(erro, 0) end
	end end)

	-- PARTE 7, comandante de rotas (rotas.lua): divide a forca pelos caminhos que existem.
	local function outra_frente(self, g, o)
		if o.type ~= "assault_area" or o.iat_fixo or o.moving_in or o.open_fire or o.charge or o.follow_unit or o.tactic == "deathguard" or not o.area or not o.coarse_path or not g.objective or not g.objective.area then return end
		if self._task_data.assault.phase == "fade" or next(o.area.criminal.units) then return end
		local alvo = alvo_perto(self, o.area)
		if not alvo then return end
		local a, c = M:outra_rota(self, g, o, alvo)
		if a then
			self:_merge_coarse_path_by_area(c)
			o.area, o.coarse_path, o.nav_seg = a, c, nil
			M:conta("rota_nova")
		end
		local segs = {}
		for i, p in ipairs(o.coarse_path) do segs[i] = p[1] end
		M:registra(g, segs)
	end
	troca(B, "_set_objective_to_enemy_group", function(orig) return function(self, group, objetivo, ...)
		if M:ativo("frentes") then M:tenta("frentes", outra_frente, self, group, objetivo) end
		return orig(self, group, objetivo, ...)
	end end)

	-- PARTE 3, invasao: quem esta pronto espera ate 6 s por outro grupo, e os dois entram juntos.
	-- Se voce recarrega, cai ou leva choque, entra na hora.
	local function mesmo_piso(self, g) -- escudo no forro nao sela porta nenhuma
		local a = alvo_perto(self, g.objective.area)
		return a ~= nil and math.abs(a.pos.z - g.objective.area.pos.z) < 150
	end
	-- 0 = nao; 1 = vem chegando na entrada; 2 = no lugar (falta abrir fogo); 3 = pronto
	local function estagio(self, g, phase)
		local o = g.objective
		if phase == "anticipation" or not g.has_spawned or not o or o.type ~= "assault_area" or o.moving_in or o.pushed or o.charge or o.follow_unit or not o.area then return 0 end
		local perto = false
		local esc = M.escondidas or {}
		for _, viz in pairs(o.area.neighbours) do if next(viz.criminal.units) or esc[viz] then perto = true break end end
		if not perto then return 0 end
		if o.moving_out then return 1 end
		return o.open_fire and 3 or g.in_place_t and 2 or 0
	end
	local function decide(self, g, phase)
		local meu = estagio(self, g, phase)
		if meu == 2 and not self:_chk_group_areas_tresspassed(g) then -- acabou de chegar e ja tem alguem pronto do outro lado: vai junto
			for _, o in pairs(self._groups) do
				if o ~= g and o.objective and o.objective.area ~= g.objective.area and estagio(self, o, phase) == 3 then g.objective.open_fire = true meu = 3 break end
			end
		end
		if meu ~= 3 or self:_chk_group_areas_tresspassed(g) then g.iat_pronto = nil g.iat_ate = nil return nil end
		local t, nv = self._t, M:nv()
		if M:folego(g.iat_para) then g.iat_pronto = t M:conta("folego") return "espera" end
		g.iat_pronto = g.iat_pronto or t
		local entrada = g.objective.area
		if g.iat_ate then -- segundo grupo de uma finta
			if t < g.iat_ate then return "espera" end
			g.iat_ate = nil g.iat_pronto = nil g.is_chasing = true
			M:conta("fintas")
			return "vai"
		end
		-- PARTES 35 a 38 (ideias.lua): onda, final, premio e papel
		local faz = M:marcha(self, g, t)
		if faz == "espera" then return "espera" end
		if faz == "final" then
			g.is_chasing = true g.in_place_t = g.in_place_t or t g.iat_pronto = nil g.iat_entrada = entrada
			M:conta("final_junto") M:jogada("dupla", g, entrada)
			return "vai"
		end
		if g.iat_hesita then if t < g.iat_hesita then M:conta("hesitando") return "espera" end g.iat_hesita = nil end
		local amigo = M:outro(g.iat_para)
		local C = M:ativo("adapta") and not amigo and M.C or nil
		local sabe, arma = C and C.sabe or {}, M:ativo("armas") and M:usa_arma(g.iat_para) or nil
		if C and M:segura() then g.iat_pronto = t M:conta("segurou_efeito") return "espera" end
		local quebra = sabe.colete and not amigo and M.quebra_t and t - M.quebra_t or 99
		if quebra >= 0 and quebra < 2 then M:conta("esperou_imunidade") return "espera" end
		-- brecha (recarga, colete quebrado) so acelera ataque de dois grupos; sozinho, so se voce caiu ou esta no choque
		local caido = M:indefeso(g.iat_para)
		local brecha = caido or M:brecha(g.iat_para) or quebra >= 2 and quebra < 5
		if brecha then M:conta("brechas") end
		-- escudos que ja estao selando a porta: seguram ate 20 s
		if g.iat_sela then
			if t < g.iat_sela and not caido then M:conta("selando") return "espera" end
			g.iat_sela = nil
		end
		local par, vem, apoio
		if M.ancora and t - M.ancora.t < 3 and t >= M.ancora.t and M.ancora.g ~= g then apoio = "ancora" end
		for _, o in pairs(self._groups) do
			if o ~= g and o.objective and o.objective.area ~= g.objective.area and not o.iat_ate then
				local e = estagio(self, o, phase)
				if o.iat_guarda then -- esta segurando outro lugar
				elseif o.iat_sela and t < o.iat_sela then apoio = apoio or "selar"
				elseif e >= 2 and M:tema_longe(o) and not M:tema_longe(g) and t - (o.iat_papel or t) < 25 then -- segura de longe
				elseif e >= 2 and not self:_chk_group_areas_tresspassed(o) then par = M:melhor_par(g, par, o, alvo_perto(self, entrada)) elseif e == 1 then vem = true end
			end
		end
		-- mesma porta: se ninguem mais vem por outro lado, dois grupos juntos tambem valem
		if not par and not vem and t - g.iat_pronto > nv.solo * 0.5 then
			for _, o in pairs(self._groups) do if o ~= g and o.objective and o.objective.area == g.objective.area and not (M:tema_longe(o) and t - (o.iat_papel or t) < 25) and not o.iat_ate and not o.iat_guarda and not o.iat_sela and estagio(self, o, phase) >= 2 then par = o break end end
		end
		-- PARTE 12, selar: grupo com escudo toma a porta sem entrar, e o outro entra pelo outro lado.
		-- 0.9: so o SEU tiro perfurante desliga isto. Antes, bot furando escudo desligava a selagem no resto da partida (3 partidas gravadas).
		if M:ativo("selar") and not apoio and not brecha and not g.iat_selou and (par or vem) and not (g.iat_para and M:fura_escudo(g.iat_para) or not g.iat_para and M:furo() == "principal") and tem(g, "shield") and mesmo_piso(self, g) and M:rende("selar") > 0.6 then
			g.iat_selou = true
			g.iat_sela = t + 20
			M:conta("selando")
			if par then
				par.is_chasing = true par.in_place_t = par.in_place_t or t par.iat_pronto = nil par.iat_entrada = par.objective.area par.objective.open_fire = true
				M:conta("selou_entrou")
				M:jogada("selar", par, par.objective.area)
				return "manda", par
			end
			return "espera"
		end
		local alto = M:ativo("alto") and alvo_perto(self, entrada)
		alto = alto and alto.pos.z - entrada.pos.z > 250
		if not par and not caido and not apoio then
			local espera = nv.solo * ((sabe.estoico or sabe.leech or arma == "longe") and 0.5 or 1) / math.max(0.6, M:rende("sos"))
			espera = espera + ((vem or outro_andar(self, g)) and 6 or 0) + (arma == "perto" and 4 or 0) + (sabe.cura and (g.size or 0) < (g.iat_max or 0) * 0.5 and 6 or 0) + (alto and 15 or 0) + (g.iat_recuou and 12 or 0)
			if t - g.iat_pronto < espera then M:conta(alto and "trancando" or "esperas") return "espera" end
		end
		g.is_chasing = true g.in_place_t = g.in_place_t or t g.iat_pronto = nil g.iat_entrada = entrada
		if apoio then M:conta(apoio == "ancora" and "ancora_entrou" or "selou_entrou") M:jogada(apoio, g, entrada) M:tenta("refugio", toma_refugio, self, g) return "vai" end
		if par then
			par.is_chasing = true par.in_place_t = par.in_place_t or t par.iat_pronto = nil
			par.iat_entrada = par.objective.area
			par.objective.open_fire = true
			if not brecha and math.random() < math.max(0.1, math.min(0.65, (sabe.pulso and 0.6 or 0.5) * M:rende("finta") / M:rende("dupla"))) then par.iat_ate = t + 2 + math.random() * 1.5 M:conta("invasoes_juntas") M:jogada("finta", g, entrada) M:tenta("refugio", toma_refugio, self, g) return "vai" end -- finta: um chama a atencao, o outro entra depois
		end
		M:conta(par and "invasoes_juntas" or "invasoes_sos")
		M:jogada(par and "dupla" or "sos", g, entrada)
		-- hora marcada: todo grupo pronto entra no mesmo instante
		local resto = {}
		if par then
			for _, o in pairs(self._groups) do
				if o ~= g and o ~= par and not (M:tema_longe(o) and t - (o.iat_papel or t) < 25) and #resto < 2 and o.objective and not o.iat_ate and not o.iat_guarda and not o.iat_sela and estagio(self, o, phase) == 3 and not self:_chk_group_areas_tresspassed(o) then
					o.is_chasing = true o.in_place_t = o.in_place_t or t o.iat_pronto = nil o.iat_entrada = o.objective.area
					resto[#resto + 1] = o
				end
			end
			if #resto > 0 then M:conta("hora_marcada") end
			M:tenta("refugio", toma_refugio, self, par)
		end
		return "vai", par, resto
	end
	troca(B, "_set_assault_objective_to_group", function(orig) return function(self, group, phase, ...)
		if group.iat_cerebro and M.cfg.ligado then return end
		local gd = group.iat_guarda
		if gd then -- segurando um lugar: fica ate acabar o tempo ou voce chegar perto
			local perto = next(gd.area.criminal.units) ~= nil
			for _, v in pairs((gd.motivo == "ancora" or gd.motivo == "aperto") and {} or gd.area.neighbours) do perto = perto or next(v.criminal.units) ~= nil end
			if gd.motivo == "disputa" then perto = M:tenta("disputa", M.disputa_solta, M, self, group, gd, self._t) end
			if self._t < gd.ate and not perto and phase ~= "fade" and M.cfg.ligado then return end
			group.iat_guarda = nil
			if perto then M:conta("guarda_encontrou") end
		end
		if M:ativo("invasao") then
			local resto
			local d, par = M:tenta("invasao", function() local a, b, c = decide(self, group, phase) resto = c return a, b end)
			if d == "espera" then return end
			-- 1.1: o parceiro pode perseguir outro jogador. A ordem dele sai com a vista dele, nao com a deste grupo
			local function ordena(o, ...)
				local minha = M.fora_da_vez
				if not minha or o.iat_para == group.iat_para then return orig(self, o, phase, ...) end
				M:mostra_bots(minha)
				local dele = M:tenta("perfil", M.esconde_outros, M, self, o, M:ativo("foco") and M:esconde_bots(self, o) or nil)
				local ok, erro = pcall(orig, self, o, phase, ...)
				M:mostra_bots(dele)
				M.escondidas = {}
				for _, x in ipairs(minha) do if x[1].criminal.units[x[2]] then x[1].criminal.units[x[2]] = nil if self._player_criminals and self._player_criminals[x[2]] then M.escondidas[x[1]] = true end end end
				if not ok then error(erro, 0) end
			end
			if d == "manda" then return ordena(par, ...) end
			if d == "vai" and par then ordena(par, ...) for _, o in ipairs(resto or {}) do ordena(o, ...) end end
		end
		return orig(self, group, phase, ...)
	end end)

	-- PARTES 31 e 45: por fora de tudo, para a decisao de invadir tambem mirar onde ha jogador
	troca(B, "_set_assault_objective_to_group", function(orig) return function(self, group, ...)
		local fora = M:ativo("foco") and M:tenta("foco", M.esconde_bots, M, self, group) or nil
		if M:ativo("perfil") then fora = M:tenta("perfil", M.esconde_outros, M, self, group, fora) or fora end
		if not fora then return orig(self, group, ...) end
		M.fora_da_vez = fora
		local ok, r = pcall(orig, self, group, ...)
		M.fora_da_vez = nil
		M:mostra_bots(fora)
		if not ok then error(r, 0) end
		return r
	end end)

	-- PARTE 4, granadas: caem entre voce e quem invade. O intervalo de 15 a 20 s do jogo continua valendo.
	local function joga(self, group, task, luz)
		if not task.use_smoke or self:is_smoke_grenade_active() then return end
		local _, quem = next(group.units)
		if not quem or not alive(quem.unit) then return end
		local alvo, dist
		for _, c in pairs(self._char_criminals) do
			if not c.status and alive(c.unit) then local d = mvector3.distance(c.m_pos, quem.m_pos) if not dist or d < dist then alvo, dist = c, d end end
		end
		if M:folego(alvo and alive(alvo.unit) and alvo.unit:key()) then return end
		if not alvo or dist < 600 or dist > 3200 then return end
		local de = mvector3.copy(alvo.m_pos)
		mvector3.set_z(de, de.z + 120)
		local dir = quem.m_pos - alvo.m_pos
		mvector3.set_z(dir, 0)
		mvector3.normalize(dir)
		local mascara = managers.slot:get_mask("world_geometry")
		local ate = de + dir * (luz and 250 or 400)
		local r = World:raycast("ray", de, ate, "slot_mask", mascara)
		if r then ate = r.position - dir * 30 end
		local chao = World:raycast("ray", ate, ate - math.UP * 400, "slot_mask", mascara)
		if not chao then return end
		local tg = tweak_data.group_ai
		self:detonate_smoke_grenade(mvector3.copy(chao.position), mvector3.copy(quem.m_pos), luz and tg.flash_grenade_lifetime or tg.smoke_grenade_lifetime, luz, false)
		local lim = tg.smoke_and_flash_grenade_timeout
		task.use_smoke_timer = self._t + math.lerp(lim[1], lim[2], math.random() ^ 0.5)
		task.use_smoke = false
		M:conta(luz and "luzes" or "fumacas")
		return true
	end
	for nome, luz in pairs({ _chk_group_use_smoke_grenade = false, _chk_group_use_flash_grenade = true }) do
		troca(B, nome, function(orig) return function(self, group, task, ...)
			if M:ativo("granadas") and M:tenta("granadas", joga, self, group, task, luz) then return true end
			return orig(self, group, task, ...)
		end end)
	end

	-- PARTE 5, esquadroes: escudo ou medico nos grupos de rifle, medico com os dozers. Respeita os limites do jogo.
	local function cabe(self, especial, quantos) return self:_get_special_unit_type_count(especial) + quantos <= managers.job:current_spawn_limit(especial) end
	local function monta(self, tipo)
		local G = self._groupai_tweak_data.enemy_spawn_groups
		local U = self._groupai_tweak_data.unit_categories
		local base = G[tipo]
		if tipo ~= "tac_swat_rifle_flank" and tipo ~= "tac_bull_rush" or not base then return end
		local add
		local r = math.random()
		local ps, pm = M:apoio(self)
		local L = M:limite()
		if L then
			if tipo == "tac_bull_rush" then return end -- medico colado no dozer so do Mayhem para cima
			pm = ps * L.escudo + (pm - ps) * L.medico
			ps = ps * L.escudo
		end
		if tipo == "tac_bull_rush" then add = "medic" elseif r < ps then add = "shield" elseif r < pm then add = "medic" else return end
		if not cabe(self, add, 1) then return end
		local novo, total, tira = { spawn = {} }, 0, 1
		for _, e in ipairs(base.spawn) do
			if not e.unit then return end
			local esp = U[e.unit] and U[e.unit].special_type
			if esp ~= "medic" then
				local n = e.amount_max or e.amount_min or 1
				if tira > 0 and n > 1 and not esp and (e.rank or 0) >= 3 then n = n - 1 tira = 0 end
				novo.spawn[#novo.spawn + 1] = { unit = e.unit, freq = e.freq, rank = e.rank, tactics = e.tactics, amount_min = n, amount_max = n }
				total = total + n
			end
		end
		local unidade, tat
		if add == "shield" then
			for _, e in ipairs((G.tac_shield_wall_charge or {}).spawn or {}) do if e.unit and U[e.unit] and U[e.unit].special_type == "shield" then unidade, tat = e.unit, e.tactics end end
		else unidade, tat = "medic_M4", novo.spawn[1] and novo.spawn[1].tactics end
		if not unidade or not U[unidade] or total == 0 or total > 6 then return end
		novo.spawn[#novo.spawn + 1] = { unit = unidade, freq = 1, rank = 1, tactics = tat, amount_min = 1, amount_max = 1 }
		novo.amount = { total + 1, total + 1 }
		local id = "iat_" .. tipo .. "_" .. add
		G[id] = novo
		M:conta(add == "shield" and "grupos_com_escudo" or "grupos_com_medico")
		return id
	end
	local function ajusta(self, id)
		local mapa, nome = M:troca_tropa(M:ativo("adapta"), M:ativo("armas"))
		local G, U = self._groupai_tweak_data.enemy_spawn_groups, self._groupai_tweak_data.unit_categories
		-- PARTE 18, dozer certo para a distancia
		local tq, faixa
		local mini
		if M:ativo("dozer") then
			tq, faixa = M:tanque(U)
			if not tq and M:ativo("ancora") then tq, faixa = M:tanque(U, "comum") end
			if M:ativo("ancora") and self._t - (M.R.tmini or -99) > 100 then
				local vivo = false
				for _, c in pairs(self._police) do if alive(c.unit) and c.unit:base()._tweak_table == "tank_mini" then vivo = true break end end
				mini = not vivo and M:tanque(U, true) or nil
			end
		end
		if tq then
			local m = { FBI_tank = tq }
			for k, v in pairs(mapa or {}) do m[k] = v end
			mapa, nome = m, (nome or "") .. "tq_" .. faixa
		end
		if not mapa and not mini or not G[id] then return end
		mapa = mapa or {}
		local novo, mudou = { amount = G[id].amount, spawn = {} }, false
		for _, e in ipairs(G[id].spawn) do
			if not e.unit then return end
			if mini and e.unit == "FBI_tank" then -- um minigun por vez, como ancora do grupo
				local m = {}
				for k, v in pairs(e) do m[k] = v end
				m.unit, m.amount_min, m.amount_max = mini, 1, 1
				novo.spawn[#novo.spawn + 1] = m
				local n = (e.amount_max or e.amount_min or 1) - 1
				M.R.tmini = self._t
				mudou = true
				M:conta("miniguns") if M:passa("minigun") then M:tenta("voz", M.fala, M, "minigun") end
				if n > 0 then e = setmetatable({ amount_min = n, amount_max = n }, { __index = e }) local x = {} for _, k in ipairs({ "unit", "freq", "rank", "tactics", "amount_min", "amount_max" }) do x[k] = e[k] end e = x else e = nil end
				mini = nil
			end
			if e then
			local c, p = {}, mapa[e.unit]
			for k, v in pairs(e) do c[k] = v end
			if p and U[p] and U[e.unit] and U[p].special_type == U[e.unit].special_type then c.unit = p mudou = true end
			novo.spawn[#novo.spawn + 1] = c
			end
		end
		if tq and faixa ~= "comum" then for _, e in ipairs(G[id].spawn) do if e.unit == "FBI_tank" then M:gasta_tanque() break end end end
		if not mudou then return end
		nome = nome or "mini"
		local nid = "iat_" .. nome .. "_" .. id
		G[nid] = novo
		M:conta("tropa_" .. nome) if nome:find("tq_longe") and M:passa("lmg") then M:tenta("voz", M.fala, M, "lmg") end
		return nid
	end
	M.manda_guardar, M.grupo_livre, M.mais_perto = manda_guardar, livre, mais_perto
	troca(B, "_spawn_in_group", function(orig) return function(self, sg, tipo, obj, task, ...)
		if M.E and M:ativo("lideres") and M:tenta("lideres", M.esq_reserva, M, self, sg, obj) then return end
		if tipo == "tac_bull_rush" then
			if M:ativo("dozer") and M:tenta("dozer", M.sem_dozer, M, self) then M:conta("dozer_segurado") return end
			M.dozer_t = M:agora()
		end
		local id = M:ativo("esquadroes") and M:tenta("esquadroes", monta, self, tipo) or nil
		if M:ativo("adapta") or M:ativo("armas") or M:ativo("dozer") then id = M:tenta("adapta", ajusta, self, id or tipo) or id end
		local g = orig(self, sg, id or tipo, obj, task, ...)
		if type(g) == "table" then
			local P = M.para
			if P and obj and obj.type == "assault_area" and M:agora() >= P.t and M:agora() - P.t < 1 and M:ativo("perfil") then g.iat_para = P.k M:conta("perfil_mandou") end
			if obj and obj.type == "assault_area" then M:lembra_leva(tipo, M:agora()) end
			if tostring(id):find("tq_longe") then g.iat_caveira = true end -- o lanca-chamas nao toma o lugar do caveira
			g.type = tipo -- o resto do jogo precisa reconhecer o tipo original
			if M:ativo("frentes") and obj and obj.type == "assault_area" then M:tenta("frentes", M.nasceu, M, g, sg.nav_seg) end
		end
		return g
	end end)

	-- PARTE 6, reposicao: quanto mais rapido voce mata, mais gente chega (ate +15%) e menos demora.
	troca(B, "_upd_assault_task", function(orig) return function(self, ...)
		local task = self._task_data.assault
		local antes = task.force
		local extra = antes and M:ativo("reposicao") and M:tenta("reposicao", function() local nv = M:nv() return math.max(0, math.min(50 - antes, math.floor(antes * (nv.base + nv.forca * M:ritmo()) * ((M:limite() or {}).extra or 1) + 0.5))) end) or 0 -- teto de 50 vivos
		if extra > 0 then task.force = antes + extra M:conta("reforco_extra") end
		local r = orig(self, ...)
		if M:ativo("reposicao") then M:tenta("reposicao", function() -- o jogo faz nascer um grupo por vez; aqui ate 3, enquanto faltar gente
			if task.phase ~= "build" and task.phase ~= "sustain" or #self._spawning_groups >= 3 or not task.target_areas or (self._police_force or 0) >= 48 then return end
			local sumiu = M:sumiu()
			if self:_count_police_force("assault") >= task.force * (sumiu and 1 or M:nv().vivos) then return end
			if sumiu and (not M.sufoco_t or M:agora() - M.sufoco_t > 5 or M:agora() < M.sufoco_t) then M.sufoco_t = M:agora() self._spawn_group_timers = {} M:conta("sufoco_reforco") end
			local sg, tipo = self:_find_spawn_group_near_area(task.target_areas[1], self._tweak_data.assault.groups, nil, nil, nil)
			if sg then
				self:_spawn_in_group(sg, tipo, { attitude = "avoid", pose = "crouch", stance = "hos", type = "assault_area", area = sg.area, coarse_path = { { sg.area.pos_nav_seg, sg.area.pos } } }, task)
				M:conta("reforco_paralelo")
			end
		end) end
		if extra > 0 and task.force == antes + extra then task.force = antes end
		return r
	end end)
	-- PARTE 52, forca justa: na Scarface o quinto assalto comecou com o dono no chao e rodou inteiro com 21 em vez de 43
	Hooks:PostHook(B, "_begin_assault_task", "IATatica_forca", function(self) if M:ativo("forca") then M:tenta("forca", M.forca_justa, M, self) end end)
	-- PARTE 27: quem nasce agora pertence a este grupo
	troca(B, "_perform_group_spawning", function(orig) return function(self, tarefa, ...)
		M.nasce_g = tarefa and tarefa.group
		local r = orig(self, tarefa, ...)
		M.nasce_g = nil
		return r
	end end)
	troca(B, "_upd_group_spawning", function(orig) return function(self, ultimo, ...)
		if M:ativo("chegada") then M:tenta("chegada", function() -- PARTE 51: o grupo so parte quando o ultimo nasce; longe de voces a porta nao precisa pingar
			for _, k in ipairs(self._spawning_groups) do
				local sg = k.spawn_group
				if sg and sg.pos and M:longe_de_todos(self, sg.pos, 3500) then for _, sp in ipairs(sg.spawn_pts) do if sp.delay_t and sp.delay_t > self._t + 1 then sp.delay_t = self._t + 1 end end end
			end
		end) end
		local r = orig(self, ultimo, ...)
		if not ultimo and #self._spawning_groups >= 2 and M:ativo("reposicao") then orig(self, true) end
		return r
	end end)
	-- PARTES 10 e 11, central: testa, descobre o seu deck e a sua arma, e muda quem manda. A inteligencia esta em central.lua.
	troca(B, "_choose_best_group", function(orig) return function(self, lista, peso, ...)
		local dk, ar = M:ativo("adapta"), M:ativo("armas")
		if dk or ar then peso = M:tenta(dk and "adapta" or "armas", M.pesa_grupos, M, lista, dk, ar) or peso end
		if M:ativo("frentes") then peso = M:tenta("frentes", M.esfria, M, self, lista) or peso end
		if M:ativo("dozer") then peso = M:tenta("dozer", M.costas, M, self, lista) or peso end
		if M:ativo("dozer") and #lista > 1 and M:tenta("dozer", M.sem_dozer, M, self) then
			local soma = 0
			for _, c in ipairs(lista) do if tostring(c.group_type):find("bull_rush") then c.wght = 0 end soma = soma + (c.wght or 0) end
			peso = soma
		end
		local velho = {}
		local liga = M:ativo("reposicao") and self._spawn_group_timers
		if liga then for k, v in pairs(self._spawn_group_timers) do velho[k] = v end end
		local a, b = orig(self, lista, peso, ...)
		if liga then M:tenta("reposicao", function()
			local f = 1 - math.max(M:nv().pausa * M:ritmo(), self:_count_police_force("assault") < (self._task_data.assault.force or 0) * M:nv().vivos and 0.6 or 0)
			for k, v in pairs(self._spawn_group_timers) do if velho[k] ~= v and v > self._t then self._spawn_group_timers[k] = self._t + (v - self._t) * f end end
		end) end
		return a, b
	end end)

elseif S == "lib/units/enemies/cop/actions/upper_body/copactionshoot" then
	-- PARTE 12, respiro: so alguns miram de verdade em voce; os outros suprimem. Quando voce esta mal, sobra 1.
	local function tem_vaga(self, t)
		local k = self._unit:key()
		local tw = self._unit:base()._tweak_table
		if tw == "sniper" or M:mira_livre(self._unit:base()) then return true end
		M.miram[k] = t
		local nv, n = 0, 0
		for c, q in pairs(M.miram) do if t - q > 1 or q > t then M.miram[c] = nil else nv = nv + 1 end end
		for c, v in pairs(M.vagas) do if t > v.fim or v.ini > t or t - v.ini > 5 then M.vagas[c] = nil else n = n + 1 end end
		local mal = M:pressao() > 0.45
		local max = math.max(1, M.atiradores[M:nivel()] - (mal and 3 or 0))
		local v = M.vagas[k]
		if v then v.fim = t + 1.2 return true end
		if n < max then M.vagas[k] = { ini = t, fim = t + 1.2 } return true end
		return math.random() < 0.2 * math.min(1, 4 / nv) * (mal and 0.4 or 1)
	end
	-- MIRA FRIA (mira.lua): laser enquanto aponta, e so atira parado, como o sniper
	troca(CopActionShoot, "init", function(orig) return function(self, ...)
		local r = orig(self, ...)
		if r and self._ext_base and self._ext_base.iat_esq == "mira" then M:tenta("lideres", M.mira_aponta, M, self) end
		return r
	end end)
	troca(CopActionShoot, "on_exit", function(orig) return function(self, ...)
		if self._ext_base and self._ext_base.iat_esq == "mira" then M:tenta("lideres", M.mira_baixa, M, self) end
		return orig(self, ...)
	end end)
	troca(CopActionShoot, "update", function(orig) return function(self, t, ...)
		if self._ext_base and self._ext_base.iat_esq == "mira" and self._shoot_t and self._ext_anim and self._ext_anim.move and self._shoot_t < t + 0.8 then self._shoot_t = t + 0.8 end
		-- MURALHA: so atira de pe firme. Andou o passo, a arma cala: e a hora de sair da cobertura
		local vz = self._ext_base and self._ext_base.iat_vez
		if vz and self._shoot_t and not self._autofiring and (t - vz * 3.5) % 7 > 4.3 and self._shoot_t < t + 0.2 then self._shoot_t = t + 0.2 end -- metralhadoras em dupla se revezam: 4,3 s de cada, com 0,8 s juntas
		if self._ext_base and self._ext_base.iat_esq == "muralha" and self._shoot_t and not self._autofiring and self._ext_anim and self._ext_anim.move and self._shoot_t < t + 0.25 then self._shoot_t = t + 0.25 end
		return orig(self, t, ...)
	end end)
	troca(CopActionShoot, "_get_unit_shoot_pos", function(orig) return function(self, t, pos, dis, w, falloff, i, jogador, ...)
		if jogador and self._ext_base and self._ext_base._tweak_table == "tank_mini" then
			local p = M:avisa_giro() and M:tenta("giro", M.giro, M, self, t, pos)
			if p then return p end
		end
		if not jogador or self._miss_first_player_shot then return orig(self, t, pos, dis, w, falloff, i, jogador, ...) end
		-- Kingpin ja descoberto: tiro nele so cura. Depois de 0,8 s de reacao, atiram so para cobrir.
		local C = M.C
		local poupa = C.ef.injetor and C.sabe.injetor and M:ativo("adapta") and M:agora() - (C.ef_ini.injetor or 0) > 0.8 and math.random() < 0.85
		if poupa then M:conta("tiros_poupados") elseif not M:ativo("respiro") or M:tenta("respiro", tem_vaga, self, t) ~= false then return orig(self, t, pos, dis, w, falloff, i, jogador, ...) end
		local mov = self._ext_movement
		local antes = mov.missed_first_shot
		self._miss_first_player_shot = true -- usa o proprio "erro de proposito" do jogo
		local r = orig(self, t, pos, dis, w, falloff, i, jogador, ...)
		self._miss_first_player_shot = nil
		mov.missed_first_shot = antes
		M:conta("tiros_supressao")
		return r
	end end)

elseif S == "lib/units/enemies/cop/logics/coplogicidle" then
	-- PARTE 31, foco (foco.lua): quem cada policial escolhe para atirar
	troca(CopLogicIdle, "_get_priority_attention", function(orig) return function(data, lista, ...)
		local so = lista and alive(data.unit) and data.unit:base().iat_esq == "mira" and M:tenta("lideres", M.mira_escolhe, M, data, lista)
		if so then return orig(data, so, ...) end
		local volta = lista and M:ativo("foco") and M:tenta("foco", M.pesa_alvos, M, data, lista)
		if not volta then return orig(data, lista, ...) end
		local ok, a, b, c = pcall(orig, data, lista, ...)
		for x, s in pairs(volta) do x.settings = s end
		if not ok then error(a, 0) end
		return a, b, c
	end end)

elseif S == "lib/units/enemies/cop/logics/coplogicattack" then
	-- PARTE 48: em combate, o jogo manda cada um procurar cobertura e o esquadrao se desfazia. Quem ja esta na vaga marcada fica nela: abaixa, vira e atira
	troca(CopLogicAttack, "_upd_combat_movement", function(orig) return function(data, ...)
		local o = data.objective
		if o and o.iat_fica and o.in_place and M.cfg.ligado then
			local my = data.internal_data
			if not CopLogicAttack.action_taken(data, my) then CopLogicAttack._upd_pose(data, my) end
			return
		end
		return orig(data, ...)
	end end)

elseif S == "lib/units/enemies/shield/logics/shieldlogicattack" then
	-- PARTE 48: o escudo escolhe sozinho uma "posicao ideal" e sai andando. So o da Muralha, parado na vaga dele, deixa de fazer isso; os comuns nao mudam
	if ShieldLogicAttack and ShieldLogicAttack._upd_enemy_detection then Hooks:PostHook(ShieldLogicAttack, "_upd_enemy_detection", "IATatica_vaga", function(data)
		local o = data.objective
		if o and o.iat_fica and o.in_place and data.internal_data and M.cfg.ligado then data.internal_data.optimal_pos, data.internal_data.optimal_path = nil, nil end
	end) end

elseif S == "lib/units/enemies/cop/copdamage" then
	Hooks:PreHook(CopDamage, "damage_bullet", "IATatica_botfraco", function(d, a) if M:ativo("botfraco") then M:tenta("botfraco", M.enfraquece, M, a) end if d._converted and M:ativo("joker") then M:tenta("joker", M.protege_joker, M, d, a) end end)
	-- PARTE 48: escudo da Muralha, a protecao de Vespera, e o dano do time (para acertar a vida do proximo esquadrao)
	local function guarda(tipo) return function(d, a) if d._unit:base().iat_esq and M.cfg.ligado and M.cfg.lideres and (M.erros.lideres or 0) < 3 then M:tenta("lideres", M.esq_protege, M, d, a, tipo) end end end
	Hooks:PreHook(CopDamage, "damage_bullet", "IATatica_esq_bala", guarda("bala"))
	Hooks:PreHook(CopDamage, "damage_explosion", "IATatica_esq_explosao", guarda("explosao"))
	Hooks:PreHook(CopDamage, "damage_fire", "IATatica_esq_fogo", guarda("fogo"))
	Hooks:PreHook(CopDamage, "damage_melee", "IATatica_esq_corpo", guarda("corpo"))
	Hooks:PreHook(CopDamage, "_apply_damage_to_health", "IATatica_esq_dano", function(d, n) if M.E and not d._converted and type(n) == "number" and d._health then M.E.dano = M.E.dano + math.max(0, math.min(n, d._health)) end end)
	Hooks:PreHook(CopDamage, "damage_fire", "IATatica_joker_fogo", function(d, a) if d._converted and M:ativo("joker") then M:tenta("joker", M.protege_joker, M, d, a) end end)

elseif S == "lib/units/enemies/cop/logics/coplogictravel" then
	-- PARTE 30, andar sem parar: nas gravacoes, 30% a 39% do tempo de viagem longe de voces era parado, 1,5 a 6 s por area, esperando o caminho do trecho seguinte.
	-- O jogo ja sabe calcular o proximo trecho andando (path_ahead, usado pelos jokers e pelo Winters). Aqui os policiais tambem, so enquanto nenhum de voces esta na area ou na vizinha.
	troca(CopLogicTravel, "_chk_begin_advance", function(orig) return function(data, my, ...)
		if data.group and M:ativo("direto") then M:tenta("direto", function()
			local o = data.objective
			if not o or o.path_ahead or not o.grp_objective or o.grp_objective.type ~= "assault_area" or data.cool then return end
			my.path_ahead = not CopLogicTravel._chk_close_to_criminal(data, my)
			if my.path_ahead and not my.iat_direto then my.iat_direto = true M:conta("direto") end
		end) elseif my.iat_direto then my.path_ahead, my.iat_direto = data.objective and data.objective.path_ahead, nil end
		return orig(data, my, ...)
	end end)

elseif S == "lib/units/enemies/tank/logics/tankcoplogicattack" then
	-- PARTE 8, escolta: o dozer espera ate 8 s pelo grupo se ficou sozinho na frente. A menos de 8 m de voce, nao espera ninguem.
	local function sozinho(data)
		local my, foco, t = data.internal_data, data.attention_obj, data.t
		if not foco or foco.reaction < AIAttentionObject.REACT_COMBAT or my.has_old_action or not data.group or (foco.verified_dis or foco.dis or 0) < 800 then return false end
		if my.iat_livre and t < my.iat_livre then return false end
		local outros, perto = false, false
		for k, u in pairs(data.group.units) do
			if k ~= data.key and alive(u.unit) and not (u.unit:base()._tweak_table or ""):find("tank") then
				outros = true
				if mvector3.distance(u.m_pos, data.m_pos) < 700 then perto = true break end
			end
		end
		if not outros or perto then my.iat_desde = nil return false end
		my.iat_desde = my.iat_desde or t
		if t - my.iat_desde > 8 then my.iat_desde = nil my.iat_livre = t + 15 return false end
		return true
	end
	-- PARTE 23, ancora: o minigun nao persegue. Com voce a vista entre 7 e 22 m, ele fica e nega o espaco; os outros entram.
	local function ancora(data)
		local my, foco, t = data.internal_data, data.attention_obj, data.t
		if data.unit:base()._tweak_table ~= "tank_mini" or not foco or foco.reaction < AIAttentionObject.REACT_COMBAT or my.has_old_action then return false end
		local d = foco.verified_dis or foco.dis or 0
		if d < 700 or d > 2200 or not (foco.verified or foco.verified_t and t - foco.verified_t < 4) then return false end
		M.ancora = { t = M:agora(), g = data.group }
		if not my.iat_avisou then my.iat_avisou = true M:conta("ancoras") local gs = managers.groupai:state() M:tenta("ancora", function() gs:chk_say_enemy_chatter(data.unit, data.m_pos, "incomming_tank") end) end
		return true
	end
	troca(TankCopLogicAttack, "queue_update", function(orig) return function(data, my, ...)
		if not M:azul(data.unit) then return orig(data, my, ...) end
		my.update_queued = true
		CopLogicBase.queue_task(my, my.update_queue_id, TankCopLogicAttack.queued_update, data, data.t + M.PENSA_AZUL, data.important)
	end end)
	troca(TankCopLogicAttack, "update", function(orig) return function(data, ...)
		if M:cer_comanda(data.unit) then -- PARTE 48: na formacao ele nao persegue sozinho; atira e vira para voce
			local ok = M:tenta("fogo", function()
				local my, foco = data.internal_data, data.attention_obj
				if my.has_old_action or not foco or foco.reaction < AIAttentionObject.REACT_COMBAT then return end
				TankCopLogicAttack._process_pathing_results(data, my)
				TankCopLogicAttack._cancel_chase_attempt(data, my)
				local onde = foco.verified and foco.m_pos or foco.verified_pos
				if onde and not my.turning and not data.unit:movement():chk_action_forbidden("walk") then CopLogicAttack._chk_request_action_turn_to_enemy(data, my, data.m_pos, onde) end
				return true
			end)
			if ok then return end
			return orig(data, ...)
		end
		if M:azul(data.unit) then if M:tenta("fogo", M.caca_ataque, M, data) then return end return orig(data, ...) end -- o azul nao espera escolta
		if M:ativo("ancora") and M:tenta("ancora", ancora, data) or M:ativo("escolta") and M:tenta("escolta", sozinho, data) then
			local my = data.internal_data
			local feito = M:tenta("escolta", function()
				local foco = data.attention_obj
				TankCopLogicAttack._process_pathing_results(data, my)
				TankCopLogicAttack._cancel_chase_attempt(data, my)
				local onde = foco.verified and foco.m_pos or foco.verified_pos
				if onde and not my.turning and not data.unit:movement():chk_action_forbidden("walk") then CopLogicAttack._chk_request_action_turn_to_enemy(data, my, data.m_pos, onde) end
				M:conta("dozer_esperou")
				return true
			end)
			if feito then return end
		end
		return orig(data, ...)
	end end)

elseif S == "lib/units/beings/player/playerdamage" then
	-- O que a testemunha ve: o tiro machucou, foi esquivado ou nao fez efeito? (tiros na protecao de 0,35 s nao contam)
	Hooks:PreHook(PlayerDamage, "damage_bullet", "IATatica_golpe_antes", function(self, a)
		M.golpe = nil
		M.esquivou = false
		if (M.erros.golpes or 0) >= 3 then return end
		M:tenta("golpes", function()
			if not self:_chk_can_take_dmg() or self:need_revive() or self:_chk_dmg_too_soon(a.damage) then return end
			M.golpe = { c = self:get_real_armor(), h = self:get_real_health() }
		end)
	end)
	Hooks:PostHook(PlayerDamage, "damage_bullet", "IATatica_golpe_depois", function(self, a)
		local g = M.golpe
		if not g then return end
		M.golpe = nil
		M:tenta("golpes", function()
			local c, h = self:get_real_armor(), self:get_real_health()
			local pc, ph = math.max(0, g.c - c), math.max(0, g.h - h)
			if ph > 0 then M.perdas = M.perdas or {} M.perdas[#M.perdas + 1] = { t = M:agora(), h = ph } end
			local u = a.attacker_unit
			M:golpe_visto(u and alive(u) and u:base()._tweak_table, pc, ph, a.damage, g.c > 0 and c <= 0, M.esquivou)
			M:conta(pc + ph > 0 and "tiros_sofridos" or "tiros_sem_dano")
			if pc + ph > 0 then M:sofreu(pc + ph) M:assina_acertou(a) end -- municao incendiaria da Fornalha
		end)
	end)

	-- PARTE 34: hora em que voce levantou
	Hooks:PostHook(PlayerDamage, "revive", "IATatica_levantou", function(self, calado) if not calado and self._unit == managers.player:player_unit() then M.levantou_t = M:agora() end end)

elseif S == "lib/units/weapons/raycastweaponbase" then
	-- Para a parte 9: tiro sem silenciador entrega a sua posicao.
	Hooks:PostHook(RaycastWeaponBase, "fire", "IATatica_tiro", function(self)
		if (M.erros.tiro or 0) >= 3 then return end
		M:tenta("tiro", function()
			local u = self._setup and self._setup.user_unit
			if u and u == managers.player:player_unit() then
				local t = M:agora()
				if not self:got_silencer() then M.tiro_t = t end
				-- cadencia de verdade: tempo entre um tiro e outro enquanto voce esta atirando
				local id = self.get_name_id and self:get_name_id()
				if id then
					M.cad, M.cad_t = M.cad or {}, M.cad_t or {}
					local a = M.cad_t[id]
					if a and t > a and t - a < 2 then M.cad[id] = M.cad[id] and M.cad[id] * 0.85 + (t - a) * 0.15 or t - a end
					M.cad_t[id] = t
				end
				if not M.disparo_t or t - M.disparo_t >= 0.5 or t < M.disparo_t then M.disparo_t = t M:viu_arma(self, 0.5) end
			end
		end)
	end)

elseif S == "lib/units/enemies/cop/copbase" then
	-- PARTE 27, armas pelo lugar. So no nascimento (com selecao); o joker recebe a arma normal.
	troca(CopBase, "default_weapon_name", function(orig) M.arma_normal = orig return function(self, sel, ...)
		if sel and M.nasce_g and M.nasce_g.iat_esq and Network:is_server() then M:tenta("lideres", M.esq_nasce, M, self) end
		local u = sel and Network:is_server() and M:ativo("pool") and M:tenta("pool", M.arma_ao_nascer, M, self)
		return u or orig(self, sel, ...)
	end end)

	if CopBase._update_visibility_state then Hooks:PostHook(CopBase, "_update_visibility_state", "IATatica_pecas", function(self, sim) if self.iat_pecas then M:esq_visivel(self, sim) end end) end

elseif S == "lib/units/enemies/cop/copbrain" then
	-- PARTE 48: gente dos esquadroes nao se rende (como o Winters), entao nao vira joker
	troca(CopBrain, "on_intimidated", function(orig) return function(self, ...)
		local b = alive(self._unit) and self._unit:base()
		if b and b.iat_esq then return end
		return orig(self, ...)
	end end)

elseif S == "lib/managers/hud/hudassaultcorner" then
	troca(HUDAssaultCorner, "_get_assault_strings", function(orig) return function(self, ...)
		if M.esq_barra and self._assault_mode == "normal" then return M:esq_textos() end
		return orig(self, ...)
	end end)

elseif S == "lib/units/enemies/cop/copinventory" then
	troca(CopInventory, "add_unit_by_name", function(orig) return function(self, ...)
		local r = orig(self, ...)
		local b = alive(self._unit) and self._unit:base()
		if b and b.iat_arma then M:tenta("pool", M.veste_arma, M, b, self) if b.iat_arma == "fogo" and not b.iat_luz then b.iat_luz = true M:tenta("fogo", M.acende, M, self._unit) end end
		return r
	end end)

	-- 1.1.1: quem entra no meio, ou nao tem a arma do mod, recebe a arma normal
	troca(CopInventory, "_send_equipped_weapon", function(orig) return function(self, ...)
		local i = M:tenta("sala", M.indice_da_rede, M, self)
		if i then self._unit:network():send("set_equipped_weapon", i, "", managers.blackmarket:outfit_string_from_cosmetics(nil)) return end
		return orig(self, ...)
	end end)
	troca(CopInventory, "save", function(orig) return function(self, dados, ...)
		orig(self, dados, ...)
		local i = dados and dados.inventory and M:tenta("sala", M.indice_da_rede, M, self)
		if i and dados.inventory.equipped_weapon_index then dados.inventory.equipped_weapon_index = i end
	end end)

elseif S == "lib/units/enemies/cop/huskcopinventory" then
	-- Do lado do cliente. Se nem assim houver modelo, usa a arma normal do policial em vez de fechar o jogo.
	troca(HuskCopInventory, "add_unit_by_name", function(orig) return function(self, nome, ...)
		local ok, tem = pcall(function() return M:garante(nome, M:chave_da(nome)) end)
		if ok and not tem then
			log("[IA Tatica] arma sem modelo neste jogo, usando a normal: " .. tostring(nome))
			local b = alive(self._unit) and self._unit:base()
			nome = b and b.default_weapon_name and b:default_weapon_name() or nome
		end
		return orig(self, nome, ...)
	end end)

elseif S == "lib/units/props/timergui" then
	-- PARTES 49 e 50: saber quais brocas estao ligadas
	Hooks:PostHook(TimerGui, "_start", "IATatica_broca", function(self) M:tenta("disputa", M.broca_ligou, M, self) end)

elseif S == "lib/managers/navigationmanager" then
	-- PARTE 26, agua: guarda o tamanho das areas quando o mapa carrega.
	if NavigationManager._load_nav_data then Hooks:PostHook(NavigationManager, "_load_nav_data", "IATatica_areas", function(self, d) M:tenta("agua", M.mede_areas, M, d, self._grid_size) end) end
	-- PARTE 19, formacao: se ja viram um tiro seu pegar varios, guardam mais distancia entre si.
	troca(NavigationManager, "add_pos_reservation", function(orig) return function(self, desc, ...)
		if M.C and M.C.sabe.graze and desc and desc.radius == 60 and M:ativo("formacao") then desc.radius = 95 end
		return orig(self, desc, ...)
	end end)

elseif S == "lib/states/missionendstate" then
	Hooks:PostHook(MissionEndState, "at_enter", "IATatica_fim", function()
		if M:vale() then M:tenta("relatorio", function() if M.em_assalto then M.em_assalto = false M:publica("Fim da partida") end end) end
	end)
end
