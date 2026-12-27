-- PARTE 26, agua (0.8). Longe, os grupos seguem as rotas e taticas de sempre.
-- A menos de 35 m ANDANDO de qualquer um do time (voce, bots, jokers), o grupo derrete (0.8.2: em linha reta, quem estava no andar de baixo contava como chegado): enquanto espera a hora de invadir junto, cada policial comum escorre: vai para a area vizinha mais "baixa" (mais perto de alguem do time) que ainda tem lugar.
-- Area cheia transborda para a do lado; sem outra saida, entra na sua sala. Especiais, ancoras e guardas nao escorrem.
-- So liga onde ha paredes: varias areas separadas em volta de voce.
local M = IATatica
if M.inunda then return end
local PERTO, FOLGA, PAREDES, RITMO, POR_VEZ, PASSOS, INVASAO, ANDANDO = 2500, 800, 6, 1.5, 8, 3, 16, 3500
local FORA = { tank = true, shield = true, taser = true, medic = true, spooc = true, sniper = true, phalanx_minion = true, phalanx_vip = true }
M.tam, M.caixa = M.tam or {}, M.caixa or {} -- area em m2 e bordas de cada segmento, lidas quando o mapa carrega

-- Chamado quando o jogo entrega a malha de navegacao: soma as salas de cada segmento.
-- d ja vem no formato 6 do jogo (quads e segments); chaves de segmento sao texto.
function M:mede_areas(d, grade)
	if not d or not d.segments or not d.visibility_groups or not d.quad_borders_x_pos then return end
	local g = (grade or 25) / 100
	for _, seg in pairs(d.segments) do
		local a, c = 0, { 1e9, -1e9, 1e9, -1e9 }
		for k, v in pairs(seg.vis_groups or {}) do
			local vg = d.visibility_groups[type(v) == "number" and v or k]
			for _, q in ipairs(vg and vg.quads or {}) do
				c[1], c[2] = math.min(c[1], d.quad_borders_x_neg[q] * g * 100), math.max(c[2], d.quad_borders_x_pos[q] * g * 100)
				c[3], c[4] = math.min(c[3], d.quad_borders_y_neg[q] * g * 100), math.max(c[4], d.quad_borders_y_pos[q] * g * 100)
				a = a + math.abs((d.quad_borders_x_pos[q] - d.quad_borders_x_neg[q]) * (d.quad_borders_y_pos[q] - d.quad_borders_y_neg[q])) * g * g
			end
		end
		if a > 0 then self.tam[tostring(seg.id)] = a self.caixa[tostring(seg.id)] = c end
	end
end
function M:lugares(s) local a = self.tam[tostring(s)] return a and math.max(2, math.min(9, a / 6)) or 5 end

-- Ha paredes aqui? Conta segmentos do mesmo piso com a borda a menos de 12 m. Nas partidas gravadas: 8 a 10; fugas abertas: 3 a 5.
function M:fechado(p, k)
	local n = 0
	for id, s in pairs(managers.navigation._nav_segments) do
		if not s.disabled and math.abs(s.pos.z - p.z) < 300 then
			local c = self.caixa[tostring(id)] or { s.pos.x - 300, s.pos.x + 300, s.pos.y - 300, s.pos.y + 300 }
			local dx, dy = math.max(c[1] - p.x, 0, p.x - c[2]), math.max(c[3] - p.y, 0, p.y - c[4])
			if dx * dx + dy * dy < 1200 ^ 2 then n = n + 1 end
		end
	end
	k = k or 1
	self.paredes = self.paredes or {}
	self.paredes[k] = self.paredes[k] and self.paredes[k] * 0.7 + n * 0.3 or n
	return self.paredes[k] >= PAREDES
end

