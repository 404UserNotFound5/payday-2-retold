-- CEREBRO DOS ESQUADROES (1.4.0). Camada so deles: agua, rotas, ondas e o resto da policia continuam iguais.
-- Por que existe: na Scarface Mansion (27/12/2026) a IA comum mandava cada grupo para uma "area" e cada um se espalhava. Muralha: escudos entre 5 e 76 m;
-- dozer sozinho a 14 m com a escolta a 40; Matilha nascendo a 2 m. Aqui o esquadrao anda como um corpo so: junta, marcha, toma posicao, entra no mesmo instante.
-- Regras do plano que valem aqui: ninguem e vidente (so a ultima posicao vista); ninguem em fila (2,2 m); fecha a saida antes de apertar; todos em alcance juntos, em arco;
-- quem atira de longe muda de lugar; mira e dano iguais aos de qualquer policial; folego e premio valem para eles tambem.
-- Peca-chave: ordem com pos marcada. O policial vai ate o ponto e, chegando, atira sem sair dele (CopLogicAttack._can_move).
local M = IATatica
if M.cerebro then return end
local TICK, PERTO = 0.4, 260
local LADO, FILA = 110, 190 -- meia largura e distancia entre linhas da coluna, em cm
local function vivo(u) return alive(u) and u:character_damage() and not u:character_damage():dead() end
local function dist(a, b) return mvector3.distance(a, b) end
local function plano(v) local r = mvector3.copy(v) mvector3.set_z(r, 0) if mvector3.length(r) < 1 then return Vector3(0, 1, 0) end mvector3.normalize(r) return r end
local function direita(d) return Vector3(d.y, -d.x, 0) end
local function onde(x) return x.u:movement():m_pos() end
local function anota(x) if MedidorIA then MedidorIA:grava("esquadrao", x) end end

-- ---------- CHAO E CAMINHO ----------
local function chao(p)
	local tr = managers.navigation:create_nav_tracker(p, true)
	local q, s = mvector3.copy(tr:field_position()), tr:nav_segment()
	managers.navigation:destroy_nav_tracker(tr)
	return q, s
end
-- Do centro ate a vaga, sem atravessar parede: para 45 cm antes dela
local function vaga(centro, p)
	local r = { trace = true, pos_from = centro, pos_to = p }
	local bateu = managers.navigation:raycast(r)
	local f = r.trace and r.trace[1] or p
	if bateu then
		local v = centro - f
		local l = mvector3.length(v)
		f = l > 60 and f + v * (45 / l) or centro
	end
	return (chao(f)), bateu
end
-- Linha de tiro: o mesmo raio que o jogo usa para o policial enxergar (conta porta, carro e objeto; o de cima so conta parede)
local function mira_ve(de, ate, olho) return not World:raycast("ray", de + math.UP * (olho or 150), ate + math.UP * 120, "slot_mask", managers.slot:get_mask("AI_visibility"), "ray_type", "ai_vision", "report") end
-- Alguem da dupla esta vendo um jogador agora? E a percepcao deles, nao a minha: ninguem adivinha. nil = nao da para saber
local function ve_jogador(L)
	local sei
	for _, x in ipairs(L) do
		local ld = x.u:brain()._logic_data
		if ld and ld.detected_attention_objects then
			sei = false
			for _, a in pairs(ld.detected_attention_objects) do if a.is_human_player and a.verified then return true end end
		end
	end
	return sei
