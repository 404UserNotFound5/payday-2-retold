-- Central da policia: ninguem nasce sabendo. Quem VE voce anota; o grupo passa por radio alguns segundos depois; se morrer antes, a informacao se perde.
-- Nada aqui le o perk deck ou a arma escolhida no menu: so o que uma testemunha veria.
local M = IATatica
if M.nova_central then return end
local LIM = { esquiva = 5, absorve = 6, colete = 4, cura = 5, vida = 3, estoico = 4, injetor = 1, leech = 1, fumaca = 1, pulso = 1, fura = 3, graze = 3 }
local RADIO = {
	pulso = "ele usa um pulso que atordoa. Segurem e entrem quando acabar", injetor = "atirar nele agora so ajuda. Esperem o efeito passar", leech = "ele aguenta tiro forte. Batam de varios lados",
	fumaca = "ele se esconde na fumaca. Esperem dissipar", esquiva = "nossos tiros nao pegam nele. Mandem tasers", absorve = "tiro leve nao faz efeito. Mandem os pesados",
	colete = "o colete dele volta rapido. Segundo grupo entra logo depois da quebra", cura = "ele se cura matando. Nao entrem de um em um", vida = "ele aguenta demais. Mandem pesados e tasers", estoico = "ele se recupera se der folga. Nao parem",
	fura = "tiros do time dele atravessam escudo. Escudo protege menos", graze = "um tiro dele pega varios. Espalhem",
}
local TESTE = { choque = "testar tasers", pesado = "testar dozers", escudo = "testar escudos", cloaker = "testar cloakers", fuzil = "testar fuzis" }
local MINIMO = { choque = 3, pesado = 2, escudo = 4, cloaker = 2, fuzil = 12 }
local ESPERA_RADIO = { 10, 6, 4 }

function M:nova_central()
	self.C = { prova = {}, sabe = {}, notas = {}, lidos = {}, id = 0, arma = {}, enviados = {}, ef = {}, ef_ini = {}, contou = {}, fontes = {}, suspeita = {}, trocas = {} }
	self.leva, self.baralho, self.cad = nil, nil, nil
	self.abate_t, self.golpe_t, self.disparo_t, self.quebra_t, self.fim_efeito, self.tst, self.plano, self.fatores = nil, nil, nil, nil, nil, nil, nil, nil
end
M:nova_central()

function M:radio(txt, ev)
	if not self.cfg.ligado or not self:vale() then return end
	if MedidorIA then MedidorIA:grava("central", { msg = txt, ev = ev }) end
	if self:passa(ev) then
		local estrategia = RADIO[ev] or tostring(ev):find("^tema_") or tostring(ev):find("^estilo_")
		if self.cfg.avisos and not (self.LIMPA and estrategia) then self:aviso("Central: " .. txt, 4) end
		self:tenta("voz", self.fala, self, ev)
	end
end
-- O que merece te interromper (0.8.4). Perigo sempre; cerco e estrategia, no maximo uma vez por assalto cada; dozer pesado e cloaker, uma vez por partida.
-- O resto aparece so no letreiro (F9) e no relatorio: a musica do assalto vem primeiro.
local URGENTE = { gas = true, sabotagem = true, dozer_azul = true, preso = true }
local UMA_VEZ = { minigun = true, lmg = true, teste_cloaker = true }
function M:passa(ev)
	local t, P = self:agora(), self.pauta or { foi = {} }
	self.pauta = P
	if URGENTE[ev] then P.ult = t return true end
	if P.ult and t >= P.ult and t - P.ult < 45 then return false end -- acabou de avisar algo: silencio
	local gs = managers.groupai and managers.groupai.state and managers.groupai:state()
	local n = gs and gs._assault_number or 0
	if P.n ~= n then P.n, P.cerco, P.estrategia = n, nil, nil end
	local onde, k
	if UMA_VEZ[ev] then onde, k = P.foi, ev
	elseif ev == "cerco" then onde, k = P, "cerco"
	elseif RADIO[ev] or ev == "objetivo" or tostring(ev):find("^tema_") then onde, k = P, "estrategia" end
	if not onde or onde[k] then return false end
	onde[k], P.ult = true, t
	return true