-- Todos da partida: jogadores, bots, jokers e torretas. Cada um vale onde foi VISTO por ultimo, e so em lugar com paredes.
-- Torreta e alvo secundario: custa 10 m a mais, para nao tirar gente de quem esta jogando.
function M:alvos(gs)
	local t, V = self:agora(), self.vistos or {}
	if self.alv and t >= self.alv.t and t - self.alv.t < 0.9 then return self.alv end
	self.vistos = V
	local eu, l, tem = managers.player:player_unit(), {}, {}
	eu = eu and alive(eu) and eu:key()
	local function olha(k, area, extra)
		if not area then return end
		tem[k] = true
		local v = V[k]
		if k == eu and self:ativo("estimada") and self.visto and self.visto.area then
			v = { t = t, area = self.visto.area }
		else
			local sabe = not v or v.t > t or t - v.t > self:nv().esquece
			if not sabe and v.area ~= area then
				for _, c in pairs(gs._police) do
					local ld = alive(c.unit) and c.unit:brain() and c.unit:brain()._logic_data
					local at = ld and ld.detected_attention_objects and ld.detected_attention_objects[k]
					if at and at.verified then sabe = true break end
				end
			end
			if sabe or v.area == area then v = { t = t, area = area } end
		end
		V[k] = v
		if self:fechado(v.area.pos, k) then l[#l + 1] = { k = k, area = v.area, pos = v.area.pos, seg = v.area.pos_nav_seg, extra = extra or 0 } end
	end
	for k, c in pairs(gs._criminals) do if alive(c.unit) and c.status ~= "dead" then olha(k, c.area, c.is_deployable and 1000 or c.ai and self:ativo("foco") and 1200) end end
	for k, u in pairs(gs._converted_police or {}) do if alive(u) then olha(k, gs:get_area_from_nav_seg_id(u:movement():nav_tracker():nav_segment()), self:ativo("foco") and 1800) end end
	for k in pairs(V) do if not tem[k] then V[k] = nil if self.paredes then self.paredes[k] = nil end end end
	l.t = t
	self.alv = l
	return l
end
local function perto(l, p) local m for _, a in ipairs(l) do local d = mvector3.distance(p, a.pos) if not m or d < m then m = d end end return m or math.huge end

-- Inundacao: sai de todos os alvos ao mesmo tempo; cada segmento sabe a distancia ate o mais perto. O cheio custa mais.
function M:inunda(gs, l)
	local t, I = self:agora(), self.agua or {}
	if I.t and t < I.t then I = {} end -- partida nova
	self.agua = I
	if I.D and I.l == l and t >= I.t and t - I.t < 1 then return I end
	local n = {}
	for k, c in pairs(gs._police) do
		if alive(c.unit) and not (gs._converted_police and gs._converted_police[k]) then -- joker nao ocupa vaga de policial
			local s = I.vai and I.vai[k] and t - I.vai[k].t < 6 and I.vai[k].s or c.tracker:nav_segment()
			n[s] = (n[s] or 0) + 1
		end
	end
	local alvos, fontes, portas = {}, {}, {}
	for _, a in ipairs(l) do alvos[a.seg] = true for p in pairs(self:grafo().volta[a.seg] or {}) do portas[p] = true end fontes[a.seg] = math.min(fontes[a.seg] or math.huge, a.extra) end
	local function extra(j) if alvos[j] then return 0 end return 3 * math.max(0, (n[j] or 0) / self:lugares(j) - 0.5) end
	I.D = self:busca("todos", setmetatable({ todos = fontes }, { __index = self:grafo().volta }), extra)
	I.C = self:busca("todos", setmetatable({ todos = fontes }, { __index = self:grafo().volta })) -- caminho limpo, sem o custo da lotacao
	I.n, I.l, I.alvos, I.portas, I.t, I.vai = n, l, alvos, portas, t, I.vai or {}
	return I
end

-- Proximo passo de quem esta em "de". Devolve segmento ou nil (represa: fica onde esta e segura a porta).
function M:gota(I, de)
	if I.alvos[de] then return end
	local vizinhas = self:grafo().ida[de] or {}
	-- os dois ultimos seguram a porta; em escada ou corredor apertado, um so, senao viram rolha e ninguem mais desce
	if (I.n[de] or 0) <= math.min(2, math.floor(self:lugares(de) / 2)) then for a in pairs(I.alvos) do if vizinhas[a] then return end end end
	local m, k
	local aqui = I.D[de] or math.huge
	for v, d in pairs(vizinhas) do
		local x = I.D[v]
		if x and x + d <= aqui + 1400 then
			local cheio = (I.n[v] or 0) >= self:lugares(v)
			local pedagio = 0
			if cheio and not I.portas[v] and not I.alvos[v] and I.n[v] < self:lugares(v) + 5 then cheio, pedagio = false, 600 end -- lugar de passagem cheio atrasa, mas nao tranca
			if I.alvos[v] and (I.n[de] or 0) < math.min(4, self:lugares(de) * 0.7) then cheio = true end -- so entra com pressao atras
			if not cheio then x = x + d + pedagio + math.random() * 100 if not k or x < k then m, k = v, x end end
		end
	end
	return m
end

-- Perto de verdade: em linha reta e pelo caminho. Sem caminho conhecido, nao conta.
local function chegou(I, l, c, folga)
	local d = I.C and I.C[c.tracker and c.tracker:nav_segment()]
	return d and d < ANDANDO + folga and perto(l, c.m_pos) < PERTO + folga or false
end
-- Grupo de ataque com metade da gente perto derrete: conta como pronto (a invasao combinada decide a hora) e comeca a escorrer.
-- Sem isso o jogo acharia que ele nunca chega, porque policial que escorre esta sempre andando.
function M:derrete(gs, l, I)
	for _, g in pairs(gs._groups) do
		local o = g.objective
		if g.has_spawned and o and o.type == "assault_area" and o.moving_out and o.moving_in then -- invadindo: quem escorre nunca para, entao a invasao termina por tempo
			o.iat_inv = o.iat_inv or self:agora()
			if o.iat_escorre and self:agora() - o.iat_inv > INVASAO then o.moving_out, o.moving_in = nil, nil g.in_place_t = self:agora() self:conta("invasao_fim") end
		elseif g.has_spawned and o and o.type == "assault_area" and o.moving_out and not o.follow_unit and not o.iat_fixo and not g.iat_fixo and not g.iat_guarda and not g.iat_roubo and not g.iat_foi and not g.iat_ancora then
			local n, la = 0, 0
			for _, c in pairs(g.units) do n = n + 1 if chegou(I, l, c, 0) then la = la + 1 end end
			if n > 0 and la >= n * 0.5 then o.moving_out = nil g.in_place_t = self:agora() self:conta("derreteu") end
		end
	end
end

-- Policial comum, sem estar trocando tiro, de grupo que derreteu ou esta invadindo: na invasao, quem acha a porta cheia da a volta.
local function serve(self, gs, k, c, t)
	local g = c.group
	local o = g and g.objective
	if not o or o.type ~= "assault_area" or o.follow_unit or g.iat_fixo or o.iat_fixo or g.iat_guarda or g.iat_roubo or g.iat_foi or g.iat_ancora or o.moving_out and not o.moving_in then return end
	if not alive(c.unit) or FORA[c.unit:base()._tweak_table or ""] or tostring(c.unit:base()._tweak_table):find("tank") then return end
	local b = c.unit:brain()
	local ob = b:objective()
	if not ob or ob.grp_objective ~= o then return end
	local ld = b._logic_data
	local at = ld and ld.attention_obj
	if at and at.verified and at.verified_t and t - at.verified_t < 1.5 then return end
	return o, b
end

-- Todas as saidas de onde te viram estao com gente ha 4 s: a central avisa, no maximo a cada 90 s.
function M:cerco(gs, l, I)
	local t, eu = self:agora(), managers.player:player_unit()
	eu = eu and alive(eu) and eu:key()
	local a
	for _, x in ipairs(l) do if x.k == eu then a = x end end
	if not a then self.cerco_t = nil return end
	local n, cheias = 0, 0
	for p in pairs(self:grafo().volta[a.seg] or {}) do n = n + 1 end
	local tem = {}
	for k, c in pairs(gs._police) do if alive(c.unit) and not (gs._converted_police and gs._converted_police[k]) then tem[c.tracker:nav_segment()] = true end end
	for p in pairs(self:grafo().volta[a.seg] or {}) do if tem[p] then cheias = cheias + 1 end end
	if n < 2 or cheias < n then self.cerco_t = nil return end
	if not self.cerco_t or t < self.cerco_t then self.cerco_t = t end
	if t - self.cerco_t >= 4 and (t - (self.cerco_av or -999) >= 90 or t < self.cerco_av) then
		self.cerco_av = t
		self:conta("cercos")
		self:radio("cerco fechado, todas as saidas cobertas", "cerco")
	end
end
function M:escorre(gs)
	local t, A = self:agora(), gs._task_data and gs._task_data.assault
	if not A or not A.active or A.phase ~= "build" and A.phase ~= "sustain" then return end
	local todos = self:alvos(gs)
	if not todos[1] then return end
	local I = self:inunda(gs, todos)
	self:derrete(gs, todos, I)
	self:cerco(gs, todos, I)
	I.vez = I.vez or {}
	local l = {}
	for k, c in pairs(gs._police) do
		local d = perto(todos, c.m_pos)
		if chegou(I, todos, c, I.vez[k] and FOLGA or 0) and t - (I.vez[k] or -99) >= RITMO then l[#l + 1] = { k = k, c = c, d = d } end
	end
	table.sort(l, function(a, b) return a.d < b.d end) -- a frente anda primeiro e abre lugar
	local feitos = 0
	for _, x in ipairs(l) do
		if feitos >= POR_VEZ then break end
		local o, b = serve(self, gs, x.k, x.c, t)
		if o then
			local de = x.c.tracker:nav_segment()
			local rota, seg = { { de, mvector3.copy(x.c.m_pos) } }, de
			for _ = 1, PASSOS do -- planeja adiante: ordem de um passo so deixa o policial parado esperando a proxima
				local v = self:gota(I, seg)
				if not v then break end
				rota[#rota + 1] = { v, mvector3.copy(managers.navigation._nav_segments[v].pos) }
				seg = v
				if I.alvos[v] then break end
			end
			I.vez[x.k] = t
			local a = seg ~= de and gs:get_area_from_nav_seg_id(seg)
			if a and not (I.vai[x.k] and I.vai[x.k].s == seg and t - I.vai[x.k].t < 6) then
				local ob = gs._create_objective_from_group_objective(o, x.c.unit)
				if ob and b:is_available_for_assignment(ob) then
					ob.area, ob.nav_seg, ob.path_data, ob.path_style, ob.pos = a, seg, rota, "coarse_complete", nil
					gs:set_enemy_assigned(a, x.k)
					b:set_objective(ob)
					I.n[seg], I.n[de] = (I.n[seg] or 0) + 1, math.max(0, (I.n[de] or 1) - 1)
					I.vai[x.k] = { s = seg, t = t }
					feitos = feitos + 1
					o.iat_escorre = true
					self:conta("gotas")
					if I.alvos[seg] then self:conta("transbordou") end
				end
			end
		end
	end
end
