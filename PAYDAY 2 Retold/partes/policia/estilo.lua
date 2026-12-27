-- PARTE 46, personalidade (1.0). A central aprende COMO cada jogador joga e responde com a tropa que mais o incomoda. Vale tambem para quem joga sozinho.
-- Agressivo: minigun esperando no corredor para onde ele avanca, mais escudo e dozer no caminho. Cauteloso: gas mais cedo, dozers de perto e tasers fechando as saidas.
-- So conta o que foi visto. Nada de dano ou vida extra: muda quem vem, por onde e quando. Quanto mais abates, mais forte a resposta.
-- Regra conferida em 14 partidas gravadas: o usuario sai agressivo em 60% a 87% do tempo na maioria; a mesma partida parado sai cautelosa em 78% a 99%.
local M = IATatica
if M.estilos then return end
local JANELA, LENTO = 30, 1 / 25
local AGR, SAI_AGR, CAU, SAI_CAU = 0.3, 0.18, -0.15, -0.05
local TROPA = {
	agressivo = { pesado = 1.4, escudo = 1.3, choque = 1.1, cloaker = 0.9, fuzil = 0.9 },
	cauteloso = { pesado = 1.5, choque = 1.8, cloaker = 1.2, escudo = 0.9, fuzil = 0.75 }
}
local DIZ = { agressivo = "ele nao para de avancar. Minigun segurando os corredores a frente", cauteloso = "ele nao sai do lugar. Gas, e dozers com tasers fechando as saidas" }
local function lim(v) return math.max(-1, math.min(1, v)) end

