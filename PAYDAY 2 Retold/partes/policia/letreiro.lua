-- Dois letreiros de teste: a estrategia da policia e o que ela acha que voce usa. F9 mostra e esconde.
local M = IATatica
if M.desenha then return end

-- Sinais que cada deck costuma dar. So serve para o letreiro: a policia reage ao sinal, nao ao nome.
local DECKS = {
	["Crew Chief"] = {}, Muscle = { "vida" }, Armorer = { "colete_pesado" }, Rogue = { "esquiva" }, Hitman = { "colete_fogo" }, Crook = { "esquiva" }, Burglar = { "esquiva" }, Infiltrator = { "vida" },
	Sociopath = { "colete_fogo", "cura" }, Gambler = { "cura" }, Grinder = { "cura", "vida" }, Yakuza = { "colete_fogo" }, ["Ex-President"] = { "cura" }, Maniac = { "absorve" }, Anarchist = { "colete_fogo" },
	Biker = { "cura", "colete_fogo", "vida" }, Kingpin = { "injetor", "vida" }, Sicario = { "fumaca", "esquiva" }, Stoic = { "estoico" }, ["Tag Team"] = { "cura" }, Hacker = { "pulso", "esquiva" }, Leech = { "leech", "vida" }
}
local CHEIO = { esquiva = 5, absorve = 6, colete_fogo = 3, colete_pesado = 3, cura = 5, vida = 3, estoico = 4, injetor = 1, leech = 1, fumaca = 1, pulso = 1 }
local OBVIO = { injetor = true, leech = true, fumaca = true, pulso = true }

