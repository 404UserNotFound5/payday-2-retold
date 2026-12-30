-- IDEIAS DA 1.9 (escolhidas pelo usuario em 29/12/2026): assaltantes com jeito proprio, mais 12 sinergias, vinganca, bots que evoluem, mapa medido,
-- pacto com graus, regras depois do heist 10 e a derrota explicada. As travas contra abuso ficam ao lado de cada regra (plano/ABUSOS.md).
local S = Retold.seq
local function L(pt, en) return Retold:L(pt, en) end
local function rnd(n) return math.random(n) end
local function tem(l, v) for _, x in ipairs(l or {}) do if x == v then return true end end return false end
local function acha(l, k) for _, x in ipairs(l) do if x.k == k then return x end end end

-- ---------- MAPA MEDIDO: o peso de cada heist vem do dano que voce levou nele, por minuto de barulho ----------
-- Ate 4 minutos medidos a nota de partida pesa mais que a medida. O dano e comparado com a sua propria media na mesma dificuldade: build forte nao faz o mapa parecer leve.
-- TRAVA: a nota nao muda moeda nem premio, entao se esconder para "aliviar" um mapa nao rende nada. Heist em silencio, ou com menos de 90 s de barulho, nao conta.
S.PARTIDA = { jewelry_store = 0.7, family = 0.75, mallcrasher = 0.75, four_stores = 0.75, ukrainian_job = 0.75, bb_cash = 0.75, cage = 0.75, ed_2 = 0.75, watchdogs_1_d = 0.75, fs_1 = 0.75, brb = 0.75, arm_cro = 0.75, arm_und = 0.75, arm_hcm = 0.75, arm_par = 0.75, arm_fac = 0.75,
	help = 1.45, roberts = 1.25, hoxton_1 = 1.35, nail = 1.3, spa = 1.3, flat = 1.25, glace = 1.35, run = 1.25, pal = 1.25, bo_2 = 1.25, born = 1.25, mad = 1.25, biker_2 = 1.25 }
S.MED_LEVE, S.MED_PESADO = 0.9, 1.2
function S:nota(id)
	local p, M = self.PARTIDA[id] or 1, self.M.med
	local m = M and M.h and M.h[id]
	if not m then return p, 0 end
	local d, esp, min = 0, 0, 0
	for dif, x in pairs(m) do local g = M.d[dif] if g and g.m > 0 then d, esp, min = d + x.d, esp + x.m * g.d / g.m, min + x.m end end
	if esp <= 0 then return p, 0 end
	return (p * 4 + math.max(0.4, math.min(2.2, d / esp)) * min) / (4 + min), min
end
function S:peso_mapa(id) if self.SO_SILENCIO[id] then return end local n = self:nota(id) return n < self.MED_LEVE and 1 or n > self.MED_PESADO and 3 or 2 end
S.PESO_NOME = { { "leve", "light" }, { "médio", "medium" }, { "pesado", "heavy" } }
function S:peso_nome(id) local p = self:peso_mapa(id) return p and self:t(self.PESO_NOME[p]) or nil, p end
local function hora() return managers.game_play_central and managers.game_play_central:get_heist_timer() or 0 end
function S:zera_medida() self.med = { d = 0, por = {} } end
function S:barulho() if self.med and not self.med.t0 then self.med.t0 = hora() end end -- a policia foi chamada
-- por = de onde veio; q = vida e colete perdidos
function S:levou(por, q)
	local m = self.med
	if not m or q <= 0 then return end
	self:barulho()
	m.d = m.d + q
	m.por[por] = (m.por[por] or 0) + q
end
function S:mede(id) -- no fim do heist, ganhando ou perdendo
	local m = self.med
	if not m or not id or not m.t0 or self.SO_SILENCIO[id] then return end
	local min = (hora() - m.t0) / 60
	if min < 1.5 or min > 180 then return end
	local M, dif = self.M.med or { h = {}, d = {} }, tostring(self:dif(self:heist_da_vez()))
	self.M.med = M
	local function soma(t, k) t[k] = t[k] or { d = 0, m = 0 } local x = t[k] x.d, x.m = x.d + m.d, x.m + min if x.m > 60 then x.d, x.m = x.d * 0.5, x.m * 0.5 end end -- partida velha perde peso
	M.h[id] = M.h[id] or {}
	soma(M.h[id], dif) soma(M.d, dif)
