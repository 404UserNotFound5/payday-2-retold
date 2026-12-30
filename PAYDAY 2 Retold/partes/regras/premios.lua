-- LOJA DO POTE E RECOMPENSAS da Sequencia de Crimes (1.6). O usuario escolheu em 29/12/2026: loja paga com o pote (ficar mais forte custa o que voce levaria),
-- premio pelo lider, bolsas extras, contrato opcional, cartas de loot, cosmetico garantido e marcos. Tudo e de cada jogador, inclusive para convidado.
local S = Retold.seq
local function L(pt, en) return Retold:L(pt, en) end
local function rnd(n) return math.random(n) end
local function tem(l, v) for _, x in ipairs(l or {}) do if x == v then return true end end return false end
S.LIDER, S.LIDER_MAX, S.BOLSA_MAX, S.APOSTA = 2, 2, 5, 1 -- moedas por lider, lideres que contam por heist, bolsas que contam por heist, custo de aceitar o contrato
S.CARTAS_BLOCO, S.CARTAS_CHEIO = 5, 10 -- a cada 10 heists: cosmetico ou 5 cartas; com a colecao completa, 10 cartas
-- cartas do jogo no nivel 100: peca de arma 49%, mascara 16%, material 15%, textura 13%, dinheiro 5%. Sem estoque de pecas, metade nao valeria nada
S.CARTA = { { "masks", 35 }, { "materials", 25 }, { "textures", 25 }, { "cash", 15 } }

-- ---------- cambio: cada moeda vale pela dificuldade em que foi ganha (pedido do usuario, 29/12/2026) ----------
S.VALE = { overkill = { 30000, 8000 }, overkill_145 = { 60000, 14000 }, easy_wish = { 100000, 20000 }, overkill_290 = { 120000, 24000 } } -- { dinheiro, experiencia } por moeda
function S:velha(E) if not E.din then E.din, E.exp = (E.pote or 0) * S.VALE.overkill_145[1], (E.pote or 0) * S.VALE.overkill_145[2] end end -- sequencia comecada antes da 1.6
function S:ganha(n, h) -- n moedas ganhas no heist h
	local E = self.E
	local chefe = h % 5 == 0 and E.foi_chefe == h
	local v, x = self.VALE[self.DIF(h)], self:bonus(h, chefe) -- "Sem aquecimento" ja paga pelo bonus: a moeda continua na tabela do heist
	self:velha(E)
	E.pote, E.din, E.exp = E.pote + n, E.din + n * v[1] * x, E.exp + n * v[2] * x
end
function S:gasta(n) -- gastar leva junto a parte do dinheiro que aquelas moedas valiam
	local E = self.E
	self:velha(E)
	local r = E.pote > 0 and (E.pote - n) / E.pote or 0
	E.pote, E.din, E.exp = E.pote - n, E.din * r, E.exp * r
end
-- conta nova recebe menos dinheiro, para nao comprar a loja do jogo inteira no nivel 5; do 100 em diante, ou com infamia, recebe tudo
function S:conta_nivel()
	local e = managers.experience
	if (e:current_rank() or 0) > 0 then return 1 end
	return math.min(1, 0.25 + 0.75 * (e:current_level() or 0) / 100)
end
function S:valor(E, m) -- dinheiro e experiencia de m moedas do pote
	self:velha(E)
	local r = E.pote > 0 and m / E.pote or 0
	return math.floor(E.din * r * self:conta_nivel() / 1000 + 0.5) * 1000, math.floor(E.exp * r + 0.5)
end

