-- Aprendizado de taticas, entradas que falharam, dozer certo e relatorio. A memoria dura o heist inteiro.
local M = IATatica
if M.nova_invasao then return end
local TANQUE = {
	perto = { "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer_2/ene_zeal_bulldozer_2", "units/payday2/characters/ene_bulldozer_1/ene_bulldozer_1", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_r870/ene_swat_dozer_policia_federale_r870", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_2/ene_murkywater_bulldozer_2", "units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_1/ene_bulldozer_hvh_1", "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_r870/ene_akan_fbi_tank_r870" },
	medio = { "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer_3/ene_zeal_bulldozer_3", "units/payday2/characters/ene_bulldozer_2/ene_bulldozer_2", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_saiga/ene_swat_dozer_policia_federale_saiga", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_3/ene_murkywater_bulldozer_3", "units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_2/ene_bulldozer_hvh_2", "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_saiga/ene_akan_fbi_tank_saiga" },
	longe = { "units/pd2_dlc_gitgud/characters/ene_zeal_bulldozer/ene_zeal_bulldozer", "units/payday2/characters/ene_bulldozer_3/ene_bulldozer_3", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_m249/ene_swat_dozer_policia_federale_m249", "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_minigun/ene_swat_dozer_policia_federale_minigun", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_1/ene_murkywater_bulldozer_1", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_4/ene_murkywater_bulldozer_4", "units/pd2_dlc_drm/characters/ene_bulldozer_minigun/ene_bulldozer_minigun", "units/pd2_dlc_drm/characters/ene_bulldozer_minigun_classic/ene_bulldozer_minigun_classic", "units/pd2_dlc_hvh/characters/ene_bulldozer_hvh_3/ene_bulldozer_hvh_3", "units/pd2_dlc_mad/characters/ene_akan_fbi_tank_rpk_lmg/ene_akan_fbi_tank_rpk_lmg" },
	mini = { "units/pd2_dlc_bex/characters/ene_swat_dozer_policia_federale_minigun/ene_swat_dozer_policia_federale_minigun", "units/pd2_dlc_bph/characters/ene_murkywater_bulldozer_1/ene_murkywater_bulldozer_1", "units/pd2_dlc_drm/characters/ene_bulldozer_minigun/ene_bulldozer_minigun", "units/pd2_dlc_drm/characters/ene_bulldozer_minigun_classic/ene_bulldozer_minigun_classic" },
}

function M:nova_invasao()
	self.I = { falhas = {}, jogadas = {}, tat = {}, hist = {}, ini = self:agora() }
	self.dano_total = 0
	self.combo = nil
end
M:nova_invasao()

function M:machucou(v) self.dano_total = (self.dano_total or 0) + v end
-- Anota uma tatica usada; 12 s depois mede o que ela rendeu.
function M:jogada(tipo, g, entrada)
	local t = self:agora()
	self.I.jogadas[#self.I.jogadas + 1] = { tipo = tipo, t = t, d0 = self.dano_total, p0 = self:onde() and mvector3.copy(self:onde()), g = g, cas = g.casualties or 0, tam = g.size or 0, area = entrada }
end
function M:avalia(grupos)
	local t, I = self:agora(), self.I
	local dt = I.av and t > I.av and t - I.av or 0
	I.av = t
	for a, v in pairs(I.falhas) do v = v * 0.5 ^ (dt / 60) I.falhas[a] = v > 0.3 and v or nil end
	for i = #I.jogadas, 1, -1 do local j = I.jogadas[i]
		if t - j.t >= 12 then
			table.remove(I.jogadas, i)
			-- vale o espaco que voce cedeu; o dano conta menos
			local p, metros = self:onde(), 0
			if p and j.p0 and j.area then metros = math.max(0, math.min(15, (mvector3.distance(p, j.area.pos) - mvector3.distance(j.p0, j.area.pos)) / 100)) end
			local ganho = 0.4 * (self.dano_total - j.d0) + metros
			local mortos = grupos[j.g.id] == j.g and (j.g.casualties or 0) - j.cas or j.tam
			local r = I.tat[j.tipo] or { n = 0, s = 0 }
			r.n, r.s = r.n + 1, r.s + ganho
			I.tat[j.tipo] = r
			if j.area and mortos >= 2 and ganho < 4 then I.falhas[j.area] = (I.falhas[j.area] or 0) + mortos self:conta("entrada_falhou") end
		end
	end
end
-- Quanto uma tatica rende perto da media (0,5 a 1,6). Sem dados, 1.
function M:rende(tipo)
	if not self:ativo("aprender") then return 1 end
	local n, s = 0, 0
	for _, r in pairs(self.I.tat) do if r.n >= 2 then n = n + 1 s = s + r.s / r.n end end
	local r = self.I.tat[tipo]
	if n < 2 or s <= 0 or not r or r.n < 2 then return 1 end
	return math.max(0.5, math.min(1.6, (r.s / r.n) / (s / n)))
end
function M:falhou(area) return self:ativo("aprender") and (self.I.falhas[area] or 0) * self:peso_falha() or 0 end

-- Dozer pela distancia em que voce costuma matar, segundo as testemunhas: verde perto, preto no meio, metralhadora longe.
local function chave(x) return type(x) == "string" and x or x:key() end
-- 1.6: baralho. Primeiro o tipo certo para a distancia, depois os outros dois, e recomeca. So pela distancia, quem briga de perto quase nunca via o caveira (3 em 7 partidas).
function M:carta_tanque(fav)
	local b = self.baralho
	if not b or #b == 0 then
		local r = {}
		for _, k in ipairs({ "perto", "medio", "longe" }) do if k ~= fav then r[#r + 1] = k end end
		if fav ~= "longe" and r[2] == "longe" and math.random() < 0.7 then r[1], r[2] = r[2], r[1] end -- o caveira costuma ser o segundo
		b = { fav, r[1], r[2] }
		self.baralho = b
	end
	return b[1]
end
function M:gasta_tanque() if self.baralho then table.remove(self.baralho, 1) end end
function M:tem_tanque(tem)
	local ok, fac = pcall(function() return tweak_data.levels:get_ai_group_type() end)
	if ok and fac and tem[fac] ~= nil then return tem[fac] end
	for _, v in pairs(tem) do if v then return true end end
	return false
end
function M:tanque(U, mini)
	local d, nd = self.C.dist, self.C.ndist or 0
	local pk = self:para_ja()
	if self:outro(pk) then local f = self:ficha(pk) d, nd = f.dist, f.n end
	if self:estilo_da_vez() == "cauteloso" then d, nd = 8, 4 end -- PARTE 46: dozer de perto
	if not U.FBI_tank then return end
	if not d or nd < 4 then d = self.sem_dist or ({ 8, 15, 25 })[math.random(3)] self.sem_dist = d else self.sem_dist = nil end -- ainda nao sabem de onde voce mata: o baralho comeca por um qualquer
	local faixa = mini and "mini" or d < 12 and "perto" or d < 20 and "medio" or "longe"
	if not mini then faixa = self:carta_tanque(faixa) end
	if mini == "comum" then faixa = "comum" end -- qualquer dozer, menos minigun
	local so_um = faixa ~= "mini" and self:ativo("ancora")
	local nome = "iat_tank_" .. faixa .. (so_um and "_s" or "")
	if not U[nome] or U[nome].iat_de ~= U.FBI_tank then
		local quero = {}
		for _, p in ipairs(TANQUE[faixa] or {}) do quero[chave(Idstring(p))] = true end
		if so_um then
			for _, p in ipairs(TANQUE.mini) do quero[chave(Idstring(p))] = nil end
			if faixa == "comum" then for _, k in ipairs({ "perto", "medio", "longe" }) do for _, p in ipairs(TANQUE[k]) do quero[chave(Idstring(p))] = true end end for _, p in ipairs(TANQUE.mini) do quero[chave(Idstring(p))] = nil end end
		end
		local c = {}
		for k, v in pairs(U.FBI_tank) do c[k] = v end
		c.unit_types, c.iat_tem = {}, {}
		for faccao, l in pairs(U.FBI_tank.unit_types) do
			local f = {}
			for _, x in ipairs(l) do if quero[chave(x)] then f[#f + 1] = x end end
			c.unit_types[faccao] = #f > 0 and f or l
			c.iat_tem[faccao] = #f > 0
		end
		c.iat_de = U.FBI_tank
		U[nome] = c
	end
	-- 1.9: o caveira so existe do Mayhem para cima e o minigun no Death Wish. Sem ele, vinha um dozer comum anunciado como minigun
	if faixa ~= "comum" and not self:tem_tanque(U[nome].iat_tem) then
		if mini then return end
		self:gasta_tanque()
		return self:tanque(U, "comum")
	end
	return nome, faixa
end

-- Relatorio
local NOME = { sos = "um grupo so", dupla = "dois grupos juntos", finta = "finta", selar = "escudos seguram, outro entra", ancora = "minigun segura, outro entra" }
M.NOME_TATICA = NOME
local TROPA = { choque = "tasers", pesado = "dozers", escudo = "escudos", cloaker = "cloakers", fuzil = "fuzis" }
function M:melhor_tatica()
	local m
	for k, r in pairs(self.I.tat) do if not m or r.s / r.n > self.I.tat[m].s / self.I.tat[m].n then m = k end end
	return m
end
function M:relatorio()
	local C, l = self.C, {}
	local achou = {}
	for _, h in ipairs(self.I.hist) do if h[1] >= self.I.ini then achou[#achou + 1] = string.format("%s (%d s)", h[2], h[1] - self.I.ini) end end
	l[1] = "Descobriram: " .. (#achou > 0 and table.concat(achou, ", ") or "nada")
	local m = self:melhor_tatica()
	l[2] = "Tatica que mais te tirou do lugar: " .. (m and self.I.tat[m].s > 0 and string.format("%s (nota %d, %d vezes)", NOME[m] or m, self.I.tat[m].s / self.I.tat[m].n, self.I.tat[m].n) or "nenhuma")
	local melhor, v = nil, 0
	for k in pairs(TROPA) do local x = (C.enviados[k] or 0) >= 2 and math.max(0, C.prova["rend_" .. k] or 0) / C.enviados[k] or 0 if x > v then melhor, v = k, x end end
	l[3] = "Tropa que mais te afetou: " .. (melhor and string.format("%s (nota %.1f por policial, %d enviados)", TROPA[melhor], v, C.enviados[melhor] or 0) or "nenhuma")
	l[4] = string.format("Radios cortados por voce: %d", (self.cont.radio_cortado or 0) - (self.I.rc0 or 0))
	local n, m = self:resumo_rotas()
	l[5] = string.format("Rotas em uso: %d, a maior com %d%%", n, 100 * m)
	return l
end
function M:publica(titulo)
	if not self:ativo("relatorio") then return end
	local l = self:relatorio()
	self.rel = self.rel or {}
	self.rel[#self.rel + 1] = titulo .. "\n  " .. table.concat(l, "\n  ")
	if MedidorIA then MedidorIA:grava("relatorio", { titulo = titulo, linhas = l }) end
	if managers.chat and not self.LIMPA then for i, x in ipairs(l) do managers.chat:_receive_message(1, self:tr(i == 1 and titulo or "Central"), self:tr(x), Color.white) end end
	local f = io.open(SavePath .. "ia_tatica_relatorio.txt", "w")
	if f then f:write(table.concat(self.rel, "\n\n") .. "\n") f:close() end
end
-- A memoria dura o heist inteiro e zera so no proximo. Aqui so sai o relatorio de cada assalto.
function M:vira_assalto(gs)
	local a = gs and gs._task_data and gs._task_data.assault
	if not a then return end
	if self.em_assalto and not a.active then
		self.em_assalto = false
		self.num = (self.num or 0) + 1
		self:publica("Assalto " .. self.num)
	elseif a.active and not self.em_assalto then
		self.em_assalto = true
		self.I.ini = self:agora()
		self.I.rc0 = self.cont.radio_cortado or 0
	end
end