end

-- ---------- A DERROTA EXPLICADA: o que mais bateu, e o que existe contra isso ----------
S.CULPA = {
	longe = { { "tiro de longe", "long range fire" }, { "Fumaça, canto fechado ou uma arma que alcance ajudam.", "Smoke, a closed corner or a weapon with reach helps." } },
	perto = { { "tropa em cima de você", "officers right on top of you" }, { "Escopeta, granada de luz e não ficar no meio da sala ajudam.", "A shotgun, a concussion grenade and staying off the middle of the room help." } },
	escudo = { { "escudeiros", "Shields" }, { "Flanco, granada atrás deles ou arma que atravessa resolvem.", "Flank, throw a grenade behind them, or bring a weapon that pierces." } },
	dozer = { { "Bulldozer", "Bulldozers" }, { "Mire na viseira e chame os três bots para perto.", "Aim at the faceplate and keep your three bots close." } },
	sniper = { { "sniper", "snipers" }, { "Procure o laser e saia da janela; ele não entra no prédio.", "Look for the laser and leave the window; they never come inside." } },
	taser = { { "Taser", "Tasers" }, { "Atire nele durante o choque; ficar perto de um bot salva.", "Shoot them while being shocked; staying near a bot saves you." } },
	cloaker = { { "Cloaker", "Cloakers" }, { "Ouça o chiado e não ande sozinho.", "Listen for the noise and don't walk alone." } },
	esquadrao = { { "o esquadrão", "the squad" }, { "Derrube o líder primeiro: sem ele, os outros perdem o plano.", "Take the leader down first: the rest lose the plan without them." } },
	fogo = { { "fogo e gás", "fire and gas" }, { "Saia da área na hora; o colete não segura isso.", "Leave the area right away; armor won't hold it." } }
}
function S:culpado()
	local m = self.med
	if not m or m.d < 5 then return end
	local k, v for q, x in pairs(m.por) do if self.CULPA[q] and (not v or x > v) then k, v = q, x end end
	return k and { k = k, p = math.floor(100 * v / m.d + 0.5) } or nil
end
function S:culpa_txt(c)
	local x = c and self.CULPA[c.k]
	return x and c.p .. L("% do dano veio de ", "% of the damage came from ") .. self:t(x[1]) .. ". " .. self:t(x[2]) or nil
end

