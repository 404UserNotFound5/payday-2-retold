-- IDEIAS DA 1.7 (escolhidas pelo usuario em 29/12/2026): premio no mapa, heist do chefe, combinacoes, reliquias, kits, juros, contato, pacto, vitrine, desistir com logica.
-- Cada regra traz a trava contra abuso ao lado (ver plano/ABUSOS.md). Queda nunca entra na conta.
local S = Retold.seq
local function L(pt, en) return Retold:L(pt, en) end
local function rnd(n) return math.random(n) end
local function tem(l, v) for _, x in ipairs(l or {}) do if x == v then return true end end return false end
local function copia(t) if type(t) ~= "table" then return t end local r = {} for k, v in pairs(t) do r[k] = copia(v) end return r end
local function acha(l, k) for _, x in ipairs(l) do if x.k == k then return x end end end
function S:rel(k) return self.E and tem(self.E.B.rel, k) or false end
function S:pac(k) -- pacto que vale neste heist. Os da policia sao do dono da sala; o do baralho e de cada um
	local d = self:da_sala()
	if d and k ~= "magro" then return tem(d.pac, k) end
	return self.E and tem(self.E.pac, k) or false
end

-- ---------- dificuldade ----------
S.ESCADA = { "overkill", "overkill_145", "easy_wish", "overkill_290" }
function S:dif(h)
	local b, i = self.DIF(h), 1
	for j, d in ipairs(self.ESCADA) do if d == b then i = j end end
	if h < 10 and self:pac("pressa") then i = math.min(4, i + 1) end
	return self.ESCADA[i]
end

-- ---------- HEIST DO CHEFE: a cada 5. O esquadrao vem JUNTO com a policia de sempre. O heist 5 continua no Overkill: ali o esquadrao e uma excecao, com menos vida, e nenhum outro aparece (usuario, 29/12/2026) ----------
S.CHEFES = { "fornalha", "matilha", "mira", "muralha", "turno" }
S.CHEFE_NOME = { fornalha = { "Fornalha", "Furnace" }, matilha = { "Matilha", "The Pack" }, mira = { "Mira Fria", "Cold Aim" }, muralha = { "Muralha", "The Wall" }, turno = { "Turno da Noite", "Night Shift" } }
S.CHEFE_COR = { fornalha = Color and Color(1, 0.30, 0.64, 1), matilha = Color and Color(1, 0.72, 0.61, 1), mira = Color and Color(1, 0.37, 0.94, 0.82), muralha = Color and Color(1, 1, 0.45, 0.50), turno = Color and Color(1, 0.79, 0.85, 1) }
function S:ia_ligada() -- em sala publica a IA fica desligada: sem ela nao ha chefe, e o heist 5 volta a ser um heist comum
	local c = IATatica and IATatica.cfg
	if not c or not c.ligado or c.lideres == false then return false end
	local g = Global.game_settings or {}
	return g.single_player or g.permission ~= "public" or c.publico and true or false
end
function S:tem_chefe(h)
	local d, E = self:da_sala(), self.E
	if d then return h == (d.h or 0) + 1 and d.chefe and #d.chefe > 0 or false end
	return E and E.chefe and h == E.h + 1 and h % 5 == 0 or false
end
-- o que cada esquadrao sofre ou ganha contra a sua arma: quanto MENOR, mais facil vencer. Mesmos sinais que a IA usa para escolher (esq_gosto)
S.CONTRA = {
	sniper = { muralha = -9, mira = -1.2, matilha = 3, turno = 1.9, fornalha = 0.4 }, -- atravessa o escudo: a Muralha nao serve para nada
	doze = { matilha = -1.5, fornalha = -0.4, turno = 0.8, muralha = 1.4, mira = 2.4 }, -- limpa a sala: a Matilha vem para cima e derrete
	pesada = { matilha = -1.2, fornalha = 0.4, turno = 0.8, muralha = 2, mira = 0.8 },
	fuzil = { mira = 0.3, matilha = 0.6, fornalha = 0.8, turno = 1.4, muralha = 1.4 },
	curta = { matilha = 0.2, turno = 0.9, muralha = 1.2, fornalha = 1.1, mira = 1.6 },
	explosiva = { muralha = -1.5, matilha = 0.3, fornalha = 0.8, turno = 0.8, mira = 1.2 }
}
local CLASSE = { snp = "sniper", bow = "sniper", crossbow = "sniper", shotgun = "doze", lmg = "pesada", minigun = "pesada", flamethrower = "doze", assault_rifle = "fuzil", smg = "curta", pistol = "curta", saw = "doze", grenade_launcher = "explosiva" }
function S:classe(id) for _, c in ipairs(tweak_data.weapon[id] and tweak_data.weapon[id].categories or {}) do if CLASSE[c] then return CLASSE[c] end end return "fuzil" end
function S:atravessa(a) -- atravessa escudo de fabrica ou pelo acessorio
	local w = a and tweak_data.weapon[a.id]
	if not w then return false end
	if w.can_shoot_through_shield or self:classe(a.id) == "sniper" then return true end
	for _, m in ipairs(a.mods or {}) do local p = tweak_data.weapon.factory.parts[m] if p and p.custom_stats and p.custom_stats.can_shoot_through_shield then return true end end
	return false
