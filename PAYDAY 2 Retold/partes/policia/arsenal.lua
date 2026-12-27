-- Arsenal: a central guarda ate 3 armas, cada uma pelo que as testemunhas viram ela fazer. A categoria so serve de primeiro palpite.
local M = IATatica
if M.nota_arma then return end
local NOME = { sniper = "precisao", doze = "escopeta", pesada = "metralhadora", curta = "arma leve", explosiva = "explosivo", fuzil = "fuzil" }
local PALPITE = { sniper = "longe", doze = "perto", curta = "perto", fuzil = "medio", pesada = "medio", explosiva = "medio" }
M.NOME_ARMA = NOME

-- Fato: { id, classe, peso, d = distancia do abate em metros }
function M:nota_arma(f)
	local C, t = self.C, self:agora()
	C.arsenal = C.arsenal or {}
	local a = C.arsenal[f.id]
	if not a then a = { id = f.id, cls = f.cls, uso = 0, n = 0, longe = 0, max = 0, t = t } C.arsenal[f.id] = a end
	a.uso, a.t = a.uso + f.peso, t
	if f.fp ~= nil then a.fp = f.fp end
	if f.cad then a.cad = f.cad end
	if f.d then
		a.n = a.n + 1
		-- media que esquece devagar: 1 = mata de longe (mais de 15 m)
		local v = f.d > 15 and 1 or 0
		a.longe = a.n <= 4 and (a.longe * (a.n - 1) + v) / a.n or a.longe * 0.85 + v * 0.15
		a.max = math.max(a.max, f.d)
		if f.d > 20 then a.lg = (a.lg or 0) + 1 end -- abates de muito longe: um tiro desses ja prova que ela alcanca
	end
end
-- "longe", "medio", "perto" e se ja ha prova (2 abates vistos) ou e so palpite pela categoria
function M:alcance(a)
	if a.n < 2 then return PALPITE[a.cls] or "medio", false end
	-- margem para mudar de ideia: quem esta em "perto" so sai dali com 28% de abates longe, e vice-versa
	local x, v = a.longe, a.alc
	if v == "longe" then v = x < 0.35 and "medio" or "longe" elseif v == "perto" then v = x > 0.28 and "medio" or "perto" else v = x >= 0.5 and "longe" or x <= 0.08 and "perto" or "medio" end
	if v == "perto" and x >= 0.5 then v = "longe" end
	if v == "perto" and (a.lg or 0) >= 1.5 then v = "medio" end
	a.alc = v
	return v, true
end
-- FURO DE ESCUDO (1.6): qual das SUAS armas atravessa, e quanto voce usa cada uma.
-- "principal": a que voce mais usa atravessa, entao escudo nao serve. "secundaria": so a outra atravessa; o escudo ainda serve, porque te obriga a trocar para o que e pior. nil: nada visto atravessando.
function M:furo(k)
	if self:outro(k) then
		local f = self:ficha(k)
		if f.fura < 2 then return nil end
		return f.fura / math.max(f.esc or 0, f.fura) >= 0.5 and "principal" or "secundaria"
	end
	local soma, fp, top = 0, 0, nil
	for _, a in pairs(self.C.arsenal or {}) do
		soma = soma + a.uso
		if a.fp then fp = fp + a.uso end
		if not top or a.uso > top.uso then top = a end
	end
	if soma < 4 then return self.C.sabe.fura and self.C.fura_meu and "principal" or nil end
	if top.fp or fp / soma >= 0.55 then return "principal" end
	if fp / soma >= 0.03 then return "secundaria" end
	return nil
end
-- Arma de tiro a tiro: cada disparo conta e varios alvos ao mesmo tempo atrapalham. Medido nos seus tiros; sem medida, fuzil de precisao conta como lento
function M:lenta(a) if not a then return false end if a.cad then return a.cad >= 0.4 end return a.cls == "sniper" end
-- As duas armas mais usadas, com a parte do uso de cada uma
function M:armas_vistas()
	local l, soma = {}, 0
	for _, a in pairs(self.C.arsenal or {}) do if a.uso >= 1.5 then l[#l + 1] = a end end
	table.sort(l, function(x, y) return x.uso > y.uso end)
	for i = #l, 3, -1 do l[i] = nil end
	for _, a in ipairs(l) do soma = soma + a.uso end
	return l, soma
end
local TROPA = {
	perto = { fuzil = 1.8, escudo = 0.8, cloaker = 0.7 }, medio = { fuzil = 1.2 }, longe = { cloaker = 1.5, choque = 1.4, escudo = 0.8 },
	pesada = { escudo = 1.5 }, explosiva = { pesado = 1.4, escudo = 0.8 }, curta = { escudo = 1.3 }
}
-- Plano contra o conjunto das armas. So e refeito a cada 60 s, ou quando aparece uma arma nova; trocar de arma na mao nao muda nada.
function M:plano_armas()
	local C, t = self.C, self:agora()
	local l, soma = self:armas_vistas()
	if soma < 4 then return nil end
	local P = C.plano_arma
	local sinal = #l -- arma nova, ou arma que provou alcancar longe, refaz o plano na hora
	for _, a in ipairs(l) do if (a.lg or 0) >= 1.5 then sinal = sinal + 10 end end
	if P and t >= P.t and (t - P.t < 60 and P.n >= sinal) then return P end
	local novo = { t = t, n = sinal, f = {}, alc = nil }
	local parte = { perto = 0, medio = 0, longe = 0 }
	for _, a in ipairs(l) do
		local u, alc = a.uso / soma, self:alcance(a)
		parte[alc] = parte[alc] + u
		for _, tab in ipairs({ TROPA[alc], TROPA[a.cls] or {} }) do for k, v in pairs(tab) do novo.f[k] = (novo.f[k] or 1) * v ^ u end end
	end
	novo.alc = parte.perto >= 0.7 and "perto" or parte.longe >= 0.6 and "longe" or "misto"
	C.plano_arma = novo
	local txt = {}
	for i, a in ipairs(l) do local alc, prova = self:alcance(a) txt[i] = NOME[a.cls] .. (alc == "longe" and " que mata de longe" or alc == "perto" and " de perto" or " a media distancia") .. (prova and "" or "?") .. ((a.lg or 0) >= 1.5 and alc ~= "longe" and " (alcanca longe)" or "") end
	local dito = table.concat(txt, " e ")
	if dito ~= C.arma_dita then
		C.arma_dita = dito
		self:conta("planos_arma")
		if self.cfg.armas then self:radio("ele usa " .. dito .. (novo.alc == "perto" and ". Fuzis, fiquem longe" or novo.alc == "longe" and ". Fechem a distancia" or ". Variem"), "arma_" .. novo.alc) end
	end
	return novo
end
-- "perto", "longe" ou "misto"; nil se ainda nao sabem
function M:usa_arma(k)
	k = k or self:para_ja()
	if self:outro(k) then local f = self:ficha(k) return f.dist and f.n >= 4 and (f.dist > 16 and "longe" or f.dist < 8 and "perto" or "misto") or nil end
	local P = self:plano_armas() return P and P.alc or nil
end
-- O uso esfria: metade a cada 3 minutos
function M:esfria_armas(dt) for id, a in pairs(self.C.arsenal or {}) do a.uso = a.uso * 0.5 ^ (dt / 180) a.lg = (a.lg or 0) * 0.5 ^ (dt / 300) if a.uso < 0.2 then self.C.arsenal[id] = nil end end end
