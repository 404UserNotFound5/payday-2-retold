-- Configuracao, protecao contra erros e contadores. Carregado por menu.lua e ia.lua.
if IATatica then return end
IATatica = { pasta = ModPath, arquivo = SavePath .. "ia_tatica.json", erros = {}, cont = {}, abates = {}, vagas = {}, miram = {} }
local M = IATatica
M.versao = "1.11.0"
-- Copia "limpa" (pacotes): existe o arquivo limpa.txt na pasta. Sem letreiros, sem relatorio no chat e sem legenda de estrategia; na tela, so a central avisando perigo.
do local f = io.open(M.pasta .. "limpa.txt", "r") M.LIMPA = f ~= nil if f then f:close() end end
M.partes = { "fila", "agua", "pool", "gas", "fogo", "grupos", "invasao", "granadas", "esquadroes", "reposicao", "frentes", "escolta", "estimada", "adapta", "armas", "selar", "recuar", "aprender", "alvo", "alto", "moral", "dozer", "formacao", "combo", "relatorio", "guarda", "ancora", "refugio", "respiro", "direto", "foco", "botfraco", "joker", "folego", "onda", "final", "premio", "papel", "semlider", "cacada", "lado", "pinca", "sufoco", "medico", "perfil", "estilo", "giro", "lideres", "disputa", "sabota", "chegada", "forca", "gensec" }
M.cfg = { ligado = true, publico = false, nivel = 2, fila = true, grupos = true, invasao = true, granadas = true, esquadroes = true, reposicao = true, frentes = true, escolta = true, estimada = true, adapta = true, armas = true, selar = true, recuar = true, aprender = true, alvo = true, alto = true, moral = true, dozer = true, formacao = true, combo = true, relatorio = true, agua = true, pool = true, gas = true, fogo = true, guarda = true, ancora = true, refugio = true, direto = true, foco = true, botfraco = true, joker = true, folego = true, onda = true, final = true, premio = true, papel = true, semlider = true, cacada = true, lado = true, pinca = true, sufoco = true, medico = true, perfil = true, estilo = true, giro = true, lideres = true, disputa = true, sabota = true, chegada = true, forca = true, gensec = true, avisos = true, voz = true, letreiros = true, lugar = 1, respiro = false } -- respiro facilita: comeca desligado
M.atiradores = { 3, 4, 6 }
M.nomes_nivel = { "leve", "tatico", "brutal" }
-- quorum: parte do grupo que precisa chegar; calma: segundos minimos; espera: por parceiro; base/forca: gente a mais; pausa: corte na espera entre grupos; esquece: segundos ate acharem voce
M.niveis = {
	{ quorum = 0.75, calma = 12, espera = 8, vivos = 0.6, solo = 16, base = 0, forca = 0.10, pausa = 0.30, esquece = 15 },
	{ quorum = 0.60, calma = 8, espera = 6, vivos = 0.75, solo = 14, base = 0, forca = 0.15, pausa = 0.45, esquece = 12 },
	{ quorum = 0.50, calma = 6, espera = 5, vivos = 0.95, solo = 12, base = 0.10, forca = 0.20, pausa = 0.60, esquece = 8 }
}
-- Reforcos da Sequencia de Crimes (Retold): valem so para o dono da sala e so nela
function M:reforco(k) return Retold and Retold.seq and Retold.seq.reforco and Retold.seq:reforco(k) or false end
function M:nivel() return self:reforco("elite") and 3 or self.cfg.nivel end
function M:nv() return self.niveis[self:nivel()] end
-- DIFICULDADE (1.9). O jogo so solta o caveira no Mayhem e o minigun no Death Wish; no Muito Dificil nem medico vem nos grupos. O mod passava por cima disso.
-- 6 = Mayhem: dali para cima nada muda. dozer = vivos ao mesmo tempo (os do mapa contam); pausa = segundos entre grupos de dozer; peso = quanto a central pode puxar cada especie; escudo e medico = chance nos grupos de fuzil; extra = gente a mais; arma = parte da tropa comum que troca de arma
local LIMITE = {
	[4] = { dozer = 1, pausa = 90, peso = { pesado = 1, choque = 1.25, cloaker = 1.25, escudo = 1.25 }, escudo = 0.5, medico = 0, extra = 0.5, arma = 0.5 },
	[5] = { dozer = 2, pausa = 45, peso = { pesado = 1, choque = 1.5, cloaker = 1.5, escudo = 1.5 }, escudo = 0.75, medico = 0.6, extra = 0.75, arma = 0.75 }
}
function M:dif()
	local ok, d = pcall(function() return tweak_data:difficulty_to_index(Global.game_settings.difficulty) end)
	return ok and type(d) == "number" and d or 7
