-- Comandante de rotas: primeiro o caminho, depois o grupo. Nenhuma rota leva mais de 40% da forca se houver outra.
-- Usa os segmentos de navegacao do jogo, porque a lista de areas vizinhas perde caminhos de mao unica (buracos no teto).
local M = IATatica
if M.nova_rota then return end
local TETO, JANELA = 0.4, 75

function M:nova_rota() self.R = { uso = {}, refugio = {}, vistas = {}, pontos = {}, n = 0 } self.ancora = nil end
M:nova_rota()

local function dist(a, b) return mvector3.distance(a, b) end
-- Fila de prioridade simples
local function poe(h, c, v) local i = #h + 1 h[i] = { c, v } while i > 1 do local p = math.floor(i / 2) if h[p][1] <= h[i][1] then break end h[p], h[i] = h[i], h[p] i = p end end
local function tira(h) local r, n = h[1], #h h[1] = h[n] h[n] = nil n = n - 1 local i = 1 while true do local a, m = i * 2, i if a <= n and h[a][1] < h[m][1] then m = a end if a + 1 <= n and h[a + 1][1] < h[m][1] then m = a + 1 end if m == i then break end h[m], h[i] = h[i], h[m] i = m end return r end

function M:grafo()
	local t, R = self:agora(), self.R
	if R.g and t >= R.gt and t - R.gt < 5 then return R.g end
	local segs, ida, volta = managers.navigation._nav_segments, {}, {}
	for id, s in pairs(segs) do
		if not s.disabled then
			ida[id] = ida[id] or {}
			for o in pairs(s.neighbours) do local v = segs[o] if v and not v.disabled then local d = dist(s.pos, v.pos) ida[id][o] = d volta[o] = volta[o] or {} volta[o][id] = d end end
		end
	end
	R.g, R.gt = { ida = ida, volta = volta }, t
	return R.g
end
-- Menor custo a partir de um segmento. extra(seg) >= 0 encarece o segmento.
function M:busca(de, arestas, extra)
	local D, P, h, feito = { [de] = 0 }, {}, {}, {}
	poe(h, 0, de)
	while h[1] do
		local x = tira(h)
		local i = x[2]
		if not feito[i] then
			feito[i] = true
			for j, d in pairs(arestas[i] or {}) do local c = x[1] + d * (1 + (extra and extra(j) or 0)) if c < (D[j] or math.huge) then D[j] = c P[j] = i poe(h, c, j) end end
		end
	end
	return D, P
end
local function volta_ate(P, de, para) local r, i = { para }, para while i ~= de do i = P[i] if not i then return end table.insert(r, 1, i) end return r end