-- ---------- ASSALTANTES: um ganho e um preco, para todos os 22. O corpo e a voz sao os do jogo ----------
-- j = numeros lidos em poderes.lua. Quem entra na sala de outra pessoa leva o seu. so_dono: mexe nos bots, que sao do dono da sala
S.QUEM = {
	{ k = "russian", j = { equipe = 0.03, inter = 1.1 }, d = { "Líder: 3% mais dano por companheiro de pé, bot ou jogador, até 9%. Interage 10% mais devagar.", "Leader: 3% more damage per teammate standing, bot or player, up to 9%. Interacts 10% slower." } }, -- 1.10: antes fortalecia os bots, contra a regra do usuario
	{ k = "spanish", j = { colete = 0.85, vel = 0.94 }, d = { "O colete volta 15% antes. Anda 6% mais devagar.", "Armor recovers 15% sooner. Moves 6% slower." } },
	{ k = "german", j = { conserto = 0.5, gran = 1.25 }, d = { "Conserta furadeira e serra na metade do tempo. A recarga de arremessável custa 25% mais.", "Fixes drills and saws in half the time. Throwable refills cost 25% more." } },
	{ k = "american", j = { recarga = 1.15, vida = 0.94 }, d = { "Recarrega 15% mais rápido. Tem 6% menos vida.", "Reloads 15% faster. Has 6% less health." } },
	{ k = "jowi", j = { cat = { pistol = 1.2 }, resto = 0.95 }, d = { "Pistola causa 20% mais dano. As outras armas, 5% menos.", "Pistols deal 20% more damage. Other weapons deal 5% less." } },
	{ k = "old_hoxton", j = { quebra = 1.2, cura = 0.75 }, d = { "Colete quebrado dá 20% de dano por 6 s, no máximo uma vez a cada 12 s. Curas valem 25% menos.", "A broken vest gives 20% damage for 6 s, at most once every 12 s. Healing is worth 25% less." } },
	{ k = "female_1", j = { bolsa = 0.5, vida = 0.95 }, d = { "Carregar bolsa pesa a metade. Tem 5% menos vida.", "Carrying a bag slows you half as much. Has 5% less health." } },
	{ k = "dragan", j = { perto = 0.85, longe = 1.1 }, d = { "Leva 15% menos dano a menos de 8 m, e 10% mais além de 25 m.", "Takes 15% less damage within 8 m, and 10% more beyond 25 m." } },
	{ k = "jacket", j = { mcura = 0.08, recarga = 0.95 }, d = { "Matar com arma branca cura 8%. Recarrega 5% mais devagar.", "Melee kills heal 8%. Reloads 5% slower." } },
	{ k = "bonnie", j = { cat = { shotgun = 1.12 }, vel = 0.95 }, d = { "Escopeta causa 12% mais dano. Anda 5% mais devagar.", "Shotguns deal 12% more damage. Moves 5% slower." } },
	{ k = "sokol", j = { gran = 0.75, colete = 1.1 }, d = { "A recarga de arremessável custa 25% menos. O colete demora 10% mais para voltar.", "Throwable refills cost 25% less. Armor takes 10% longer to recover." } },
	{ k = "dragon", j = { melee = 1.5, leva = 1.03 }, d = { "Arma branca causa 50% mais dano. Leva 3% mais dano.", "Melee deals 50% more damage. Takes 3% more damage." } },
	{ k = "bodhi", j = { vel = 1.07, cura = 0.85 }, d = { "Anda 7% mais rápido. Curas valem 15% menos.", "Moves 7% faster. Healing is worth 15% less." } },
	{ k = "jimmy", j = { baixa = 1.15, recarga = 0.93 }, d = { "Abaixo da metade da vida, 15% mais dano. Recarrega 7% mais devagar.", "Below half health, deals 15% more damage. Reloads 7% slower." } },
	{ k = "sydney", j = { cat = { assault_rifle = 1.1 }, gran = 1.25 }, d = { "Fuzil causa 10% mais dano. A recarga de arremessável custa 25% mais.", "Rifles deal 10% more damage. Throwable refills cost 25% more." } },
	{ k = "wild", j = { cat = { lmg = 1.12, minigun = 1.12 }, troca = 0.85 }, d = { "Metralhadora causa 12% mais dano. Troca de arma 15% mais devagar.", "LMGs deal 12% more damage. Swaps weapons 15% slower." } },
	{ k = "chico", j = { tres = 1.12, cura = 0.85 }, d = { "Três abates em 6 s dão 12% de dano por 6 s. Curas valem 15% menos.", "Three kills in 6 s give 12% damage for 6 s. Healing is worth 15% less." } },
	{ k = "max", j = { cat = { snp = 1.12 }, troca = 0.9 }, d = { "Rifle de precisão causa 12% mais dano. Troca de arma 10% mais devagar.", "Sniper rifles deal 12% more damage. Swaps weapons 10% slower." } },
	{ k = "joy", j = { inter = 0.8, dano = 0.96 }, d = { "Interage 20% mais rápido com tudo. Causa 4% menos dano.", "Interacts with everything 20% faster. Deals 4% less damage." } },
	{ k = "myh", j = { esp = 1.15, resto_esp = 0.96 }, d = { "Especiais levam 15% mais dano seu. Os outros, 4% menos.", "Specials take 15% more damage from you. Everyone else takes 4% less." } },
	{ k = "ecp_female", j = { levanta = 0.6, gran = 1.15 }, d = { "Levanta os outros 40% mais rápido. A recarga de arremessável custa 15% mais.", "Revives others 40% faster. Throwable refills cost 15% more." } },
	{ k = "ecp_male", j = { municao = 1.2, vida = 0.94 }, d = { "Pega 20% mais munição do chão. Tem 6% menos vida.", "Picks up 20% more ammo. Has 6% less health." } }
}
local PADRAO = { j = {}, d = { "Sem jeito próprio.", "No trait." } }
function S:ref_quem(k) return acha(self.QUEM, k) or PADRAO end
function S:quem_agora() local B = managers.blackmarket return B and B.get_preferred_character and B:get_preferred_character() or "russian" end
-- TRAVA: o jeito e o de quem comecou a sequencia; depois do primeiro heist nao troca mais, mesmo que o personagem mude por fora
function S:quem() local E = self.E return E and E.quem or self:quem_agora() end
function S:lista_quem() local ok, l = pcall(managers.blackmarket.get_sorted_characters, managers.blackmarket, true) return ok and l or { "russian", "spanish", "german", "american" } end
function S:troca_quem(k)
	local E = self.E
	if not E or E.fase ~= "comeco" or E.fim or not tem(self:lista_quem(), k) then return false end
	local B = managers.blackmarket
	for i, x in ipairs(B:get_preferred_characters_list()) do if x == k and i > 1 then B:swap_preferred_character(1, i) return true end end -- ja estava na lista de reservas: o jogo nao aceita o mesmo duas vezes
	B:set_preferred_character(k)
	return self:quem_agora() == k