end
function M:limite() local d = self:dif() return d < 6 and LIMITE[math.max(4, d)] or nil end
-- Dozer agora nao: ja tem o bastante vivo, ou o ultimo grupo veio ha pouco
function M:sem_dozer(gs)
	local L, t = self:limite(), self:agora()
	if not L then return false end
	if self.dozer_t and t >= self.dozer_t and t - self.dozer_t < L.pausa then return true end
	return gs:_get_special_unit_type_count("tank") >= L.dozer
end

function M:carrega()
	local f = io.open(self.arquivo, "r")
	if not f then return end
	local ok, d = pcall(json.decode, f:read("*all"))
	f:close()
	if ok and type(d) == "table" then for k, v in pairs(d) do if type(self.cfg[k]) == type(v) then self.cfg[k] = v end end end
	self.cfg.lugar = math.max(1, math.min(3, math.floor(self.cfg.lugar)))
	self.cfg.nivel = math.max(1, math.min(3, math.floor(self.cfg.nivel)))
end
function M:salva() local f = io.open(self.arquivo, "w") if f then f:write(json.encode(self.cfg)) f:close() end end

function M:agora() return TimerManager and TimerManager:game():time() or 0 end
-- So age quando voce e o dono da partida; em sala publica, so se voce permitir.
function M:vale()
	local t = self:agora()
	if self.vt and t >= self.vt and t < self.vt + 3 then return self.vv end
	self.vt = t
	local ok, v = pcall(function()
		local gs = Global.game_settings or {}
		return Network:is_server() and (gs.single_player or gs.permission ~= "public" or self.cfg.publico) and not (managers.skirmish and managers.skirmish:is_skirmish()) and true or false
	end)
	self.vv = ok and v or false
	return self.vv
end
function M:ativo(p) local st = rawget(_G, "setup") if st and (st.__quit or st.__exec) then return false end return self.cfg.ligado and self.cfg[p] and (self.erros[p] or 0) < 3 and self:vale() end
function M:conta(k, n) self.cont[k] = (self.cont[k] or 0) + (n or 1) end
-- Roda f protegida. Depois de 3 erros a parte se desliga ate o proximo mapa.
function M:tenta(p, f, ...)
	local ok, a, b = pcall(f, ...)
	if ok then return a, b end
	self.erros[p] = (self.erros[p] or 0) + 1
	pcall(function()
		log("[IA Tatica] erro em " .. p .. ": " .. tostring(a))
		if MedidorIA then MedidorIA:grava("erro", { onde = "iat_" .. p, msg = tostring(a) }) end
		if self.erros[p] == 3 then self:aviso("IA Tatica: a parte '" .. p .. "' falhou e foi desligada") end
	end)
end
-- idioma: no Retold, tudo que vai para a tela passa por aqui (ingles, ou portugues se o jogo estiver em portugues)
function M:tr(t) return Retold and Retold.tr and Retold:tr(t) or t end
function M:aviso(txt, s) if managers and managers.hud then managers.hud:show_hint({ text = self:tr(txt), time = s or 4 }) end end

-- 0 = tranquilo, 1 = muito mal (colete, vida ou queda recente)
function M:pressao()
	local u = managers.player and managers.player:player_unit()
	if not u or not alive(u) then return 0 end
	local d = u:character_damage()
	if d:need_revive() then return 1 end
	local n, perdas = 0, self.perdas or {} -- vida perdida nos ultimos 6 s; vida baixa parada nao conta
	for i = #perdas, 1, -1 do if self:agora() - perdas[i].t > 6 then table.remove(perdas, i) else n = n + perdas[i].h end end
	return 0.6 * (1 - d:armor_ratio()) + 0.4 * math.min(1, n / (0.3 * d:_max_health()))
end
-- Abertura: recarregando, caido ou levando choque. k = jogador que o grupo persegue; sem k, voce. Dos amigos so se ve quando caem ou levam choque.
function M:brecha(k)
	if self:outro(k) then return self:indefeso(k) end
	local u = managers.player and managers.player:player_unit()
	if not u or not alive(u) then return false end
	if u:character_damage():need_revive() then return true end
	if self.cfg.adapta and self.fim_efeito and self:agora() - self.fim_efeito < 4 then return true end -- acabou um efeito que a policia ja conhece
	local mov = u:movement()
	if mov:current_state_name() == "tased" then return true end
	local e = mov:current_state()
	return e and e._is_reloading and e:_is_reloading() and true or false