end
local function visivel(de, ate, olho) return not World:raycast("ray", de + math.UP * (olho or 150), ate + math.UP * 120, "slot_mask", managers.slot:get_mask("world_geometry"), "report") end
local function mede(c)
	local l = { [1] = 0 }
	for i = 2, #c do l[i] = l[i - 1] + dist(c[i - 1], c[i]) end
	return { p = c, l = l, L = l[#l] or 0 }
end
-- Ponto a s cm do comeco do caminho, e para que lado ele segue ali
local function ponto(cam, s)
	local p, l = cam.p, cam.l
	if #p < 2 then return p[1], Vector3(0, 1, 0) end
	if s <= 0 then local d = plano(p[2] - p[1]) return p[1] + d * s, d end
	for i = 2, #p do
		if s <= l[i] or i == #p then
			local t = l[i] > l[i - 1] and math.min(1, (s - l[i - 1]) / (l[i] - l[i - 1])) or 1
			return p[i - 1] + (p[i] - p[i - 1]) * t, plano(p[i] - p[i - 1])
		end
	end
end
local function centro(L)
	local c = Vector3()
	for _, x in ipairs(L) do mvector3.add(c, onde(x)) end
	mvector3.multiply(c, 1 / math.max(1, #L))
	return c
end
-- Caminho do time ate um lugar. Sem retorno ainda, segue o antigo. evita = da a volta: nao passa a menos de 11 m de onde voce foi visto (senao, flanquear era passar do seu lado)
local DESVIO = 1100
-- O caminho novo se emenda nos ultimos 22 m ja andados: a coluna continua dobrando as mesmas esquinas em vez de recuar em linha reta
local function novo(T, l, t)
	local r, antes = {}, 0
	local v = T.cam
	if v and T.s and T.s > 200 and dist((ponto(v, T.s)), l[1]) < 900 then
		for s = math.max(0, T.s - 2200), T.s - 100, 200 do r[#r + 1] = (ponto(v, s)) end
		antes = mede(r).L + (r[#r] and dist(r[#r], l[1]) or 0)
	end
	for _, p in ipairs(l) do if not r[#r] or dist(r[#r], p) > 5 then r[#r + 1] = p end end
	if #r < 2 then r = l end
	T.cam, T.cam_t, T.s, T.ped = mede(r), t, antes + 150, nil
end
local function traca(self, gs, T, L, ate, t, evita, volta)
	if T.ped and t - T.ped < 3 then return end
	if T.cam and T.ate and t - T.cam_t < 45 and dist(T.ate, ate) < math.max(450, (T.cam.L - T.s) * 0.2) then return end -- longe, uma mudanca pequena de lugar nao vale um caminho novo
	local de, s = chao(onde(L[1]))
	local fim, f = chao(ate)
	local c
	if s == f then c = { { s, de }, { f, fim } }
	else
		local segs = managers.navigation._nav_segments
		for _, raio in ipairs(evita and { volta or DESVIO, DESVIO, DESVIO * 0.6 } or {}) do
			c = c or managers.navigation:search_coarse({ id = "iat_cer", from_seg = s, to_seg = f, access_pos = "swat", verify_clbk = function(n) return n == f or n == s or not segs[n] or dist(segs[n].pos, evita) > raio and gs:is_nav_seg_safe(n) end })
		end
		T.passa = evita and not c or nil
		if not c then c = managers.navigation:search_coarse({ id = "iat_cer", from_seg = s, to_seg = f, access_pos = "swat" }) end
	end
	T.ate = mvector3.copy(ate)
	if not c then T.ped, T.falhou = t, true return end
	local segs, tem = {}, {}
	for _, q in ipairs(c) do local a = gs:get_area_from_nav_seg_id(q[1]) for n in pairs(a and a.nav_segs or { [q[1]] = true }) do if not tem[n] then tem[n] = true segs[#segs + 1] = n end end end
	local bruto = { de }
	for i = 2, #c - 1 do bruto[#bruto + 1] = c[i][2] or managers.navigation._nav_segments[c[i][1]].pos end
	bruto[#bruto + 1] = fim
	T.n, T.ped, T.falhou = (T.n or 0) + 1, t, nil
	local n = T.n
	local function chega(p)
		if T.n ~= n then return end
		local l = {}
		for _, q in ipairs(p or {}) do if type(q) ~= "table" and q.x or type(q) == "table" and q.x then l[#l + 1] = q end end
		novo(T, #l >= 2 and l or bruto, t)
	end
	managers.navigation:search_pos_to_pos({ pos_from = de, pos_to = fim, id = "iat_cer" .. tostring(T):sub(-6) .. n, prio = 2, access_pos = managers.navigation:convert_access_flag("shield"), nav_segs = segs, result_clbk = chega })
	if not T.cam then novo(T, bruto, t) end
end

-- ---------- ORDEM INDIVIDUAL ----------
local function manda(self, gs, x, p, d, o, t)
	local b = x.u:brain()
	if not b then return end
	if x.u:movement():chk_action_forbidden("walk") then
		-- animacao que nunca termina (vista ao nascer): se nao saiu do lugar em 7 s, corta
		if not x.pp or dist(x.pp, onde(x)) > 40 then x.pp, x.pt = mvector3.copy(onde(x)), t
		elseif t - x.pt > 7 and (not x.ord or dist(onde(x), x.ord.pos) > 400) then
			x.pt = t
			self:conta("cer_destravou")
			x.u:movement():action_request({ type = "idle", body_part = 1, sync = true })
		end
		return
	end
	x.pp = nil
	local v = x.ord
	local minha = v and b:objective() == v.ob
	-- empacou? 11 s sem sair do lugar, longe da vaga. Ordem nova por cima so piora: solta, espera, e tenta por area, com o caminho que o jogo achar
	local eu = onde(x)
	if not x.mp or dist(x.mp, eu) > 60 or not v or v.ob.in_place then x.mp, x.mt = mvector3.copy(eu), t end
	if minha and t - x.mt > 11 and t - v.t > 9 and dist(eu, v.pos) > 300 then
		x.preso, x.mt = (x.preso or 0) + 1, t
		self:conta("cer_empacou")
		x.ord = nil
		b:set_objective(nil)
		x.livre = t + 0.8
		return
	end
	if x.livre and t < x.livre then return end
	-- freio: a corrida antiga continua mesmo com ordem nova. Na prova, tres escudos passaram 25 m da vaga e a Muralha marchou partida
	if minha and not v.ob.in_place then
		local d = dist(eu, v.pos)
		v.min = math.min(v.min or d, d)
		if d > v.min + 700 and d > 900 and t - v.t > 1 and (x.freios or 0) < 2 then
			x.freios = (x.freios or 0) + 1
			self:conta("cer_freou")
			x.u:movement():action_request({ type = "idle", body_part = 2, sync = true })
			x.ord = nil
			b:set_objective(nil)
			x.livre = t + 0.3
			return
		end
	elseif minha then x.freios = nil end
	if minha then
		if dist(v.pos, p) < (o.tol or 80) then
			-- chegou e foi empurrado para longe do lugar: volta
			if not (v.ob.in_place and dist(onde(x), v.pos) > 230) or t - v.t < 1.5 then return end
		elseif t - v.t < 0.8 then return end
		-- longe de voces o jogo pensa devagar: 3 a 6 s entre a ordem e o primeiro passo. Trocar a ordem antes disso recomeca a conta, e ele nunca sai da porta
		if not v.saiu then
			if v.de and dist(eu, v.de) > 60 or v.ob.in_place then v.saiu = true elseif t - v.t < 7 and dist(eu, v.pos) > 300 then return end
		end
	end
	if v and t - v.t < 0.8 then return end
	local q, s = chao(p)
	if dist(q, p) > 260 then return end
	local ob = { type = "defend_area", pos = q, rot = Rotation(d, math.UP), nav_seg = s, area = gs:get_area_from_nav_seg_id(s), haste = o.haste or "run", pose = o.pose or "stand", stance = "hos", attitude = "engage", path_ahead = true, iat_fica = true, forced = true } -- forced: sob fogo o jogo recusa ordem nova (supressao), e o esquadrao congelava no meio do ataque
	if x.preso and dist(eu, q) > 700 then ob.pos, ob.rot, ob.iat_fica, x.preso = nil, nil, nil, x.preso > 2 and nil or x.preso end
	if not b:is_available_for_assignment(ob) then return end
	-- caminho grosso ja pronto: poupa duas voltas do pensamento lento
	if ob.pos and dist(eu, q) > 500 then
		local tr = x.u:movement():nav_tracker()
		local ms = tr and tr:nav_segment()
		local c = ms and (ms == s and { { ms, mvector3.copy(eu) }, { s, mvector3.copy(q) } } or managers.navigation:search_coarse({ id = "iat_cer_u", from_seg = ms, to_seg = s, access_pos = b._logic_data and b._logic_data.char_tweak and b._logic_data.char_tweak.access or "swat" }))
		if c and #c >= 2 then if gs._merge_coarse_path_by_area then gs:_merge_coarse_path_by_area(c) end if #c >= 2 then ob.path_style, ob.path_data = "coarse_complete", c end end
	end
	if ob.area then gs:set_enemy_assigned(ob.area, x.u:key()) end
	x.ord = { pos = q, ob = ob, t = t, de = mvector3.copy(eu) }
	b:set_objective(ob)
end
local function no_lugar(L, raio)
	local n = 0
	for _, x in ipairs(L) do if x.ord and dist(onde(x), x.ord.pos) < raio then n = n + 1 end end
	return #L > 0 and n / #L or 0
end

-- ---------- FORMACOES ----------
-- Coluna dupla em ziguezague: segue as curvas do caminho e ninguem fica em fila na linha do tiro
local function coluna(self, gs, T, L, t, o)
	for i, x in ipairs(L) do
		local fil = math.floor((i - 1) / 2)
		local s = T.s - fil * FILA - (i % 2) * 70
		local c, d = ponto(T.cam, math.max(0, s))
		-- antes do comeco do caminho nao ha caminho: recua em linha reta so ate a parede
		manda(self, gs, x, vaga(chao(c), c + direita(d) * (i % 2 == 1 and LADO or -LADO) + d * math.min(0, s)), d, o or {}, t)
	end
end
-- Bolo: para juntar perto da porta. As vagas saem do proprio corredor: so pontos livres, a 1,2 m ou mais um do outro.
-- (Aneis em volta de um ponto nao serviam em lugar apertado: varias vagas caiam no mesmo canto e a reuniao levava 41 s.)
local function vagas_livres(cam, s0, n)
	local r = {}
	for _, ds in ipairs({ 0, 170, -170, 340, -340, 510, -510, 680, 850, 1020, 1190, 1360 }) do
		local s = s0 + ds
		if s >= 60 and s <= cam.L then
			local c, d = ponto(cam, s)
			c = chao(c)
			for _, l in ipairs({ 0, 140, -140, 280, -280 }) do
				local p, bateu = c, false
				if l ~= 0 then p, bateu = vaga(c, c + direita(d) * l) end
				if not bateu then
					local ok = true
					for _, q in ipairs(r) do if dist(q, p) < 120 then ok = false break end end
					if ok then r[#r + 1] = p if #r >= n then return r end end
				end
			end
		end
	end
	return r
end
local function bolo(self, gs, T, L, t)
	if not T.vagas or #T.vagas < #L and T.pediu ~= #L then T.vagas, T.pediu = vagas_livres(T.cam, T.lugar_s, math.max(#L, 15)), #L end
	for i, x in ipairs(L) do
		local p = T.vagas[(i - 1) % math.max(1, #T.vagas) + 1]
		if p then manda(self, gs, x, p, T.dir, { tol = 150 }, t) end
	end
end
-- Parede: escudos ombro a ombro na largura do lugar; o resto atras, aberto
local function parede(self, gs, L, c, d, t)
	local r, frente, atras = direita(d), {}, {}
	for _, x in ipairs(L) do if x.corpo == "escudo" then frente[#frente + 1] = x else atras[#atras + 1] = x end end
	local dir, esq = dist(c, (vaga(c, c + r * 330))), dist(c, (vaga(c, c - r * 330)))
	local cabe = math.max(1, math.min(#frente, math.floor((dir + esq) / 95) + 1))
	local meio = (dir - esq) / 2
	for i, x in ipairs(frente) do
		local lin, col = math.floor((i - 1) / cabe), (i - 1) % cabe
		local nesta = math.min(cabe, #frente - lin * cabe)
		manda(self, gs, x, vaga(c, c + r * (meio + (col - (nesta - 1) / 2) * 95) - d * (lin * 130)), d, { haste = "walk", tol = 60 }, t)
	end
	local base = 230 + math.max(0, math.ceil(#frente / cabe) - 1) * 130
	for i, x in ipairs(atras) do
		local lado = i == 1 and 0 or (i % 2 == 0 and 1 or -1) * math.floor(i / 2) * 220
		manda(self, gs, x, vaga(c, c + r * lado - d * (base + (i == 1 and 120 or 0))), d, { haste = "walk", tol = 90 }, t)
	end
	return frente
end
-- Escolta: o dozer na ponta e o grupo em volta DELE, onde quer que ele esteja
local function escolta(self, gs, L, doz, p, d, t, haste)
	local r = direita(d)
	table.sort(L, function(a, b) local ma, mb = a.arma == "muro" and 1 or 0, b.arma == "muro" and 1 or 0 if ma ~= mb then return ma < mb end return a.id < b.id end) -- escopeta ao lado do dozer, metralhadora atras
	manda(self, gs, doz, p, d, { haste = haste, tol = 100 }, t)
	local c, dd = mvector3.copy(onde(doz)), d
	local V = { { 1, -0.6 }, { -1, -0.6 }, { 0.55, -1.7 }, { -0.55, -1.7 }, { 1.5, -1.6 }, { -1.5, -1.6 } }
	local i = 0
	for _, x in ipairs(L) do if x ~= doz then
		i = i + 1
		local v = V[(i - 1) % #V + 1]
		manda(self, gs, x, vaga(chao(c), c + r * (v[1] * 210) + dd * (v[2] * 210)), d, { haste = "run", tol = 130 }, t)
	end end
end
-- Arco em volta do alvo, do lado por onde o time vem: todos no alcance ao mesmo tempo
local function arco(self, gs, T, L, alvo, t, raio)
	local a = chao(alvo)
	if not T.ang then T.ang = plano(centro(L) - alvo) end
	local d = T.ang
	for i, x in ipairs(L) do
		local g = (i - (#L + 1) / 2) * 27
		local v = Vector3(d.x * math.cos(g) - d.y * math.sin(g), d.x * math.sin(g) + d.y * math.cos(g), 0) -- angulos em graus, como o jogo usa
		manda(self, gs, x, vaga(a, a + v * (raio + (x.papel == "lider" and 250 or i % 2 * 70))), v * -1, { tol = 170 }, t)
	end
end

-- ---------- O QUE ELES SABEM ----------
function M:cer_ve(gs, t, A, B)
	B.sabe = B.sabe or {}
	local onde_ = {}
	for _, v in ipairs(self:onde_viram(gs)) do onde_[v.k] = v end
	for k, c in pairs(gs._player_criminals or {}) do
		if alive(c.unit) then
			local ve = next(self:testemunhas(c.unit)) ~= nil
			local s = B.sabe[k]
			if ve or not s and not onde_[k] then B.sabe[k] = { p = mvector3.copy(c.m_pos), t = t, k = k, u = c.unit, vis = ve }
			elseif onde_[k] and (not s or t - s.t > 4 and onde_[k].area ~= s.area) then B.sabe[k] = { p = mvector3.copy(onde_[k].pos), t = t, k = k, u = c.unit, area = onde_[k].area }
			else s.vis = false end
		end
	end
end
function M:cer_alvo(gs, t, A, B, c)
	local function vale(k) local r = gs._player_criminals and gs._player_criminals[k] return r and alive(r.unit) and not r.status and B.sabe[k] end
	if A.esq == "mira" and A.vinga and t - A.vinga.t < 25 and vale(A.vinga.k) then if B.alvo ~= A.vinga.k then self:conta("mira_vinga") end B.alvo, B.alvo_t = A.vinga.k, t return B.sabe[B.alvo] end -- a divida
	if B.alvo and t - B.alvo_t < 10 and vale(B.alvo) then return B.sabe[B.alvo] end
	local m, d
	for k in pairs(B.sabe) do
		if vale(k) then
			local x = dist(B.sabe[k].p, c) - (A.esq == "matilha" and self:sozinho(k) and 4000 or 0)
			if not d or x < d then m, d = k, x end
		end
	end
	if m then B.alvo, B.alvo_t = m, t return B.sabe[m] end
	for k, r in pairs(gs._criminals or {}) do -- todos os jogadores no chao: vale o companheiro mais perto
		if r.ai and alive(r.unit) and not r.status then local x = dist(r.m_pos, c) if not d or x < d then m, d = r, x end end
	end
	return m and { p = mvector3.copy(m.m_pos), t = t, u = m.unit, bot = true } or B.velho
end
-- Lugares em volta do alvo, em lados diferentes. vista = true quer linha de tiro; false quer estar escondido
function M:cer_pontos(gs, p, n, o)
	local l = {}
	for id, s in pairs(managers.navigation._nav_segments) do
		if not s.disabled and s.pos and gs._nav_seg_to_area_map[id] and math.abs(s.pos.z - p.z) < 380 then
			local d = dist(s.pos, p)
			if d >= o.min and d <= o.max and not next(gs._nav_seg_to_area_map[id].criminal.units) then l[#l + 1] = { p = s.pos, id = id, d = d, dir = plano(s.pos - p) } end
		end
	end
	table.sort(l, function(a, b) return a.d < b.d end)
	local feito = 0
	for _, x in ipairs(l) do -- ve ou nao ve: no maximo 45 raios por escolha
		if feito < 45 then x.v = (o.tiro and mira_ve or visivel)(x.p, p) feito = feito + 1 end
	end
	local r = {}
	for i = 1, n do
		local m, nota
		for _, x in ipairs(l) do
			if not x.usado then
				local s = 180
				for _, y in ipairs(r) do s = math.min(s, math.acos(math.max(-1, math.min(1, mvector3.dot(x.dir, y.dir))))) end
				local q = (i == 1 and o.de and -dist(x.p, o.de) / 60 or s) + (x.v == o.vista and 55 or 0) - x.d / 100
				if (i == 1 or s > (o.sep or 45)) and (not nota or q > nota) then m, nota = x, q end
			end
		end
		if not m then break end
		m.usado = true
		r[i] = m
	end
	return r
end

-- ---------- TIMES ----------
local function vivos_do(T) local l = {} for _, x in ipairs(T.x) do if vivo(x.u) then l[#l + 1] = x end end T.x = l return l end
local function monta(A)
	local ts = {}
	local um = A.esq == "muralha"
	for _, x in pairs(A.u) do
		local i = um and 1 or x.time or 1
		ts[i] = ts[i] or { x = {}, i = i }
		ts[i].x[#ts[i].x + 1] = x
	end
	local r = {}
	for i = 1, 6 do if ts[i] then
		-- lider na segunda linha; a ordem e fixa para ninguem trocar de lugar a toda hora
		table.sort(ts[i].x, function(a, b) local pa, pb = a.papel == "lider" and 1 or 0, b.papel == "lider" and 1 or 0 if pa ~= pb then return pa < pb end return a.id < b.id end)
		if #ts[i].x > 3 and ts[i].x[#ts[i].x].papel == "lider" then local l = table.remove(ts[i].x) table.insert(ts[i].x, 3, l) end
		r[#r + 1] = ts[i]
	end end
	return r
end
local function todos(B) local l = {} for _, T in ipairs(B.times) do for _, x in ipairs(vivos_do(T)) do l[#l + 1] = x end end return l end
-- Anda pelo caminho em formacao; so da o passo seguinte quando o grupo acompanhou
local function marcha(self, gs, T, L, t, passo, pausa)
	if not T.cam then return false end
	-- longe do fim do caminho: passos longos, e a ordem nova sai antes de pararem. Passo curto dava anda-e-para a 1,5 m/s
	local folga = PERTO
	if T.cam.L - T.s > 1600 then passo, folga = passo * 2, 650 end
	-- quem se perdeu longe (ate 1 em cada 3) nao segura o resto: alcanca depois
	local ok, conta = 0, 0
	for _, x in ipairs(L) do local d = x.ord and dist(onde(x), x.ord.pos) or 1e9 if d < folga then ok = ok + 1 conta = conta + 1 elseif d < 1300 then conta = conta + 1 end end
	local pronto = ok / math.max(#L * 0.67, conta)
	if not T.passo_t or pronto >= 0.7 and t - T.passo_t > (pausa or 0) or t - T.passo_t > 6 and pronto > 0.3 or t - T.passo_t > 14 then
		if T.s >= T.cam.L and pronto >= 0.6 then return true end
		T.s, T.passo_t = math.min(T.cam.L, T.s + passo), t
	end
	return false
end

-- ---------- COMPORTAMENTO DE CADA UM ----------
local PLANO = {}
local function muda(self, A, B, fase, t)
	B.fase, B.fase_t = fase, t
	self:conta("cer_" .. fase)
	anota({ ev = "fase", esq = A.esq, fase = fase })
end
local function fala(self, A, B, q, t, folga)
	if B.fala_t and t - B.fala_t < (folga or 25) then return end
	B.fala_t = t
	self:esq_diz(A.esq, q)
end
-- Pode entrar agora? Quem acabou de levantar tem folego, e o premio do dozer vale para todos
local function pode_entrar(self, a, t)
	return not (a.k and self:folego(a.k)) and not (self.premio_t and t < self.premio_t and self.premio_t - t < 9)
end
-- Cada time vai para o seu lugar, por lados diferentes. Devolve quantos chegaram
local function posiciona(self, gs, A, B, a, t, o)
	if not B.pontos or dist(B.pontos_p, a.p) > 1400 and t - B.pontos_t > 6 then
		local c = centro(todos(B))
		if B.pontos then B.refez = t end
		B.pontos, B.pontos_p, B.pontos_t = {}, mvector3.copy(a.p), t
		local l = self:cer_pontos(gs, a.p, #B.times, { min = o.min, max = o.max, vista = o.vista, sep = o.sep, de = c })
		-- o time do lider (o primeiro) fica com o caminho mais curto: e o ultimo a sair e o que menos se expoe
		local _, sc = chao(c)
		for _, q in ipairs(l) do
			local r = managers.navigation:search_coarse({ id = "iat_cer", from_seg = sc, to_seg = q.id, access_pos = "swat", verify_clbk = function(n) local g = managers.navigation._nav_segments[n] return n == q.id or n == sc or not g or dist(g.pos, a.p) > DESVIO end })
			local u, k = c, 0
			for i = 2, #(r or {}) do local z = r[i][2] or u k = k + dist(u, z) u = z end
			q.cam = r and k or 1e5
		end
		if l[1] and l[1].v ~= nil then table.sort(l, function(x, y) return x.cam < y.cam end) end
		for i, T in ipairs(B.times) do
			local q = l[i] or l[#l]
			B.pontos[T.i] = q and q.p or nil
			T.chegou, T.ang, T.cam, T.ped, T.passo_t = nil, nil, nil, nil, nil
		end
	end
	local n, tot = 0, 0
	-- Chegada combinada: quem tem o caminho mais curto segura o passo. Sem isto, na joalheria o bando do lider chegou 10 s antes dos outros e morreu sozinho
	local maior = 0
	for _, T in ipairs(B.times) do
		if #T.x > 0 and T.cam and not T.chegou then
			local r = T.cam.L - T.s
			if not T.r_v or r < T.r_v - 100 or r > T.r_v + 100 then T.r_v, T.r_t = r, t end
			if t - T.r_t < 11 then maior = math.max(maior, r) end -- time empacado nao segura ninguem
		end
	end
	for _, T in ipairs(B.times) do
		local L = vivos_do(T)
		if #L > 0 then
			tot = tot + 1
			local p = B.pontos[T.i]
			if not p then T.chegou = T.chegou or t
			elseif not T.chegou then
				traca(self, gs, T, L, p, t, a.p)
				if T.cam then
					local resta = T.cam.L - T.s
					local espera = resta < maior - 900 and resta < 3800 and t - B.fase_t < 40
					if espera then self:conta("cer_segurou_passo") T.r_t = t end
					local fim = not espera and marcha(self, gs, T, L, t, 600)
					coluna(self, gs, T, L, t, espera and { pose = "crouch" } or nil)
					if fim or T.falhou and t - B.fase_t > 8 then T.chegou = t end
				elseif T.falhou then T.chegou = t end
			else
				for _, x in ipairs(L) do -- no lugar: virado para o alvo, abaixado, esperando o sinal
					if x.ord then manda(self, gs, x, x.ord.pos, plano(a.p - onde(x)), { pose = "crouch", tol = 1e6 }, t) end
				end
			end
			if T.chegou then n = n + 1 T.primeiro = T.primeiro or t end
		end
	end
	if n > 0 then B.espera_t = B.espera_t or t end
	-- descobertos: um time perdeu um quarto da vida a caminho, ao alcance de voces. A surpresa acabou; dar a volta tomando tiro e so morrer. Todos atacam de onde estao
	B.v0 = B.v0 or {}
	for _, T in ipairs(B.times) do
		if #T.x > 0 then
			local v = 0
			for _, x in ipairs(T.x) do v = v + x.u:character_damage()._health end
			if not B.v0[T.i] or B.v0f ~= B.fase_t then B.v0[T.i] = v end
			if v < B.v0[T.i] * 0.75 and dist(centro(T.x), a.p) < 3200 then B.v0f = nil B.v0 = nil self:conta("cer_descobertos") return true end
		end
	end
	B.v0f = B.fase_t
	-- alvo que nao para quieto: se a maioria ja esta perto, vale mais entrar do que recomecar o cerco
	local perto, todos_ = 0, 0
	for _, T in ipairs(B.times) do for _, x in ipairs(T.x) do todos_ = todos_ + 1 if dist(onde(x), a.p) < 2400 then perto = perto + 1 end end end
	local parte = todos_ > 0 and perto / todos_ or 0
	local dt = t - B.fase_t
	local anda = B.refez and t - B.refez < 20 or dist(a.p, B.pontos_p) > 600 -- parado, esperam o cerco completo
	if anda and dt > 10 and parte >= 0.65 or dt > 26 and parte >= 0.4 then return true end
	return n >= tot or B.espera_t and t - B.espera_t > (o.paciencia or 14)
end
-- Alguem trombou com voce antes da hora. So vira ataque se 60% do esquadrao pode ajudar; senao, o time que trombou para onde esta
local function contato(self, B, a, metros)
	if not a.vis then return false end
	local bateu, perto, tot = nil, 0, 0
	for _, T in ipairs(B.times or {}) do for _, x in ipairs(T.x) do if vivo(x.u) then
		local d = dist(onde(x), a.p)
		tot = tot + 1
		if d < 2800 then perto = perto + 1 end
		if d < metros then bateu = T end
	end end end
	if bateu and perto < tot * 0.6 then if B.fase ~= "junta" and not bateu.chegou then bateu.chegou = B.t bateu.r_v = nil end return false end
	return bateu ~= nil
end
local function entrada(self, gs, A, B, a, t, o)
	B.espera_t = nil
	for _, T in ipairs(B.times) do T.ang, T.cam, T.ped = nil, nil, nil end
	if o.fumaca and gs.detonate_smoke_grenade and not gs:is_smoke_grenade_active() then
		local L = todos(B)
		if L[1] then gs:detonate_smoke_grenade(mvector3.copy(a.p + plano(centro(L) - a.p) * 350), mvector3.copy(onde(L[1])), tweak_data.group_ai.smoke_grenade_lifetime or 7.5, false) end
	end
	if o.luz and gs.detonate_smoke_grenade and not (a.k and self:indefeso(a.k)) then
		local L = todos(B)
		if L[1] then gs:detonate_smoke_grenade(mvector3.copy(a.p + plano(centro(L) - a.p) * 200), mvector3.copy(onde(L[1])), tweak_data.group_ai.flash_grenade_lifetime or 7.5, true) end
	end
	muda(self, A, B, "ataca", t)
end

-- MURALHA: um corpo so. Longe, coluna; perto, parede que anda 3 m, para, e anda de novo. Quem da a volta ganha tempo ate ela girar.
function PLANO.muralha(self, gs, A, B, a, t)
	local T = B.times[1]
	local L = T and vivos_do(T) or {}
	if #L == 0 then return end
	local c = centro(L)
	local d = dist(c, a.p)
	traca(self, gs, T, L, a.p, t)
	if not T.cam then return end
	local frente = d < 2800 and (a.vis or T.cam.L - T.s < 2200)
	if not frente then
		if B.fase == "ataca" and d > 3400 then muda(self, A, B, "marcha", t) end
		marcha(self, gs, T, L, t, 600)
		coluna(self, gs, T, L, t)
		return
	end
	if B.fase ~= "ataca" then muda(self, A, B, "ataca", t) fala(self, A, B, "tatica_1", t, 0) end
	if t - (T.passo_t or 0) > 1.7 and (no_lugar(L, 190) >= 0.7 or t - (T.passo_t or 0) > 6) and T.cam.L - T.s > 380 and pode_entrar(self, a, t) then T.s, T.passo_t = T.s + 350, t self:conta("cer_passo") end
	local p, dir = ponto(T.cam, T.s)
	p = chao(p)
	if dist(p, a.p) < 2200 and visivel(p, a.p) then dir = plano(a.p - p) end
	parede(self, gs, L, p, dir, t)
	fala(self, A, B, "tatica_2", t, 40)
end

-- FORNALHA: dois dozers por lados diferentes, cada um com a sua escolta em volta. Fecham as saidas, depois apertam e nao largam.
function PLANO.fornalha(self, gs, A, B, a, t)
	local mg = {} -- "talking guns" (manual de metralhadoras dos Marines): quando uma dupla para, a outra abre. O som nunca some, mas so metade atira de cada vez
	for _, x in ipairs(todos(B)) do if x.arma == "muro" then mg[#mg + 1] = x end end
	table.sort(mg, function(p, q) return p.id < q.id end)
	for i, x in ipairs(mg) do local b = x.u:base() if b then if #mg > 1 and not b.iat_vez then self:conta("mg_dupla") end b.iat_vez = #mg > 1 and i % 2 or nil end end
	local sem, com = {}, {}
	for _, T in ipairs(B.times) do
		local L = vivos_do(T)
		T.doz = nil
		for _, x in ipairs(L) do if x.papel == "azul" then T.doz = x end end
		if #L > 0 then if T.doz then com[#com + 1] = T else sem[#sem + 1] = T end end
	end
	if #com > 0 and #sem > 0 then -- o dozer deste time caiu: a escolta passa para o outro
		for _, T in ipairs(sem) do for _, x in ipairs(T.x) do com[1].x[#com[1].x + 1] = x end T.x = {} end
	end
	if B.fase == "marcha" then
		if posiciona(self, gs, A, B, a, t, { min = 1000, max = 2600, vista = false, sep = 60, paciencia = 18 }) or contato(self, B, a, 650) then if pode_entrar(self, a, t) then entrada(self, gs, A, B, a, t, {}) fala(self, A, B, "tatica_1", t, 0) end end
		return
	end
	if #com == 0 then return PLANO.matilha(self, gs, A, B, a, t) end
	for _, T in ipairs(com) do
		local L = vivos_do(T)
		local p = onde(T.doz)
		local d = dist(p, a.p)
		local perto = d < 900 and visivel(p, a.p)
		if perto then
			T.cam, T.ped = nil, nil
			local dir = plano(a.p - p)
			escolta(self, gs, L, T.doz, d < 420 and p or vaga(chao(a.p), a.p - dir * 360), dir, t, "run")
		else
			traca(self, gs, T, { T.doz }, a.p, t)
			if T.cam then
				-- a escolta ficou para tras: o dozer para e espera (fluxograma 11)
				local longe = 0
				for _, x in ipairs(L) do if x ~= T.doz and dist(onde(x), p) > 550 then longe = longe + 1 end end
				if longe <= (#L - 1) * 0.4 or t - (T.passo_t or 0) > 5 then
					local largo = d > 1600 -- longe, passo largo; perto, passo curto com a escolta colada
					if dist(p, (ponto(T.cam, T.s))) < (largo and 420 or 220) or t - (T.passo_t or 0) > 6 then T.s, T.passo_t = math.min(T.cam.L - 300, T.s + (largo and 900 or 420)), t end
				else self:conta("cer_dozer_esperou") end
				local q, dir = ponto(T.cam, T.s)
				escolta(self, gs, L, T.doz, q, dir, t, "run")
			end
		end
	end
	fala(self, A, B, "tatica_2", t, 35)
end

-- MATILHA: tres bandos em volta, escondidos. Duas sondagens curtas por lados diferentes; na terceira ficam ate o fim.
local SONDA, FRENESI = 9, 28
function PLANO.matilha(self, gs, A, B, a, t)
	if B.fase == "marcha" or B.fase == "some" then
		local some = B.fase == "some"
		local ok = posiciona(self, gs, A, B, a, t, some and { min = 1800, max = 3600, vista = false, sep = 60, paciencia = 6 } or { min = 1100, max = 2600, vista = false, sep = 60, paciencia = 14 })
		if some then if (ok and t - B.fase_t > 4) or t - B.fase_t > 11 then B.pontos, B.espera_t = nil, nil muda(self, A, B, "marcha", t) end
		elseif (ok or contato(self, B, a, 700)) and pode_entrar(self, a, t) then
			B.idas, B.chegou_t = (B.idas or 0) + 1, nil
			entrada(self, gs, A, B, a, t, { luz = B.idas % 3 == 0 })
			fala(self, A, B, a.k and self:sozinho(a.k) and "tatica_2" or "tatica_1", t, 20)
		end
		return
	end
	-- revezamento, como os lobos: na sondagem um bando descansa escondido e a cada ida e outro. Na terceira, todos
	local de_pe, folga = {}, nil
	for _, T in ipairs(B.times) do if #vivos_do(T) > 0 then de_pe[#de_pe + 1] = T end end
	if A.esq == "matilha" and #de_pe > 2 and (B.idas or 0) % 3 ~= 0 then folga = de_pe[B.idas % #de_pe + 1] end
	if folga and B.folga_ida ~= B.idas then B.folga_ida = B.idas self:conta("matilha_revezou") end
	for _, T in ipairs(de_pe) do if T ~= folga then arco(self, gs, T, vivos_do(T), a.p, t, 420) end end
	-- a conta comeca quando eles chegam em voce, nao quando recebem o sinal: na prova, a sondagem acabava com os bandos a 20 m
	if not B.chegou_t then
		local perto, tot = 0, 0
		for _, x in ipairs(todos(B)) do tot = tot + 1 if dist(onde(x), a.p) < 1300 then perto = perto + 1 end end
		if tot > 0 and perto / tot >= 0.35 or t - B.fase_t > 13 then B.chegou_t = t end
	end
	if B.chegou_t and t - B.chegou_t > (A.esq == "matilha" and (B.idas or 0) % 3 ~= 0 and SONDA or FRENESI) then
		B.pontos, B.espera_t = nil, nil
		if A.esq == "matilha" then fala(self, A, B, "saida_1", t, 6) end
		if self.esq_fumaca then self:esq_fumaca(gs, centro(todos(B))) end
		muda(self, A, B, "some", t)
	end
end

-- BRECHA DO TURNO (1.6): cega em sequencia. Cada luz cai, apita e estoura 3 s depois: da para virar o rosto ou atirar nela.
-- 0 s: Vespera avisa. 0,5 s: cai a 1a luz, na sua frente. 1,8 s: fumaca entre voce e a base. 2,6 s: cai a 2a luz, do lado de Vulto. 3,4 s: fumaca na porta do Sino.
-- 3,5 s: a 1a estoura. 3,8 s: entram. 5,6 s: a 2a estoura, com eles ja dentro.
-- Durante o ataque, mais uma luz a cada 5 s, no maximo duas, sempre de um lado diferente. Nunca com voce no chao nem de folego.
local BRECHA = { { 0.5, 1, true, 260 }, { 1.8, 1, false, 420 }, { 2.6, 2, true, 240 }, { 3.4, 3, false, 380 } } -- quando, de que time, luz?, a que distancia de voce
local ENTRAM = 3.8
local function joga(self, gs, B, a, i, luz, d)
	local T = B.times[i]
	if not T or #vivos_do(T) == 0 then T = B.times[1] end
	local L = T and vivos_do(T) or {}
	if #L == 0 or not gs.detonate_smoke_grenade or a.k and self:indefeso(a.k) then return end
	local de = onde(L[1])
	local dir = plano(de - a.p)
	local p = a.p + dir * d
	local m = World:raycast("ray", a.p + math.UP * 100, p + math.UP * 100, "slot_mask", managers.slot:get_mask("world_geometry"))
	if type(m) == "table" and m.position then p = m.position - dir * 40 - math.UP * 100 end -- nao joga dentro da parede
	local G = tweak_data.group_ai
	gs:detonate_smoke_grenade(mvector3.copy(p), mvector3.copy(de), luz and (G.flash_grenade_lifetime or 7.5) or (G.smoke_grenade_lifetime or 7.5), luz)
	self:conta(luz and "turno_luz" or "turno_fumaca")
end
-- TURNO DA NOITE: a base de Vespera prende pela frente; Vulto vem por tras; Sino abre a porta. Cinza cobre com fumaca. Os tres no mesmo segundo.
function PLANO.turno(self, gs, A, B, a, t)
	local pl = A.volta and A.volta.plano
	if B.fase == "marcha" then
		local ok = posiciona(self, gs, A, B, a, t, { min = 1000, max = 2800, vista = false, sep = 65, paciencia = pl == "cerco" and 26 or 18 })
		if ok and not B.disse then B.disse = true fala(self, A, B, "tatica_" .. math.random(2), t, 0) B.sinal, B.passo = t + ENTRAM, 1 end -- a fala avisa: da tempo de reagir
		while B.sinal and BRECHA[B.passo or 9] and t >= B.sinal - ENTRAM + BRECHA[B.passo][1] do local x = BRECHA[B.passo] B.passo = B.passo + 1 if pode_entrar(self, a, t) then joga(self, gs, B, a, x[2], x[3], x[4]) end end
		if (B.sinal and t >= B.sinal or contato(self, B, a, 600)) and pode_entrar(self, a, t) then B.surpresa = B.sinal ~= nil B.sinal = nil entrada(self, gs, A, B, a, t, B.surpresa and {} or { fumaca = true, luz = true }) B.luz_t, B.luzes = t + 5, 0 end
		return
	end
	for i, T in ipairs(B.times) do
		local L = vivos_do(T)
		if #L > 0 then
			-- a base (time 1) fica mais longe e segura a atencao; os outros entram
			arco(self, gs, T, L, a.p, t, T.i == 1 and 950 or 430)
		end
	end
	if B.luz_t and t >= B.luz_t and (B.luzes or 0) < 2 and pode_entrar(self, a, t) then B.luz_t, B.luzes = t + 5, (B.luzes or 0) + 1 joga(self, gs, B, a, B.luzes % 2 == 1 and 3 or 2, true, 260) end
	if t - B.fase_t > 16 then if self.esq_fumaca then self:esq_fumaca(gs, centro(todos(B))) end B.pontos, B.espera_t, B.disse = nil, nil, nil muda(self, A, B, "marcha", t) end -- some na fumaca
end

-- MIRA FRIA: duplas em angulos diferentes, longe, com linha de tiro. Atirou, muda de lugar. A dupla de Norte contorna, tambem de longe, e pega voces pelo outro lado.
function PLANO.mira(self, gs, A, B, a, t)
	if B.fase ~= "ataca" then muda(self, A, B, "ataca", t) end
	for _, T in ipairs(B.times) do
		local L = vivos_do(T)
		if #L > 0 then
			local vida = 0
			for _, x in ipairs(L) do vida = vida + x.u:character_damage()._health end
			local ferido = T.vida and T.vida - vida > 90
			local norte = T.i == 1 and #B.times > 1 and t - B.ini > 18
			local c = centro(L)
			local d = dist(c, a.p)
			local ve = ve_jogador(L)
			if ve == nil then ve = mira_ve(c, a.p) end
			-- atirador para no primeiro lugar de onde ENXERGA alguem; andar ate o ponto perfeito era virar alvo
			if T.meta and not T.chegou and (not norte or T.reto) and t - T.meta_t > 1 and d > (T.min or 850) and d < 3800 and ve then T.chegou, T.vida = t, vida for _, x in ipairs(L) do x.ord = nil manda(self, gs, x, vaga(chao(c), onde(x)), plano(a.p - onde(x)), { pose = mira_ve(onde(x), a.p, 85) and "crouch" or "stand" }, t) end self:conta("cer_mira_achou") end
			-- parada sem ver ninguem ha 5 s: o ponto nao serve mais
			if not T.chegou or ve then T.viu_t = t end
			local cega = T.chegou and t - (T.viu_t or t) > 5
			if cega then T.avanca = true self:conta("cer_mira_cega") T.fora = T.fora or {} T.fora[#T.fora + 1] = T.meta if #T.fora > 5 then table.remove(T.fora, 1) end end
			local perto = T.chegou and d < math.min(1000, (T.min or 850) * 0.75) and t - T.chegou > 2 -- voce chegou nela: larga o ponto
			if not T.meta or T.chegou and (t - T.chegou > 16 or ferido or perto or cega) or not T.chegou and t - T.meta_t > 32 then
				local tem = {}
				for _, Q in ipairs(B.times) do if Q ~= T and Q.meta then tem[#tem + 1] = Q.meta end end
				local l = self:cer_pontos(gs, a.p, 6, { min = norte and 1200 or 1600, max = 3600, vista = true, tiro = true, sep = 30 })
				-- vindo de longe, o primeiro lugar que enxerga ja e o mais longe possivel: para nele, desde que a 8,5 m ou mais
				local min = 850
				if T.chegou then T.rej = nil end
				do
					-- so serve ponto que enxerga o alvo. Longe nao ha? Mais perto. Nem perto? Anda ate voces e para assim que enxergar
					local function enxerga(z) local r = {} for _, q in ipairs(z) do if q.v then r[#r + 1] = q end end return r end
					l = enxerga(l)
					if #l == 0 then l = enxerga(self:cer_pontos(gs, a.p, 6, { min = 850, max = 1700, vista = true, tiro = true, sep = 30 })) self:conta("cer_mira_perto") end
					if #l == 0 or (T.rej or 0) >= 3 or T.avanca then T.avanca = nil l = { { p = a.p, v = true, reto = true } } self:conta("cer_mira_reto") end
				end
				local outros -- Norte: o lado oposto ao das outras duplas
				if norte and #tem > 0 then outros = Vector3() for _, y in ipairs(tem) do mvector3.add(outros, plano(y - a.p)) end end
				local m, nota
				for _, q in ipairs(l) do
					local ida = dist(q.p, c) -- muda de lugar, mas para um ponto perto (8 a 30 m)
					local s = math.min(ida, 1500) / 100 - math.max(0, ida - 3000) / 80 + (q.v and 12 or 0)
					for _, y in ipairs(tem) do if dist(y, q.p) < 900 then s = s - 20 end end
					if outros then s = s - 14 * mvector3.dot(plano(q.p - a.p), outros) / #tem end
					for _, y in ipairs(T.fora or {}) do if dist(y, q.p) < 500 then s = s - 60 end end
					if not nota or s > nota then m, nota = q, s end
				end
				if m then
					if T.meta then self:conta("cer_mira_mudou") end
					T.meta, T.meta_t, T.chegou, T.cam, T.ped, T.passo_t, T.vida, T.medida, T.min, T.reto = mvector3.copy(m.p), t, nil, nil, nil, nil, vida, nil, min, m.reto
					B.saiu = t
					if norte then fala(self, A, B, "tatica_1", t, 45) end
				end
			end
			if T.meta and not T.chegou then
				traca(self, gs, T, L, T.meta, t, not T.reto and a.p or nil, DESVIO)
				if T.cam and not norte and not T.reto and not T.medida then
					T.medida = true
					T.fora = T.fora or {}
					-- volta enorme, ou caminho que so existe passando por cima de voce: escolhe outro ponto (no maximo 3 vezes)
					if (T.cam.L > math.max(3000, dist(c, T.meta) * 1.6) or T.passa) and (T.rej or 0) < 3 then T.rej = (T.rej or 0) + 1 T.fora[#T.fora + 1] = T.meta T.meta, T.cam, T.ped = nil, nil, nil self:conta("cer_mira_longe") end
				end
				if not T.meta then elseif T.cam then if marcha(self, gs, T, L, t, 600) then T.chegou, T.vida = t, vida end coluna(self, gs, T, L, t) elseif T.falhou then T.meta = nil end
			elseif T.chegou then
				for _, x in ipairs(L) do if x.ord then manda(self, gs, x, x.ord.pos, plano(a.p - onde(x)), { pose = mira_ve(onde(x), a.p, 85) and "crouch" or "stand", tol = 1e6 }, t) end end
			end
		end
	end
	fala(self, A, B, "tatica_2", t, 50)
end

-- ---------- CICLO ----------
function M:cer_solta(A) -- devolve todos para a IA comum
	for _, x in pairs(A.u or {}) do
		if vivo(x.u) and x.ord and x.u:brain() and x.u:brain():objective() == x.ord.ob then x.u:brain():set_objective(nil) end
		x.ord = nil
	end
	for _, g in ipairs(A.g or {}) do g.iat_cerebro, g.iat_fixo = nil, nil end
	A.cer = nil
end
function M:cer_comanda(u) local A = self.E and self.E.at return A and A.cer and A.u[u:key()] ~= nil or false end
function M:cerebro(gs, t)
	local A = self.E.at
	local B = A.cer or { fase = "junta", fase_t = t, ini = t }
	A.cer = B
	if B.t and t >= B.t and t - B.t < TICK then return end
	B.t = t
	self:cer_ve(gs, t, A, B)
	local n = 0
	for _ in pairs(A.u) do n = n + 1 end
	if n == 0 then return end
	if B.fase == "junta" then
		-- todos se juntam a poucos metros da porta, longe de voces, antes de dar um passo
		if B.n ~= n then B.n, B.times, B.novo_t = n, monta(A), t end
		local L = todos(B)
		if #L == 0 then return end
		local a = self:cer_alvo(gs, t, A, B, onde(L[1]))
		if not a then return end
		B.velho = a
		local T = B.junta or {}
		B.junta = T
		T.x = L
		if not T.lugar then traca(self, gs, T, L, a.p, t) end
		if T.cam then
			if not T.lugar then -- decidido uma vez: o ponto de encontro nao anda
				local ate_ = math.min(1100, math.max(250, T.cam.L - 3000))
				for s = 250, ate_, 140 do -- escondido de todos; na prova, o encontro a vista virava tiro ao alvo dos bots
					local q, d = ponto(T.cam, s)
					local visto = false
					for _, c in pairs(gs._criminals or {}) do if alive(c.unit) and not c.is_deployable and c.status ~= "dead" and visivel(q, c.m_pos) then visto = true break end end
					if not visto then T.lugar, T.dir, T.lugar_s = q, d, s break end
				end
				if not T.lugar then T.lugar, T.dir = ponto(T.cam, 250) T.lugar_s = 250 end
				T.vida = nil
			end
			bolo(self, gs, T, L, t)
		end
		local nasceram = A.falta <= 0 and #A.pend == 0
		local vida = 0
		for _, x in ipairs(L) do vida = vida + x.u:character_damage()._health_ratio end
		if T.vida and T.nv == #L and T.vida - vida > 0.6 then B.ferido = true end -- estao atirando neles: ficar parado juntando seria morrer
		T.vida, T.nv = T.nv == #L and T.vida or vida, #L
		if nasceram and (no_lugar(L, 330) >= 0.8 or t - B.novo_t > (no_lugar(L, 900) >= 0.8 and 11 or 17)) or B.ferido and nasceram or t - B.ini > 45 or contato(self, B, a, 1200) then
			B.times, B.ini = monta(A), t
			for _, x in ipairs(L) do x.junto = true end
			local c = centro(L)
			local m = 0
			for _, x in ipairs(L) do m = m + dist(onde(x), c) end
			anota({ ev = "junto", esq = A.esq, n = #L, esp = m / #L / 100, alvo = dist(c, a.p) / 100 })
			self:esq_anuncia()
			B.fala_t = t
			muda(self, A, B, "marcha", t)
		end
		return
	end
	local L = todos(B)
	if #L == 0 then return end
	local c = centro(L)
	local a = self:cer_alvo(gs, t, A, B, c)
	if not a then return end
	B.velho = a
	for _, g in ipairs(A.g) do g.iat_para = a.k end
	PLANO[A.esq](self, gs, A, B, a, t)
	if t - (B.med or 0) > 4 then
		B.med = t
		local e, k = 0, 0
		for _, T in ipairs(B.times) do local l = vivos_do(T) if #l > 1 then local m = centro(l) for _, x in ipairs(l) do e = e + dist(onde(x), m) k = k + 1 end end end
		B.esp = k > 0 and e / k / 100 or 0
		anota({ ev = "coesao", esq = A.esq, fase = B.fase, n = #L, esp = B.esp, alvo = dist(c, a.p) / 100, ve = a.vis and 1 or 0 })
	end
end