-- ---------- loja ----------
S.LOJA = { -- preco = p mais 1 por compra ja feita na sequencia; cada item uma vez por heist
	{ k = "pericia", p = 4, t = { "Perícia extra", "Extra skill" }, d = { "Uma perícia comum que combina com a sua build, na hora.", "A common skill that fits your build, right away." } },
	{ k = "ace", p = 6, t = { "Fechar uma perícia", "Ace a skill" }, d = { "Uma das suas perícias vira ace.", "One of your skills becomes aced." } },
	{ k = "carta", p = 3, t = { "Carta do baralho", "Deck card" }, d = { "O seu baralho ganha mais uma carta.", "Your perk deck gains one more card." } },
	{ k = "arma", p = 3, t = { "Oficina", "Workshop" }, d = { "Mais dois acessórios na arma que tem menos.", "Two more attachments on the weapon that has fewer." } },
	{ k = "suborno", p = 8, t = { "Suborno", "Bribe" }, d = { "Tira o último reforço da polícia.", "Removes the latest police upgrade." } },
	{ k = "reliquia", p = 8, desde = 5, t = { "Relíquia", "Relic" }, d = { "Uma relíquia sorteada. Você leva no máximo 3.", "One random relic. You can carry 3 at most." } }
}
function S:item(k) for _, x in ipairs(self.LOJA) do if x.k == k then return x end end end
function S:preco_loja(k)
	local E = self.E
	if E and E.vale and self:por_que_nao(k, true) == nil then return 0 end -- premio "compra gratis": vale para o primeiro item comprado
	local p = self:item(k).p + (E and E.compras or 0) + (self:rel("cofre") and 1 or 0) + (self:pac("caro") or 0)
	return E and E.promo == k and math.ceil(p / 2) or p
