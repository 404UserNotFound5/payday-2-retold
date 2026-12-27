-- PARTE 45, perfil por jogador (1.0). Cada jogador de verdade tem a sua ficha, feita so do que a policia VIU ele fazer.
-- A cada grupo que nasce, a central escolhe primeiro PARA QUEM, depois O QUE mandar: quem nao fura escudo e esta sozinho recebe escudo, mesmo que o parceiro fure.
-- Ideia do Vermintide 2 (codigo lido em 26/12): ele mede a "solidao" de cada jogador e manda especial atras do mais isolado.
-- Com um jogador so, nada muda: vale a central de sempre.
local M = IATatica
if M.fichas then return end
local SOZINHO, DEMORA, LEVE = 1800, 5, 0.5 -- cm ate o companheiro mais perto; segundos assim; peso de quem nao e o alvo do grupo

-- PARA CADA JOGADOR (1.1). Ate 4: cada um tem ficha, folego, abertura, arma e "onde foi visto" proprios.
local function dono() local u = managers.player and managers.player:player_unit() return u and alive(u) and u:key() or nil end
-- Devolve o registro do jogo se k for um amigo (nao o dono da sala); nil se for voce, ninguem, ou se ele nao esta na partida
function M:outro(k)
	if not k or k == dono() or not self:ativo("perfil") then return end
	local gs = managers.groupai and managers.groupai.state and managers.groupai:state()
	local c = gs and gs._player_criminals and gs._player_criminals[k]
	return c and alive(c.unit) and c or nil
end
-- Para quem e o grupo que esta nascendo agora
function M:para_ja() local p, t = self.para, self:agora() return p and t >= p.t and t - p.t < 1 and p.k or nil end
-- Onde este jogador foi visto por ultimo
function M:visto_de(k) if self:outro(k) then local v = self:ficha(k).visto return v end return self.visto end

local function humanos(gs)
	local self = M
	local r, n = {}, 0
	for k, c in pairs(gs._player_criminals or {}) do if alive(c.unit) and (c.status ~= "dead" or self and self:no_chao(c.unit)) and not c.is_deployable then r[k] = c n = n + 1 end end
	return r, n
end
-- Ha mais de um jogador de verdade nesta partida?
function M:varios(gs)
	if not gs or not gs._player_criminals or not self:ativo("perfil") then return false end
	local t = self:agora()
	if self.var_t and t >= self.var_t and t - self.var_t < 0.5 then return self.var_v end
	local _, n = humanos(gs)
	self.var_t, self.var_v = t, n >= 2
	return self.var_v
end
function M:ficha(k)
	self.FI = self.FI or {}
	local f = self.FI[k]
	if not f then f = { fura = 0, n = 0, rend = {}, dist = nil } self.FI[k] = f end
	return f
end
-- Uma vez por segundo: quem esta sozinho e onde cada um foi visto por ultimo
function M:fichas(gs)
	local t = self:agora()
	if self.fi_t and t >= self.fi_t and t - self.fi_t < 1 then return end
	if self.fi_t and t < self.fi_t then self.FI, self.VG = {}, {} end -- partida nova
	self.fi_t = t
	if not self:varios(gs) then return end
	local H = humanos(gs)
	-- quem volta da prisao vem com outro corpo: a ficha acompanha a pessoa, pela vaga na sala (1 a 4). Saiu e entrou outro: ficha nova
	local rede = managers.network and managers.network.session and managers.network:session()
	self.VG = self.VG or {}
	for k, c in pairs(H) do
		local ok, p = pcall(function() return rede and rede:peer_by_unit(c.unit) end)
		local n = ok and p and p.id and p:id()
		if n then
			local v = self.VG[n]
			if not v or v.p ~= p then self.VG[n] = { p = p, k = k } self:ficha(k).vaga = n
			elseif v.k ~= k then
				local f = self.FI and self.FI[v.k]
				if f then f.so, f.caido, f.visto, f.rast, f.para_t, f.para_p = nil, nil, nil, nil, nil, nil self.FI[v.k] = nil self.FI[k] = f end
				v.k = k self:ficha(k).vaga = n
			end
		end
	end
	for k in pairs(self.FI or {}) do if not H[k] then self.FI[k].so = nil end end
	for k, c in pairs(H) do
		local f, m = self:ficha(k), math.huge
		for q, o in pairs(gs._char_criminals or {}) do if q ~= k and alive(o.unit) and not o.status then m = math.min(m, mvector3.distance(c.m_pos, o.m_pos)) end end
		if m > SOZINHO then f.so = f.so or t else f.so = nil end
		local caido = c.status ~= nil
		if f.caido and not caido then f.levantou = t end
		if caido and not f.caido then -- quem estava em cima quando ele caiu ganha credito
			local mk, md
			for g in pairs(self:testemunhas(c.unit)) do for _, u in pairs(type(g) == "table" and g.units or {}) do if alive(u.unit) then local d = mvector3.distance(u.m_pos, c.m_pos) if d < 1500 and (not md or d < md) then mk, md = self:especie(u.unit:base()._tweak_table), d end end end end
			if mk then f.rend[mk] = (f.rend[mk] or 0) + 1 end
		end
		f.caido = caido
		if next(self:testemunhas(c.unit)) and c.area then f.visto = { t = t, area = c.area, pos = mvector3.copy(c.unit:movement():nav_tracker():field_position()) } end
	end
end
function M:sozinho(k) local f = self.FI and self.FI[k] return f and f.so and self:agora() - f.so >= DEMORA or false end