function M:estilo_abate(gs, quem)
	local k = quem:key()
	if not (gs._player_criminals or {})[k] or not next(self:testemunhas(quem)) then return end
	local f = self:ficha(k)
	f.ab = f.ab or {}
	f.ab[#f.ab + 1] = self:agora()
end
-- Uma vez por segundo
function M:estilos(gs)
	local t = self:agora()
	if self.est_t and t >= self.est_t and t - self.est_t < 1 then return end
	if self.est_t and t < self.est_t then for _, f in pairs(self.FI or {}) do f.rast, f.ab, f.nota, f.estilo, f.para_t = nil, nil, nil, nil, nil end self.emb_n = nil end
	self.est_t = t
	local A = gs._task_data and gs._task_data.assault
	if not A or not A.active or A.phase == "fade" then return end
	for k, c in pairs(gs._player_criminals or {}) do
		if alive(c.unit) and not c.status then
			local f = self:ficha(k)
			f.rast, f.ab = f.rast or {}, f.ab or {}
			local r = f.rast
			if next(self:testemunhas(c.unit)) then
				local p = mvector3.copy(c.m_pos)
				r[#r + 1] = { t = t, p = p }
				-- parado: sem sair de um circulo de 6 m
				if not f.para_p or mvector3.distance(f.para_p, p) > 600 then f.para_p, f.para_t = p, t end
			end
			while r[1] and (t - r[1].t > JANELA or r[1].t > t) do table.remove(r, 1) end
			while f.ab[1] and (t - f.ab[1] > 60 or f.ab[1] > t) do table.remove(f.ab, 1) end
			f.forca = math.max(0, math.min(1, (#f.ab - 8) / 14))
			if #r >= 5 then
				local m, raio, u = 0, 0, r[#r].p
				for i = 2, #r do m = m + math.min(8, mvector3.distance(r[i - 1].p, r[i].p) / 100) end
				for _, x in ipairs(r) do if t - x.t <= 15 then raio = math.max(raio, mvector3.distance(x.p, u) / 100) end end
				local v = 0.75 * (0.5 * lim((raio - 6) / 7) + 0.5 * lim((m - 35) / 35)) + 0.25 * lim((#f.ab - 9) / 9)
				f.nota = (f.nota or 0) + (v - (f.nota or 0)) * LENTO
				local n = f.nota
				local novo = n > (f.estilo == "agressivo" and SAI_AGR or AGR) and "agressivo" or n < (f.estilo == "cauteloso" and SAI_CAU or CAU) and "cauteloso" or nil
				if novo ~= f.estilo then f.estilo = novo if novo then self:conta("estilo_" .. novo) self:radio(DIZ[novo], "estilo_" .. novo) end end
			end
		end
	end
end
-- FUGA (1.6). Devolve "sair" (hora de ir embora), "corre" (atravessando o mapa) ou false.
-- Medido em duas partidas: "22 m em 12 s" pegava 35% a 55% do tempo, porque voce anda muito. Andar sozinho vale so um empurrao.
-- "sair": o objetivo MANDA ir embora, ou o icone de fuga esta na tela e voce corre. "Escape available", "or escape" e "hold out until" nao contam: ainda da para ficar.
local SAIR = { "escape", "escapa", "fuj", "fuga", "get out of", "leave the area", "leave the ", "leave in", "getaway", "saia ", "vá para a van", "vá para o helic" }
local FICA = { "error:", "tubo", "botão", "nova rota", "marque", "locali", "raio de", "ou pegue", "ou encontre", "or pick", "or gather", "blast radius", "available", "dispon", "or escape", "or make your escape", "ou fuj", "ou escap", "wait", "hold ", "until", "signal", "on its way", "finds an", "keep ", "hang around", "defend", "esper", "aguard", "até ", "sinal", "flare", "locate", "find " }
function M:manda_sair(x)
	x = tostring(x or ""):lower()
	local sim = false
	for _, p in ipairs(SAIR) do if x:find(p, 1, true) then sim = true break end end
	if not sim then return false end
	for _, p in ipairs(FICA) do if x:find(p, 1, true) then return false end end
	return true
end
function M:hora_de_sair(t) -- texto do objetivo, icone de fuga na tela
	local S = self.sair
	if S and t >= S.t and t - S.t < 4 then return S.v, S.icone end
	S = { t = t, v = false, icone = false }
	self.sair = S
	for _, o in pairs(managers.objectives and managers.objectives._active_objectives or {}) do if type(o) == "table" and self:manda_sair(o.text) then S.v = true end end
	local w = managers.hud and managers.hud._hud and managers.hud._hud.waypoints
	for _, d in pairs(w or {}) do if type(d) == "table" and tostring(d.init_data and d.init_data.icon or ""):find("escape") then S.icone = true break end end
	return S.v, S.icone
end
local function andou(r, janela) -- quantos cm em linha reta nos ultimos segundos
	local u, a = r[#r], nil
	for i = #r - 1, 1, -1 do if u.t - r[i].t > janela then break end a = r[i] end
	return a and mvector3.distance(a.p, u.p) or 0
end
function M:fuga(k)
	local t = self:agora()
	local manda, icone = self:hora_de_sair(t)
	local u = managers.player and managers.player:player_unit()
	k = k or u and alive(u) and u:key()
	local f = k and self.FI and self.FI[k]
	local como = manda and "sair" or nil
	if f and not como then
		local r = f.rast
		if r and #r >= 4 and t - r[#r].t < 4 then
			if icone and andou(r, 12) >= 2200 then f.fuga_t, f.fuga_c = t, "sair" elseif andou(r, 15) >= 3500 then f.fuga_t, f.fuga_c = t, "corre" end
		end
		if f.fuga_t and t >= f.fuga_t and t - f.fuga_t < 12 then como = f.fuga_c end
	end
	if como == "sair" and (not self.fuga_dita or t - self.fuga_dita > 150 or t < self.fuga_dita) then self.fuga_dita = t self:conta("fuga") self:radio("eles estao indo embora. Tasers e cloakers no caminho", "fuga") end
	return como or false
end
function M:estilo(k) local f = self:ativo("estilo") and self.FI and k and self.FI[k] return f and f.estilo or nil, f and f.forca or 0 end
local function eu() local u = managers.player:player_unit() return u and alive(u) and u:key() or nil end
-- De quem a central fala agora: o alvo do grupo que vai nascer ou, sozinho na sala, voce
function M:estilo_da_vez() return self:estilo(self:para_ja() or eu()) end
function M:tropa_do_estilo()
	local e, x = self:estilo_da_vez()
	if not e then return end
	local r = {}
	for k, v in pairs(TROPA[e]) do r[k] = v ^ (0.6 + 0.4 * x) end -- cautela tambem pesa sem muitos abates
	return r
end
-- Gas: quanto tempo parado e de quanto em quanto tempo
function M:ritmo_gas(k) if self:estilo(k) == "cauteloso" then return 9, 35 end return 15, 60 end
-- Em quem jogar o gas: sozinho, voce; com mais gente, o mais cauteloso que a policia viu
function M:alvo_gas(gs)
	local k, n = eu(), nil
	if not self:varios(gs) or not self:ativo("estilo") then return k, managers.player:player_unit() end
	for q in pairs(gs._player_criminals) do local f = self.FI and self.FI[q] if f and f.nota and self:alvo_vale(gs, q) then
		local x = f.nota + (f.gas_t and self:agora() - f.gas_t < 90 and 1 or 0) -- reveza: quem acabou de levar vai para o fim da fila
		if not n or x < n then k, n = q, x end
	end end
	local c = k and gs._player_criminals[k]
	return k, c and c.unit or managers.player:player_unit()
end

-- Para onde o agressivo esta indo: direcao dos ultimos 6 s em que foi visto. Nil se nao avanca.
function M:rumo(k)
	local f, t = self.FI and self.FI[k], self:agora()
	local r = f and f.rast
	if not r or #r < 3 or t - r[#r].t > 4 then return end
	local b, a = r[#r]
	for i = #r - 1, 1, -1 do if b.t - r[i].t >= 3 then a = r[i] break end end
	if not a or b.t - a.t > 8 or mvector3.distance(a.p, b.p) < 400 then return end
	local v = b.p - a.p
	mvector3.set_z(v, 0)
	mvector3.normalize(v)
	return b.p, v
end
-- Lugar para o minigun esperar: 10 a 26 m a frente, escondido de onde ele esta agora, com vista para o trecho por onde ele vai passar.
-- Escondido agora = ele encontra ao virar, nao leva tiro do nada. O barulho do cano girando e o aviso na tela vem antes.
function M:emboscada(gs, g)
	local k = g.iat_para or eu()
	if self:estilo(k) ~= "agressivo" or self:folego(k) then return end
	local p, v = self:rumo(k)
	if not p then return end
	local m = managers.slot:get_mask("world_geometry")
	local alto = math.UP * 130
	local passo = p + v * 900
	local muro = World:raycast("ray", p + alto, passo + alto, "slot_mask", m)
	if muro then passo = muro.position - v * 60 - alto end
	local l = {}
	for id, s in pairs(managers.navigation._nav_segments) do
		if not s.disabled and math.abs(s.pos.z - p.z) < 300 then
			local d = mvector3.distance(s.pos, p)
			if d > 1000 and d < 2600 then
				local x = s.pos - p
				mvector3.set_z(x, 0)
				mvector3.normalize(x)
				local reto = mvector3.dot(x, v)
				if reto > 0.5 then l[#l + 1] = { id = id, pos = s.pos, c = mvector3.distance(s.pos, g.objective.area.pos) - 800 * reto } end
			end
		end
	end
	table.sort(l, function(a, b) return a.c < b.c end)
	for i = 1, math.min(12, #l) do
		local a = gs._nav_seg_to_area_map[l[i].id]
		if a and not next(a.criminal.units) and World:raycast("ray", l[i].pos + alto, p + alto, "slot_mask", m) and not World:raycast("ray", l[i].pos + alto, passo + alto, "slot_mask", m) then return a end
	end
end
function M:avisa_emboscada(gs)
	self:conta("emboscadas")
	local n = gs._assault_number or 0
	if self.emb_n == n then return end
	self.emb_n = n
	if self.cfg.avisos then self:aviso("Central: minigun segurando o corredor a frente", 4) end
end