-- Devolve lista { nomes, chance } da mais provavel para a menos; vazia se ainda nao ha sinal
function M:teoria()
	local C, notas, soma, houve = self.C, {}, 0, false
	-- colete que volta sob fogo contra colete enorme: vale a proporcao entre os dois
	local cf, cp = math.max(0, C.prova.colete_fogo or 0), math.max(0, C.prova.colete_pesado or 0)
	local forca = math.min(1, (cf + cp) / 3)
	local col = { colete_fogo = cf + cp > 0 and forca * cf / (cf + cp) or 0, colete_pesado = cf + cp > 0 and forca * cp / (cf + cp) or 0 }
	for nome, sinais in pairs(DECKS) do
		local tem, n = {}, 0
		for _, s in ipairs(sinais) do tem[s] = true end
		for s, cheio in pairs(CHEIO) do
			local v = col[s] or C.sabe[s] and OBVIO[s] and 1 or (C.prova[s] or 0) / cheio
			if v > 0 then
				v = math.min(1, v)
				if v > 0.34 then houve = true end
				n = n + (tem[s] and 2 or -2) * v * (OBVIO[s] and 3 or 1)
			elseif v < 0 and tem[s] then n = n + math.max(-1, v * 2) * 1.5 end
			if tem[s] and not OBVIO[s] then n = n - 1.2 * (1 - math.max(0, math.min(1, v))) end -- sinal esperado que ainda nao apareceu
			if OBVIO[s] and tem[s] and not C.sabe[s] then n = n - 1 end -- um efeito a mostra ja teria aparecido
		end
		notas[nome] = math.exp(n)
		soma = soma + notas[nome]
	end
	if not houve then return {} end
	local r = {}
	for nome, v in pairs(notas) do
		local p, junto = v / soma, false
		for _, x in ipairs(r) do if math.abs(x.p - p) < 1e-6 then x.nomes[#x.nomes + 1] = nome junto = true break end end
		if not junto then r[#r + 1] = { nomes = { nome }, p = p } end
	end
	for _, x in ipairs(r) do table.sort(x.nomes) x.total = x.p * #x.nomes end
	table.sort(r, function(a, b) return a.total > b.total end)
	return r
end

local PLANO = { -- contador = { texto, prioridade, segundos na tela }
	invasoes_juntas = { "INVADINDO por dois lados", 3, 5 }, invasoes_sos = { "INVADINDO com um grupo", 3, 5 }, fintas = { "FINTA: o segundo grupo entrou", 4, 5 }, brechas = { "Voce abriu a guarda: entrar ja", 4, 3 },
	segurou_efeito = { "SEGURANDO ate o seu efeito acabar", 5, 2 }, esperou_imunidade = { "SEGURANDO: colete quebrou, esperar 2 s", 5, 2 }, tiros_poupados = { "Parando de atirar em voce", 5, 2 },
	esperas = { "Esperando outro grupo para entrar junto", 1, 4 }, cercos = { "CERCANDO por outra entrada", 2, 5 }, procuras = { "PROCURANDO onde viram voce por ultimo", 2, 3 }, dozer_esperou = { "Dozer esperando a escolta", 1, 3 },
	selando = { "SELANDO a porta com escudos", 4, 3 }, selou_entrou = { "Escudos seguram, outro grupo ENTRA", 5, 5 }, recuos = { "RECUANDO para juntar com outro grupo", 4, 5 }, troca_alvo = { "Voce acampou: indo nos refens ou bolsas", 4, 6 },
	trancando = { "TRANCANDO: nao sobem sozinhos", 2, 4 }, hesitando = { "Lider caiu: grupo sem comando", 3, 2 }, desviou = { "Evitando a entrada que falhou", 3, 5 }, combos = { "Taser pegou: cloaker chamado", 5, 5 },
	rota_nova = { "Mudando de ROTA para dividir a forca", 2, 4 }, guardou_objetivo = { "GUARDANDO o objetivo", 4, 5 }, disputa_posto = { "SEGURANDO o objetivo", 4, 5 }, disputa_caminho = { "No CAMINHO do objetivo", 4, 5 }, disputa_portas = { "TOMANDO as portas do objetivo", 4, 5 }, sabotagem_foi = { "Indo DESLIGAR a furadeira", 5, 6 }, retirada = { "RECUANDO: fim do assalto", 6, 6 }, hora_marcada = { "HORA MARCADA: varios grupos juntos", 5, 5 }, minigun_posto = { "Minigun buscando linha de tiro", 2, 4 }, ancoras = { "MINIGUN segura o espaco", 4, 5 }, ancora_entrou = { "Minigun segura, outro grupo ENTRA", 5, 5 }, refugio_tomado = { "Indo para o seu REFUGIO", 4, 5 },
	subidas_juntas = { "SUBINDO juntos para o seu andar", 3, 5 }, fumacas = { "Fumaca para cobrir a entrada", 2, 4 }, luzes = { "Granada de luz antes de entrar", 2, 4 }
}
local conta = M.conta
function M:conta(k, n)
	conta(self, k, n)
	local p = PLANO[k]
	if not p then return end
	local t, a = self:agora(), self.plano
	if not a or t > a.fim or t < a.ini or p[2] >= a.pri then self.plano = { txt = p[1], pri = p[2], ini = t, fim = t + p[3] } end
end

local FASE = { anticipation = "antecipacao", build = "escalada", sustain = "ataque total", fade = "recuo" }
local ESPECIE = { choque = "tasers", pesado = "dozers", escudo = "escudos", cloaker = "cloakers", fuzil = "fuzis" }
local SINAL = { esquiva = "tiros nao pegam", absorve = "tiro sem efeito", colete = "colete volta", cura = "cura matando", vida = "aguenta muito", estoico = "dano em gotas", injetor = "injetor", leech = "Leech", fumaca = "fumaca", pulso = "pulso", fura = "fura escudo", graze = "pega varios" }
M.NOME_SINAL = SINAL

function M:texto_estrategia()
	local l, t = {}, self:agora()
	if not self.cfg.ligado then return { "IA Tatica DESLIGADA (F8)" } end
	if not self:vale() then return { "Inativa nesta partida" } end
	local gs = managers.groupai:state()
	local a = gs._task_data and gs._task_data.assault or {}
	local fase = a.active and FASE[a.phase] or "sem assalto"
	local agua = not self:ativo("agua") and "desligada" or not a.active and "so no assalto" or (self.cont.gotas or 0) .. " avancos"
	l[1] = "Fase: " .. fase .. " | Agua: " .. agua
	l[2] = self.plano and t <= self.plano.fim and t >= self.plano.ini and self.plano.txt or (a.active and "Posicionando grupos" or "Aguardando")
	local vem, pronto, dentro = 0, 0, 0
	for _, g in pairs(gs._groups or {}) do
		local o = g.objective
		if g.has_spawned and o and o.type == "assault_area" and (g.size or 0) > 0 then if o.moving_in or o.pushed then dentro = dentro + 1 elseif o.moving_out then vem = vem + 1 else pronto = pronto + 1 end end
	end
	l[3] = string.format("Grupos: %d chegando, %d prontos, %d invadindo", vem, pronto, dentro)
	if self.cfg.adapta and self.tst and t <= self.tst.fim then l[4] = "Testando: " .. ESPECIE[self.tst.k]
	else
		local f, melhor = self.fatores or {}, nil
		for k, v in pairs(f) do if v > 1.05 and (not melhor or v > f[melhor]) then melhor = k end end
		l[4] = "Mandando mais: " .. (melhor and ESPECIE[melhor] or "nada em especial")
	end
	local foge = self:ativo("estilo") and a.active and self:fuga()
	if foge == "sair" then l[4] = "Indo embora: mandando tasers e cloakers" end
	local R = self.ars
	if foge ~= "sair" and a.active and self:ativo("pool") and R and R.k and R.n == (gs._assault_number or 0) then l[4] = "Armas do assalto: " .. self.ARSENAIS[R.k].nome .. (l[4]:find("nada em") and "" or " | " .. l[4]:gsub("Mandando mais", "mais")) end
	local m, n = self:melhor_tatica(), 0
	for _ in pairs(self.I.falhas) do n = n + 1 end
	l[5] = "Melhor tatica: " .. (m and self.I.tat[m].s > 0 and self.NOME_TATICA[m] or "ainda medindo") .. (n > 0 and string.format(" | evitando %d entrada(s)", n) or "")
	local rn, rm = self:resumo_rotas()
	l[6] = rn > 1 and string.format("Rotas: %d em uso, a maior com %d%%", rn, 100 * rm) or "Rotas: poucas ordens recentes"
	return l
end
function M:texto_teoria()
	local gs = managers.groupai and managers.groupai:state()
	if gs and self:varios(gs) then -- com amigos: uma linha por jogador, ate 4
		local l = {}
		for _, p in ipairs(self:perfis(gs)) do
			if #l < 4 then l[#l + 1] = string.format("J%d%s: %s, %s%s | %d atras", p.vaga, p.eu and " (voce)" or "", p.estilo or "equilibrado", p.fura and "fura escudo" or "nao fura", p.so and ", SOZINHO" or "", p.n) end
		end
		if #l == 0 then l[1] = "Ninguem conhecido ainda" end
		return l
	end
	local l, C, t = {}, self.C, self:agora()
	local armas, soma = self:armas_vistas()
	if #armas == 0 then l[1] = "Armas: ninguem viu" end
	for i, a in ipairs(armas) do
		local alc, prova = self:alcance(a)
		l[i] = string.format("Arma %d: %s%s, %s%s (%d%% do uso)", i, self.NOME_ARMA[a.cls], a.fp and " que fura escudo" or "", alc == "longe" and "mata de longe" or alc == "perto" and "de perto" or "media distancia", prova and "" or "?", math.floor(100 * a.uso / soma + 0.5))
	end
	local r = self:teoria()
	if #r == 0 then l[#l + 1] = "Perk deck: sem teoria"
	else
		for i = 1, math.min(#armas > 1 and 1 or 2, #r) do
			local n = {}
			for q = 1, math.min(3, #r[i].nomes) do n[q] = r[i].nomes[q] end
			local mais = #r[i].nomes > 3 and " e outros" or ""
			if i == 1 or r[i].total >= 0.08 then l[#l + 1] = string.format("%s %s%s (%d%%)", i == 1 and "Perk deck:" or "   ou", table.concat(n, " / "), mais, math.floor(100 * r[i].total + 0.5)) end
		end
	end
	local est, fe = self:estilo_da_vez()
	if self:ativo("estilo") then l[#l + 1] = "Estilo: " .. (est or "equilibrado") .. (est and string.format(" (resposta %d%%)", 60 + 40 * fe) or "") end
	local s = {}
	for k, nome in pairs(SINAL) do local v = C.prova[k] or 0 if C.sabe[k] then s[#s + 1] = nome .. " OK" elseif C.suspeita[k] then s[#s + 1] = nome .. " (suspeita)" elseif v >= 1 then s[#s + 1] = string.format("%s %d/%d", nome, v, CHEIO[k] or k == "colete" and 4 or 3) end end
	table.sort(s)
	l[#l + 1] = "Sinais: " .. (#s > 0 and table.concat(s, ", ", 1, math.min(3, #s)) or "nenhum")
	local n, em = 0, nil
	for _, x in pairs(C.notas) do n = n + 1 if not em or x.em < em then em = x.em end end
	l[#l + 1] = n > 0 and string.format("Radio: %d grupo(s) vao avisar, o primeiro em %d s", n, math.max(0, math.ceil(em - t))) or "Radio: em silencio"
	return l
end

local function caixa(pai, nome, titulo, cor, x, y, dir)
	local p = pai:panel({ name = nome, x = x, y = y, w = 400, h = 120, layer = 5 })
	p:rect({ color = Color.black, alpha = 0.4, layer = 0 })
	p:text({ name = "tit", text = M:tr(titulo), font = tweak_data.menu.pd2_small_font, font_size = 16, color = cor, x = 6, y = 3, w = 388, h = 18, layer = 1 })
	local t = p:text({ name = "txt", text = "", font = tweak_data.menu.pd2_small_font, font_size = 15, color = Color.white, x = 6, y = 21, w = 388, h = 98, layer = 1 })
	return p, t
end
function M:linhas(l) local r = {} for i, x in ipairs(l) do r[i] = self:tr(x) end return table.concat(r, "\n") end
function M:apaga_letreiros()
	if self.lp and alive(self.lp) then self.lp:parent():remove(self.lp) end
	self.lp = nil
end
function M:desenha()
	local t = self:agora()
	if self.ld and t < self.ld and self.ld - t < 1 then return end
	self.ld = t + 0.3
	local quer = self.cfg.letreiros and not self.LIMPA and managers.player:player_unit() ~= nil
	if not quer then if self.lp then self:apaga_letreiros() end return end
	if not self.lp or not alive(self.lp) or self.lpos ~= self.cfg.lugar then
		self:apaga_letreiros()
		local hud = managers.hud and managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
		if not hud or not alive(hud.panel) then return end
		local W, H, lado = hud.panel:w(), hud.panel:h(), self.cfg.lugar
		local w, h = lado == 3 and 808 or 400, lado == 3 and 120 or 246
		self.lp = hud.panel:panel({ name = "iat_letreiros", w = w, h = h, layer = 5, x = lado == 1 and 0 or lado == 2 and W - w or (W - w) / 2, y = lado == 3 and H * 0.12 or H * 0.33 })
		self.lpos = lado
		local _
		_, self.l1 = caixa(self.lp, "iat_estrategia", "ESTRATEGIA DA POLICIA (" .. self.versao .. ")", Color(1, 0.45, 0.7, 1), 0, 0)
		_, self.l2 = caixa(self.lp, "iat_teoria", "O QUE ELES ACHAM DE VOCE", Color(1, 1, 0.75, 0.3), lado == 3 and 408 or 0, lado == 3 and 0 or 126)
	end
	self.l1:set_text(self:linhas(self:texto_estrategia()))
	self.l2:set_text(self:linhas(self:texto_teoria()))
end