end
local function simples(self) -- pericias baratas que ele nao tem e que servem para a build
	local r, E = {}, self.E
	for _, x in ipairs(self:pericias()) do
		local fora = x.c[1] > 2 or self:combina(x) < 2
		for _, y in ipairs(E.B.sk) do if y.k == x.k then fora = true end end
		for _, y in ipairs(E.sk or {}) do if y.k == x.k then fora = true end end -- a que ja esta sendo oferecida
		if not fora then r[#r + 1] = x end
	end
	return r
end
local function abertas(self) local r, u = {}, {} for _, y in ipairs(self.E.B.sk) do local oferta = false for _, z in ipairs(self.E.sk or {}) do oferta = oferta or z.k == y.k end local p = self:pericias()[y.k] if not y.ace and not oferta then r[#r + 1] = y if p and self:combina(p) > 0 then u[#u + 1] = y end end end return u[1] and u or r end
local function magra(self) -- a arma da build com menos acessorios, se ainda couber
	local a, b = self.E.B.prim, self.E.B.sec
	local x = a and b and (#(b.mods or {}) < #(a.mods or {}) and { "sec", b } or { "prim", a })
	return x and #(x[2].mods or {}) < math.min(6, self:max_pecas(x[2])) and x or nil -- quem se esconde tem menos pecas que servem: a Oficina nao cobra por nada
end
local SERVE = {
	pericia = function(s) return #simples(s) > 0 end,
	ace = function(s) return #abertas(s) > 0 end,
	carta = function(s) return (s.E.B.cartas or 0) < 9 end,
	arma = function(s) return magra(s) ~= nil end,
	suborno = function(s) return s:dono() and #s.E.POL > 0 and not (type(s.E.pol_fixo) == "table" and tem(s.E.pol_fixo, s.E.POL[#s.E.POL]) or s.E.pol_fixo == s.E.POL[#s.E.POL]) end, -- TRAVA: o reforco do pacto nao se compra de volta
	reliquia = function(s) return #(s.E.B.rel or {}) < s.REL_MAX and #s:rel_livres() > 0 end
}
S.SERVE = SERVE
-- nil = pode; senao, por que nao: "ja", "nada" ou "caro"
function S:por_que_nao(k, sem_preco)
	local E = self.E
	if not E or E.fim or E.fase == "comeco" or E.pulo then return "nada" end
	if E.comprou and E.comprou[k] then return "ja" end
	if E.vitrine and not (function() for _, x in ipairs(E.vitrine) do if x == k then return true end end end)() then return "nada" end -- so o que esta na vitrine
	if not SERVE[k](self) then return "nada" end
	if sem_preco then return nil end
	return E.pote < self:preco_loja(k) and "caro" or nil
end
local FAZ = {
	pericia = function(s) local l = simples(s) local x = l[S.por_peso(l, function(y) return s:peso_rumo(y.k) end)] table.insert(s.E.B.sk, { k = x.k, ace = false }) return x.k end,
	ace = function(s) local l = abertas(s) local x = l[S.por_peso(l, function(y) return s:peso_rumo(y.k) end)] x.ace = true return x.k end,
	carta = function(s) s.E.B.cartas = s.E.B.cartas + 1 return true end,
	arma = function(s)
		local x = magra(s)
		local a, antes = x[2], #(x[2].mods or {})
		local novas
		for _ = 1, 6 do novas = s:acessorios(a.id, antes + 2, s:calada(a)) if #novas > antes then break end end
		if not novas or #novas <= antes then return end
		a.mods = novas
		local o = s.E.O[x[1]]
		if o and o[1] then o[1].id, o[1].mods = a.id, novas end -- a mesma arma na oferta deste heist
		return x[1]
	end,
	suborno = function(s) return table.remove(s.E.POL) end,
	reliquia = function(s) local l = s:rel_livres() local k = l[rnd(#l)] if not s:poe_rel(k) then return end s.E.rel_nova = k return k end
}
S.FAZ = FAZ
function S:compra(k)
	if self:por_que_nao(k) then return false end
	local E, p = self.E, self:preco_loja(k)
	local r = FAZ[k](self)
	if not r then return false end
	if E.vale and p == 0 then E.vale = nil end
	self:gasta(p)
	E.compras = (E.compras or 0) + 1
	E.comprou = E.comprou or {}
	E.comprou[k] = true
	self:guarda_arquivo()
	self:espelha()
	self:anuncia()
	return true, r
end

-- ---------- contrato ----------
S.CONTRATO = { -- p = o que paga; desde = heist minimo. Sem punicao alem da moeda apostada. Queda nunca entra na conta
	{ k = "granada", p = 3, t = { "Mãos limpas", "Clean hands" }, d = { "Vença sem usar arremessável, com a polícia atacando.", "Win a loud heist without using a throwable." }, v = function(h, e) return not h.granada and e.assalto ~= false end },
	{ k = "equip", p = 4, t = { "Sem apoio", "No support" }, d = { "Vença sem usar o seu equipamento, com a polícia atacando.", "Win a loud heist without using your deployable." }, v = function(h, e) return not h.equip and e.assalto ~= false end },
	{ k = "secundaria", p = 5, t = { "Só a secundária", "Sidearm only" }, d = { "Vença sem atirar com a primária, com 15 abates ou mais.", "Win without firing your primary, with 15 kills or more." }, v = function(h, e) return not h.primaria and (e.mortes or 0) >= 15 end },
	{ k = "cabeca", p = 4, t = { "Mira limpa", "Clean aim" }, d = { "Metade dos seus abates na cabeça, com 20 ou mais.", "Half your kills with headshots, with 20 or more." }, v = function(h, e) return (e.mortes or 0) >= 20 and (e.cabeca or 0) * 2 >= e.mortes end },
	{ k = "especiais", p = 4, t = { "Caça grossa", "Big game" }, d = { "Abata 12 especiais.", "Kill 12 specials." }, v = function(h, e) return (e.especiais or 0) >= 12 end },
	{ k = "lider", p = 4, desde = 7, t = { "Cabeça do esquadrão", "Head of the squad" }, d = { "O líder de um esquadrão cai neste heist.", "A squad leader goes down in this heist." }, v = function(h) return (h.lider or 0) > 0 end },
	{ k = "bolsas", p = 4, t = { "Mão cheia", "Full hands" }, d = { "Leve 3 bolsas além da meta.", "Secure 3 bags beyond the goal." }, v = function(h, e) return (e.bolsas or 0) >= 3 end }
}
function S:contrato(k) for _, x in ipairs(self.CONTRATO) do if x.k == k then return x end end end
function S:ct_serve(k) -- TRAVA: nada de contrato que a build ja cumpre sozinha, nem "lider" no heist do chefe, que ja paga por ele
	if k == "granada" then return not self:sem_granada() end
	if k == "lider" then return not self:tem_chefe(self.E.h + 1) end
	return true
end
function S:aposta() return self:rel("aposta") and 2 or self.APOSTA end
function S:paga_ct(c) return math.max(1, c.p + (self:rel("aposta") and 2 or 0) - (self:rel("seguro") and 1 or 0)) end
function S:novo_contrato()
	local E, l = self.E, {}
	for _, x in ipairs(self.CONTRATO) do if E.h + 1 >= (x.desde or 0) and x.k ~= E.ct_antes and self:ct_serve(x.k) then l[#l + 1] = x.k end end
	E.ct, E.ct_ok = l[rnd(#l)], nil
end
function S:aceita_contrato()
	local E = self.E
	if not E or E.fim or not E.ct or E.ct_ok or E.pote < self:aposta() then return false end
	E.ct_ap = self:aposta()
	self:gasta(E.ct_ap)
	E.ct_ok = true
	self:guarda_arquivo()
	return true
end
-- o que aconteceu neste heist: "lider", "granada", "equip", "primaria". Chamado pela IA e pelos ganchos
function S:fez(k, quem)
	if self.fez_comum then self:fez_comum(k) end -- contrato dos heists comuns
	local E = self.E
	if not E or not E.jogando or E.fim or not self:vale() then return end
	E.hoje = E.hoje or {}
	E.hoje[k] = (E.hoje[k] or 0) + 1
	if k == "lider" then
		local H = E.hoje
		if quem then self.M.caiu = self.M.caiu or {} self.M.caiu[quem] = (self.M.caiu[quem] or 0) + 1 end
		if quem and not H.chefe_caiu and quem == self:chefe_deste() then
			H.chefe_caiu = true
			if self:regra("dois") then H.segundo, H.chefe_veio, H.chefe_voltas = true, nil, nil end -- heist 15 em diante: agora vem o segundo
		elseif quem and H.segundo and quem == self:chefe2() then H.segundo_caiu = true end
		self:guarda_arquivo()
	end
end
-- chamado por vence(), ja com o heist somado. x = { bolsas, mortes, cabeca, especiais }
function S:ganhos(x)
	local E, h = self.E, self.E.hoje or {}
	x = x or {}
	self.sem_bots = x.bots == false or nil -- TRAVA: "Equipe crua" nao paga nada em heist jogado sem bot nenhum (equipe de IA desligada, ou sala cheia)
	local g = { heist = E.h, lider = math.min(h.lider or 0, self.LIDER_MAX) * self.LIDER, bolsas = math.max(0, math.min(self.BOLSA_MAX, x.bolsas or 0)), contrato = 0 }
	if E.ct_ok and E.ct then
		local c = self:contrato(E.ct)
		local ok, v = pcall(c and c.v or function() end, h, x)
		g.contrato = ok and v and self:paga_ct(c) or 0
		g.falhou = g.contrato == 0 or nil
	end
	local d = self:da_sala()
	local qual = d and d.qual or E.qual
	local chefe = self:chefe_deste()
	E.foi_chefe = chefe and E.h or nil
	if E.ving and chefe then if chefe == E.ving and h.chefe_caiu then g.vinga = self.VINGA end E.ving = nil end -- vale uma vez, ganhando ou nao
	g.juros = self:juros()
	g.divida, E.divida = E.divida or 0, nil
	if x.parte and x.parte < 0.5 then -- TRAVA: entrou na sala com mais da metade do heist feita. Leva metade das moedas do heist e nada dos extras
		g.meia, g.lider, g.bolsas, g.contrato, g.juros, g.vinga = true, 0, 0, 0, 0, nil
		self:ganha(math.max(1, math.floor(E.h / 2)), E.h)
	else self:ganha(E.h + g.lider + g.bolsas + g.contrato + g.juros + (g.vinga or 0), E.h) end
	if g.divida > 0 then self:ganha(g.divida, E.h) end
	if h.lider then E.lideres = (E.lideres or 0) + math.min(h.lider, self.LIDER_MAX) end
	E.ganhou, E.hoje, E.comprou, E.ct_antes, E.vendeu, E.rel_nova, E.fugiu = g, nil, nil, E.ct, nil, nil, nil
	if not g.meia then
		if chefe then if h.chefe_caiu then g.chefe = true if not self:oferece_rel() then g.chefe4 = true end else g.fugiu = true end
		else local k = (d and d.prem or E.prem or {})[qual or 0] if k then g.premio = self:da_premio(k) end end
	end
	E.chefe, E.chefe_sel, E.prem = nil, nil, nil
	E.cards = (E.cards or 0) + 1 -- uma carta por heist vencido
	if E.cards % 10 == 0 then -- conta heist vencido, e nao o numero do heist: round pulado nao vale
		E.blocos = (E.blocos or 0) + 1
		if E.cards > (self.M.marco or 0) then self.M.marco = E.cards end
	end
	if E.cards > (self.M.melhor or 0) then self.M.melhor = E.cards end -- abre os kits
end

-- ---------- marcos ----------
S.TITULO = { { 10, { "PROCURADO", "MOST WANTED" } }, { 20, { "LENDA DO CRIME", "CRIME LEGEND" } }, { 30, { "INTOCÁVEL", "UNTOUCHABLE" } } }
function S:titulo() local r for _, x in ipairs(self.TITULO) do if (self.M.marco or 0) >= x[1] then r = self:t(x[2]) end end return r end

-- ---------- no fim: cartas e cosmeticos ----------
function S:cosmeticos_que_faltam()
	local r, B = {}, managers.blackmarket
	for _, x in ipairs(tweak_data.crime_spree.cosmetic_rewards or {}) do
		local tem
		if x.type == "armor" then tem = B:armor_skin_unlocked(x.id)
		else
			local d = tweak_data.blackmarket.weapon_skins[x.id]
			local gv = d and (d.global_value or managers.dlc:dlc_to_global_value(d.dlc))
			tem = not gv or B:has_item(gv, "weapon_skins", x.id)
		end
		if not tem then r[#r + 1] = x end
	end
	return r
end
local function da_cosmetico(x) -- do mesmo jeito que a Crime Spree do jogo
	if x.type == "armor" then managers.blackmarket:on_aquired_armor_skin(x.id)
	else local d = tweak_data.blackmarket.weapon_skins[x.id] managers.blackmarket:add_to_inventory(d.global_value or managers.dlc:dlc_to_global_value(d.dlc), "weapon_skins", x.id) end
end
local function nome_de(tipo, id)
	local d = tipo == "armor" and tweak_data.economy and tweak_data.economy.armor_skins and tweak_data.economy.armor_skins[id] or tweak_data.blackmarket[tipo] and tweak_data.blackmarket[tipo][id]
	return d and d.name_id and managers.localization:text(d.name_id) or tipo == "cash" and L("Dinheiro", "Cash") or tostring(id)
end
function S:uma_carta()
	local soma = 0
	for _, x in ipairs(self.CARTA) do soma = soma + x[2] end
	for _ = 1, 5 do
		local v, tipo = math.random() * soma, self.CARTA[1][1]
		for _, x in ipairs(self.CARTA) do v = v - x[2] if v <= 0 then tipo = x[1] break end end
		local r = {}
		managers.lootdrop:new_make_mass_drop(1, tweak_data.crime_spree.loot_drop_reward_pay_class or 40, r, { skip_types = { weapon_mods = true }, preferred_type_drop = tipo })
		local i = r.items and r.items[1]
		if i and i.item_entry then return { tipo = i.type_items, id = i.item_entry, nome = nome_de(i.type_items, i.item_entry) } end
	end
end
-- E = a sequencia que acabou. Devolve o que saiu, para a tela contar
function S:premia(E)
	local r = { cartas = {}, visual = {} }
	local n = (E.cards or 0) + (E.loot or 0)
	for _ = 1, E.blocos or 0 do
		local l = self:cosmeticos_que_faltam()
		if #l == 0 then n = n + self.CARTAS_CHEIO
		elseif self.M.certo or math.random() < 0.5 then
			local x = l[rnd(#l)]
			da_cosmetico(x)
			self.M.certo = nil
			r.visual[#r.visual + 1] = nome_de(x.type == "armor" and "armor" or "weapon_skins", x.id)
		else self.M.certo = true n = n + self.CARTAS_BLOCO end -- vieram as cartas: o proximo bloco garante o cosmetico
	end
	for _ = 1, n do local c = self:uma_carta() if c then r.cartas[#r.cartas + 1] = c end end
	return r
end
function S:conta_premio(r)
	local l = {}
	if #r.visual > 0 then l[#l + 1] = L("Visual exclusivo: ", "Exclusive cosmetic: ") .. table.concat(r.visual, ", ") end
	if #r.cartas > 0 then
		local ordem, q = {}, {}
		for _, c in ipairs(r.cartas) do if not q[c.nome] then q[c.nome] = 0 ordem[#ordem + 1] = c.nome end q[c.nome] = q[c.nome] + 1 end
		for i, x in ipairs(ordem) do ordem[i] = x .. (q[x] > 1 and " x" .. q[x] or "") end
		local mais = #ordem > 14 and #ordem - 14 or 0
		while #ordem > 14 do table.remove(ordem) end
		l[#l + 1] = L("Cartas de loot: ", "Loot cards: ") .. #r.cartas .. "\n" .. table.concat(ordem, ", ") .. (mais > 0 and L(" e mais ", " and ") .. mais .. L("", " more") or "")
	end
	return #l > 0 and table.concat(l, "\n\n") or nil
end

-- ---------- comecar na frente: paga da offshore, dobrando a cada round, ate o heist 7 (combinado com o usuario em 29/12/2026) ----------
-- Os rounds pulados dao as escolhas de build (e o reforco da policia), mas nada de pote, cartas, blocos ou marcos: esses contam so heist vencido.
S.PULO_MAX, S.PULO = 6, 1000000
function S:preco_pulo(k) return (2 ^ k - 1) * self.PULO end -- 1, 3, 7, 15, 31, 63 milhoes ao todo
function S:pode_pular(k) local E = self.E return E and E.fase == "comeco" and not E.fim and k >= 1 and k <= self.PULO_MAX and (managers.money:offshore() or 0) >= self:preco_pulo(k) and true or false end
local function avanca(self) -- mais um round sem jogar; para no primeiro que tem escolha, ou no ultimo
	local E = self.E
	repeat
		E.h, E.custo, E.fase, E.pulo = E.h + 1, 1, "depois", E.pulo - 1
		if E.h % 2 == 0 then E.B.cartas = math.min(9, E.B.cartas + (self:pac("magro") and 1 or 2)) end
		self:oferta()
	until E.pulo <= 0 or next(E.O) or E.sk or E.pol or E.bt
	if E.pulo <= 0 then E.pulo = nil self:mapa() self:novo_contrato() self:nova_vitrine() end
end
function S:pula(k)
	if not self:pode_pular(k) or self.E.sk and not self.E.skPos then return false end -- a pericia do comeco vem antes, senao ela se perderia
	managers.money:deduct_from_offshore(self:preco_pulo(k))
	self:fecha()
	self.E.pulo, self.E.pulou = k, k
	avanca(self)
	self:guarda_arquivo()
	self:espelha()
	self:anuncia()
	return true
end
function S:segue() -- escolhas deste round pulado feitas: vai para o proximo
	local E = self.E
	if not E or not E.pulo or E.sk and not E.skPos or E.pol and not E.polPos or E.bt and not E.btPos then return false end
	self:fecha()
	avanca(self)
	self:guarda_arquivo()
	self:espelha()
	self:anuncia()
	return true
end