-- Um jogador matou um policial na frente de testemunhas
function M:anota_abate(gs, quem, morto, info)
	local k = quem:key()
	if not self:varios(gs) or not (gs._player_criminals or {})[k] or not next(self:testemunhas(quem)) then return end
	local f, d = self:ficha(k), mvector3.distance(morto:movement():m_pos(), quem:movement():m_pos()) / 100
	f.n = f.n + 1
	f.dist = f.dist and f.dist * 0.85 + d * 0.15 or d
	if (morto:base()._tweak_table or ""):find("shield") and info.variant == "bullet" then
		f.esc = (f.esc or 0) + 1
		local v = quem:movement():m_pos() - morto:movement():m_pos()
		mvector3.normalize(v)
		if mvector3.dot(morto:movement():m_fwd(), v) > 0.5 then f.fura = f.fura + 1 self:conta("perfil_fura") end
	end
end
function M:fura_escudo(k) local f = self.FI and self.FI[k] return f and f.fura >= 2 or false end

-- Quanto cada especie de tropa vale contra este jogador
function M:fraqueza(k)
	local f, r = self:ficha(k), { choque = 1, pesado = 1, escudo = 1, cloaker = 1, fuzil = 1 }
	local function x(e, v) r[e] = r[e] * v end
	local furo = self:furo(k)
	if furo == "principal" then x("escudo", 0.2) x("choque", 1.3) x("cloaker", 1.2) elseif furo == "secundaria" then x("escudo", 1.1) elseif f.n >= 4 then x("escudo", 1.6) end
	if self:sozinho(k) then x("escudo", 1.6) x("cloaker", 1.8) x("choque", 1.4) x("fuzil", 0.8) end
	if f.dist and f.n >= 4 then if f.dist > 16 then x("cloaker", 1.4) x("escudo", 1.2) elseif f.dist < 8 then x("fuzil", 1.3) x("cloaker", 0.8) end end
	for e, n in pairs(f.rend) do x(e, 1 + 0.25 * math.min(3, n)) end
	return r
end
-- Quem recebe o proximo grupo: divide a forca por igual e puxa um pouco para quem esta sozinho. Caido e recem-levantado ficam para depois.
function M:proximo_alvo(gs)
	if not self:varios(gs) then return end
	local H, tem, t = humanos(gs), {}, self:agora()
	for _, g in pairs(gs._groups) do if g.iat_para and (g.size or 0) > 0 then tem[g.iat_para] = (tem[g.iat_para] or 0) + g.size end end
	local m, v
	for k, c in pairs(H) do
		if not c.status and c.area then
			local f = self:ficha(k)
			local x = (self:sozinho(k) and 1.35 or 1) * (f.levantou and t - f.levantou < 6 and 0.4 or 1) / (4 + (tem[k] or 0))
			if not v or x > v then m, v = k, x end
		end
	end
	return m
end
local function vale(gs, k) local c = gs._player_criminals and gs._player_criminals[k] return c and alive(c.unit) and not c.status and c.area and c or nil end
M.alvo_vale = function(_, gs, k) return vale(gs, k) end

-- Durante a ordem, o grupo so "ve" o jogador dele. Quem divide a mesma area continua junto. Devolve o que tirou.
function M:esconde_outros(gs, g, fora)
	if not g.iat_para or not self:varios(gs) then return fora end
	local meu = vale(gs, g.iat_para)
	if not meu then g.iat_para = self:proximo_alvo(gs) meu = g.iat_para and vale(gs, g.iat_para) if not meu then return fora end self:conta("perfil_troca") end
	self.escondidas = {} -- areas com outro jogador: contam para saber se um parceiro ja esta na porta de alguem
	for k, c in pairs(gs._player_criminals) do
		if k ~= g.iat_para then
			local v = self:visto_de(k)
			for _, a in ipairs({ c.area or false, v and v.area or false }) do
				if a and a ~= meu.area and a.criminal.units[k] then fora = fora or {} fora[#fora + 1] = { a, k, a.criminal.units[k] } a.criminal.units[k] = nil self.escondidas[a] = true end
			end
		end
	end
	return fora
end
-- Peso de um humano que nao e o alvo do grupo, se o alvo tambem esta a vista
function M:peso_humano(data, lista)
	local p = data.group and data.group.iat_para
	if not p or not lista[p] or not lista[p].verified or not self:ativo("perfil") then return end
	return p, LEVE
end

-- Policia nao adivinha onde estao os amigos: sem ninguem vendo, os grupos vao para onde cada um foi visto por ultimo, pelo mesmo tempo que vale para voce
function M:lembra_outros(gs)
	local l = {}
	if not self:varios(gs) then return l end
	for k, c in pairs(gs._player_criminals) do
		local v = c.area and not c.status and self:outro(k) and self:ficha(k).visto
		local d = v and self:agora() - v.t
		if v and d >= 0 and d < self:nv().esquece and v.area ~= c.area and not v.area.criminal.units[k] and c.area.criminal.units[k] then l[#l + 1] = { k = k, reg = c.area.criminal.units[k], de = c.area, para = v.area } end
	end
	return l
end
-- Resumo dos perfis para o letreiro e o Medidor: vaga na sala, nunca nome
function M:perfis(gs)
	local l = {}
	for k, f in pairs(self.FI or {}) do
		if gs._player_criminals and gs._player_criminals[k] then
			local n = 0
			for _, g in pairs(gs._groups or {}) do if g.iat_para == k then n = n + (g.size or 0) end end
			l[#l + 1] = { vaga = f.vaga or 1, eu = k == dono(), estilo = f.estilo, fura = f.fura >= 2, so = self:sozinho(k), n = n }
		end
	end
	table.sort(l, function(a, b) return a.vaga < b.vaga end)
	return l
end
