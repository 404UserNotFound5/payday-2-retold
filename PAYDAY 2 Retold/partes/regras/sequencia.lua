-- SEQUENCIA DE CRIMES ROGUELITE (1.3). As regras; as telas estao em vestir.lua. Desenho e decisoes em plano/ROGUELITE.md.
-- O save do jogo nao muda: a sequencia vive em mods/saves/retold_sequencia.json, e a Crime Spree normal que estava no save volta como estava se o Retold sair.
if not Retold then return end
local S = Retold.seq or { SLOT = { "deck", "colete", "prim", "sec", "granada", "equip", "melee" }, CADA = { deck = 10, colete = 5, prim = 3, sec = 3, granada = 5, equip = 5 } }
Retold.seq = S
local function L(pt, en) return Retold:L(pt, en) end
local ARQ, ARQ2 = SavePath .. "retold_sequencia.json", SavePath .. "retold_sequencia_copia.json"
-- os heists 1 a 3 vem do comeco do modo carreira (pedido do usuario em 30/12/2026): joalheria, banco classico e o que vem logo depois, na ordem do proprio jogo (storymissionstweakdata)
-- Fora de proposito: GO Bank (foi onde ele mais apanhou no comeco, nas gravacoes) e Train Heist (feito para o silencio)
S.CARREIRA = { "jewelry_store", "bb_cash", "family", "arm_cro", "arm_hcm", "arm_fac", "arm_par", "arm_und", "mallcrasher", "four_stores", "ukrainian_job" }
S.PRIMEIROS = { "jewelry_store", "bb_cash" } -- no heist 1, um destes dois sempre aparece
-- a Crime Spree do jogo nao tem estes. Ficam numa lista a parte: o jogo os acha pelo nome, mas os sorteios dele e os nossos do heist 4 em diante nao os veem
S.NOVOS_MAPAS = { jewelry_store = "jewelrystore", family = "diamondstore", mallcrasher = "mallcrasher", four_stores = "fourstores", ukrainian_job = "jewelrystore" }
function S:poe_mapas(cs, etapas)
	local l = {}
	for _, id in ipairs(self.CARREIRA) do local e = self.NOVOS_MAPAS[id] and etapas and etapas[id] if e then l[#l + 1] = { id = id, stage_id = id, add = 5, icon = "csm_branchbank", level = e, ret_foto = "guis/dlcs/bro/textures/pd2/crimenet/" .. self.NOVOS_MAPAS[id] } end end
	cs.missions.retold = l
end
S.LEVE_ATE = 3
S.SO_SILENCIO = { kosugi = true, dark = true, fish = true, tag = true }

-- Reforcos da policia: peso 1 leve, 2 medio, 3 pesado; id = modificador do jogo; os ret_ sao nossos e agem pela IA do dono da sala. Todos viajam pela rede do proprio jogo, entao aparecem na sala, na preparacao e no TAB de cada um
S.REF = {
	{ k = "gas", p = 1, id = "cloaker_tear_gas", t = { "Gás no corpo", "Gas on the body" }, d = { "Cloaker morto solta gás lacrimogêneo onde caiu, por 10 segundos.", "A dead cloaker releases tear gas where it fell, for 10 seconds." } },
	{ k = "assalto", p = 1, id = "assault_extender", t = { "Assalto comprido", "Long assault" }, d = { "O assalto dura 50% mais. Cada refém ou joker tira 4% disso, até 8.", "Assaults last 50% longer. Each hostage or joker takes 4% off, up to 8." } },
	{ k = "socorro", p = 1, id = "medic_deathwish", t = { "Último socorro", "Last aid" }, d = { "Médico que morre cura quem está perto dele.", "A dying medic heals everyone close." } },
	{ k = "dupla", p = 1, id = "ret_dupla", icone = "crime_spree_dozer_explosion", t = { "Sabotagem em dupla", "Sabotage in pairs" }, d = { "Vêm dois à broca: um desliga, o outro cobre.", "Two come for the drill: one shuts it down, the other covers." } },
	{ k = "ficha", p = 2, id = "ret_ficha", icone = "crime_spree_pager", t = { "Ficha na polícia", "Police record" }, d = { "A polícia começa o heist já sabendo a sua arma e o seu jeito de jogar.", "Police start the heist knowing your weapon and playstyle." } },
	{ k = "fuga", p = 2, id = "ret_fuga", icone = "crime_spree_taser_overcharge", t = { "Cerco na fuga", "Escape blocked" }, d = { "Na hora de sair, um grupo já espera no caminho da fuga.", "When it's time to leave, a group is already waiting on the way out." } },
	{ k = "pesada", p = 2, id = "heavies", t = { "Só tropa pesada", "Heavies only" }, d = { "Quem viria de colete leve vem de pesado.", "Every light officer comes as a heavy." } },
	{ k = "atirador", p = 2, id = "heavy_sniper", t = { "Atirador na tropa", "Marksman in the ranks" }, d = { "1 em cada 20 pesados vem com rifle de longo alcance.", "1 in 20 heavies carries a long range rifle." } },
	{ k = "capitao", p = 2, id = "shield_phalanx", t = { "Escudos do Capitão", "Captain's shields" }, d = { "Os escudos comuns viram os do Capitão Winters.", "Regular shields become Captain Winters' shields." } },
	{ k = "elite", p = 3, id = "ret_elite", icone = "crime_spree_no_hurt", t = { "Polícia de elite", "Elite police" }, d = { "A IA sobe para o nível brutal: espera menos e ataca com mais gente junta.", "The AI goes up to brutal: waits less and attacks in bigger numbers." } },
	{ k = "dozer", p = 3, desde = 7, id = "dozer_medic", t = { "Dozer médico", "Medic dozer" }, d = { "Entra um dozer que cura os outros.", "Adds a dozer that heals the others." } },
	{ k = "descanso", p = 3, id = "ret_descanso", icone = "crime_spree_medic_speed", t = { "Sem descanso", "No rest" }, d = { "O próximo esquadrão vem na metade do tempo. Ainda um de cada vez.", "The next squad comes in half the time. Still one at a time." } }
}
S.PESO = { { "leve", "light" }, { "médio", "medium" }, { "pesado", "heavy" } }
S.RARO = { [1] = { "comum", "common" }, [2] = { "comum", "common" }, [3] = { "incomum", "uncommon" }, [4] = { "rara", "rare" }, [6] = { "épica", "epic" }, [8] = { "lendária", "legendary" } }
S.NOME = { deck = { "Baralho", "Perk deck" }, colete = { "Colete", "Armor" }, prim = { "Primária", "Primary" }, sec = { "Secundária", "Secondary" }, granada = { "Arremessável", "Throwable" }, equip = { "Equipamento", "Deployable" }, melee = { "Arma branca", "Melee" } }
function S:t(x) return x and L(x[1], x[2]) or "" end
function S:ref(k) for _, x in ipairs(self.REF) do if x.k == k then return x end end end

-- ---------- estado ----------
local function rnd(n) return math.random(n) end
local function tem(l, v) for _, x in ipairs(l or {}) do if x == v then return true end end return false end
local function sorteia(l, n, fora)
	local p, r = {}, {}
	for _, x in ipairs(l) do if not tem(fora, x) then p[#p + 1] = x end end
	while #r < n and #p > 0 do r[#r + 1] = table.remove(p, rnd(#p)) end
	return r
end
S.sorteia_lista = sorteia
local function copia(t) if type(t) ~= "table" then return t end local r = {} for k, v in pairs(t) do r[k] = copia(v) end return r end
function S:ligada() return Retold.tela.sequencia ~= false end
function S:guarda_arquivo()
	self.M = self.M or {}
	Global.retold_seq, Global.retold_seq_m = self.E, self.M
	local t = json.encode({ v = 1, E = self.E or false, M = self.M })
	for _, q in ipairs({ ARQ, ARQ2 }) do local a = io.open(q, "w") if a then a:write(t) a:close() end end -- um depois do outro: se o jogo cair no meio de uma gravacao, a outra esta inteira
end
S.M = Global.retold_seq_m or {} -- o que passa de uma sequencia para outra: marco alcancado e a vez do cosmetico garantido
-- peca que prende o modo de tiro (tiro unico, automatico, rajada): com ela a tecla de trocar nao faz nada. Queixa do usuario em 30/12/2026: Union presa no tiro unico
function S:trava(m) local p = tweak_data.weapon.factory.parts[m] for _, k in ipairs(p and p.perks or {}) do if tostring(k):find("^fire_mode_") then return true end end return false end
function S:destrava() -- sequencia salva antes da 1.11.1: tira as que ja estavam nas armas
	local function limpa(a) if type(a) ~= "table" or type(a.mods) ~= "table" then return end for i = #a.mods, 1, -1 do if self:trava(a.mods[i]) then table.remove(a.mods, i) end end end
	local function tudo(x) if type(x) ~= "table" then return end for _, q in ipairs({ "prim", "sec" }) do limpa(type(x.B) == "table" and x.B[q]) for _, a in ipairs(type(x.O) == "table" and x.O[q] or {}) do limpa(a) end end end
	tudo(self.E) for _, c in pairs(self.M and type(self.M.comeco) == "table" and self.M.comeco or {}) do tudo(c) end
end
function S:le_arquivo()
	if Global.retold_seq ~= nil then self.E, self.M = Global.retold_seq or nil, Global.retold_seq_m or self.M return end
	for _, q in ipairs({ ARQ, ARQ2 }) do
		local a = io.open(q, "r")
		local t = a and a:read("*all") or ""
		if a then a:close() end
		local ok, d = pcall(json.decode, t)
		if ok and type(d) == "table" and type(d.M) == "table" and t:match("}%s*$") then -- inteiro
			self.E, self.M = type(d.E) == "table" and d.E or nil, d.M
			Global.retold_seq_m = self.M
			break
		end
	end
	if self.E then self:destrava() for _, k in ipairs({ "B", "O", "pos", "POL", "prox" }) do self.E[k] = type(self.E[k]) == "table" and self.E[k] or {} end self.E.B.sk = self.E.B.sk or {} end
	Global.retold_seq = self.E or false
end
function S:dono() return Network and Network:is_server() or Global.game_settings and Global.game_settings.single_player or false end
-- Vale agora? No modo Crime Spree, sendo dono da sala, ou convidado de um dono que tambem tem o Retold
function S:vale()
	if not self:ligada() or not managers.crime_spree or not managers.crime_spree:is_active() then return false end
	return self:dono() or Global.retold_seq_dono == true
end
-- o que o dono da sala mandou: { h, POL, sel }. Quem e convidado mostra isto, e nao a propria lista
function S:da_sala() return not self:dono() and Global.retold_seq_sala or nil end
function S:policia() local d = self:da_sala() return d and d.POL or self.E and self.E.POL or {} end
function S:heist_da_vez() local d = self:da_sala() return (d and d.h or self.E and self.E.h or 0) + 1 end
function S:anuncia(forca)
	if not self:dono() and self.anuncia_extra then self:anuncia_extra() end
	if not self:dono() or not self.E or not LuaNetworking or not managers.network or not managers.network:session() or not managers.crime_spree:is_active() then return end
	local E = self.E
	-- texto curto, porque a rede dos mods passa pelo chat do jogo: heist;escolhido;reforco marcado;reforcos;heists
	local function num(k) for i, x in ipairs(self.REF) do if x.k == k then return i end end return 0 end
	local p = {}
	for i, k in ipairs(E.POL) do p[i] = num(k) end
	local t = table.concat({ E.h, E.qual or 0, E.pol and E.polPos and num(E.pol[E.polPos]) or 0, #p > 0 and table.concat(p, ".") or 0, table.concat(E.fim and {} or E.prox, ".") }, ";")
	if self.anuncia_extra then if forca then self.dito2 = nil end self:anuncia_extra() end
	if t == self.dito and not forca then return end
	self.dito = t
	LuaNetworking:SendToPeers("retold_seq", t)
end
-- convidado: chegou o aviso do dono. Sem sequencia propria, comeca uma agora
function S:ouve(t)
	local h, qual, sel, pol, prox = tostring(t):match("^(%d+);(%d+);(%d+);([%d%.]*);([%w_%.]*)$")
	h = tonumber(h)
	if not h or h > 9999 then return end
	local velho = Global.retold_seq_sala or {}
	local d = { h = h, qual = tonumber(qual), POL = {}, prox = {}, chefe = velho.chefe, prem = velho.prem, pac = velho.pac }
	d.sel = (self.REF[tonumber(sel)] or {}).k
	for n in pol:gmatch("%d+") do local x = self.REF[tonumber(n)] if x and not tem(d.POL, x.k) then d.POL[#d.POL + 1] = x.k end end
	for id in prox:gmatch("[%w_]+") do if #d.prox < 3 and managers.crime_spree:get_mission(id) then d.prox[#d.prox + 1] = id end end
	Global.retold_seq_sala, Global.retold_seq_dono = d, true
	local g = managers.crime_spree and managers.crime_spree._global
	if g then g.server_modifiers = {} for i, k in ipairs(d.POL) do g.server_modifiers[i] = { id = self:ref(k).id, level = i } end end
	if not self.E and managers.crime_spree and managers.crime_spree:is_active() then self:novo() end
	self:espelha()
	return true
end
function S:reforco(k) return self:vale() and self:dono() and self.E and tem(self.E.POL, k) or false end

-- ---------- o que pode aparecer: so o que o proprio jogo diz que esta liberado ----------
local function dlc(d) if not d then return true end local ok, v = pcall(function() return managers.dlc:is_dlc_unlocked(d) end) return ok and v and true or false end
local ARMAS_COMECO = { assault_rifle = true, shotgun = true, smg = true, snp = true, lmg = true, pistol = true }
function S:lista_armas(slot)
	self.la = self.la or {}
	if self.la[slot] then return self.la[slot] end
	local r, quer = {}, slot == "prim" and 2 or 1
	for id, d in pairs(tweak_data.upgrades.definitions) do
		local w = d.category == "weapon" and tweak_data.weapon[d.weapon_id or id]
		local f = d.factory_id
		if w and f and tweak_data.weapon.factory[f] and w.use_data and w.use_data.selection_index == quer and w.categories and not tem(w.categories, "saw") and dlc(d.dlc) and dlc(w.dlc) and (not w.global_value or dlc(managers.dlc:global_value_to_dlc(w.global_value))) then r[#r + 1] = d.weapon_id or id end
	end
	table.sort(r)
	self.la[slot] = r
	return r
end
-- KIT FANTASMA (1.8.3, pedido do usuario): so arma de um tiro por clique, a sequencia inteira. Fora as automaticas, as de rajada e as que trocam de modo
function S:um_tiro(id) local w = tweak_data.weapon[id] return w and w.FIRE_MODE == "single" and w.CAN_TOGGLE_FIREMODE ~= true and not (w.fire_mode_data and w.fire_mode_data.toggable) or false end
function S:so_tiro() if self._tiro ~= nil then return self._tiro end return self.E and self.E.B.um_tiro or false end
function S:comum(id) local c = tweak_data.weapon[id].categories return ARMAS_COMECO[c[1]] and not tem(c, "akimbo") end
function S:fabrica(id) return managers.weapon_factory:get_factory_id_by_weapon_id(id) end
function S:calada(a) if not a then return false end local ok, v = pcall(function() return managers.weapon_factory:has_perk("silencer", self:fabrica(a.id), self:planta(a)) end) return ok and v and true or false end
-- a arma montada: a de fabrica mais os acessorios, na ordem
function S:planta(a)
	local f = self:fabrica(a.id)
	local b = copia(managers.weapon_factory:get_default_blueprint_by_factory_id(f))
	for _, m in ipairs(a.mods or {}) do if tweak_data.weapon.factory.parts[m] then managers.weapon_factory:change_part_blueprint_only(f, m, b) end end
	return b
end
function S:acessorios(id, n, calar, alvo) -- os pesos vem de rumo.lua
	local BOM, rumo = self:gosto_pecas(id, alvo)
	local ocultar = rumo == "ocultar"
	local f = self:fabrica(id)
	local F = tweak_data.weapon.factory
	local base = managers.weapon_factory:get_default_blueprint_by_factory_id(f)
	local por = {}
	for _, m in ipairs(F[f].uses_parts or {}) do
		local p, bm = F.parts[m], tweak_data.blackmarket.weapon_mods and tweak_data.blackmarket.weapon_mods[m]
		if p and bm and not p.unatainable and not p.inaccessible and not bm.is_a_unlockable and (bm.pc or bm.pcs) and not self:trava(m) and not tem(base, m) and dlc(bm.dlc or p.dlc) and p.type ~= "charm" and p.type ~= "bonus" then
			local nota, cala = 0, p.perks and tem(p.perks, "silencer")
			for k, v in pairs(p.stats or {}) do nota = nota + (BOM[k] or 0) * (type(v) == "number" and v or 0) end
			por[p.type] = por[p.type] or {}
			if not ocultar or cala or ((p.stats or {}).concealment or 0) >= 0 then table.insert(por[p.type], { m = m, n = nota, s = cala }) end -- quem se esconde nao poe peca que aparece
		end
	end
	local tipos, r, b = {}, {}, copia(base)
	for t in pairs(por) do tipos[#tipos + 1] = t end
	table.sort(tipos)
	if calar then for i, t in ipairs(tipos) do if t == "barrel_ext" then table.insert(tipos, 1, table.remove(tipos, i)) break end end end
	local primeiro = calar
	while #r < n and #tipos > 0 do
		local t = table.remove(tipos, primeiro and 1 or rnd(#tipos))
		local l = {}
		for _, x in ipairs(por[t]) do if not primeiro or t ~= "barrel_ext" or x.s then l[#l + 1] = x end end
		if not calar then local q = {} for _, x in ipairs(l) do if not x.s then q[#q + 1] = x end end l = q end
		primeiro = false
		table.sort(l, function(a, c) return a.n == c.n and a.m < c.m or a.n > c.n end)
		if #l > 0 then
			local x = l[rnd(math.max(1, math.ceil(#l / (ocultar and 5 or 2))))] -- da metade melhor; escondendo, do quinto melhor
			if not managers.weapon_factory:can_add_part(f, x.m, b) and managers.weapon_factory:change_part_blueprint_only(f, x.m, b) then r[#r + 1] = x.m end
		end
	end
	return r
end
function S:lista_decks()
	if self.ld then return self.ld end
	local r = {}
	for i, e in ipairs(tweak_data.skilltree.specializations) do
		local bom = dlc(e.dlc) and #e >= 9
		for _, c in ipairs(e) do
			if c.multi_choice then bom = false end -- deck que pede escolha dentro do menu
			for _, u in ipairs(c.upgrades or {}) do local d = tweak_data.upgrades.definitions[u] if not d or d.category == "grenade" then bom = false end end -- os que ocupam o lugar do arremessavel
		end
		if bom then r[#r + 1] = i end
	end
	self.ld = r
	return r
end
function S:lista_granadas()
	if self.lg then return self.lg end
	local r = {}
	for id, d in pairs(tweak_data.blackmarket.projectiles) do
		if d.throwable and not d.ability and not d.base_cooldown and d.max_amount and dlc(d.dlc) and Global.blackmarket_manager.grenades[id] then r[#r + 1] = id end
	end
	table.sort(r)
	self.lg = r
	return r
end
S.EQUIP = { "doctor_bag", "ammo_bag", "first_aid_kit", "trip_mine", "sentry_gun", "ecm_jammer" }
S.COLETE = { "level_1", "level_2", "level_3", "level_4", "level_5", "level_6", "level_7" }
function S:lista(slot)
	if slot == "deck" then return self:lista_decks() elseif slot == "colete" then return self.COLETE elseif slot == "granada" then return self:lista_granadas() elseif slot == "equip" then return self.EQUIP end
	return self:lista_armas(slot)
end

-- ---------- pericias ----------
-- fora: so valem em silencio, ou mudam o que o jogador escolhe no inventario (segundo equipamento, serra)
S.SEM = { jack_of_all_trades = true, portable_saw = true, carbon_blade = true, cleaner = true, chameleon = true, second_chances = true, jail_workout = true }
local CAT_ARMA = { shotgun = 1, pistol = 1, smg = 1, assault_rifle = 1, lmg = 1, minigun = 1, snp = 1, saw = 1, akimbo = 1, bow = 1, crossbow = 1, grenade_launcher = 1, flamethrower = 1 }
local CAT_EQ = { { "sentry", "sentry_gun" }, { "trip_mine", "trip_mine" }, { "shape_charge", "trip_mine" }, { "first_aid", "first_aid_kit" }, { "doctor_bag", "doctor_bag" }, { "ammo_bag", "ammo_bag" }, { "ecm", "ecm_jammer" }, { "bodybag", "bodybags_bag" } }
function S:pericias()
	if self.lp then return self.lp end
	local r = {}
	for _, a in ipairs(tweak_data.skilltree.trees) do for nivel, fila in ipairs(a.tiers or {}) do for _, k in ipairs(fila) do
		local d = tweak_data.skilltree.skills[k]
		if d and not self.SEM[k] and not r[k] then
			local x = { k = k, c = { nivel, ({ 3, 4, 6, 8 })[nivel] }, arma = {}, eq = {}, geral = false }
			for q = 1, 2 do for _, u in ipairs(d[q] and d[q].upgrades or {}) do
				local def = tweak_data.upgrades.definitions[u]
				local cat, eq = def and def.upgrade and def.upgrade.category, nil
				for _, e in ipairs(CAT_EQ) do if u:find(e[1], 1, true) then eq = e[2] end end
				if eq then x.eq[eq] = true elseif cat and CAT_ARMA[cat] then x.arma[cat] = true else x.geral = true end
			end end
			r[k] = x
			r[#r + 1] = x
		end
	end end end
	self.lp = r
	return r
end
function S:preco(k, ace) local x = self:pericias()[k] return x and x.c[ace and 2 or 1] or 1 end
-- quanto a pericia combina com a build: 3 e da sua arma; 2 vale sempre; 0 e de arma que voce nao leva (1.11), ou nao serviria para nada
function S:combina(x)
	local eq = self:atual("equip")
	if next(x.eq) and not x.eq[eq] and not x.geral and not next(x.arma) then return 0 end
	if x.eq[eq] then return 3 end
	if not next(x.arma) then return 2 end
	for _, s in ipairs({ "prim", "sec" }) do local a = self:atual(s) for _, c in ipairs(a and tweak_data.weapon[a.id].categories or {}) do if x.arma[c] then return 3 end end end
	return x.geral and 2 or 0
end
local function por_peso(l, peso) -- sorteia um indice pelos pesos
	local soma = 0
	for i = 1, #l do soma = soma + peso(l[i]) end
	local v = math.random() * soma
	for i = 1, #l do v = v - peso(l[i]) if v <= 0 then return i end end
	return #l
end
S.por_peso = por_peso
-- primeiro o preco (raridade), depois a pericia daquele preco: as caras quase nao saem no comeco e se igualam no heist 10
function S:sorteia_pericia(h, fora, livre) -- livre = sem puxar para o rumo da build
	local r, g, ordem = math.min(0.95, 0.25 + 0.07 * h), {}, {}
	local ch, rumo = 0, nil if not livre then ch, rumo = self:chance_rumo() end
	local par = not livre and self:par_aberto(fora)
	if par and math.random() < 0.2 then return { k = par, ace = false } end
	local serve = rumo and math.random() < ch and self:pericias_do_rumo(fora, r) or nil -- com a chance do rumo, so entram as dele
	for _, x in ipairs(self:pericias()) do
		local t
		for _, y in ipairs(self.E.B.sk) do if y.k == x.k then t = y end end
		local q = self:combina(x)
		if not (t and t.ace) and x.k ~= fora and q > 0 and (not serve or serve[x.k]) then
			local ace = t and true or false
			local c = x.c[ace and 2 or 1]
			local chave = c .. (ace and "a" or "b")
			if not g[chave] then g[chave] = { c = c } ordem[#ordem + 1] = g[chave] end
			table.insert(g[chave], { k = x.k, ace = ace, q = (ace and q or q * self:peso_combo(x.k)) * (self:briga(x.k) and 0.2 or 1) })
		end
	end
	if #ordem == 0 then return end
	table.sort(ordem, function(a, b) return a.c == b.c and tostring(a[1].ace) < tostring(b[1].ace) or a.c < b.c end)
	local l = ordem[por_peso(ordem, function(x) return r ^ (x.c - 1) end)]
	local x = l[por_peso(l, function(y) return y.q end)]
	return { k = x.k, ace = x.ace }
end

-- ---------- o andar da sequencia ----------
function S:atual(s) local E = self.E if not E then return end local o = E.O[s] return o and o[E.pos[s] or 1] or E.B[s] end
function S:nova_arma(slot, n, fora)
	local l = {}
	for _, id in ipairs(self:lista_armas(slot)) do if id ~= fora and (n > 0 or self:comum(id)) and (not self:so_tiro() or self:um_tiro(id)) then l[#l + 1] = id end end
	if #l == 0 then l = self:lista_armas(slot) end -- nunca fica sem arma
	l = self:arma_do_rumo(slot, l)
	local id = l[rnd(#l)]
	n = math.max(0, n - (self.E and self.E.fase ~= "comeco" and self.E.B.menos or 0))
	if n > 0 and self:so_tiro() then -- Fantasma: arma nova tambem vem calada
		local a for _ = 1, 25 do a = { id = id, mods = self:acessorios(id, n, true) } if self:calada(a) then break end id = l[rnd(#l)] end
		return a
	end
	return { id = id, mods = n > 0 and self:acessorios(id, n, math.random() < 0.35) or {} }
end
function S:novo()
	self.E = { h = 0, pote = 0, custo = 1, fase = "comeco", B = { cartas = 1, sk = {}, rel = {} }, O = {}, pos = {}, POL = {}, prox = {}, quedas = 0, car = true }
	self:poe_kit("padrao")
	local c = self.M.comeco.padrao
	if c.prox and self.M.comeco.car then self.E.prox, self.E.prem = copia(c.prox), copia(c.prem) else self:mapa() self.M.comeco.car = true c.prox, c.prem = copia(self.E.prox), copia(self.E.prem) end -- desistir antes do primeiro heist nao sorteia de novo
	self:guarda_arquivo()
end
-- reforco da nossa IA so entra no sorteio se ela for agir: em sala publica ela fica desligada (a menos que o dono permita), e cada parte tem a sua chave
S.PARTE = { dupla = "sabota", ficha = "armas", descanso = "lideres" }
function S:funciona(x)
	if not x.icone then return true end
	local c = IATatica and IATatica.cfg
	if not c then return true end
	local g = Global.game_settings or {}
	if not c.ligado or not g.single_player and g.permission == "public" and not c.publico then return false end
	return not self.PARTE[x.k] or c[self.PARTE[x.k]] ~= false
end
function S:oferta()
	local E = self.E
	local h, B = E.h, E.B
	E.O, E.pos, E.sk, E.skPos, E.pol, E.polPos, E.bt, E.btPos = {}, {}, nil, nil, nil, nil, nil, nil
	if h % 5 == 0 and h > 0 then E.bt = self:oferta_bots() end
	local n = math.min(6, math.floor(h / 3))
	if h % 3 == 0 then for _, s in ipairs({ "prim", "sec" }) do E.O[s] = { B[s], self:nova_arma(s, n, B[s].id) } end end
	if h % 5 == 0 then for _, s in ipairs({ "colete", "granada", "equip" }) do
		local l = self:lista(s)
		if s == "colete" and B.colete_max then l = { unpack(l, 1, B.colete_max) } end
		if s ~= "granada" or not self:sem_granada() then E.O[s] = sorteia(l, 2, { B[s] }) if s == "colete" then self:puxa(E.O[s], l, function(x, v) return x.colete and tem(x.colete, v) end) end table.insert(E.O[s], 1, B[s]) end
	end end
	if h % 10 == 0 then E.O.deck = self:puxa(sorteia(self:lista("deck"), 2, { B.deck }), self:lista("deck"), function(x, v) return x.deck and self:deck_da(v, x.deck) end) table.insert(E.O.deck, 1, B.deck) end
	for s in pairs(E.O) do E.pos[s] = 1 end
	if h % 2 == 0 then
		local a = self:sorteia_pericia(h)
		local b = a and self:sorteia_pericia(h, a.k, true) -- a segunda nao olha o rumo: sempre cabe uma surpresa
		E.sk = a and { a, b } or nil
	elseif h > 1 and (h % 3 ~= 0 or h >= 9) and self:dono() then -- do 9 em diante a policia melhora a cada dois heists, sem folga (1.10)
		local l, R = {}, math.min(0.95, (h - 4) * 0.06)
		for _, x in ipairs(self.REF) do if not tem(E.POL, x.k) and not (E.contato and E.contato.a == x.k) and h + 1 >= (x.desde or 0) and self:funciona(x) then l[#l + 1] = x end end -- TRAVA: o que o Locke propoe nao entra na oferta, senao aceitar os dois daria um reforco so
		local r = {}
		while #r < 2 and #l > 0 do r[#r + 1] = table.remove(l, por_peso(l, function(x) return R ^ (x.p - 1) end)).k end
		E.pol = #r > 0 and r or nil
	end
end
-- os do comeco da carreira que a pessoa pode jogar: um transporte por vez, para eles nao tomarem a lista, e fora o que a medida dela diz ser pesado
function S:lista_carreira()
	local l, tr, todos = {}, {}, {}
	for _, t in pairs(tweak_data.crime_spree.missions) do for _, m in ipairs(t) do todos[m.id] = m end end
	for _, id in ipairs(self.CARREIRA) do
		local m = todos[id]
		if m and m.level and dlc(m.level.dlc) and id ~= self.E.ultimo and self:peso_mapa(id) ~= 3 then table.insert(id:sub(1, 4) == "arm_" and tr or l, id) end
	end
	if #tr > 0 then l[#l + 1] = tr[rnd(#tr)] end
	return l
end
-- tres heists; no maximo um so de silencio, e so se a build tem arma silenciada
function S:mapa(repete) -- repete: o Bain trouxe outros heists; o esquadrao do chefe continua o mesmo
	local E, barulho, calado = self.E, {}, {}
	local prox, chefe = (E.h + 1) % 5 == 0 and self:ia_ligada(), E.chefe
	for _, l in ipairs(tweak_data.crime_spree.missions) do for _, m in ipairs(l) do
		if m.level and dlc(m.level.dlc) and m.id ~= E.ultimo then table.insert(self.SO_SILENCIO[m.id] and calado or barulho, m.id) end
	end end
	if E.h + 1 <= self.LEVE_ATE then
		local l = self:lista_carreira()
		if #l < 3 then l = {} end
		if #l == 0 then for _, id in ipairs(barulho) do if self:peso_mapa(id) == 1 then l[#l + 1] = id end end end
		if #l < 3 then -- poucos leves pela medida: os tres menos pesados completam
			local q = {} for _, id in ipairs(barulho) do q[#q + 1] = { id = id, n = self:nota(id) } end
			table.sort(q, function(a, b) return a.n == b.n and a.id < b.id or a.n < b.n end)
			l = {} for i = 1, math.min(6, #q) do l[i] = q[i].id end
		end
		if #l >= 3 then barulho = l end
	end
	local antes = E.prox
	E.prox, E.qual = sorteia(barulho, 3, antes), nil
	for _, id in ipairs(antes or {}) do if #E.prox < 3 and tem(barulho, id) and not tem(E.prox, id) then E.prox[#E.prox + 1] = id end end -- lista curta: repete em vez de vir com menos de tres
	if E.h == 0 and not tem(E.prox, self.PRIMEIROS[1]) and not tem(E.prox, self.PRIMEIROS[2]) then local q = {} for _, id in ipairs(self.PRIMEIROS) do if tem(barulho, id) then q[#q + 1] = id end end if #q > 0 then E.prox[rnd(#E.prox)] = q[rnd(#q)] end end
	if E.h + 1 > self.LEVE_ATE and not prox and #calado > 0 and (self:calada(self:atual("prim")) or self:calada(self:atual("sec"))) and math.random() < 0.6 then E.prox[rnd(#E.prox)] = calado[rnd(#calado)] end
	E.chefe, E.chefe_sel = prox and (repete and chefe or sorteia(self.CHEFES, 5)) or nil, nil
	if E.chefe and not repete and self:regra("revanche") then local k = self:mais_derrubado() E.chefe = { k, k, k, k } end
	local v = E.chefe and not repete and self.M.ving
	if v and v ~= self:mais_facil() then -- vinganca: ele e um dos tres. TRAVA: se a sua arma o derrete, a marca espera o proximo heist de chefe
		if not tem({ E.chefe[1], E.chefe[2], E.chefe[3] }, v) then for i = #E.chefe, 1, -1 do if E.chefe[i] == v then table.remove(E.chefe, i) end end table.insert(E.chefe, 1, v) end
		E.ving, self.M.ving = v, nil
	end
	self:sorteia_premios()
end
function S:falta() local E = self.E self:confere_chefe() return E.rel and "reliquia" or E.sk and not E.skPos and "pericia" or E.pol and not E.polPos and "policia" or E.bt and not E.btPos and "bots" or E.pulo and "pulo" or self:dono() and not E.qual and "heist" or nil end
-- fecha as escolhas: o que esta nas setas vira a build
function S:fecha()
	local E = self.E
	local B = E.B
	for _, s in ipairs(self.SLOT) do if E.O[s] then
		local v = self:atual(s)
		if s == "deck" and E.fase ~= "comeco" and v ~= B.deck then B.cartas = 5 end
		B[s] = v
	end end
	if E.sk and E.skPos then
		local k, a = E.sk[E.skPos], nil
		for _, y in ipairs(B.sk) do if y.k == k.k then a = y end end
		if a then a.ace = true else B.sk[#B.sk + 1] = { k = k.k, ace = false } end
		if k.k == "backstab" or k.k == "jail_diet" then self:afina() end
	end
	if E.pol and E.polPos and not tem(E.POL, E.pol[E.polPos]) then E.POL[#E.POL + 1] = E.pol[E.polPos] end
	self:fecha_gente()
	E.O, E.pos, E.sk, E.skPos, E.pol, E.polPos = {}, {}, nil, nil, nil, nil
	if E.fase == "comeco" then
		E.fase = "depois"
		for _ = 1, self:dono() and not E.pol_fixo and tonumber(self:pac("reforco")) or 0 do
			local l = self:ref_livres()
			if l[1] then E.pol_fixo = E.pol_fixo or {} E.pol_fixo[#E.pol_fixo + 1] = l[rnd(#l)] E.POL[#E.POL + 1] = E.pol_fixo[#E.pol_fixo] end
		end
	end
	self:guarda_arquivo()
	self:espelha()
	self:anuncia()
end
-- o heist comecou. O convidado pode nao ter terminado de escolher: fica com o que esta nas setas, e a pericia e sorteada entre as duas
function S:comecou()
	local E = self.E
	if not E or E.fim then return end
	while E.pulo do -- convidado que ainda escolhia os rounds pulados
		E.skPos, E.polPos, E.btPos = E.sk and (E.skPos or rnd(#E.sk)) or nil, E.pol and (E.polPos or 1) or nil, E.bt and (E.btPos or 1) or nil
		if not self:segue() then break end
	end
	if E.sk and not E.skPos then E.skPos = rnd(#E.sk) end
	if E.pol and not E.polPos then E.pol = nil end
	if E.bt and not E.btPos then E.btPos = rnd(#E.bt) end
	if next(E.O) or E.sk or E.pol or E.bt or E.fase == "comeco" then self:fecha() end
	E.rel = E.rel and self:escolhe_rel(rnd(#E.rel)) and nil or nil
	E.jogando, E.hoje, E.gratis = true, {}, nil
	self:zera_medida()
	local novas = self:descobre()
	if novas[1] and DelayedCalls and managers.chat then
		local n = {} for i, c in ipairs(novas) do n[i] = self:t(c.t) end
		DelayedCalls:Add("Retold_almanaque", 8, function() pcall(managers.chat.feed_system_message, managers.chat, ChatManager.GAME, L("Nova no almanaque: ", "New in the almanac: ") .. table.concat(n, ", ") .. ".") end)
	end
	self.M.comeco = nil -- o primeiro heist foi jogado: a proxima sequencia ja pode sortear outras opcoes
	self:guarda_arquivo()
end
function S:vence(id, x)
	local E = self.E
	if not E or E.fim then return end
	E.jogando = nil
	self:mede(id) -- antes de somar o heist: a dificuldade e a do que acabou
	E.h, E.ultimo, E.custo, E.fase = E.h + 1, id, 1, "depois"
	self:ganhos(x)
	self:pol_fundo()
	if E.h % 2 == 0 then E.B.cartas = math.min(9, E.B.cartas + (self:pac("magro") and 1 or 2)) end
	self:oferta()
	self:mapa()
	self:novo_contrato()
	self:nova_vitrine()
	self:talvez_contato()
	self:guarda_arquivo()
	self:espelha()
end
function S:acaba(como)
	local E = self.E
	if not E or E.fim then return end
	local no_heist = E.jogando
	E.jogando = nil
	if como == "perdeu" and no_heist then local d = self:da_sala() pcall(self.mede, self, (d and d.prox or E.prox)[d and d.qual or E.qual or 0]) self:marca_vinganca() end
	local m = math.floor(E.pote * self:parte(como) + 0.001)
	E.fim = { como = como, m = m, por = como == "perdeu" and no_heist and self:culpado() or nil }
	E.fim.din, E.fim.exp = self:valor(E, m)
	E.O, E.pos, E.sk, E.pol, E.rel, E.contato, E.bt = {}, {}, nil, nil, nil, nil, nil
	self:guarda_arquivo()
	self:espelha()
end
function S:pode_parar() local E = self.E return E and not E.fim and E.fase == "depois" and E.h > 0 and E.h % 10 == 0 and not E.pulo end
function S:pode_sortear() local E = self.E return E and not E.fim and E.fase ~= "comeco" and not E.pulo and (next(E.O) or E.sk or E.pol or E.bt) and true or false end
function S:sorteia_de_novo()
	local E = self.E
	if not self:pode_sortear() or not E.gratis and E.pote < E.custo then return false end
	if E.gratis then E.gratis = nil else self:gasta(E.custo) E.custo = E.custo * 2 end
	self:oferta()
	self:guarda_arquivo()
	return true
end
function S:saca()
	local E = self.E
	if not E or not E.fim then return end
	local m = E.fim.m
	if not E.fim.din then E.fim.din, E.fim.exp = m * self.VALE.overkill_145[1], m * self.VALE.overkill_145[2] end -- acabou antes da 1.6
	self.E = nil
	self:guarda_arquivo() -- antes de pagar: se algo falhar, nao paga duas vezes
	if m > 0 then
		managers.money:add_to_spending(E.fim.din)
		managers.experience:give_experience(E.fim.exp, true)
	end
	local ok, r = pcall(self.premia, self, E)
	if not ok then log("[Retold] recompensas: " .. tostring(r)) end
	self:guarda_arquivo()
	self:espelha()
	return m, ok and r or nil
end
-- fechou o jogo no meio do heist: a primeira vez por sequencia nao conta (pode ter sido uma queda); da segunda em diante, e derrota
function S:voltou_do_nada()
	local E = self.E
	if not E or E.fim then return end
	E.quedas, E.fugiu = (E.quedas or 0) + 1, true
	if E.quedas > 1 then self:acaba("perdeu") return "perdeu" end
	self:guarda_arquivo()
	return "perdoou"
end
S.DIF = function(h) return h < 4 and "overkill" or h < 7 and "overkill_145" or h < 10 and "easy_wish" or "overkill_290" end -- heist que vai ser jogado: 1-3 Muito Dificil, 4-6 Overkill, 7-9 Mayhem, 10+ Death Wish
-- o jogo le a sequencia por estes campos
function S:espelha() if managers and managers.crime_spree then self:espelha_em(managers.crime_spree) end end
function S:espelha_em(m)
	if not self:ligada() then return end
	self.montada = nil
	local g, E = m._global, self.E
	g.in_progress, g.spree_level, g.reward_level, g.winning_streak, g.failure_data, g.refund_allowed, g.randomization_cost, g.unshown_rewards = E ~= nil, E and E.h or 0, 0, 0, nil, false, false, {}
	g.available_missions, g.modifiers = {}, {}
	if E and not E.car and managers and managers.crime_spree == m then -- sequencia da versao antiga, ainda nos tres primeiros: os heists ja oferecidos viram os da carreira. TRAVA: a marca deixa trocar uma vez so
		E.car = true
		if E.jogando then E.quedas = -1 end -- a 1.9 derrubava o jogo sozinha: a queda dela nao gasta o perdao
		if E.h < self.LEVE_ATE and not E.fim then E.ultimo = nil self:mapa() end
	end
	if E then
		for i, id in ipairs(E.prox) do g.available_missions[i] = m:get_mission(id) end
		for i, k in ipairs(E.POL) do local x = self:ref(k) if x then g.modifiers[#g.modifiers + 1] = { id = x.id, level = i } end end
	end
end

-- ---------- pericias e cartas valendo, sem tocar no save ----------
local CAMPO = { "upgrades", "team_upgrades", "synced_upgrades", "cooldown_upgrades" }
local SERVE = { feature = true, equipment_upgrade = true, temporary = true, cooldown = true, team = true }
function S:troca_tabelas(para) local G = Global.player_manager for _, k in ipairs(CAMPO) do G[k] = para[k] end end
function S:veste_poderes()
	local G = Global.player_manager
	if not self.E or not self:vale() or G.ret_orig then return end
	self:comecou() -- quem entrou no meio do heist ainda nao tinha fechado a build
	G.ret_orig = {}
	for _, k in ipairs(CAMPO) do G.ret_orig[k] = G[k] end
	self:troca_tabelas({ upgrades = {}, team_upgrades = {}, synced_upgrades = {}, cooldown_upgrades = { cooldown = {} } })
	local ok, e = pcall(function()
		local function da(id) local d = tweak_data.upgrades.definitions[id] if d and SERVE[d.category] then managers.upgrades:_aquire_upgrade(d, id, true) end end
		S.dando = true
		-- o que nao vem de pericia nem de baralho (padrao do jogo, nivel, infamia, equipe) continua valendo
		for id, quem in pairs(Global.upgrades_manager.aquired) do for _, nome in pairs(quem) do nome = tostring(nome) if not nome:find("^SkillTree") and not nome:find("^Specialization") then da(id) end end end
		for _, y in ipairs(self.E.B.sk) do local d = tweak_data.skilltree.skills[y.k] for q = 1, y.ace and 2 or 1 do for _, u in ipairs(d and d[q] and d[q].upgrades or {}) do da(u) end end end
		local deck = tweak_data.skilltree.specializations[self.E.B.deck]
		for i = 1, math.min(9, self.E.B.cartas) do for _, u in ipairs(deck and deck[i] and deck[i].upgrades or {}) do da(u) end end
	end)
	S.dando = nil
	if not ok then log("[Retold] sequencia, pericias: " .. tostring(e)) self:tira_poderes() return false end
	managers.player:check_skills()
	return true
end
function S:tira_poderes()
	local G = Global.player_manager
	if not G or not G.ret_orig then return end
	local o = G.ret_orig
	G.ret_orig = nil
	self:troca_tabelas(o)
end