end
function S:minha_arma() local p, s = self:atual("prim"), self:atual("sec") return (p and self:atravessa(p) and "sniper" or p and self:classe(p.id) or "fuzil"), s and self:atravessa(s) or false end
S.outros = {} -- o que cada convidado disse da arma dele
function S:mais_facil()
	local p = {}
	for _, k in ipairs(self.CHEFES) do p[k] = 0 end
	local function soma(cls, sec) for k, v in pairs(self.CONTRA[cls] or self.CONTRA.fuzil) do p[k] = p[k] + v end if sec then p.muralha = p.muralha - 2.5 end end
	soma(self:minha_arma())
	for _, o in pairs(self.outros) do soma(o[1], o[2]) end
	local pior
	for _, k in ipairs(self.CHEFES) do if not pior or p[k] < p[pior] then pior = k end end
	return pior, p
end
-- TRAVA: a ordem e sorteada uma vez por mapa. Trocar de arma so troca o esquadrao que ficou facil pelo reserva, sempre o mesmo: nao da para ficar trocando ate vir o que se quer
function S:chefes()
	local d, E = self:da_sala(), self.E
	if d then return d.chefe or {} end
	if not E or not E.chefe or E.fim then return {} end
	local facil, r = self:mais_facil(), {}
	for i = 1, 3 do r[i] = E.chefe[i] == facil and E.chefe[4] or E.chefe[i] end
	return r
end
function S:confere_chefe() -- a arma mudou e o esquadrao marcado era o facil: a pessoa escolhe de novo
	local E = self.E
	if not E or not E.chefe or not E.qual or self:da_sala() then return end
	if self:chefes()[E.qual] ~= E.chefe_sel then E.qual, E.chefe_sel = nil, nil end
end
function S:marca_heist(i) local E = self.E E.qual = i E.chefe_sel = E.chefe and self:chefes()[i] or nil end
-- a IA pergunta: qual esquadrao precisa vir neste heist?
function S:chefe_deste() local d, E = self:da_sala(), self.E if d then return (d.chefe or {})[d.qual or 0] end return E and E.chefe and E.chefe_sel or nil end
function S:chefe_agora()
	local E = self.E
	if not E or not E.jogando or E.fim or not self:vale() or not self:dono() then return end
	E.hoje = E.hoje or {}
	return not E.hoje.chefe_veio and not E.hoje.chefe_caiu and self:chefe_deste() or nil
end
function S:chefe_veio(sim) local h = self.E and self.E.hoje if h then h.chefe_veio = sim or nil if not sim then h.chefe_voltas = (h.chefe_voltas or 0) + 1 if h.chefe_voltas > 2 then h.chefe_veio = true end end end end -- o assalto acabou antes do lider cair: ele volta, ate duas vezes
function S:vigor(chefe) -- vida do esquadrao na Crime Spree
	if not self.E or not self:vale() then return 1 end
	local v = self:rel("cacador") and 1.1 or 1
	if chefe then local h = self:heist_da_vez() v = v * (h < 10 and 0.65 or h < 15 and 1 or h < 25 and 1.15 or 1.3) * (self:pac("chefao") and 1.3 or 1) end
	return v
end