-- Segmentos do mesmo corredor: vizinhos no mesmo piso, a menos de 9 m. Longe do alvo, um corredor inteiro conta como um lugar so.
function M:corredor(seg, alvo)
	local R, segs = self.R, managers.navigation._nav_segments
	R.cor = R.cor or {}
	local l = R.cor[seg]
	if not l then
		l = { seg }
		local s = segs[seg]
		if s then local g = self:grafo() for _, lado in ipairs({ g.ida[seg] or {}, g.volta[seg] or {} }) do for o in pairs(lado) do if o ~= seg and dist(s.pos, segs[o].pos) < 900 and math.abs(s.pos.z - segs[o].pos.z) < 200 then l[#l + 1] = o end end end end
		R.cor[seg] = l
	end
	if alvo and segs[seg] and segs[alvo] and dist(segs[seg].pos, segs[alvo].pos) < 900 then return { seg } end
	return l
end
-- Quanto da forca recente passou por um segmento (0 a 1). Com alvo, olha o corredor inteiro.
function M:quente(seg, fora, alvo)
	local cor = alvo and self:corredor(seg, alvo) or { seg }
	local t, tot, n = self:agora(), 0, 0
	for g, u in pairs(self.R.uso) do
		if t - u.t > JANELA or u.t > t then self.R.uso[g] = nil elseif g ~= fora then tot = tot + u.n for _, c in ipairs(cor) do if u.segs[c] then n = n + u.n break end end end
	end
	return tot > 0 and n / tot or 0, tot
end
-- Parte mais disputada de um caminho. O segmento de saida e o do alvo nao contam: sao os mesmos para todos.
function M:aperto(segs, fora, alvo, desde)
	local m = 0
	for i = desde or 2, #segs do if segs[i] ~= alvo then m = math.max(m, (self:quente(segs[i], fora, alvo))) end end
	return m
end
function M:registra(g, segs) local s = {} for _, i in ipairs(segs) do s[i] = true end self.R.uso[g] = { t = self:agora(), n = math.max(1, g.size or 1), segs = s, porta = segs[#segs] } end
local function ids(c) local r = {} for i, p in ipairs(c) do r[i] = p[1] end return r end
local function comprimento(segs) local s, n = managers.navigation._nav_segments, 0 for i = 2, #segs do n = n + dist(s[segs[i - 1]].pos, s[segs[i]].pos) end return n end

-- Procura outra rota para o grupo g com ordem o. Devolve area, caminho.
function M:outra_rota(gs, g, o, alvo)
	local de, padrao = g.objective.area.pos_nav_seg, ids(o.coarse_path)
	local _, tot = self:quente(de, g)
	local ap0, ruim = self:aperto(padrao, g, alvo.pos_nav_seg), self:falhou(o.area)
	-- divide desde cedo: a cota de cada caminho depende de quantas entradas existem (ex.: 5 entradas = 26%), sem passar de 40%
	local portas0, ne = self:entradas(gs, alvo), 0
	for _ in pairs(portas0) do ne = ne + 1 end
	local cota = math.max(0.2, math.min(TETO, 1.3 / math.max(1, ne)))
	if g.iat_tema == "flanco" or g.iat_tema == "silencio" then cota = cota * 0.6 end -- grupo de flanco evita ainda mais o caminho comum
	if tot < 4 or (ap0 <= cota and ruim < 2) then return end
	local proibido = {}
	for s in pairs(alvo.nav_segs) do proibido[s] = true end
	local quente = {}
	local function extra(j) if proibido[j] then return 50 end local q = quente[j] if not q then q = 10 * self:quente(j, g, alvo.pos_nav_seg) quente[j] = q end return q end
	local D, P = self:busca(de, self:grafo().ida, extra)
	local portas = {}
	for _, a in pairs(portas0) do
		local d = D[a.pos_nav_seg]
		if d and gs:is_area_safe(a) and not next(a.criminal.units) then portas[#portas + 1] = { a = a, c = d + 600 * self:falhou(a) - (self.R.refugio[a.pos_nav_seg] and 800 or 0) } end
	end
	table.sort(portas, function(x, y) return x.c < y.c end)
	local function acha(a, b) return a == b and { { a } } or managers.navigation:search_coarse({ id = "IATatica_rota", from_seg = a, to_seg = b, access_pos = gs._get_group_acces_mask(g), verify_clbk = callback(gs, gs, "is_nav_seg_safe") }) end
	local limite = comprimento(padrao) * 2.2 + 3000
	local melhor, ap = nil, ruim >= 2 and 1 or ap0 - 0.04
	for i = 1, math.min(4, #portas) do
		local a = portas[i].a
		local c = acha(de, a.pos_nav_seg)
		local x = c and self:aperto(ids(c), g, alvo.pos_nav_seg) or 1
		if c and x > cota then -- mesmo destino por outro caminho: passa por um ponto que a rota comum nao usa
			local tem, meu, dif = {}, volta_ate(P, de, a.pos_nav_seg) or {}, {}
			for _, s in ipairs(ids(c)) do tem[s] = true end
			for _, s in ipairs(meu) do if not tem[s] and not proibido[s] then dif[#dif + 1] = s end end
			local via = dif[math.ceil(#dif / 2)]
			local c1 = via and acha(de, via)
			local c2 = c1 and acha(via, a.pos_nav_seg)
			if c2 then
				for q = 2, #c2 do c1[#c1 + 1] = c2[q] end
				local y = self:aperto(ids(c1), g, alvo.pos_nav_seg)
				if y < x then c, x = c1, y end
			end
		end
		if c and x < ap and #c < 60 and comprimento(ids(c)) <= limite then melhor, ap = { a, c }, x end
		if melhor and ap <= cota * 0.6 then break end
	end
	if not melhor then self:conta("rota_unica") return end
	return melhor[1], melhor[2]
end
-- Areas de onde da para entrar na area do alvo (inclui queda de teto)
function M:entradas(gs, alvo)
	local r = {}
	for s in pairs(alvo.nav_segs) do for o in pairs(self:grafo().volta[s] or {}) do local a = gs._nav_seg_to_area_map[o] if a and a ~= alvo then r[a.id] = a end end end
	return r
end
-- Peso de cada ponto de surgimento: o que cairia na rota ja cheia perde chance
function M:esfria(gs, lista)
	local u, pk = managers.player:player_unit(), self:para_ja()
	local reg = self:outro(pk) or u and alive(u) and gs._criminals[u:key()]
	local _, tot = self:quente(0)
	if not reg or not reg.area then return end
	local R, t, alvo = self.R, self:agora(), reg.area.pos_nav_seg
	if not R.volta or R.volta.alvo ~= alvo or t - R.volta.t > 4 or t < R.volta.t then local _, P = self:busca(alvo, self:grafo().volta) R.volta = { alvo = alvo, t = t, P = P } end
	if tot < 4 then return end
	local ne = 0
	for _ in pairs(self:entradas(gs, reg.area)) do ne = ne + 1 end
	local cota = math.max(0.3, math.min(TETO, 1.6 / math.max(1, ne)))
	local total, memo = 0, {}
	for _, c in ipairs(lista) do
		local s = c.group.nav_seg
		if s and not memo[s] then local cam, i = {}, s while i and i ~= alvo and #cam < 80 do cam[#cam + 1] = i i = R.volta.P[i] end memo[s] = math.max(0.03, 1 - self:aperto(cam, nil, alvo, 1) / cota) end
		c.wght = c.wght * (memo[s] or 1)
		total = total + c.wght
	end
	return total > 0 and total or nil
end
-- PARTE 18 (0.9), dozer pelas costas: o grupo do dozer prefere nascer do lado onde ha menos policia em volta de voce.
-- Foi a melhor de 10 ideias para o dozer, confirmada com sorteios novos. So muda ONDE: a soma dos pesos dos dozers fica igual, entao nao vem mais dozer.
function M:costas(gs, lista)
	local eu, pk = managers.player:player_unit(), self:para_ja()
	local reg = self:outro(pk) or eu and alive(eu) and gs._criminals[eu:key()]
	local v = self:ativo("estimada") and self:visto_de(pk)
	local a = v and v.area or reg and reg.area
	if not a then return end
	local x, y, n = 0, 0, 0
	for k, c in pairs(gs._police) do
		if c.m_pos and not (gs._converted_police and gs._converted_police[k]) then
			local dx, dy = c.m_pos.x - a.pos.x, c.m_pos.y - a.pos.y
			local d = math.sqrt(dx * dx + dy * dy)
			if d > 1 and d < 4000 then x, y, n = x + dx, y + dy, n + 1 end
		end
	end
	local m = math.sqrt(x * x + y * y)
	if n < 4 or m < n * 300 then return end -- pouca gente, ou ja espalhada por todos os lados: nao ha costas
	local antes, depois, l = 0, 0, {}
	for _, c in ipairs(lista) do
		local p = c.group and c.group.pos
		if p and tostring(c.group_type or ""):find("bull_rush") and (c.wght or 0) > 0 then
			local dx, dy = p.x - a.pos.x, p.y - a.pos.y
			local d = math.max(1, math.sqrt(dx * dx + dy * dy))
			local lado = (dx * x + dy * y) / (d * m) -- 1 = junto da policia, -1 = pelas costas
			antes, l[#l + 1] = antes + c.wght, c
			c.wght = c.wght * (lado < -0.3 and 4 or lado < 0.3 and 1.5 or 0.4)
			depois = depois + c.wght
		end
	end
	if #l < 2 then for _, c in ipairs(l) do c.wght = antes end return end
	for _, c in ipairs(l) do c.wght = c.wght * antes / depois end
	self:conta("dozer_costas")
	local total = 0
	for _, c in ipairs(lista) do total = total + (c.wght or 0) end
	return total
end
-- Grupo que acabou de nascer ja conta na rota mais curta dele (quem nasce em cima da porta nunca recebe ordem de caminho)
function M:nasceu(g, seg)
	local V = self.R.volta
	if not V or not seg then return end
	local cam, i = {}, seg
	while i and i ~= V.alvo and #cam < 80 do cam[#cam + 1] = i i = V.P[i] end
	if #cam > 0 then self:registra(g, cam) end
end
function M:resumo_rotas()
	local t, portas, tot, cont = self:agora(), {}, 0, {}
	for _, u in pairs(self.R.uso) do if t - u.t <= JANELA then tot = tot + u.n portas[u.porta] = (portas[u.porta] or 0) + u.n end end
	local n, m = 0, 0
	for _, v in pairs(portas) do n = n + 1 m = math.max(m, v) end
	return n, tot > 0 and m / tot or 0
end

-- Pontos de valor: marcadores da missao (so os do jogo, de numero; os de outros mods tem nome)
local VALE = { power = 3, saw = 3, drill = 3, fix = 3, defend = 3, generic_interact = 2, methlab = 2, c4 = 2, computer = 2, hack = 2, ["goto"] = 1, loot = 1, door = 2, question = 1 }
function M:marcadores()
	local r = {}
	local w = managers.hud and managers.hud._hud and managers.hud._hud.waypoints or {}
	for id, d in pairs(w) do
		local p = type(id) == "number" and (d.position or d.init_data and d.init_data.position)
		local ic = tostring(d.init_data and d.init_data.icon or "")
		if p and not ic:find("lootdrop") and not ic:find("escape") and not ic:find("kill") then
			local v = 0
			for k, x in pairs(VALE) do if ic:find(k) then v = math.max(v, x) end end
			if v > 0 then r[#r + 1] = { id = id, p = p, v = v } end
		end
	end
	table.sort(r, function(a, b) return a.v > b.v end)
	return r
end
-- Segmento mais perto de um ponto (prefere o mesmo piso)
function M:segmento(p)
	if managers.navigation.get_nav_seg_from_pos then return managers.navigation:get_nav_seg_from_pos(p, true) end
	local m, d
	for id, s in pairs(managers.navigation._nav_segments) do if not s.disabled then local x = math.sqrt((s.pos.x - p.x) ^ 2 + (s.pos.y - p.y) ^ 2) + 4 * math.max(0, math.abs(s.pos.z - p.z) - 150) if not d or x < d then m, d = id, x end end end
	return m, d
end