end

-- Vozes, da mais natural para a menos: falas gravadas do proprio jogo; depois a central sintetica (voz/*.ogg).
-- Uma fala por vez e nunca por cima do contratante. Nao usa a fila de dialogos do jogo: se um som faltasse, ela travaria as falas da missao.
local JOGO = { gas = "Play_loc_skm_11", tema_vigia = "Play_loc_skm_12", teste_cloaker = "Play_loc_skm_14", minigun = "Play_loc_skm_10", lmg = "Play_loc_skm_07", preso = "Play_neg_skm_17" } -- modo Holdout
local LEGENDA = { minigun = "dozer com minigun a caminho", lmg = "dozer com metralhadora a caminho", preso = "um suspeito sob custodia" }
local FALAS = { gas = { "gas_1" }, sabotagem = { "sabotagem_1", "sabotagem_2" }, objetivo = { "objetivo_1", "objetivo_2" }, dozer_azul = { "azul_1", "azul_2" }, cerco = { "cerco_1" }, tema_supressao = { "supressao_1" }, tema_silencio = { "silencio_1" } }
for k in pairs(RADIO) do FALAS[k] = { "perfil_1" } end
-- Carrega o banco de falas do Holdout (17 KB). Se isso fechar o jogo 2 vezes, desiste e fica so a central sintetica.
function M:prepara_som()
	if self.som_visto then return end
	self.som_visto = true
	local b, n = Idstring("bnk"), Idstring("soundbanks/skirmish")
	if PackageManager:has(b, n) then self.som_ok = true return end
	local arq = self.arquivo:gsub("%.json$", "") .. "_som.txt"
	local function marca(v) local f = io.open(arq, "w") if f then f:write(tostring(v)) f:close() end end
	local f = io.open(arq, "r")
	local vezes = f and tonumber(f:read("*all")) or 0
	if f then f:close() end
	if vezes >= 2 or not managers.dyn_resource then return end
	marca(vezes + 1)
	managers.dyn_resource:load(b, n, managers.dyn_resource.DYN_RESOURCES_PACKAGE, function(certo) self.som_ok = certo ~= false marca(0) end)
end
local function falando() return managers.dialog and managers.dialog._current_dialog and true or false end
function M:fala_jogo(ev)
	local s = self.som_ok and JOGO[ev]
	local u = s and managers.dialog and managers.dialog._bain_unit
	return u and alive(u) and u:sound_source():post_event(s) and true or false
end
function M:fala(ev)
	if not self.cfg.voz or not JOGO[ev] and not FALAS[ev] or (self.erros.voz or 0) >= 3 then return end
	local t, V = self:agora(), self.voz_e or {}
	if V.t and t < V.t then V = {} end -- partida nova
	self.voz_e = V
	if t < (V.livre or 0) or not URGENTE[ev] and (t < (V.folga or 0) or falando()) then return end -- urgente so espera a fala atual acabar
	V.n = V.n or {}
	if not falando() and self:fala_jogo(ev) then
		V.t, V.livre, V.folga = t, t + 3.5, t + 45
		if LEGENDA[ev] and self.cfg.avisos then self:aviso("Radio: " .. LEGENDA[ev], 4) end
		self:conta("falas_jogo")
		return true
	end
	local l = FALAS[ev]
	if not l or not XAudio or not XAudio.Buffer or not blt or not blt.xaudio then return end
	V.n[ev] = (V.n[ev] or 0) + 1
	local f = self.pasta .. "voz/" .. l[(V.n[ev] - 1) % #l + 1] .. ".ogg"
	if not io.file_is_readable(f) then return end
	if not self.voz_pronta then blt.xaudio.setup() self.voz_pronta = true end
	local b = XAudio.Buffer:new(f)
	XAudio.UnitSource:new(XAudio.PLAYER, b):set_volume(0.8)
	V.t, V.livre, V.folga = t, t + b:get_length() + 0.5, t + 45
	self:conta("falas")
	return true
end

-- O radio original da policia, saindo do policial comum mais perto de voce (3 a 15 m), uma vez por assalto, entre 40 e 120 s do comeco. E avisa quando alguem do time e preso.
local SEM_RADIO = { tank = true, spooc = true, taser = true, sniper = true, tank_mini = true, tank_medic = true, shield = true }
function M:radio_perto(gs)
	local t, X = self:agora(), self.rad or {}
	if X.t and t < X.t then X = {} end
	X.t, self.rad = t, X
	X.preso = X.preso or {}
	for k, c in pairs(gs._criminals) do
		if c.status ~= "dead" or self:no_chao(c.unit) then X.preso[k] = nil
		elseif not X.preso[k] and not c.is_deployable then X.preso[k] = true self:fala("preso") end
	end
	local A = gs._task_data and gs._task_data.assault
	local p = self:onde()
	if not A or not A.active or not p then return end
	local n = gs._assault_number or 0
	if X.n ~= n then X.n, X.prox = n, t + 40 + math.random() * 80 end
	if t < X.prox or falando() or self.voz_e and t < (self.voz_e.livre or 0) then return end
	local m, u, ev
	for _, c in pairs(gs._police) do
		local tw = alive(c.unit) and c.unit:base() and c.unit:base()._tweak_table
		local r = tw and not SEM_RADIO[tw] and tweak_data.character[tw] and tweak_data.character[tw].use_radio
		local d = type(r) == "string" and mvector3.distance(c.m_pos, p)
		if d and d > 300 and d < 1500 and (not m or d < m) and not c.unit:sound():speaking(t) then m, u, ev = d, c.unit, r end
	end
	if not u then return end
	X.prox = math.huge
	u:sound():play(ev)
	self:conta("radio_perto")
end

-- Quem esta vendo voce agora: lista de grupos (ou policiais sem grupo)
function M:testemunhas(quem)
	local t, C = self:agora(), self.C
	C.tests = C.tests or {}
	local u = quem or managers.player:player_unit()
	local k = u and alive(u) and u:key() or nil
	local m = k and C.tests[k]
	if m and t >= m.t and t - m.t < 0.4 then return m.l end
	local l = {}
	local gs = managers.groupai and managers.groupai:state()
	if k then C.tests[k] = { t = t, l = l } end
	if k and gs and gs._police then
		for _, c in pairs(gs._police) do
			local ld = alive(c.unit) and c.unit:brain() and c.unit:brain()._logic_data
			local at = ld and ld.detected_attention_objects and ld.detected_attention_objects[k]
			if at and at.verified then local g = ld.group or c.unit l[g] = ld.group and "grupo" or "solo" if not quem then self:vista(c, u) end end
		end
	end
	return l
end
-- Espaco: quanto voce se afastou nos 6 s depois de cada policial te achar. 2,4 m e o normal de quem so esta andando.
function M:vista(c, u)
	local t = self:agora()
	if not c.m_pos then return end
	if not c.iat_viu or t - c.iat_viu > 8 then
		local d = mvector3.distance(c.m_pos, u:movement():m_pos())
		if d < 2000 then local v = self.R.vistas v[#v + 1] = { k = self:especie(c.unit:base()._tweak_table), p = mvector3.copy(c.m_pos), d = d, t = t } end
	end
	c.iat_viu = t
end
function M:mede_espaco()
	local t, v, p = self:agora(), self.R.vistas, self:onde()
	for i = #v, 1, -1 do
		if t - v[i].t >= 6 then
			local x = table.remove(v, i)
			local m = p and (mvector3.distance(p, x.p) - x.d) / 100 - 2.4 or 0
			if m > 1 then m = math.min(8, m) self:observa("rend_" .. x.k, m) self:conta("metros_cedidos", math.floor(m)) end
		end
	end
	-- refugio: sumiu de vista e foi visto de novo a mais de 8 m dali em menos de 15 s
	local viu = next(self:testemunhas()) ~= nil
	local R = self.R
	if viu and p then
		if R.sumiu and t - R.sumiu.t > 1.5 and t - R.sumiu.t < 15 and mvector3.distance(p, R.sumiu.p) > 800 then
			local gs = managers.groupai:state()
			local reg = gs._criminals and gs._criminals[managers.player:player_unit():key()]
			if reg and reg.area then local s = reg.area.pos_nav_seg R.refugio[s] = (R.refugio[s] or 0) + 1 self:conta("refugios_vistos") end
		end
		R.sumiu = { p = mvector3.copy(p), t = t }
	end
end
-- Um fato visto. Devolve true se alguem viu.
function M:observa(tipo, peso, quem)
	local C, viu = self.C, false
	C.id = C.id + 1
	for g, qual in pairs(self:testemunhas(quem)) do
		viu = true
		local n = C.notas[g]
		if not n then n = { em = self:agora() + ESPERA_RADIO[self:nivel()], qual = qual } C.notas[g] = n end
		n[#n + 1] = { C.id, tipo, peso }
	end
	return viu
end
local function de_pe(g, qual)
	if qual == "solo" then return alive(g) and not g:character_damage():dead() end
	local gs = managers.groupai:state() -- quando o ultimo morre, o jogo apaga o grupo mas nao esvazia a lista dele
	return gs._groups[g.id] == g and next(g.units) ~= nil
end
function M:aprende(tipo)
	if self.C.sabe[tipo] then return end
	self.C.sabe[tipo] = true
	self.C.suspeita[tipo] = nil
	self.I.hist[#self.I.hist + 1] = { self:agora(), self.NOME_SINAL and self.NOME_SINAL[tipo] or tipo }
	self:conta("descobertas")
	if self.cfg.adapta then self:radio(RADIO[tipo] or tipo, tipo) end
end
-- fonte = quem contou. Uma testemunha so gera suspeita; duas (ou prova muito forte) geram certeza.
function M:recebe(tipo, peso, fonte)
	local C = self.C
	if tipo == "arma" then self:nota_arma(peso) return end
	if tipo == "dist" then C.dist = C.dist and C.dist * 0.8 + peso * 0.2 or peso C.ndist = (C.ndist or 0) + 1 return end
	if fonte and peso >= 0 and LIM[tipo] then
		local f = C.fontes[tipo]
		if not f then f = { n = 0 } C.fontes[tipo] = f end
		if not f[fonte] then f[fonte] = true f.n = f.n + 1 end
	end
	local lim = LIM[tipo]
	local v = (C.prova[tipo] or 0) + peso
	if lim then v = math.max(-2, math.min(lim + 4, v)) end
	C.prova[tipo] = v
	if lim and v >= lim and not C.sabe[tipo] then
		if v >= lim * 1.5 or C.fontes[tipo] and C.fontes[tipo].n >= 2 then self:aprende(tipo) elseif not C.suspeita[tipo] then C.suspeita[tipo] = true self:conta("suspeitas") end
	elseif v < 1 then C.suspeita[tipo] = nil end
	if lim and C.sabe[tipo] and v < 0 then C.sabe[tipo] = nil self:conta("mudou_de_ideia") end
end

function M:efeito(nome)
	if nome == "pulso" then return self:pulso() end
	local pm = managers.player
	if nome == "injetor" then return pm:has_activate_temporary_upgrade("temporary", "chico_injector") and true or false end
	if nome == "leech" then return pm:has_activate_temporary_upgrade("temporary", "copr_ability") and true or false end
	if nome == "fumaca" then
		local u = pm:player_unit()
		for _, s in pairs(pm:smoke_screens() or {}) do if s:mine() and s:is_in_smoke(u:movement():m_pos()) then return true end end
	end
	return false
end
-- Efeito conhecido e ativo que pede para segurar a entrada (Leech nao: contra ele, mais golpes)
function M:segura()
	local C = self.C
	return (C.sabe.pulso and C.ef.pulso) or (C.sabe.injetor and C.ef.injetor) or (C.sabe.fumaca and C.ef.fumaca) or false
end

local CLASSE = { snp = "sniper", bow = "sniper", crossbow = "sniper", shotgun = "doze", saw = "doze", flamethrower = "doze", grenade_launcher = "explosiva", lmg = "pesada", minigun = "pesada", assault_rifle = "fuzil", smg = "curta", pistol = "curta", revolver = "curta" }
function M:classe_arma(base)
	local w = base and base.weapon_tweak_data and base:weapon_tweak_data()
	for _, c in ipairs(w and w.categories or {}) do if CLASSE[c] then return CLASSE[c] end end
end
-- d = distancia do abate, em metros (nil se foi so um tiro)
function M:viu_arma(base, peso, d)
	local c = self:classe_arma(base)
	if c then local id = base.get_name_id and base:get_name_id() or c
		local ok, fp = pcall(function() return base.can_shoot_through_shield and base._fire_mode_data and base:can_shoot_through_shield() or false end)
		self:observa("arma", { id = id, cls = c, peso = peso, d = d, fp = ok and fp or nil, cad = self.cad and self.cad[id] }) end
end
function M:especie(tw)
	tw = tw or ""
	return tw:find("tank") and "pesado" or tw == "taser" and "choque" or tw:find("shield") and "escudo" or tw == "spooc" and "cloaker" or "fuzil"
end

-- A cada 0,25 s
function M:ronda()
	local t, C = self:agora(), self.C
	if C.t and t >= C.t and t - C.t < 0.25 then return end
	local dt = C.t and t - C.t or 0.25
	C.t = t
	-- radio
	for g, n in pairs(C.notas) do
		if not de_pe(g, n.qual) then C.notas[g] = nil self:conta("radio_cortado")
		elseif t >= n.em then
			C.notas[g] = nil
			self:conta("radios")
			for _, f in ipairs(n) do if not C.lidos[f[1]] then C.lidos[f[1]] = true self:recebe(f[2], f[3], g) elseif LIM[f[2]] and f[3] > 0 then self:recebe(f[2], 0, g) end end
		end
	end
	self:esfria_armas(dt)
	if self.cfg.ligado then self:plano_armas() end

	local u = managers.player:player_unit()
	if not u or not alive(u) then C.h = nil return end
	local d = u:character_damage()
	if d:need_revive() then C.h, C.jh, C.jc, C.ab, C.quebras = nil, 0, 0, nil, nil return end
	self:mede_espaco()
	-- efeitos a mostra: basta ver uma vez. O pulso atinge todo mundo em volta, entao todos ficam sabendo na hora.
	local algum = false
	for _, e in ipairs({ "pulso", "injetor", "leech", "fumaca" }) do
		local a = self:efeito(e)
		algum = algum or a
		if a and not C.ef[e] then C.ef_ini[e] = t C.contou[e] = nil self:conta("efeito_" .. e) end
		if a and not C.contou[e] and not C.sabe[e] then
			C.contou[e] = self:observa(e, 1)
			if e == "pulso" and C.contou[e] then self:aprende(e) end
		end
		if C.ef[e] and not a and C.sabe[e] and e ~= "leech" and e ~= "pulso" then -- depois do pulso voce esquiva mais: nao e hora de correr
			 self.fim_efeito = t end
		C.ef[e] = a
	end
	-- vida e colete
	local h, c = d:get_real_health(), d:get_real_armor()
	if C.h and not algum then
		local g, ga = h - C.h, c - C.c
		-- cura por abate: compara os abates que curaram com os que nao curaram
		if C.ab and t - C.ab.t >= 0.8 then
			if h - C.ab.h > 0.3 and h - C.ab.h < 8 then self:observa("cura", 1) elseif C.ab.h < d:_max_health() - 0.3 and (self.golpe_t or 0) < C.ab.t then self:observa("cura", -0.4) end
			C.ab = nil
		end
		if not C.ab and self.abate_t and self.abate_t ~= C.ab_t and t - self.abate_t < 0.5 then C.ab_t = self.abate_t C.ab = { t = t, h = C.h } end
		if g > 0.04 and g < 1 and self.disparo_t and t - self.disparo_t < 2 then -- cura em gotas seguidas (uma gota sozinha e regeneracao comum)
			if C.gota and t - C.gota < 1 then self:observa("cura", 0.2) end
			C.gota = t
		elseif (g < -0.05 or ga < -0.05) and not (self.golpe_t and t - self.golpe_t < 0.3) then -- perde aos poucos, uma vez por segundo, varias vezes seguidas
			local p = C.pinga and t - C.pinga or 99
			if p > 0.7 then C.seq = p < 1.4 and (C.seq or 1) + 1 or 1 C.pinga = t if C.seq >= 4 then self:observa("estoico", 0.5) end end
		end
		if g > 8 then C.jh = 0 end -- bolsa de medico
		if ga > 0.1 then
			C.jc = 0
			if self.golpe_t and t - self.golpe_t < 1.2 then self:observa("colete", 0.5) self:observa("colete_fogo", 0.5) end -- colete comum nao volta debaixo de fogo
		end
	end
	C.h, C.c = h, c
	-- choque e chute contam como resultado dos testes
	local e = u:movement():current_state_name()
	if e ~= C.estado then
		if e == "tased" then C.choque_t = t self:machucou(10) self.combo = t self:observa("rend_choque", 10)
		elseif e == "incapacitated" then self:machucou(20) self:observa(C.choque_t and t - C.choque_t < 15 and "rend_choque" or "rend_cloaker", 20) end
		C.estado = e
	end
end
-- Um tiro da policia chegou em voce. perdeu = dano real; bruto = dano depois das reducoes (0 = absorvido)
function M:golpe_visto(atacante, perdeu_c, perdeu_h, bruto, quebrou, desviou)
	local t, C = self:agora(), self.C
	self.golpe_t = t
	for _, e in pairs(C.ef) do if e then return end end
	local perdeu = perdeu_c + perdeu_h
	if perdeu <= 0.001 then
		if bruto and bruto <= 0.01 then self:observa("absorve", 1) elseif desviou ~= false then self:observa("esquiva", 1.5) end -- desviou = o jogo confirmou a esquiva
		return
	end
	self:observa("esquiva", -0.5)
	self:observa("absorve", -0.3)
	self:machucou(perdeu)
	self:observa("rend_" .. self:especie(atacante), perdeu)
	if quebrou then self.quebra_t = t end
	C.jc, C.jh = (C.jc or 0) + perdeu_c, (C.jh or 0) + perdeu_h
	if C.jc >= 15 then C.jc = 0 self:observa("colete", 0.75) self:observa("colete_pesado", 0.75) end -- 150 de colete numa tacada so: colete pesado
	if quebrou then C.jc = 0 end
	if C.jh >= 25 then C.jh = 0 self:observa("vida", 1) end -- perdeu 250 de vida sem cair
end

-- Peso de cada tipo de grupo na hora de escolher quem mandar
local function especie_grupo(tp) return tp:find("tazer") and "choque" or tp:find("bull_rush") and "pesado" or tp:find("shield") and "escudo" or tp:find("spooc") and "cloaker" or "fuzil" end
local CONTRA = {
	esquiva = { choque = 2, cloaker = 1.6 }, absorve = { pesado = 1.8, escudo = 0.6 }, vida = { pesado = 1.4, choque = 1.5 }, cura = { escudo = 1.6 }, estoico = { fuzil = 1.4 }, leech = { fuzil = 1.4, pesado = 0.7 }, injetor = { choque = 1.5 },
	fura = { escudo = 0.5, pesado = 1.4, choque = 1.3 },
}
-- Correndo ou indo embora, dozer fica para tras. Taser que trava e cloaker que derruba no caminho e que estragam a fuga.
local FUGA = { sair = { choque = 2.4, cloaker = 2.4, pesado = 0.25, escudo = 0.6 }, corre = { choque = 1.35, cloaker = 1.35, pesado = 0.75 } }
-- VARIEDADE (1.6). No First World Bank vieram 27 dozers, contra uns 11 por partida antes: "dozer foi o que mais afetou" chamava outro dozer.
-- Cada especial que veio ha pouco pesa menos; o ultimo, menos ainda. Dozer nunca passa de 1,2.
function M:lembra_leva(tp, t)
	local e = especie_grupo(tp or "")
	if e == "fuzil" then return end
	self.leva = self.leva or {}
	self.leva[#self.leva + 1] = { e = e, t = t }
	while #self.leva > 12 do table.remove(self.leva, 1) end
end
function M:variedade(f, t)
	local l = self.leva or {}
	for i, x in ipairs(l) do if t >= x.t and t - x.t < 120 then f[x.e] = f[x.e] * (i == #l and 0.45 or 0.75) end end
	f.pesado = math.min(f.pesado, 1.2)
end
function M:taxas()
	local C, n, s, r = self.C, 0, 0, {}
	for k, m in pairs(MINIMO) do
		local q = C.enviados[k] or 0
		if q >= m then r[k] = math.max(0, C.prova["rend_" .. k] or 0) / q n = n + 1 s = s + r[k] end
	end
	return r, n > 0 and s / n or 0, n
end
function M:pesa_grupos(lista, decks, armas)
	local C, t, f = self.C, self:agora(), { choque = 1, pesado = 1, escudo = 1, cloaker = 1, fuzil = 1 }
	local function aplica(c) for k, v in pairs(c or {}) do f[k] = f[k] * v end end
	local gs0 = managers.groupai and managers.groupai:state()
	local para = self:proximo_alvo(gs0) -- PARTE 45
	self.para = para and { k = para, t = t } or nil
	if para then aplica(self:fraqueza(para)) end
	aplica(self:tropa_do_estilo()) -- PARTE 46
	local seu = not self:outro(para) -- o que se sabe do seu deck e da sua arma so vale para os grupos que vao atras de voce
	if decks then
		if seu then for s in pairs(C.sabe) do if s ~= "fura" then aplica(CONTRA[s]) end end end -- bot furando escudo nao corta os escudos: na porta, eles te atrapalham do mesmo jeito
		local r, media, n = self:taxas()
		if n >= 2 and media > 0 then for k, v in pairs(r) do f[k] = f[k] * math.max(0.8, math.min(1.25, v / media)) end end
		-- teste: o que ainda nao foi experimentado ganha prioridade por 40 s
		local tem = {}
		for _, c in ipairs(lista) do if (c.wght or 0) > 0 then tem[especie_grupo(c.group_type or "")] = true end end
		if not self.tst or t > self.tst.fim or t < self.tst.fim - 40 or (C.enviados[self.tst.k] or 0) >= MINIMO[self.tst.k] then
			self.tst = nil
			local pior
			for k, m in pairs(MINIMO) do local q = (C.enviados[k] or 0) / m if tem[k] and not (k == "pesado" and self:limite()) and q < 1 and (not pior or q < pior) then pior = q self.tst = { k = k, fim = t + 40 } end end
			if self.tst then self:conta("testes") if C.dito ~= self.tst.k then C.dito = self.tst.k self:radio(TESTE[self.tst.k], "teste_" .. self.tst.k) end end
		end
		if self.tst then f[self.tst.k] = f[self.tst.k] * 2 end
	end
	local P = armas and seu and self:plano_armas()
	if P then aplica(P.f) end
	if self:ativo("pool") and managers.groupai then local gs = managers.groupai:state() if gs and gs._police then aplica(self.ESPECIE[(self:lugar(gs))]) end end -- fluxograma 8
	if self.combo and t - self.combo < 20 and t >= self.combo and self:ativo("combo") then f.cloaker = f.cloaker * 2 end
	local furo = decks and not para and self:furo(nil) -- com mais gente, a ficha de cada um ja pesou (perfil.lua)
	if furo == "principal" then aplica({ escudo = 0.3, choque = 1.3, cloaker = 1.3 }) elseif furo == "secundaria" then aplica({ escudo = 1.1 }) end
	local foge = self:ativo("estilo") and self:fuga(para)
	if foge then aplica(FUGA[foge]) end
	self:variedade(f, t)
	if furo == "principal" then f.escudo = math.min(f.escudo, 0.2) end
	local L = self:limite()
	if L then for k, v in pairs(L.peso) do f[k] = math.min(f[k], v) end end -- abaixo do Mayhem, a mistura fica perto da do jogo
	self.fatores = f
	local total = 0
	for _, c in ipairs(lista) do local e = especie_grupo(c.group_type or "") c.wght = c.wght * math.max(e == "escudo" and 0.1 or e == "pesado" and foge == "sair" and 0.15 or 0.3, math.min(3, f[e])) total = total + c.wght end
	return total
end
-- Troca de tropa dentro do grupo
local LONGE = { FBI_heavy_R870 = "FBI_heavy_G36", FBI_swat_R870 = "FBI_swat_M4", CS_heavy_R870 = "CS_heavy_M4", CS_swat_R870 = "CS_swat_MP5", medic_R870 = "medic_M4" }
local PERTO = { FBI_swat_M4 = "FBI_swat_R870", CS_swat_MP5 = "CS_swat_R870" }
local PESADO = { FBI_swat_M4 = "FBI_heavy_G36", CS_swat_MP5 = "CS_heavy_M4" }
function M:troca_tropa(decks, armas)
	if decks and self.C.sabe.absorve and not self:outro(self:para_ja()) then return PESADO, "pesado" end
	if armas and self:ativo("pool") then return end -- com a parte 27, quem decide a arma e o lugar; a sua arma so inclina
	if armas and self:usa_arma() == "perto" then return LONGE, "longe" end
	if armas and self:usa_arma() == "longe" then return PERTO, "perto" end
end
-- Para o medidor
function M:resumo()
	local C = self.C
	local r = { sabe = {}, prova = {}, arma = self.C.plano_arma and self.C.plano_arma.alc, enviados = {} }
	local tr = self:teoria()[1]
	if tr then r.teoria = { table.concat(tr.nomes, "/"), math.floor(tr.total * 100) } end
	for k in pairs(C.sabe) do r.sabe[#r.sabe + 1] = k end
	for k, v in pairs(C.prova) do r.prova[k] = math.floor(v * 10) / 10 end
	for k, v in pairs(C.enviados) do r.enviados[k] = v end
	r.dist = C.dist
	r.perfis = managers.groupai and managers.groupai.state and self:varios(managers.groupai:state()) and self:perfis(managers.groupai:state()) or nil
	r.estilo = {}
	for _, f in pairs(self.FI or {}) do if f.nota then r.estilo[#r.estilo + 1] = { f.estilo or "-", math.floor(f.nota * 100), math.floor((f.forca or 0) * 100) } end end
	r.suspeita = {}
	for k in pairs(C.suspeita) do r.suspeita[#r.suspeita + 1] = k end
	local n, m = self:resumo_rotas()
	r.rotas = { n, math.floor(m * 100) }
	r.arsenal = {}
	for _, a in ipairs((self:armas_vistas())) do r.arsenal[#r.arsenal + 1] = { a.id, a.cls, (self:alcance(a)), a.n, math.floor(a.longe * 100) } end
	r.taticas = {}
	for k, v in pairs(self.I.tat) do r.taticas[k] = { v.n, math.floor(v.s * 10) } end
	return r
end