-- ---------- PREMIO NO MAPA: os 3 heists sao postos em ordem pelo tamanho de verdade, e o maior paga melhor ----------
S.DURA = {} -- id -> quanto o proprio jogo achava que o heist valia (preenchido em sequencia_jogo.lua)
S.PREMIO = {
	{ k = "moeda2", n = 1, m = 2, t = { "+2 moedas", "+2 coins" } }, { k = "loot", n = 1, t = { "carta de loot", "loot card" } }, { k = "sorteio", n = 1, t = { "sorteio grátis", "free reroll" } },
	{ k = "moeda4", n = 2, m = 4, t = { "+4 moedas", "+4 coins" } }, { k = "carta", n = 2, t = { "carta do baralho", "deck card" } }, { k = "pecas", n = 2, t = { "2 acessórios", "2 attachments" } },
	{ k = "moeda6", n = 3, m = 6, t = { "+6 moedas", "+6 coins" } }, { k = "pericia", n = 3, t = { "perícia extra", "extra skill" } }, { k = "ace", n = 3, t = { "perícia em ace", "aced skill" } }, { k = "vale", n = 3, t = { "compra grátis", "free purchase" } }
}
function S:tamanho(id) return self.SO_SILENCIO[id] and 0 or self.DURA[id] or 5 end -- TRAVA: heist curto (ou so de silencio) nunca leva o premio grande
function S:sorteia_premios()
	local E, o = self.E, {}
	for i, id in ipairs(E.prox) do o[i] = { i = i, v = self:tamanho(id) } end
	table.sort(o, function(a, b) return a.v == b.v and a.i < b.i or a.v < b.v end)
	E.prem = {}
	for n, x in ipairs(o) do
		local l = {}
		for _, p in ipairs(self.PREMIO) do if p.n == n then l[#l + 1] = p.k end end
		E.prem[x.i] = l[rnd(#l)]
	end
end
function S:premio_nome(i)
	local d, E = self:da_sala(), self.E
	if self:tem_chefe(self:heist_da_vez()) then return end
	local p = acha(self.PREMIO, (d and d.prem or E and E.prem or {})[i])
	return p and self:t(p.t)
end
function S:da_premio(k)
	local E, p = self.E, acha(self.PREMIO, k)
	if not p then return end
	if p.k == "loot" then E.loot = (E.loot or 0) + 1
	elseif p.k == "sorteio" then E.gratis = 1
	elseif p.k == "vale" then E.vale = 1 -- TRAVA: vale nao acumula
	elseif not p.m and self.SERVE[p.k == "pecas" and "arma" or p.k](self) then
		local _, id = nil, self.FAZ[p.k == "pecas" and "arma" or p.k](self)
		return self:t(p.t) .. (type(id) == "string" and tweak_data.skilltree.skills[id] and ": " .. managers.localization:text(tweak_data.skilltree.skills[id].name_id) or "")
	else self:ganha(p.m or p.n * 2, E.h) return "+" .. (p.m or p.n * 2) .. L(" moedas", " coins") end -- nao serviria para nada: vira moeda
	return self:t(p.t)
end

-- ---------- COMBINACOES ----------
local function arma_e(c) return function(s) for _, x in ipairs({ "prim", "sec" }) do local a = s:atual(x) for _, y in ipairs(a and tweak_data.weapon[a.id] and tweak_data.weapon[a.id].categories or {}) do if c[y] then return true end end end return false end end
local function peca_e(slot, c) return function(s) return c[s:atual(slot) or ""] or false end end
S.COMBO = { -- a = condicao da build; sk = qualquer uma destas pericias. O efeito esta em poderes.lua. TRAVA: municao sai sempre da SUA reserva, nada cria bala, granada ou vida sem fim
	{ k = "fecha", a = arma_e({ shotgun = true }), sk = { "overkill", "close_by", "underdog", "shotgun_cqb", "far_away" }, t = { "Fecha-caixão", "Nail in the Coffin" }, d = { "Escopeta: matar a menos de 8 m põe 1 cartucho da reserva na arma.", "Shotgun: kills within 8 m load 1 shell from your reserve." } },
	{ k = "divida", a = arma_e({ snp = true }), sk = { "hitman", "rifleman", "sharpshooter", "speedy_reload", "single_shot_ammo_return" }, t = { "Dívida paga", "Debt Paid" }, d = { "Precisão: matar com tiro na cabeça recarrega 35% mais rápido por 5 s.", "Sniper: headshot kills reload 35% faster for 5 s." } },
	{ k = "chumbo", a = arma_e({ lmg = true, minigun = true }), sk = { "fast_fire", "shock_and_awe", "body_expertise", "steady_grip", "heavy_impact" }, t = { "Chuva de chumbo", "Lead Rain" }, d = { "Metralhadora: cada abate põe 4 balas da reserva no pente.", "LMG: every kill loads 4 rounds from your reserve." } },
	{ k = "rajada", a = arma_e({ assault_rifle = true }), sk = { "rifleman", "speedy_reload", "fast_fire", "shock_and_awe", "sharpshooter", "heavy_impact" }, t = { "Três de uma vez", "Three at Once" }, d = { "Fuzil: 3 abates em 5 s dão 10% de dano por 5 s.", "Rifle: 3 kills in 5 s give 10% damage for 5 s." } },
	{ k = "danca", a = arma_e({ smg = true }), sk = { "sprinter", "awareness", "dance_instructor", "moving_target", "optic_illusions", "shock_and_awe" }, t = { "Pista de dança", "Dance Floor" }, d = { "Submetralhadora: matar deixa você 8% mais rápido por 4 s.", "SMG: kills make you 8% faster for 4 s." } },
	{ k = "pistola", a = arma_e({ pistol = true }), sk = { "expert_handling", "trigger_happy", "gun_fighter", "akimbo", "equilibrium" }, t = { "Mão esquerda", "Left Hand" }, d = { "Pistola: cada abate põe 2 balas da reserva na sua outra arma.", "Pistol: every kill loads 2 reserve rounds into your other weapon." } },
	{ k = "parede", a = peca_e("colete", { level_5 = true, level_6 = true, level_7 = true }), sk = { "iron_man", "show_of_force", "juggernaut", "transporter", "tough_guy", "shades" }, t = { "Parede", "Brick Wall" }, d = { "Colete pesado: com o colete de pé, você leva 8% menos dano.", "Heavy vest: take 8% less damage while your armor is up." } },
	{ k = "plantao", a = peca_e("equip", { doctor_bag = true, first_aid_kit = true }), sk = { "tea_time", "tea_cookies", "medic_2x", "combat_medic", "up_you_go", "inspire", "messiah" }, t = { "Plantão", "On Call" }, d = { "Bolsa ou kit médico: abaixo da metade da vida, cada abate cura 1%.", "Medic gear: below half health, every kill heals 1%." } }
}
local function com(self, c, extra) if not c.a(self) then return false end for _, y in ipairs(self.E.B.sk) do if tem(c.sk, y.k) then return true end end return extra and tem(c.sk, extra) or false end
function S:combos() local r = {} if self.E then for _, c in ipairs(self.COMBO) do if com(self, c) then r[#r + 1] = c end end end return r end
function S:combo_de(k) for _, c in ipairs(self.COMBO) do if not com(self, c) and com(self, c, k) then return c end end end -- o que esta pericia completaria
function S:peso_combo(k) if not self:combo_de(k) then return 1 end local n = #self:combos() return n == 0 and 3 or n == 1 and 1.5 or 1 end -- como no Gungeon: a primeira vem com mais chance

-- ---------- RELIQUIAS ----------
S.REL_MAX, S.REL_VENDE = 3, 3
S.REL = { -- cada uma muda a regra e cobra um preco
	{ k = "pente", t = { "Último pente", "Last Rounds" }, d = { "Os últimos 20% do pente dão 50% mais dano. Recarregar demora 20% mais.", "The last 20% of the magazine deals 50% more damage. Reloads take 20% longer." } }, -- TRAVA: por parte do pente; arma de 2 a 9 tiros so tem o ultimo
	{ k = "frias", t = { "Mãos frias", "Cold Hands" }, d = { "Você dá 10% mais dano, mas não usa arremessável.", "Deal 10% more damage, but you can't use throwables." } },
	{ k = "febre", t = { "Sangue quente", "Hot Blood" }, d = { "Abaixo da metade da vida, 20% mais dano. Curas valem 30% menos.", "Below half health, deal 20% more damage. Healing is worth 30% less." } }, -- TRAVA: com Frenesi, conta a metade do teto de vida que ele deixa
	{ k = "cofre", t = { "Cofre", "Strongbox" }, d = { "Os juros do pote vão até 5. A loja cobra 1 a mais.", "Pot interest goes up to 5. The shop charges 1 more." } },
	{ k = "seguro", t = { "Seguro", "Insurance" }, d = { "Perder paga como desistir. Contratos pagam 1 a menos.", "Losing pays like giving up. Contracts pay 1 less." } },
	{ k = "aposta", t = { "Aposta alta", "High Stakes" }, d = { "Contratos pagam 2 a mais, mas a aposta é de 2.", "Contracts pay 2 more, but the stake is 2." } },
	{ k = "cacador", t = { "Caçador", "Hunter" }, d = { "Cada líder que caiu nesta sequência dá 3% de dano, até 15%. Os esquadrões vêm com 10% mais vida.", "Every leader downed this run gives 3% damage, up to 15%. Squads come with 10% more health." } },
	{ k = "leve", t = { "Passo leve", "Light Step" }, d = { "Você anda 8% mais rápido e leva 8% mais dano.", "Move 8% faster and take 8% more damage." } }
}
function S:ref_rel(k) return acha(self.REL, k) end
function S:rel_livres() local r, B = {}, self.E.B for _, x in ipairs(self.REL) do if not tem(B.rel, x.k) and not (x.k == "frias" and B.sem_granada) then r[#r + 1] = x.k end end return r end -- TRAVA: Maos frias nao sai para quem ja nao tem arremessavel
function S:poe_rel(k)
	local E = self.E
	E.B.rel = E.B.rel or {}
	if #E.B.rel >= self.REL_MAX or tem(E.B.rel, k) or not self:ref_rel(k) then return false end
	E.B.rel[#E.B.rel + 1] = k
	if E.ct and not self:ct_serve(E.ct) then if E.ct_ok then self:devolve(E.ct_ap or self.APOSTA) end self:novo_contrato() end -- TRAVA: o contrato virou de graca, entao troca
	return true
end
function S:oferece_rel()
	local E, l, r = self.E, self:rel_livres(), {}
	if #(E.B.rel or {}) >= self.REL_MAX or #l == 0 then self:ganha(4, E.h) return false end
	while #r < 2 and #l > 0 do r[#r + 1] = table.remove(l, rnd(#l)) end
	E.rel = r
	return true
end
function S:escolhe_rel(i) local E = self.E local k = E.rel and E.rel[i] if not k then return false end E.rel = nil self:poe_rel(k) self:guarda_arquivo() return true end
-- TRAVA: vender devolve moeda pelo valor MEDIO do pote, e nao pelo do heist atual; uma venda por heist, e a do mesmo heist da compra nao vale
function S:pode_vender(k) local E = self.E return E and not E.fim and E.fase ~= "comeco" and not E.pulo and tem(E.B.rel, k) and not E.vendeu and E.rel_nova ~= k or false end
function S:vende(k)
	local E = self.E
	if not self:pode_vender(k) then return false end
	for i, x in ipairs(E.B.rel) do if x == k then table.remove(E.B.rel, i) break end end
	E.vendeu = true
	self:devolve(self.REL_VENDE)
	self:guarda_arquivo()
	return true
end
function S:devolve(n) -- moeda sem valor novo: entra pela media do que ja esta no pote
	local E = self.E
	self:velha(E)
	local a, b = E.pote > 0 and E.din / E.pote or 0, E.pote > 0 and E.exp / E.pote or 0
	E.pote, E.din, E.exp = E.pote + n, E.din + n * a, E.exp + n * b
end

-- ---------- KITS ----------
S.KIT = { -- abre = heists vencidos numa mesma sequencia. Variedade, e nao forca
	{ k = "padrao", abre = 0, t = { "Padrão", "Standard" }, d = { "Três opções de cada peça, sem perícia.", "Three options for each item, no skills." } },
	{ k = "fantasma", abre = 0, t = { "Fantasma", "Ghost" }, d = { "Armas com silenciador e uma perícia de agilidade. O colete nunca passa do balístico.", "Silenced weapons and an agility skill. Never more than a ballistic vest." } },
	{ k = "tanque", abre = 5, t = { "Blindado", "Armored" }, d = { "Colete pesado e uma perícia de colete. Sem arremessável até o fim.", "Heavy vest and an armor skill. No throwables all run." } },
	{ k = "medico", abre = 8, t = { "Socorrista", "Field Medic" }, d = { "Bolsa médica e uma perícia de socorro. Arma nova vem com 1 acessório a menos.", "Doctor bag and a medic skill. New weapons come with 1 attachment less." } },
	{ k = "apostador", abre = 10, t = { "Apostador", "Gambler" }, d = { "Começa com 5 moedas que valem na loja, mas não em dinheiro. Perder paga só 20%.", "Starts with 5 coins good for the shop but worth no cash. Losing pays only 20%." } }
}
local KIT_SK = { fantasma = { "sprinter", "moving_target", "optic_illusions", "dance_instructor" }, tanque = { "iron_man", "show_of_force", "transporter" }, medico = { "combat_medic", "tea_time", "up_you_go" } }
function S:kit_aberto(k) local x = acha(self.KIT, k) return x and (self.M.melhor or 0) >= x.abre or false end
function S:sem_granada() return self:rel("frias") or self.E and self.E.B.sem_granada or false end
local function comeco_de(self, k) -- monta uma vez as opcoes de cada kit. TRAVA: desistir antes do primeiro heist devolve as mesmas opcoes
	local M = self.M
	M.comeco = M.comeco or {}
	if M.comeco[k] then return M.comeco[k] end
	local O = {}
	for _, s in ipairs(self.SLOT) do
		if s == "prim" or s == "sec" then
			O[s] = {}
			local fora = {}
			for i = 1, 3 do local a repeat a = self:nova_arma(s, 0) until not tem(fora, a.id) or #self:lista_armas(s) < 4 fora[i] = a.id if k == "fantasma" then a.mods = self:acessorios(a.id, 1, true) end O[s][i] = a end
		elseif s == "colete" and k == "tanque" then O[s] = { "level_5", "level_6" }
		elseif s == "colete" and k == "fantasma" then O[s] = { "level_1", "level_2", "level_3" }
		elseif s == "equip" and k == "medico" then O[s] = { "doctor_bag", "first_aid_kit" }
		else O[s] = self.sorteia_lista(self:lista(s), 3, s == "colete" and { "level_7" } or nil) end
	end
	local sk
	if KIT_SK[k] then local l = {} for _, x in ipairs(KIT_SK[k]) do if self:pericias()[x] then l[#l + 1] = x end end sk = l[1] and l[rnd(#l)] end
	M.comeco[k] = { O = O, sk = sk }
	return M.comeco[k]
end
function S:poe_kit(k)
	local E = self.E
	if not E or E.fase ~= "comeco" or not self:kit_aberto(k) then return false end
	local c = copia(comeco_de(self, k))
	E.kit, E.O, E.pos = k, c.O, {}
	E.B = { cartas = 1, sk = c.sk and { { k = c.sk, ace = false } } or {}, rel = {}, sem_granada = k == "tanque" or nil, colete_max = k == "fantasma" and 3 or nil, menos = k == "medico" and 1 or nil }
	for s in pairs(E.O) do E.pos[s] = 1 end
	E.pote, E.din, E.exp = k == "apostador" and 5 or 0, 0, 0 -- TRAVA: essas 5 valem zero em dinheiro
	self:guarda_arquivo()
	return true
end

-- ---------- PACTO: abre depois do heist 10. O bonus entra na hora em que a moeda e ganha, entao so paga o que foi jogado com ele ----------
S.PACTO = {
	{ k = "reforco", m = 0.15, t = { "Ficha suja", "Dirty Record" }, d = { "A polícia começa com um reforço que o suborno não tira.", "Police start with an upgrade that a bribe can't remove." }, p = { "todo heist vale 15% mais", "every heist is worth 15% more" } },
	{ k = "magro", m = 0.15, t = { "Baralho magro", "Thin Deck" }, d = { "O baralho ganha 1 carta por vez, e não 2.", "Your deck gains 1 card at a time instead of 2." }, p = { "todo heist vale 15% mais", "every heist is worth 15% more" } },
	{ k = "pressa", m = 0.2, t = { "Sem aquecimento", "No Warm-up" }, d = { "Até o heist 9, a dificuldade sobe um degrau.", "Difficulty goes up one step until heist 9." }, p = { "heists 1 a 9 valem 20% mais", "heists 1 to 9 are worth 20% more" } },
	{ k = "chefao", m = 0.5, t = { "Chefão", "Big Boss" }, d = { "O esquadrão do chefe vem com 30% mais vida.", "The boss squad comes with 30% more health." }, p = { "heist de chefe vale 50% mais", "boss heists are worth 50% more" } }
}
function S:pacto_aberto() return (self.M.marco or 0) >= 10 end
function S:troca_pacto(k)
	local E = self.E
	if not E or E.fase ~= "comeco" or not self:pacto_aberto() or not acha(self.PACTO, k) or k ~= "magro" and not self:dono() then return false end
	E.pac = E.pac or {}
	for i, x in ipairs(E.pac) do if x == k then table.remove(E.pac, i) self:guarda_arquivo() return true end end
	E.pac[#E.pac + 1] = k
	self:guarda_arquivo()
	return true
end
function S:bonus(h, chefe) -- quanto cada moeda ganha neste heist vale a mais
	local v = 1
	for _, x in ipairs(self.PACTO) do if self:pac(x.k) and (x.k ~= "pressa" or h < 10) and (x.k ~= "chefao" or chefe) then v = v + x.m end end
	return v
end

-- ---------- JUROS: sobre o que estava guardado ANTES do heist, uma vez por heist vencido ----------
function S:juros() local E = self.E return math.min(self:rel("cofre") and 5 or 3, math.floor((E.pote or 0) / 10)) end

-- ---------- CONTATO ----------
S.CONTATO = {
	{ k = "vlad", t = { "Vlad", "Vlad" }, serve = function(s) return #s.abertas(s) >= 2 end, monta = function(s, c) local l = s.abertas(s) c.a = table.remove(l, rnd(#l)).k c.b = l[rnd(#l)].k end,
		d = function(s, c) return L("Entregue ", "Hand over ") .. s:sk_nome(c.a) .. L(" e receba ", " and get ") .. s:sk_nome(c.b) .. L(" em ace.", " aced.") end,
		faz = function(s, c) local a, b for i, y in ipairs(s.E.B.sk) do if y.k == c.a then a = i elseif y.k == c.b then b = y end end if not a or not b or b.ace then return false end b.ace = true table.remove(s.E.B.sk, a) return true end },
	{ k = "locke", dono = true, t = { "Locke", "Locke" }, serve = function(s) return #s:ref_livres() > 0 end, monta = function(s, c) local l = s:ref_livres() c.a = l[rnd(#l)] end, -- TRAVA: as moedas so chegam depois do proximo heist vencido
		d = function(s, c) return L("6 moedas depois do próximo heist. Em troca, a polícia ganha: ", "6 coins after the next heist. In exchange, police get: ") .. s:t(s:ref(c.a).t) .. "." end,
		faz = function(s, c) if tem(s.E.POL, c.a) then return false end table.insert(s.E.POL, c.a) s.E.divida = (s.E.divida or 0) + 6 return true end },
	{ k = "bain", dono = true, t = { "Bain", "Bain" }, custo = 2, serve = function(s) return s.E.pote >= 2 end, monta = function() end,
		d = function() return L("Três heists novos, com prêmios novos, por 2 moedas.", "Three new heists with new prizes, for 2 coins.") end, faz = function(s) s:mapa(true) return true end },
	{ k = "gage", t = { "Gage", "Gage" }, custo = 3, serve = function(s) return s.E.pote >= 3 and not s.E.O.prim end, monta = function(s, c) local n = math.min(6, math.floor(s.E.h / 3) + 1) c.a = s:nova_arma("prim", n, s.E.B.prim.id) end,
		d = function(s, c) return L("Troque a sua primária por ", "Trade your primary for ") .. s:nome("prim", c.a) .. L(", com ", ", with ") .. #c.a.mods .. L(" acessórios, por 3 moedas.", " attachments, for 3 coins.") end, faz = function(s, c) s.E.B.prim = c.a s.montada = nil return true end },
	{ k = "dentista", desde = 6, t = { "Dentista", "The Dentist" }, serve = function(s) return #s.E.B.sk >= 4 and #(s.E.B.rel or {}) < s.REL_MAX and #s:rel_livres() > 0 end,
		monta = function(s, c) local l = {} for _, y in ipairs(s.E.B.sk) do l[#l + 1] = y.k end c.a = table.remove(l, rnd(#l)) c.b = l[rnd(#l)] local r = s:rel_livres() c.c = r[rnd(#r)] end,
		d = function(s, c) local r = s:ref_rel(c.c) return L("Entregue ", "Hand over ") .. s:sk_nome(c.a) .. L(" e ", " and ") .. s:sk_nome(c.b) .. L(" e leve a relíquia ", " and take the relic ") .. s:t(r.t) .. ". " .. s:t(r.d) end,
		faz = function(s, c) if not s:poe_rel(c.c) then return false end s.E.rel_nova = c.c for i = #s.E.B.sk, 1, -1 do local k = s.E.B.sk[i].k if k == c.a or k == c.b then table.remove(s.E.B.sk, i) end end return true end }
}
function S:sk_nome(k) local d = tweak_data.skilltree.skills[k] return d and managers.localization:text(d.name_id) or k end
function S.abertas(self) local r = {} for _, y in ipairs(self.E.B.sk) do local of = false for _, z in ipairs(self.E.sk or {}) do of = of or z.k == y.k end if not y.ace and not of then r[#r + 1] = y end end return r end
function S:ref_livres() local r = {} for _, x in ipairs(self.REF) do if not tem(self.E.POL, x.k) and x.p <= 2 and self.E.h + 1 >= (x.desde or 0) and self:funciona(x) then local of = false for _, k in ipairs(self.E.pol or {}) do of = of or k == x.k end if not of then r[#r + 1] = x.k end end end return r end
function S:talvez_contato() -- TRAVA: nunca no heist em que da para parar (pegar e sair), e no minimo 2 heists entre um e outro
	local E = self.E
	E.contato = nil
	if E.h % 10 == 0 or E.h - (E.ct_h or -9) < 2 or math.random() > 0.45 then return end
	local l = {}
	for _, x in ipairs(self.CONTATO) do if (not x.dono or self:dono()) and E.h >= (x.desde or 2) and x.k ~= E.ct_quem and x.serve(self) then l[#l + 1] = x end end
	local x = l[1] and l[rnd(#l)]
	if not x then return end
	local c = { k = x.k }
	x.monta(self, c)
	E.contato, E.ct_h, E.ct_quem = c, E.h, x.k
end
function S:contato_txt() local c = self.E and self.E.contato local x = c and acha(self.CONTATO, c.k) if x then return self:t(x.t), x.d(self, c), x.custo or 0 end end
function S:aceita_contato()
	local E = self.E
	local c = E and not E.fim and not E.pulo and E.contato
	local x = c and acha(self.CONTATO, c.k)
	if not x or E.pote < (x.custo or 0) then return false end
	E.contato = nil -- antes de fazer: nao da para aceitar duas vezes
	if not x.faz(self, c) then self:guarda_arquivo() return false end
	if x.custo then self:gasta(x.custo) end
	self:guarda_arquivo() self:espelha() self:anuncia()
	return true
end

-- ---------- VITRINE: 3 itens por heist, um pela metade. Sorteada quando o heist acaba e guardada: reabrir a loja nao muda nada ----------
function S:nova_vitrine()
	local E, l, r = self.E, {}, {}
	for _, x in ipairs(self.LOJA) do if E.h >= (x.desde or 0) and self.SERVE[x.k](self) then l[#l + 1] = x.k end end
	while #r < 3 and #l > 0 do r[#r + 1] = table.remove(l, rnd(#l)) end
	E.vitrine, E.promo = r, r[1] and r[rnd(#r)] or nil
end

-- ---------- quanto se leva ----------
function S:parte(como) -- parar 100%, desistir 60%, perder 40%. TRAVA: quem abandonou um heist e desiste em seguida recebe como quem perdeu
	local E = self.E
	if como == "parou" then return 1 end
	if como == "desistiu" and not E.fugiu then return 0.6 end
	return self:rel("seguro") and 0.6 or E.kit == "apostador" and 0.2 or 0.4
end

-- ---------- rede: o que e do dono da sala e a tela do convidado mostra ----------
local function num(l, k) for i, x in ipairs(l) do if (type(x) == "table" and x.k or x) == k then return i end end return 0 end
function S:anuncia_extra()
	if not LuaNetworking or not managers.network or not managers.network:session() or not self.E or not managers.crime_spree:is_active() then return end
	local t
	if self:dono() then
		local E, c, p, q = self.E, {}, {}, {}
		for i, k in ipairs(self:chefes()) do c[i] = num(self.CHEFES, k) end
		for i, k in ipairs(E.prem or {}) do p[i] = num(self.PREMIO, k) end
		for i, k in ipairs(E.pac or {}) do q[i] = num(self.PACTO, k) end
		t = "D;" .. table.concat(c, ".") .. ";" .. table.concat(p, ".") .. ";" .. table.concat(q, ".")
	else local a, b = self:minha_arma() t = "C;" .. a .. ";" .. (b and 1 or 0) end
	if t == self.dito2 then return end
	self.dito2 = t
	LuaNetworking:SendToPeers("retold_seq2", t)
end
function S:ouve_extra(quem, t)
	t = tostring(t)
	if self:dono() then
		local a, b = t:match("^C;(%a+);([01])$")
		if a and self.CONTRA[a] then self.outros[quem] = { a, b == "1" } self:confere_chefe() return true end
		return
	end
	if quem ~= 1 then return end
	local c, p, q = t:match("^D;([%d%.]*);([%d%.]*);([%d%.]*)$")
	if not c then return end
	Global.retold_seq_sala = Global.retold_seq_sala or { h = 0, POL = {}, prox = {} }
	local d = Global.retold_seq_sala
	local function lista(x, l) local r = {} for n in x:gmatch("%d+") do local v = l[tonumber(n)] if v and #r < 4 then r[#r + 1] = type(v) == "table" and v.k or v end end return r end
	d.chefe, d.prem, d.pac = lista(c, self.CHEFES), lista(p, self.PREMIO), lista(q, self.PACTO)
	return true
end
