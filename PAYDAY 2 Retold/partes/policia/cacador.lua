-- PARTE 29, o dozer azul como cacador (0.8.2). Ele nao segue a ordem do grupo: gruda em voce e te mantem no alcance do fogo (10 m).
-- Tres travas do jogo o deixavam longe: a ordem de grupo so para para atacar a 2 m; no ataque, o dozer corre para um ponto a 15 m do outro lado de voce;
-- e ele pensa a cada 1,5 s. Continua sem adivinhar: vai para onde a policia te viu por ultimo. No recuo do assalto, volta a obedecer o grupo.
local M = IATatica
if M.caca then return end
local GRUDA, SOLTA, SEGUE, PRESSA, PENSA, MUDOU = 450, 900, 400, 1.15, 0.4, 800
-- GRUDA: mais perto que isso ele para e queima. SOLTA: ate aqui briga; alem, vem andando. SEGUE: quanto voce precisa andar para ele refazer o caminho.

function M:azul(unit) local b = unit and alive(unit) and unit:base() return b and b.iat_arma == "fogo" and self:ativo("fogo") or false end

-- Ao nascer: um pouco mais rapido que o verde, so ele. Correndo voce escapa; andando, nao.
function M:vira_cacador(unit)
	self.cacadores = self.cacadores or {}
	self.cacadores[#self.cacadores + 1] = { u = unit }
end
-- So depois de nascer por completo: o movimento e montado depois da arma
local function apressa(unit)
	local mov = unit:movement()
	local c = mov and mov._action_common_data
	if not c or not c.char_tweak or not c.char_tweak.move_speed then return false end
	local novo = {}
	for k, v in pairs(c.char_tweak) do novo[k] = v end
	novo.move_speed = deep_clone(c.char_tweak.move_speed)
	for _, pose in pairs(novo.move_speed) do
		if type(pose) == "table" and pose.run then for _, dir in pairs(pose.run) do for k, v in pairs(dir) do dir[k] = v * PRESSA end end end
	end
	c.char_tweak = novo
	return true
end
-- 1.0: 75% da vida do dozer minigun (era 100%; no No Mercy durou 25 a 83 s). Os outros dozers nao mudam.
local VIDA = 0.75
local function encorpa(unit)
	local d, mini = unit:character_damage(), tweak_data.character.tank_mini
	local v = mini and type(mini.HEALTH_INIT) == "number" and mini.HEALTH_INIT * VIDA
	if not d or type(v) ~= "number" or type(d._HEALTH_INIT) ~= "number" or v <= d._HEALTH_INIT then return end
	local parte = (d._health or d._HEALTH_INIT) / d._HEALTH_INIT
	d._HEALTH_INIT, d._health = v, v * parte
	if d._HEALTH_GRANULARITY then d._HEALTH_INIT_PRECENT = v / d._HEALTH_GRANULARITY end
end

-- Quem ele caca e onde: voce, onde foi visto por ultimo. Se voce caiu ou esta preso, o companheiro mais perto dele.
function M:presa(gs, unit)
	if self:varios(gs) then -- PARTE 45: com mais jogadores, ele caca o do grupo dele; sem grupo, o mais perto
		local c = gs._police[unit:key()]
		local k = c and c.group and c.group.iat_para
		local r, d = k and self:alvo_vale(gs, k)
		if not r then for q in pairs(gs._player_criminals) do local x = self:alvo_vale(gs, q) local y = x and mvector3.distance(x.m_pos, unit:movement():m_pos()) if y and (not d or y < d) then k, r, d = q, x, y end end end
		if r then
			local f = self.FI and self.FI[k]
			if f and f.visto then return r.unit, f.visto.area, f.visto.pos end
			return r.unit, r.area, r.unit:movement():nav_tracker():field_position()
		end
	end
	local eu = managers.player:player_unit()
	local r = eu and alive(eu) and gs._criminals[eu:key()]
	if r and r.status ~= "dead" and r.status ~= "disabled" then
		local v = self:ativo("estimada") and self.visto or nil
		if v and v.area and v.pos then return eu, v.area, v.pos end
		if r.area then return eu, r.area, r.unit:movement():nav_tracker():field_position() end
	end
	local m, area, onde, quem
	for _, c in pairs(gs._criminals) do
		if alive(c.unit) and not c.is_deployable and not c.status and c.area and c.unit:movement() then
			local d = mvector3.distance(c.m_pos, unit:movement():m_pos())
			if not m or d < m then m, area, onde, quem = d, c.area, c.unit:movement():nav_tracker():field_position(), c.unit end
		end
	end
	return quem, area, onde
end

-- Ordem individual, a cada meio segundo: so quando ele nao esta brigando de perto.
function M:caca(gs)
	local t, A = self:agora(), gs._task_data and gs._task_data.assault
	for i = #(self.cacadores or {}), 1, -1 do
		local x = self.cacadores[i]
		local u = x.u
		if not alive(u) or u:character_damage():dead() then table.remove(self.cacadores, i)
		elseif not x.veloz then x.veloz = true apressa(u) if not u:base().iat_esq then encorpa(u) end
		elseif self:cer_comanda(u) then -- o dozer da Fornalha anda com a escolta (cerebro.lua)
		elseif A and A.active and (A.phase == "build" or A.phase == "sustain") then
			local c = gs._police[u:key()]
			local g = c and c.group
			local o = g and g.objective
			local b = u:brain()
			local ld = b and b._logic_data
			local alvo, area, pos = self:presa(gs, u)
			if o and o.type == "assault_area" and ld and alvo and area and pos and not u:movement():chk_action_forbidden("walk") and not (ld.path_fail_t and t - ld.path_fail_t < 3) then
				local at = ld.attention_obj
				local d, mesmo = mvector3.distance(c.m_pos, pos), math.abs(pos.z - c.m_pos.z) < 250
				local briga = b._current_logic_name == "attack" and at and at.verified_t and t - at.verified_t < 1.2 and math.abs(at.m_pos.z - c.m_pos.z) < 250 and (at.verified_dis or at.dis or 0) < SOLTA * 1.4
				local seg, de = area.pos_nav_seg, c.tracker:nav_segment()
				-- 0.9.1: ordem nova toda hora fazia ele parar e recomecar. Agora so se voce mudou de lugar de verdade, se o grupo tomou a ordem dele ou se ele empacou.
				if not x.mp or t < x.mt or mvector3.distance(x.mp, c.m_pos) > 80 then x.mp, x.mt = mvector3.copy(c.m_pos), t end
				local velho = x.o
				local dt = velho and t >= velho.t and t - velho.t or 99
				local longe = not mesmo or d > GRUDA
				local mudou = dt >= 2.5 and (dt > 90 or not velho or velho.seg ~= seg or mvector3.distance(velho.pos, pos) > MUDOU) or dt >= 1 and x.ob and b:objective() ~= x.ob and longe or t - x.mt > 3 and dt >= 3 and longe
				-- 1.6: te ve de perto e nao esta em combate (andando para outro ponto, ou parado porque ja "chegou"): larga a ordem e parte para cima.
				-- No First World Bank um ficou 12 s parado a 18 m, e outro passou a 9 m de voce, os dois sem acender o fogo.
				local ve = at and at.unit == alvo and at.verified and mesmo and (at.verified_dis or at.dis or 1e6) < 1700
				if ve and b._current_logic_name ~= "attack" and t - (x.larga or -9) > 1.5 and not self:folego(alvo:key()) then
					local ob = gs._create_objective_from_group_objective(o, u)
					if ob and b:is_available_for_assignment(ob) then
						ob.area, ob.nav_seg, ob.pos, ob.attitude, ob.haste, ob.path_style, ob.path_data = area, seg, nil, "engage", "run", nil, nil
						ob.interrupt_dis, ob.interrupt_suppression, ob.follow_unit = -1, nil, nil -- -1: qualquer inimigo a vista interrompe a viagem
						x.larga, x.ob, x.mt, x.o = t, ob, t, { t = t, seg = seg, pos = mvector3.copy(pos) }
						b:set_objective(ob)
						self:conta("azul_partiu")
					end
				elseif not briga and mudou then
					local ob = gs._create_objective_from_group_objective(o, u)
					if ob and b:is_available_for_assignment(ob) then
						-- 0.9.2: sem ponto exato. Com a sua posicao em ob.pos, o jogo achava "inimigo no destino", entrava em ataque a 50 m e ele congelava onde nasceu
						ob.area, ob.nav_seg, ob.pos = area, seg, nil
						ob.interrupt_dis, ob.interrupt_suppression, ob.follow_unit, ob.distance = SOLTA, nil, nil, nil
						-- o caminho quem calcula e o jogo: ele sabe por onde dozer passa. O caminho pronto da 0.8.2 podia mandar por corda ou janela, e ele ficava parado
						ob.attitude, ob.haste, ob.path_style, ob.path_data, ob.path_ahead = "engage", "run", nil, nil, true
						x.ob, x.mt = ob, t
						gs:set_enemy_assigned(area, u:key())
						b:set_objective(ob)
						x.o = { t = t, seg = seg, pos = mvector3.copy(pos) }
						self:conta("azul_vem")
					end
				end
			end
		end
	end
end

-- Dentro do ataque: corre direto para voce, nao para o outro lado; a menos de 4,5 m para e queima. Devolve true se ja resolveu a vez dele.
function M:caca_ataque(data)
	local my, foco = data.internal_data, data.attention_obj
	if my.has_old_action or not foco or foco.reaction < AIAttentionObject.REACT_COMBAT then return end
	TankCopLogicAttack._process_pathing_results(data, my)
	local d = foco.verified_dis or foco.dis or 0
	if foco.verified and d < GRUDA then
		if my.walking_to_chase_pos or my.pathing_to_chase_pos or my.chase_path or my.chase_pos then TankCopLogicAttack._cancel_chase_attempt(data, my) end
		if not my.turning and not data.unit:movement():chk_action_forbidden("walk") then CopLogicAttack._chk_request_action_turn_to_enemy(data, my, data.m_pos, foco.m_pos) end
		self:conta("azul_queima")
		return true
	end
	local tr = foco.nav_tracker
	local eu, v = managers.player:player_unit(), self.visto
	local p = tr and (not foco.verified and foco.unit == eu and self:ativo("estimada") and v and v.pos or tr:field_position())
	if not p then return end
	-- voce andou: refaz o caminho em vez de terminar o antigo
	if my.walking_to_chase_pos and my.iat_para and mvector3.distance(my.iat_para, p) > SEGUE and data.t - (my.iat_para_t or 0) > 1 then TankCopLogicAttack._cancel_chase_attempt(data, my) end
	if not my.walking_to_chase_pos and not my.pathing_to_chase_pos and not my.chase_path then
		my.chase_pos = mvector3.copy(p)
		my.iat_para, my.iat_para_t = mvector3.copy(p), data.t
	end
end
M.PENSA_AZUL = PENSA

-- PARTE 47, giro do minigun (1.1.2). Nas gravacoes, 2 tiros dele em meio segundo derrubavam quem ja estava ferido: nao havia o que fazer.
-- Se ele nao atirava em voce ha mais de 4 s, os primeiros 0,8 s passam ao lado, chegando perto: som, clarao e rastro avisam. Depois, dano normal.
-- Roda no PC de quem leva o tiro. No PC de um amigo, vale quando o dono da sala tambem tem o mod.
local GIRO, ESQUECE = 0.8, 4
function M:avisa_giro() return self:ativo("giro") or self.cfg.ligado and self.cfg.giro and self.tenho and (self.erros.giro or 0) < 3 or false end
function M:giro(a, t, pos)
	local b, u = a._ext_base, a._attention and a._attention.unit
	if not u or not alive(u) then return end
	local G, k = b.iat_giro or {}, u:key()
	b.iat_giro = G
	if G.k ~= k or not G.viu or t - G.viu > ESQUECE or t < G.viu then G.ini, G.k, G.lado = t, k, math.random() < 0.5 and 1 or -1 self:conta("giro") end
	G.viu = t
	local f = (t - G.ini) / GIRO
	if f >= 1 then return end
	local v = pos - a._shoot_from_pos
	local lado = Vector3(v.y, -v.x, 0) -- de lado, na horizontal: nunca no corpo
	if mvector3.normalize(lado) < 1 then lado = Vector3(1, 0, 0) end
	return pos + lado * (G.lado * (220 - 100 * f)) + math.UP * 15
end