end
function S:mascaras() -- as que a pessoa ja montou e pode usar, na ordem do inventario
	local B, r = managers.blackmarket, {}
	for i, m in pairs(Global.blackmarket_manager.crafted_items.masks or {}) do if m and m.mask_id and tweak_data.blackmarket.masks[m.mask_id] and (i == 1 or not B.crafted_mask_unlocked or B:crafted_mask_unlocked(i)) then r[#r + 1] = { i = i, id = m.mask_id, usa = m.equipped } end end
	table.sort(r, function(a, b) return a.i < b.i end)
	return r
end

-- ---------- O QUE OS BOTS ENSINAM: a cada 5 heists, uma melhoria PARA VOCE, no tema da arma de um dos tres ----------
-- Pedido do usuario (29/12/2026): os bots ja tem vida quase infinita, entao nenhum deles fica mais forte. E de cada jogador, convidado tambem, e vale com qualquer arma.
S.BOTMEL = {
	{ k = "f_ritmo", b = 1, t = { "Fuzil: ritmo", "Rifle: tempo" }, d = { "Você recarrega 10% mais rápido.", "You reload 10% faster." } },
	{ k = "f_medio", b = 1, t = { "Fuzil: meia distância", "Rifle: mid range" }, d = { "Você causa 8% mais dano entre 10 e 25 m.", "You deal 8% more damage between 10 and 25 m." } },
	{ k = "f_muni", b = 1, t = { "Fuzil: pente cheio", "Rifle: full magazine" }, d = { "Você pega 15% mais munição do chão.", "You pick up 15% more ammo." } },
	{ k = "e_perto", b = 2, t = { "Escopeta: queima-roupa", "Shotgun: point blank" }, d = { "Você causa 10% mais dano a menos de 8 m.", "You deal 10% more damage within 8 m." } },
	{ k = "e_peito", b = 2, t = { "Escopeta: peito aberto", "Shotgun: chest out" }, d = { "Você leva 8% menos dano de quem está a menos de 8 m.", "You take 8% less damage from anyone within 8 m." } },
	{ k = "e_porta", b = 2, t = { "Escopeta: pé na porta", "Shotgun: door kicker" }, d = { "Matar a menos de 8 m devolve 5% do seu colete.", "Kills within 8 m give back 5% of your armor." } },
	{ k = "s_marca", b = 3, t = { "Sniper: dedo-duro", "Sniper: spotter" }, d = { "Seus tiros marcam o especial que acertarem, e você causa 5% mais dano nele.", "Your shots mark any special they hit, and you deal 5% more damage to it." } },
	{ k = "s_esp", b = 3, t = { "Sniper: alvo grande", "Sniper: big game" }, d = { "Você causa 10% mais dano em especiais.", "You deal 10% more damage to specials." } },
	{ k = "s_folego", b = 3, t = { "Sniper: respiração", "Sniper: breathing" }, d = { "Matar com tiro na cabeça dá 8% de dano por 4 s.", "Headshot kills give 8% damage for 4 s." } }
}
function S:ref_bot(k) return acha(self.BOTMEL, k) end
function S:bot_tem(k) local E = self.E return E and tem(E.bots, k) and (tonumber(self:pac("equipe")) or 0) < 2 and self:vale() or false end
function S:oferta_bots() -- uma de cada bot; quem ja tem as tres sai da lista
	local r = {}
	for b = 1, 3 do local l = {} for _, x in ipairs(self.BOTMEL) do if x.b == b and not tem(self.E.bots, x.k) then l[#l + 1] = x.k end end if l[1] then r[#r + 1] = l[rnd(#l)] end end
	return r[1] and r or nil
end

-- ---------- DEPOIS DO HEIST 10: regras fixas, sempre na mesma altura, mostradas antes ----------
S.FUNDO = {
	{ k = "dois", h = 15, c = { "dois esquadrões no chefe", "two squads per boss" }, d = { "no heist de chefe, um segundo esquadrão entra quando o primeiro líder cai", "in boss heists, a second squad comes in when the first leader falls" } },
	{ k = "vazia", h = 20, c = { "loja vazia", "empty shop" }, d = { "a loja não vende mais nada; contratos continuam", "the shop has nothing left to sell; contracts stay" } },
	{ k = "revanche", h = 25, c = { "revanche do mais derrubado", "rematch with your favorite" }, d = { "o chefe é sempre o esquadrão que você mais derrubou, com 20% mais vida", "the boss is always the squad you beat the most, with 20% more health" } },
	{ k = "cerco", h = 30, c = { "reforço a cada 5", "upgrade every 5" }, d = { "a polícia ganha mais um reforço a cada 5 heists", "police gain another upgrade every 5 heists" } }
}
function S:regra(k) local x = acha(self.FUNDO, k) return x and self.E ~= nil and self:heist_da_vez() >= x.h or false end
function S:fundo_txt()
	local h = self:heist_da_vez()
	if h < 11 then return end
	local l, prox = {}, nil
	for _, x in ipairs(self.FUNDO) do if h >= x.h then l[#l + 1] = self:t(x.c) elseif not prox then prox = x end end
	local t = l[1] and L("Regras: ", "Rules: ") .. table.concat(l, ", ") .. "." or ""
	return t .. (prox and (t ~= "" and " " or "") .. L("No heist ", "At heist ") .. prox.h .. ": " .. self:t(prox.d) .. "." or "")
end
function S:mais_derrubado() -- TRAVA: nunca o que a sua arma derrete, mesmo sendo o mais derrubado
	local c, facil, r = self.M.caiu or {}, self:mais_facil(), nil
	for _, k in ipairs(self.CHEFES) do if k ~= facil and (not r or (c[k] or 0) > (c[r] or 0)) then r = k end end
	return r
end
function S:chefe2() -- o segundo esquadrao do heist de chefe: o proximo da lista de tres
	local l, um = self:chefes(), self:chefe_deste()
	for i, k in ipairs(l) do if k == um then return l[i % #l + 1] end end
	return um
end

-- ---------- VINGANCA: o esquadrao que acabou com a sequencia passada paga mais na proxima ----------
-- TRAVA: so marca quem passou do heist 4, e vale uma vez so, ganhando ou perdendo. Perder de proposito custa a sequencia inteira para ganhar 3 moedas
S.VINGA = 3
function S:marca_vinganca()
	local E = self.E
	if not E or E.h < 4 or not self:dono() then return end
	local A = IATatica and IATatica.E and IATatica.E.at
	local k = A and not A.caiu and A.esq or self:tem_chefe(E.h + 1) and self:chefe_deste()
	if k and tem(self.CHEFES, k) then self.M.ving = k end
end

-- ---------- o que entra na oferta, no fim do heist e na build ----------
function S:fecha_gente() -- o que esta escolhido vira parte da sequencia
	local E = self.E
	if E.fase == "comeco" and not E.quem then E.quem = self:quem_agora() end
	if E.bt and E.btPos and E.bt[E.btPos] then E.bots = E.bots or {} E.bots[#E.bots + 1] = E.bt[E.btPos] end
	E.bt, E.btPos = nil, nil
end
function S:pol_fundo() -- regra do heist 30: chamada uma vez por heist vencido
	local E = self.E
	if not self:dono() or E.h + 1 < 30 or (E.h + 1) % 5 ~= 0 then return end
	local l = self:ref_livres()
	if l[1] then E.POL[#E.POL + 1] = l[rnd(#l)] end
end