end
-- PARTE 34, folego (0.9.2): no leilao, 3 das 15 quedas vieram 9 a 12 s depois de levantar, duas delas com 16 a 18 policiais em cima
function M:folego(k)
	if self:outro(k) then local f = self:ficha(k) local d = f.levantou and self:agora() - f.levantou return self:ativo("folego") and d and d >= 0 and d < 6 or false end
	if not self.levantou_t or not self:ativo("folego") then return false end
	local d = self:agora() - self.levantou_t
	return d >= 0 and d < 6
end
-- 1.1.2: para o jogo, rasteira de cloaker, algema e queda de vez tambem ficam com status "dead". Aqui: esta no chao, mas ainda na partida.
local NO_CHAO = { incapacitated = true, fatal = true, bleed_out = true, arrested = true, tased = true }
function M:no_chao(u)
	if not u or not alive(u) then return false end
	local m, d = u:movement(), u:character_damage()
	local st = m and (m._current_state_name or m._state)
	if type(st) == "string" and NO_CHAO[st] then return true end
	if not d or d.dead and d:dead() then return false end
	return d.is_downed and d:is_downed() or d.arrested and d:arrested() or false
end
function M:onde() local u = managers.player and managers.player:player_unit() return u and alive(u) and u:movement():m_pos() or nil end
-- Caiu ou esta levando choque: a unica abertura que vale entrar sozinho
function M:indefeso(k)
	local c = self:outro(k)
	if c then return c.status ~= nil end
	local u = managers.player and managers.player:player_unit()
	return u and alive(u) and (u:character_damage():need_revive() or u:movement():current_state_name() == "tased") or false
end
-- 0 a 1 conforme os seus abates nos ultimos 60 s: 12 ou menos = 0, 24 ou mais = 1
function M:ritmo()
	local t, n = self:agora(), 0
	for i = #self.abates, 1, -1 do if t - self.abates[i] > 60 or self.abates[i] > t then table.remove(self.abates, i) else n = n + 1 end end
	return math.max(0, math.min(1, (n - 12) / 12)), n
end
-- Pulso do Hacker ativo agora? A policia ve os colegas passando mal e segura a entrada.
function M:pulso()
	local u = managers.player and managers.player:player_unit()
	local j = u and alive(u) and u:inventory() and u:inventory()._jammer_data
	return j and j.effect == "feedback" or false
end
-- REDE DE PROTECAO (1.11): policial sem time fecha o jogo no primeiro tiro que leva de um colega. Venha de onde vier (mapa, outro mod, nos), em meio segundo ele ganha um
-- No dono da sala o policial nasce sem time e so ganha um instantes depois. Nos convidados o proprio jogo ja da o time padrao no registro; aqui o dono faz igual, sem mandar nada pela rede.
-- O time de verdade (do grupo ou da missao) entra por cima, como sempre. Provado em 30/12/2026: sem isto, um policial esquecido fecha o jogo sozinho em menos de meio segundo
local function padrao(gs, u) return gs:team_data(tweak_data.levels:get_default_team_ID(u:base():char_tweak().access == "gangster" and "gangster" or "combatant")) end
function M:rede_nasce(u)
	local gs, m = managers.groupai:state(), u:movement()
	if not Network:is_server() or not gs or not gs.team_data or not m or not m.team or m:team() or not u:brain() or not u:brain().on_team_set then return end
	local t = padrao(gs, u)
	if t then m._team = t u:brain():on_team_set(t) end
end
function M:rede_time(gs)
	for _, c in pairs(gs._police or {}) do
		local m = alive(c.unit) and c.unit:movement()
		if m and m.team and not m:team() then gs:set_char_team(c.unit, tweak_data.levels:get_default_team_ID(tostring(c.unit:base()._tweak_table):find("gangster") and "gangster" or "combatant")) self:conta("rede_time") end
	end
end
M:carrega()
dofile(M.pasta .. "central.lua")
dofile(M.pasta .. "arsenal.lua")
dofile(M.pasta .. "rotas.lua")
dofile(M.pasta .. "agua.lua")
dofile(M.pasta .. "pool.lua")
dofile(M.pasta .. "sala.lua")
dofile(M.pasta .. "cacador.lua")
dofile(M.pasta .. "foco.lua")
dofile(M.pasta .. "joker.lua")
dofile(M.pasta .. "invasao.lua")
dofile(M.pasta .. "ideias.lua")
dofile(M.pasta .. "perfil.lua")
dofile(M.pasta .. "medico.lua")
dofile(M.pasta .. "estilo.lua")
dofile(M.pasta .. "disputa.lua")
dofile(M.pasta .. "esquadrao.lua")
dofile(M.pasta .. "cerebro.lua")
dofile(M.pasta .. "mira.lua")
dofile(M.pasta .. "assinatura.lua")
dofile(M.pasta .. "gensec.lua")
dofile(M.pasta .. "faixa.lua")
dofile(M.pasta .. "letreiro.lua")
