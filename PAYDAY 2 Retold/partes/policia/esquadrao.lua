-- PARTE 48, esquadroes com lider (1.2.0). So do Mayhem para cima. Quem vem depende de como VOCES estao jogando.
-- E um EVENTO: nunca dois juntos nem colados.
-- Regras do usuario: tanque da Fornalha nao explode; NINGUEM recua por baixas: o esquadrao so se desfaz com o lider morto ou com 3 ou menos de pe, e quem sobra nao some, entra no grupo de
-- policiais onde melhor se encaixa; o Turno da Noite volta uma vez, completo, com um plano feito do que ele viu; derrubar o lider da o respiro do dozer,
-- e nesse tempo os que sobraram se juntam aos policiais sem grupo e montam um ataque novo.
-- Vida: aumenta a vida de verdade (_HEALTH_INIT). O campo _damage_reduction_multiplier do jogo NAO serve: ele desliga o tiro na cabeca.
local M = IATatica
if M.ESQ then return end
local R, ARTE = "units/iat/esquadroes/", M.pasta .. "arte/esquadroes/"
local C = "units/payday2/characters/"
local ESCUDO = "units/pd2_dlc_vip/characters/ene_acc_shield_phalanx/ene_acc_shield_phalanx"
local CORPO = { leve = C .. "ene_city_swat_1/ene_city_swat_1", pesado = C .. "ene_city_heavy_g36/ene_city_heavy_g36", escudo = C .. "ene_city_shield/ene_city_shield", tanque = C .. "ene_bulldozer_1/ene_bulldozer_1" }
M.POOL.fogo.cheio = 4 -- so a Fornalha pede com "cheio". 4 e nao 2: com um azul comum vivo no mapa, o segundo dozer dela nascia de escopeta. Os comuns continuam um por vez
for k, u in pairs(CORPO) do M.POOL["c" .. k] = { unit = u } end -- entram na conferencia da sala: so vem esquadrao se todos tem os corpos
M.POOL.escudo = { unit = ESCUDO }
local PRIMEIRO, FOLGA, PASSO, SORTE = 240, 330, 15, 0.2 -- segundos: antes do primeiro, entre o fim de um e o proximo, entre sorteios; e a chance em cada sorteio
local POUCOS, DPS_MEIO = 3, 86
local LONGE, CAMINHO, SEM_VER = 3500, 4200, 2500 -- nascem a 35 m ou mais de qualquer jogador ou bot, com 42 m de caminho, e fora da vista -- 86: dano por segundo do time medido no Death Wish (70 a 106)
local function cor(h) return Color and Color(1, tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255) end

M.ESQ = {
	turno = { nome = "Turno da Noite", lider = "Véspera", barra = "TURNO DA NOITE EM SERVIÇO", cor = cor("c9d8ff"), vida = { lider = 900, vulto = 400, sino = 400, cinza = 400, tropa = 150 },
		grupos = { { { "leve", "lider", 1 }, { "leve", "cinza", 1 }, { "leve", "tropa", 2 } }, { { "leve", "vulto", 1 }, { "leve", "tropa", 3 } }, { { "leve", "sino", 1 }, { "leve", "tropa", 3 } } },
		tatica = { "smoke_grenade", "flash_grenade", "flank", "provide_coverfire" }, cerco = { 16, 40, 0 },
		-- "Quem nao ve, nao luta." Tudo silenciado: fuzil na base e na porta, AS VAL com Vulto, so Sino faz barulho
		arma = { lider = { "noitesvd", "dmr" }, vulto = { "noiteval", "noitefuzil" }, sino = { "benelli", "doze" }, cinza = { "noitefuzil", "scar" }, tropa = { "noitefuzil", "scar" } }, arma_time = { [2] = { "noiteval", "noitefuzil" } },
		peca = { lider = { "capuz", "manto" }, vulto = { "capuz", "manto" }, sino = { "capuz", "manto" }, cinza = { "capuz", "manto" }, tropa = { "capuz" } } },
	fornalha = { nome = "Fornalha", lider = "Brasa", barra = "FORNALHA ACESA", cor = cor("4da3ff"), vida = { lider = 900, tropa = 240, azul = 1500 },
		grupos = { { { "tanque", "azul", 1 }, { "pesado", "lider", 1 }, { "pesado", "tropa", 3 } }, { { "tanque", "azul", 1 }, { "pesado", "tropa", 4 } } },
		tatica = { "charge", "provide_coverfire", "provide_support" }, cerco = { 10, 40, 1 }, -- "O que e fraco, derrete." Rolo compressor: metralhadora atras prende, escopeta na frente limpa, o fogo chega
		arma = { lider = { "muro", "lmg" }, tropa = { "benelli", "muro" }, azul = { "fogo" } }, alterna = { tropa = true }, peca = { lider = { "capacete", "tanques" }, tropa = { "capacete", "tanques" } } },
	muralha = { nome = "Muralha", lider = "Bastião", barra = "MURALHA AVANÇANDO", cor = cor("ff5d6c"), vida = { lider = 1200, escudo = 320, tropa = 180 },
		grupos = { { { "escudo", "escudo", 3 }, { "pesado", "lider", 1 }, { "pesado", "tropa", 2 } }, { { "escudo", "escudo", 3 }, { "pesado", "tropa", 2 } } },
		tatica = { "shield", "ranged_fire", "provide_coverfire" }, atras = { "shield_cover", "ranged_fire", "provide_coverfire" }, -- "Nem um passo atras." Falange: poucas balas, cada uma pesada, e so atira de pe firme
		arma = { lider = { "rpk", "lmg" }, tropa = { "scar", "ak" }, escudo = { "deagle", "padrao" } },
		peca = { lider = { "capacete", "ombro_d", "ombro_e" }, tropa = { "capacete" }, escudo = { "ombro_d", "ombro_e" } } },
	matilha = { nome = "Matilha", lider = "Presa", barra = "MATILHA À SOLTA", cor = cor("b79bff"), vida = { lider = 900, tropa = 170 },
		grupos = { { { "leve", "lider", 1 }, { "leve", "tropa", 4 } }, { { "leve", "tropa", 5 } }, { { "leve", "tropa", 5 } } },
		tatica = { "charge", "flank", "flash_grenade" }, cerco = { 9, 28, 0 }, -- "Sangue mostra a brecha." Enxame de submetralhadora: sonda, recua, bate por outro lado e, na terceira, solta tudo
		arma = { lider = { "enxamemac", "mac" }, tropa = { "enxamesr", "enxamemac" } }, alterna = { tropa = true }, peca = { lider = { "tiras" }, tropa = { "tiras" } } },
	mira = { nome = "Mira Fria", lider = "Norte", barra = "MIRA FRIA EM POSIÇÃO", cor = cor("5ff0d0"), vida = { lider = 800, atirador = 220, dmr = 220, fuzil = 220 },
		-- especialistas em longa distancia: 2 snipers, 4 DMR (com Norte) e 4 fuzis. Ver mira.lua. Duplas, na ordem: Omega (Norte), Alfa, Beta, Gama, Delta
		grupos = { { { "leve", "lider", 1 }, { "leve", "fuzil", 1 } }, { { "leve", "atirador", 1 }, { "leve", "fuzil", 1 } }, { { "leve", "atirador", 1 }, { "leve", "dmr", 1 } }, { { "leve", "dmr", 1 }, { "leve", "fuzil", 1 } }, { { "leve", "dmr", 1 }, { "leve", "fuzil", 1 } } },
		tatica = { "ranged_fire", "provide_coverfire", "flank" }, arma = { lider = { "dmrmira", "fuzilmira" }, atirador = { "atirador", "dmrmira" }, dmr = { "dmrmira", "fuzilmira" }, fuzil = { "fuzilmira", "dmrmira" } }, peca = { lider = { "radio" }, atirador = { "radio" }, dmr = { "radio" }, fuzil = { "radio" } } }
}
local ORDEM = { "fornalha", "matilha", "mira", "muralha", "turno" }
local ONDE = { capuz = "Head", capacete = "Head", manto = "Spine2", tanques = "Spine2", tiras = "Spine2", radio = "Spine2", ombro_d = "RightArm", ombro_e = "LeftArm" }
local ESCONDE = { "g_head", "g_head_lod1", "g_helmet_lod1", "g_helmet_lod2" } -- corpo pesado: o capacete leve pintado entra no lugar
M.FALAS_ESQ = {
	turno = { chegada_1 = "Turno da Noite no prédio. Vamos ver quanto eles aguentam.", chegada_2 = "Aqui é Véspera. O andar é do Turno da Noite.", tatica_1 = "Vulto, pelos fundos. O resto, mantém eles olhando para a frente.", tatica_2 = "Sem pressa. Vejam como eles andam, depois fechamos.",
		time_1 = "Cinza e a equipe dele caíram. Estou sem cobertura.", time_2 = "A equipe do Vulto caiu. Ninguém nos fundos.", time_3 = "A equipe do Sino caiu. A porta está aberta.", -- mini esquadrao inteiro no chao
		poucos_1 = "Já aprendi como vocês se comportam.", poucos_2 = "Recuar. Temos um novo plano em mente.", poucos_3 = "Somos poucos. Entrem com quem estiver mais perto e terminem isso.", volta_flanco = "Voltamos. Eles nunca olham para trás. Deem a volta.", volta_gas = "Voltamos. Eles gostam daquela sala. Tirem eles de lá com gás.",
		volta_escudo = "Voltamos. As armas deles precisam de distância. Escudos na frente, cheguem perto.", volta_cerco = "Voltamos. Eles sempre correm para a frente. Deixem vir e fechem a porta." },
	fornalha = { chegada_1 = "Brasa na linha. Quem ficar parado, queima.", chegada_2 = "A fornalha está acesa. Ninguém fica naquela sala.", tatica_1 = "Fechem a sala. Deixem só uma saída.", tatica_2 = "Empurrem. Sala por sala.",
		poucos_1 = "O fogo está baixo. Juntem-se aos outros e acendam de novo.", poucos_2 = "Sobraram brasas. Ainda queimam." },
	muralha = { chegada_1 = "Linha formada. Um passo de cada vez.", chegada_2 = "Aqui é Bastião. A muralha está subindo.", tatica_1 = "Escudos firmes. Cinco metros, depois segura.", tatica_2 = "Segurem a linha. Deixem eles gastarem bala.",
		poucos_1 = "A linha quebrou. Protejam o grupo mais próximo.", poucos_2 = "Quem ainda tem escudo, na frente dos outros." },
	matilha = { chegada_1 = "Farejei vocês.", chegada_2 = "A matilha entrou. Espalhar!", tatica_1 = "Todos juntos. Três, dois, vai!", tatica_2 = "Um deles está sozinho. Peguem!", saida_1 = "Some, some, some!",
		poucos_1 = "Sobrou pouca gente. Cacem com os outros!", poucos_2 = "A matilha caiu. Achem outro bando e mordam!" },
	mira = { chegada_1 = "Contato visual. Sem pressa.", chegada_2 = "Aqui é Norte. A vista daqui é boa.", tatica_1 = "Mantenham eles abaixados. Estou contornando.", tatica_2 = "Esperem. Eles vão ter que se mexer.",
		time_1 = "Ômega caiu. Estou por minha conta.", time_2 = "Alfa caiu. Perdemos um atirador.", time_3 = "Beta caiu. Perdemos um atirador.", time_4 = "Gama caiu. Fechem esse ângulo.", time_5 = "Delta caiu. Fechem esse ângulo.",
		poucos_1 = "Poucos olhos em campo. Cubram a equipe mais próxima.", poucos_2 = "Perdemos os ângulos. Juntem-se a eles e continuem atirando." }
}
local CENTRAL = { -- o lider morreu: uma por esquadrao
	caiu_turno = "Véspera caiu. O Turno da Noite está sem comando. Todos, reagrupar.", caiu_fornalha = "Brasa caiu. A fornalha apagou. Todos, reagrupar e entrar juntos.", caiu_muralha = "Bastião caiu. A muralha abriu. Fechem com o próximo grupo.",
	caiu_matilha = "Presa caiu. A matilha está solta. Juntem todos e voltem.", caiu_mira = "Norte caiu. Perdemos os olhos. Todos, cheguem mais perto."
}

local function servidor() return Network:is_server() end
local function dyn() return managers.dyn_resource, DynamicResourceManager and DynamicResourceManager.DYN_RESOURCES_PACKAGE end
local function vivo(u) return alive(u) and u:character_damage() and not u:character_damage():dead() end
local function lim(a, x, b) return math.max(a, math.min(b, x)) end
local function anota(x) if MedidorIA then MedidorIA:grava("esquadrao", x) end end

-- ---------- ARTE: registra e carrega so o esquadrao que vai aparecer ----------
local function nome_corpo(esq, corpo) if corpo == "tanque" then return end return R .. esq .. (corpo == "pesado" and "_pesado" or "_leve") end
local function lista(esq)
	local L, tem = { {}, {}, {} }, {}
	local function poe(e, tipo, n, arq) if not tem[n .. tipo] then tem[n .. tipo] = true L[e][#L[e] + 1] = { tipo, R .. n, n .. "." .. (arq or tipo) } end end
	local corpos, pecas = {}, {}
	for _, g in ipairs(M.ESQ[esq].grupos) do for _, x in ipairs(g) do corpos[x[1]] = true for _, p in ipairs((M.ESQ[esq].peca or {})[x[2]] or {}) do pecas[p] = true end end end
	poe(1, "texture", "liso_nm", "dds")
	if corpos.leve or corpos.escudo then for _, s in ipairs({ "capacete", "cabeca", "corpo" }) do poe(1, "texture", esq .. "_" .. s .. "_df", "dds") end poe(2, "material_config", esq .. "_leve") poe(2, "material_config", esq .. "_leve_contour") end
	if corpos.pesado then poe(1, "texture", esq .. "_pesado_df", "dds") poe(2, "material_config", esq .. "_pesado") poe(2, "material_config", esq .. "_pesado_contour") end
	if corpos.escudo then poe(1, "texture", "muralha_escudo_df", "dds") poe(2, "material_config", "muralha_escudo") end
	for p in pairs(pecas) do
		local n = esq .. "_" .. p
		poe(1, "texture", n .. "_df", "dds")
		if p == "capacete" then poe(1, "texture", n .. "_nm", "dds") end
		for _, t in ipairs({ "material_config", "model", "object" }) do poe(2, t, n) end
		poe(3, "unit", n)
	end
	return L
end
-- Todos os arquivos estao aqui? (o cliente responde isto ao dono)
function M:esq_arquivos()
	if self.esq_tem == nil then
		self.esq_tem = true
		for e in pairs(self.ESQ) do for _, et in ipairs(lista(e)) do for _, x in ipairs(et) do if not io.file_is_readable(ARTE .. x[3]) then self.esq_tem = false end end end end
	end
	return self.esq_tem
end
function M:esq_carrega(esq)
	self.esq_arte = self.esq_arte or {}
	if self.esq_arte[esq] ~= nil or not self.ESQ[esq] then return end
	self.esq_arte[esq] = "vem"
	local d, pac = dyn()
	if not d or not self:esq_arquivos() then self.esq_arte[esq] = false return end
	local L = lista(esq)
	for _, et in ipairs(L) do for _, x in ipairs(et) do
		local e, c = Idstring(x[1]), Idstring(x[2])
		if not DB:has(e, c) then
			if blt and blt.ignoretweak then blt.ignoretweak(c, e) end
			BLT.AssetManager:CreateEntry(c, e, ARTE .. x[3])
		end
	end end
	for _, k in ipairs({ "_leve", "_pesado" }) do
		local a, b = Idstring(R .. esq .. k), Idstring(R .. esq .. k .. "_contour")
		if DB:has(Idstring("material_config"), a) then CopBase._material_translation_map[tostring(a:key())] = b CopBase._material_translation_map[tostring(b:key())] = a end
	end
	local function etapa(i)
		if not L[i] then self.esq_arte[esq] = true return end
		local falta = #L[i]
		if falta == 0 then return etapa(i + 1) end
		self.esq_falta = {}
		for _, x in ipairs(L[i]) do self.esq_falta[x[3]] = i end
		local function chegou(n) self.esq_falta[n] = nil falta = falta - 1 if falta == 0 then self:tenta("lideres", etapa, i + 1) end end
		for _, x in ipairs(L[i]) do
			if x[1] == "model" or x[1] == "object" then chegou(x[3]) -- vem junto com a unidade
			elseif x[1] == "unit" then d:load(Idstring("unit"), Idstring(x[2]), pac, false) chegou(x[3]) -- em segundo plano a engine nunca termina uma unidade vinda de mod; as texturas ja estao na memoria, entao e rapido
			else d:load(Idstring(x[1]), Idstring(x[2]), pac, function() chegou(x[3]) end) end
		end
	end
	etapa(1)
end

-- ---------- CORPO: vida, pintura, pecas e escudo. Vale no dono e em quem confirmou ----------
local function solta(x) for _, p in ipairs(x.p) do if alive(p) then p:set_slot(0) end end end
function M:esq_vida(u, vida)
	local d = u:character_damage()
	if not d or not d._health or vida <= 0 then return end
	local f = d._health / d._HEALTH_INIT
	d._HEALTH_INIT, d._HEALTH_INIT_PRECENT = vida, vida / d._HEALTH_GRANULARITY
	d._health, d._health_ratio = vida * f, f
end
function M:esq_pinta(u, esq, corpo, papel)
	local b, n = u:base(), nome_corpo(esq, corpo)
	if n then
		local m = Idstring(b._is_in_original_material == false and n .. "_contour" or n)
		b._loading_material_key = m:key()
		u:set_material_config(m, true, function()
			self:tenta("lideres", function() if alive(u) then b:on_material_applied() if u:contour() then u:contour():update_materials() end end end)
		end, 100)
	end
	local pecas = (self.ESQ[esq].peca or {})[papel] or {}
	local x = { u = u, p = {} }
	for _, p in ipairs(pecas) do
		local o = Idstring(ONDE[p])
		local a = u:get_object(o)
		if a then
			local q = World:spawn_unit(Idstring(R .. esq .. "_" .. p), a:position(), a:rotation())
			u:link(o, q, q:orientation_object():name())
			q:set_visible(b._visibility_state ~= false)
			x.p[#x.p + 1] = q
			if p == "capacete" then for _, g in ipairs(ESCONDE) do local y = u:get_object(Idstring(g)) if y then y:set_visibility(false) end end end
		end
	end
	if #x.p > 0 then b.iat_pecas = x.p self.esq_pecas = self.esq_pecas or {} self.esq_pecas[#self.esq_pecas + 1] = x end
	local cd = u:character_damage()
	if cd and cd._head_gear and corpo ~= "tanque" then cd._head_gear = nil end -- senao o tiro na cabeca derruba um capacete sem pintura
	if papel == "lider" and World.create_light then
		local l = World:create_light("omni|specular")
		local k = self.ESQ[esq].cor
		l:set_color(Vector3(k.r, k.g, k.b)) l:set_far_range(300) l:set_multiplier(1.1) l:link(u:get_object(Idstring("Spine2")) or u:orientation_object()) l:set_enable(true)
		self.luzes = self.luzes or {}
		self.luzes[#self.luzes + 1] = { u = u, l = l }
	end
	self:conta("esq_vestido")
end
function M:esq_escudo(u)
	local i = u:inventory()
	local s = i and i._shield_unit
	if not s or not alive(s) or s:name() ~= Idstring(ESCUDO) then return false end
	s:set_material_config(Idstring(R .. "muralha_escudo"), true)
	return true
end
-- fila de quem precisa ser vestido: { u, esq, corpo, papel, vida }
function M:esq_veste(u, esq, corpo, papel, vida)
	local b = u:base()
	b.iat_esq, b.iat_papel = esq, papel
	if papel == "lider" then self.esq_lider = u end
	self:esq_vida(u, vida)
	if not servidor() and self.mira_cliente then self:mira_cliente(u) end
	-- tropa de elite nao cambaleia a cada tiro (igual ao dozer). Mira, dano e tiro na cabeca nao mudam
	local cd, dz = u:character_damage(), tweak_data.character and tweak_data.character.tank
	if cd and cd._char_tweak and cd._char_tweak.damage and dz and dz.damage and dz.damage.hurt_severity and corpo ~= "tanque" and corpo ~= "escudo" then
		local c, g = {}, {}
		for k, v in pairs(cd._char_tweak) do c[k] = v end
		for k, v in pairs(c.damage) do g[k] = v end
		g.hurt_severity = dz.damage.hurt_severity
		c.damage = g
		cd._char_tweak = c
	end
	self.esq_fila = self.esq_fila or {}
	self.esq_fila[#self.esq_fila + 1] = { u = u, esq = esq, corpo = corpo, papel = papel, t = self:agora() }
end
function M:esq_costura(t)
	for i = #(self.esq_fila or {}), 1, -1 do
		local x = self.esq_fila[i]
		local arte = self.esq_arte and self.esq_arte[x.esq]
		if not vivo(x.u) or arte == false or t - x.t > 40 or t < x.t then table.remove(self.esq_fila, i)
		elseif arte == true then
			if not x.feito then x.feito = true self:esq_pinta(x.u, x.esq, x.corpo, x.papel) end
			if x.corpo ~= "escudo" or x.esq ~= "muralha" or self:esq_escudo(x.u) then table.remove(self.esq_fila, i) end
		end
	end
	for i = #(self.esq_pecas or {}), 1, -1 do if not alive(self.esq_pecas[i].u) then solta(self.esq_pecas[i]) table.remove(self.esq_pecas, i) end end
end
function M:esq_visivel(b, sim) for _, p in ipairs(b.iat_pecas) do if alive(p) then p:set_visible(sim and true or false) end end end

-- ---------- PROTECAO: calculada no PC de quem atira ----------
function M:esq_protege(d, a, tipo)
	local b = alive(d._unit) and d._unit:base()
	if not b or not b.iat_esq or type(a.damage) ~= "number" then return end
	if b.iat_esq == "turno" and b.iat_papel ~= "lider" and b.iat_papel ~= "tropa" and vivo(self.esq_lider) then a.damage = a.damage * 0.7 end -- enquanto Vespera esta de pe
	if b.iat_papel ~= "escudo" then return end
	a.shield_knock = false
	local i = d._unit:inventory()
	if not i or not alive(i._shield_unit) then return end
	local de = tipo == "explosao" and (a.col_ray and a.col_ray.ray and d._unit:movement():m_pos() - a.col_ray.ray * 100) or alive(a.attacker_unit) and a.attacker_unit:movement() and a.attacker_unit:movement():m_head_pos()
	if not de then return end
	local v = de - d._unit:movement():m_pos()
	mvector3.set_z(v, 0) mvector3.normalize(v)
	if mvector3.dot(v, d._unit:movement():m_fwd()) < 0.35 then return end -- lados e costas: dano normal
	if tipo == "explosao" then a.damage = a.damage * 0.25 return end
	local fim = a.col_ray and (a.col_ray.position or a.col_ray.hit_position)
	if fim and World:raycast("ray", de, fim, "slot_mask", managers.slot:get_mask("enemy_shield_check"), "report") then a.damage = a.damage * 0.5 end
end

-- ---------- TELA E SOM ----------
local function canto() return managers.hud and managers.hud._hud_assault_corner end
local function copia(l) local r = {} for i, x in ipairs(l or {}) do r[i] = x end return r end
-- O nome do esquadrao, intercalado com o que a barra ja mostrava (o VanillaHUD poe ali o tempo e os reforcos)
function M:esq_textos()
	local n, l = "iat_barra_" .. self.esq_barra, {}
	local extra = self.barra_antes and self.barra_antes[1]
	l[1], l[2] = n, "hud_assault_end_line"
	if extra and extra ~= "hud_assault_assault" then l[3], l[4], l[5], l[6] = n, "hud_assault_end_line", extra, "hud_assault_end_line" end
	return l
end
local function recomeca(h, l) -- sem isto o nome so aparece quando o texto anterior termina de passar
	h:_set_text_list(l)
	local p = h._bg_box:child("text_panel")
	if p and alive(p) then p:stop() p:clear() p:animate(callback(h, h, "_animate_text"), nil, nil, callback(h, h, "assault_attention_color_function")) end
end
function M:barra(esq)
	local h = canto()
	local antes = self.esq_barra
	self.esq_barra = esq or nil
	if not h or not h._assault or h._assault_mode ~= "normal" or not h._bg_box or not alive(h._bg_box) then return end
	if esq then
		if not antes then self.barra_antes = copia(h._bg_box:script().text_list) end
		h:_update_assault_hud_color(self.ESQ[esq].cor)
		recomeca(h, self:esq_textos())
	elseif antes then
		h:_update_assault_hud_color(h._assault_color)
		recomeca(h, self.barra_antes and #self.barra_antes > 0 and self.barra_antes or h:_get_assault_strings())
	end
end
-- Legenda embaixo, no centro: nome na cor do lider e a frase em branco
function M:legenda(nome, k, txt, dura)
	nome, txt = self:tr(nome), self:tr(txt)
	self:tira_legenda()
	local hud = managers.hud and managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
	if not self.cfg.avisos or not hud or not alive(hud.panel) then return end
	local W, H = hud.panel:w(), hud.panel:h()
	local p = hud.panel:panel({ name = "iat_legenda", w = W, h = 30, y = H * 0.74, layer = 20 })
	local fundo = p:rect({ color = Color.black, alpha = 0.45, h = 28, layer = 0 })
	local f, tam = tweak_data.menu.pd2_medium_font, 20
	local a = p:text({ text = nome .. ":", font = f, font_size = tam, color = k, layer = 1, y = 3 })
	local b = p:text({ text = txt, font = f, font_size = tam, color = Color.white, layer = 1, y = 3 })
	local _, _, wa = a:text_rect()
	local _, _, wb = b:text_rect()
	a:set_w(wa + 4) b:set_w(wb + 4)
	local x = (W - wa - wb - 10) / 2
	a:set_x(x) b:set_x(x + wa + 8)
	fundo:set_x(x - 10) fundo:set_w(wa + wb + 30)
	self.leg, self.leg_t = p, self:agora() + dura
end
function M:tira_legenda() if self.leg and alive(self.leg) then self.leg:parent():remove(self.leg) end self.leg = nil end
-- esq = dono da frase; "central:turno" = a central falando do lider do turno
function M:esq_fala(esq, qual)
	local de = tostring(esq):match("^central:(%w+)$")
	if tostring(qual):find("^caiu_") and Retold and Retold.seq and Retold.seq.fez then Retold.seq:fez("lider", de) end -- premio pelo lider: chega em todos os PCs junto com a fala
	local E = self.ESQ[de or esq]
	local txt = E and (de and CENTRAL[qual] or (self.FALAS_ESQ[esq] or {})[qual])
	if not txt then return end
	local dura = 4.5
	if self.cfg.voz and XAudio and XAudio.Buffer and blt and blt.xaudio then
		local f = self.pasta .. "voz/" .. (de and qual or esq .. "_" .. qual) .. ".ogg"
		if Retold and Retold.pt and not Retold:pt() then local en = f:gsub("%.ogg$", "_en.ogg") if io.file_is_readable(en) then f = en end end -- fala que diz um nome traduzido
		if io.file_is_readable(f) then
			if not self.voz_pronta then blt.xaudio.setup() self.voz_pronta = true end
			local b = XAudio.Buffer:new(f)
			XAudio.UnitSource:new(XAudio.PLAYER, b):set_volume(0.85)
			dura = math.max(4, b:get_length() + 1)
			local V, t = self.voz_e or {}, self:agora() -- a central espera a vez dela
			self.voz_e = V
			V.t, V.livre, V.folga = t, t + b:get_length() + 0.5, math.max(V.folga or 0, t + 20)
		end
	end
	self:legenda(de and "Central" or E.lider, de and Color(1, 0.75, 0.75, 0.75) or E.cor, txt, dura)
	self:conta("esq_falas")
end

-- ---------- REDE: so para quem confirmou ter a arte ----------
local CANAL = "iat_esq"
local function sessao() local n = managers.network return n and n.session and n:session() or nil end
local function pares(self)
	local r, s = {}, NetworkHelper and not (Global.game_settings and Global.game_settings.single_player) and sessao()
	if s then for id, p in pairs(s:peers()) do local c = self.prontos and self.prontos[id] if c and c.p == p and c.tem.esq then r[id] = p end end end
	return r
end
function M:esq_manda(txt, so) for id in pairs(so or pares(self)) do NetworkHelper:SendToPeer(id, CANAL, txt) end end
local function ficha_rede(x) return "V;" .. table.concat({ x.id, x.esq, x.corpo, x.papel, math.floor(x.vida) }, ":") end
function M:esq_atrasados() -- quem entrou no meio recebe tudo de uma vez
	self.esq_sabe = self.esq_sabe or {}
	for id, p in pairs(pares(self)) do
		if self.esq_sabe[id] ~= p then
			self.esq_sabe[id] = p
			local A, um = self.E and self.E.at, { [id] = p }
			if A then
				self:esq_manda("C;" .. A.esq, um)
				if A.anunciou and not A.caiu then self:esq_manda("B;" .. A.esq, um) end
				for _, x in pairs(A.u) do if x.id and vivo(x.u) then self:esq_manda(ficha_rede(x), um) end end
			end
		end
	end
end
function M:esq_recebe(txt, id)
	local s = sessao()
	if servidor() or not s or not s:server_peer() or s:server_peer():id() ~= id or not self.cfg.ligado or not self.cfg.lideres then return end
	local k, r = tostring(txt):match("^(%u);(.*)$")
	if k == "C" and self.ESQ[r] then self:esq_carrega(r)
	elseif k == "B" then self:barra(self.ESQ[r] and r or nil)
	elseif k == "N" then local v, n = r:match("^(%d+);(%d+)$") if v and self.faixa_recebe then self:faixa_recebe(v, n) end
	elseif k == "F" then local e, q = r:match("^([%w:]+);([%w_]+)$") if e then self:esq_fala(e, q) end
	elseif k == "V" then
		local uid, e, c, p, v = r:match("^(%d+):(%l+):(%l+):(%l+):(%d+)$")
		if uid and self.ESQ[e] and CORPO[c] and self.ESQ[e].vida[p] then
			self.esq_cartas = self.esq_cartas or {}
			self.esq_cartas[tonumber(uid)] = { e, c, p, lim(1, tonumber(v), 6000), self:agora() }
			self:esq_carrega(e)
		end
	end
end
function M:esq_entrega(t) -- cliente: a carta pode chegar antes do policial
	if not self.esq_cartas or not next(self.esq_cartas) then return end
	for _, d in pairs(managers.enemy:all_enemies()) do
		local c = alive(d.unit) and self.esq_cartas[d.unit:id()]
		if c then self.esq_cartas[d.unit:id()] = nil if vivo(d.unit) then self:esq_veste(d.unit, c[1], c[2], c[3], c[4]) end end
	end
	for k, c in pairs(self.esq_cartas) do if t - c[5] > 20 or t < c[5] then self.esq_cartas[k] = nil end end
end
function M:esq_diz(esq, qual) self:esq_fala(esq, qual) self:esq_manda("F;" .. esq .. ";" .. qual) end
function M:esq_acende(esq) self:barra(esq) self:esq_manda("B;" .. (esq or "0")) end

-- ---------- ESCOLHA: o que a policia viu decide quem vem ----------
local function humanos(gs) return gs._player_criminals or {} end
function M:esq_olha(gs, t) -- uma vez por segundo, durante o assalto
	local E = self.E
	E.st = E.st or {}
	for k, c in pairs(humanos(gs)) do
		local s = c.status
		if s ~= E.st[k] then
			E.st[k] = s
			if s == "disabled" or s == "dead" and self:no_chao(c.unit) then E.quedas[#E.quedas + 1] = t if E.at then E.at.quedas = E.at.quedas + 1 end end
		end
	end
	while E.quedas[1] and (t - E.quedas[1] > 240 or t < E.quedas[1]) do table.remove(E.quedas, 1) end
	local A = gs._task_data and gs._task_data.assault
	if not A or not A.active then return end
	local P = {}
	for _, c in pairs(gs._criminals or {}) do if alive(c.unit) and not c.is_deployable and c.status ~= "dead" then P[#P + 1] = c.m_pos end end
	local longe = 0
	for i, p in ipairs(P) do
		local m
		for j, q in ipairs(P) do if i ~= j then local d = mvector3.distance(p, q) if not m or d < m then m = d end end end
		if m and m > 1500 then longe = 1 end
	end
	E.sep = E.sep + (longe - E.sep) / 45
	self:esq_mantem(gs, t)
end
-- ESCOLHA PELA GAMEPLAY (1.6). Pergunta de cada um: o que mais incomoda QUEM JOGA ASSIM? Conta a arma que ele usa de verdade, se ela atravessa escudo, a cadencia, a distancia e o estilo; o lugar so desempata.
function M:esq_jogador(k)
	local p = { estilo = (self:estilo(k)), furo = self:furo(k), alc = self:usa_arma(k) }
	local f = self.FI and self.FI[k] or {}
	p.parado = p.estilo == "cauteloso" or f.para_t and self:agora() - f.para_t > 40 or false
	if not self:outro(k) then
		local l = self:armas_vistas()
		if l[1] then p.cls, p.lenta = l[1].cls, self:lenta(l[1]) end
	end
	return p
end
-- Cada esquadrao tem os SEUS motivos e todos partem de zero. Calibrado em 2.106 partidas simuladas e nas partidas gravadas: no total, cada um sai entre 14% e 27% das vezes,
-- e cada jeito tem o seu favorito. Antes o Turno so entrava do 2o assalto em diante e sem quedas: a chance de ser o primeiro era zero.
function M:esq_gosto(p) -- pontos de cada esquadrao contra este jogador
	local r = { fornalha = 0, muralha = 0, matilha = 0, mira = 0, turno = 0 }
	local function x(e, v) r[e] = r[e] + v end
	-- jeito
	if p.parado then x("fornalha", 2.6) x("turno", 0.8) x("mira", 0.4) -- nao sai do lugar: queimar a sala, ou cegar e entrar
	elseif p.estilo == "agressivo" then x("muralha", 1.1) x("turno", 1) x("fornalha", 0.4) -- avanca: da de cara com a parede, ou entra cego na sala deles
	else x("turno", 1.1) x("muralha", 0.2) end -- equilibrado, sem brecha obvia: cegam para criar uma
	-- escudo
	if p.furo == "principal" then x("matilha", 0.8) x("turno", 0.6) elseif p.furo == "secundaria" then x("muralha", 1) elseif p.cls then x("muralha", 1.4) end
	-- arma
	if p.lenta then x("matilha", 2.2) x("turno", 1.1) x("muralha", -0.5) -- tiro a tiro: cercar, ou tirar a visao de quem depende da mira
	elseif p.cls == "fuzil" then x("turno", 0.6) x("fornalha", 0.4)
	elseif p.cls == "pesada" then x("turno", 0.8) x("mira", 0.8) x("muralha", 0.6) x("matilha", -1.2)
	elseif p.cls == "curta" then x("mira", 0.8) x("fornalha", 0.7) x("turno", 0.5) end
	if p.cls == "doze" then x("mira", 1.6) x("matilha", -1.5) x("fornalha", -0.4) elseif p.cls == "sniper" then x("mira", -1.2) elseif p.cls == "explosiva" then x("mira", 1.2) x("turno", 0.8) x("muralha", -1.5) end
	if p.alc == "perto" then x("mira", 0.8) x("fornalha", 0.4) elseif p.alc == "longe" then x("matilha", 1.2) x("turno", 0.8) x("fornalha", -0.6) end
	local S = self.C and self.C.sabe or {}
	if S.esquiva or S.colete then x("matilha", 0.6) end -- muita bala fraca: nao deixa o colete voltar e gasta a esquiva
	return r
end
-- COMO VOCES ESTAO SE MANTENDO, de -1 (apanhando) a 1 (dominando). Queda NAO conta: e imprudencia, nao dificuldade.
-- Area assegurada: de 24 pontos em volta de cada um (6, 12 e 20 m), quantos nao tem policial a menos de 7 m. Dano: o que voce perdeu no ultimo minuto, em "vidas inteiras" (colete + vida).
-- Neutro medido nas partidas gravadas: 62% da area e 1,8 por minuto.
local PONTOS = {}
for _, r in ipairs({ 600, 1200, 2000 }) do for a = 0, 315, 45 do PONTOS[#PONTOS + 1] = { r * math.cos(a), r * math.sin(a) } end end
function M:sofreu(v) local E = self.E if not E or v <= 0 then return end E.perda = E.perda or {} E.perda[#E.perda + 1] = { t = self:agora(), v = v } end
function M:esq_mantem(gs, t)
	local E, soma, n = self.E, 0, 0
	for _, c in pairs(humanos(gs)) do
		if alive(c.unit) and not c.status then
			local p, C = c.m_pos, {}
			for _, x in pairs(gs._police) do if x.m_pos and math.abs(x.m_pos.z - p.z) < 300 and math.abs(x.m_pos.x - p.x) < 2700 and math.abs(x.m_pos.y - p.y) < 2700 then C[#C + 1] = x.m_pos end end
			local livre = 0
			for _, d in ipairs(PONTOS) do
				local ok = true
				for _, q in ipairs(C) do local a, b = p.x + d[1] - q.x, p.y + d[2] - q.y if a * a + b * b < 490000 then ok = false break end end
				if ok then livre = livre + 1 end
			end
			soma, n = soma + livre / #PONTOS, n + 1
		end
	end
	if n > 0 then E.area = E.area and E.area + (soma / n - E.area) / 45 or soma / n end
	local l, s = E.perda or {}, 0
	while l[1] and (t - l[1].t > 60 or t < l[1].t) do table.remove(l, 1) end
	for _, x in ipairs(l) do s = s + x.v end
	local u = managers.player and managers.player:player_unit()
	local cd = u and alive(u) and u:character_damage()
	local cheio = cd and cd._max_armor and cd._max_health and cd:_max_armor() + cd:_max_health() or 37
	E.dano_min = s / math.max(5, cheio)
	E.mantem = lim(-1, 0.6 * lim(-1, ((E.area or 0.62) - 0.62) / 0.15, 1) - 0.6 * lim(-1, (E.dano_min - 1.8) / 1.2, 1), 1)
end
function M:esq_notas(gs, n, t)
	local E, p, tot, veto = self.E, { fornalha = 0, muralha = 0, matilha = 0, mira = 0, turno = 0 }, 0, 0
	for k in pairs(humanos(gs)) do
		local j = self:esq_jogador(k)
		tot = tot + 1
		if j.furo == "principal" then veto = veto + 1 end
		for e, v in pairs(self:esq_gosto(j)) do p[e] = p[e] + v end
	end
	for e, v in pairs(p) do p[e] = v / math.max(1, tot) end
	local lugar = self:lugar(gs)
	p.matilha = p.matilha + 0.5 + 3 * E.sep
	p.muralha = p.muralha + (E.sep < 0.2 and 0.3 or 0) + (lugar == "aberto" and -1.5 or 0.3)
	p.fornalha = p.fornalha + (lugar == "sala" and 1.2 or lugar == "aberto" and -1.2 or 0.4)
	p.mira = p.mira + (lugar == "aberto" and 1.6 or lugar == "sala" and -1 or 0.3)
	p.turno = p.turno + (lugar == "sala" and 0.8 or 0) + (E.mantem and (E.mantem > 0 and 1 or 0.8) * E.mantem or 0) -- segurando bem a area: vem a elite
	for k in pairs(p) do p[k] = p[k] + 0.8 * (E.nov[k] or 0) end -- quem ficou de fora ganha a cada vez
	if tot > 0 and veto / tot >= 0.5 then p.muralha = -99 end -- metade do time ou mais atravessa escudo com a arma principal
	if E.ant then p[E.ant] = -99 end
	return p
end
function M:esq_escolhe(gs, n, t)
	local p, l = self:esq_notas(gs, n, t), {}
	for _, k in ipairs(ORDEM) do if p[k] > -50 then l[#l + 1] = k end end
	table.sort(l, function(a, b) return p[a] > p[b] end)
	-- o mais indicado vem quase sempre, mas nao toda vez: cada ponto a menos corta a chance pela metade. Mais de 3 pontos atras, nao vem
	local s, w = 0, {}
	for i, k in ipairs(l) do local d = p[l[1]] - p[k] w[i] = d <= 3 and 0.5 ^ d or 0 s = s + w[i] end
	local x = math.random() * s
	for i, k in ipairs(l) do x = x - w[i] if x <= 0 then return k, p end end
	return l[1], p
end
local function dificil() local ok, d = pcall(function() return tweak_data:difficulty_to_index(Global.game_settings.difficulty) end) return ok and d and d >= 6 end
function M:esq_hora(gs, T, t)
	local E = self.E
	if not dificil() or gs._hunt_mode or gs._phalanx_spawn_group or managers.skirmish and managers.skirmish:is_skirmish() then return false end
	local seq_ = Retold and Retold.seq
	local ff = seq_ and seq_.folga and seq_:folga() or 1 -- Crime Spree: do heist 7 em diante, menos folga
	if t - (E.ini or t) < PRIMEIRO * ff or E.fim_t and t - E.fim_t < FOLGA * ff * (self:reforco("descanso") and 0.5 or 1) * (1 - 0.3 * (E.mantem or 0)) then return false end -- como o diretor do Left 4 Dead: muda a FREQUENCIA, nunca a forca. Dominando, 230 s; apanhando, 430 s
	if (E.dano_min or 0) > 2.8 then self:conta("esq_piedade") return false end -- quase 3 vidas inteiras no ultimo minuto (os 10% piores momentos gravados): espera
	if T.phase == "sustain" and T.phase_end_t and T.phase_end_t - t < 45 then return false end -- nao comeca com o assalto acabando
	local preso = managers.trade and managers.trade._criminals_to_respawn and #managers.trade._criminals_to_respawn > 0
	for _, c in pairs(humanos(gs)) do if c.status == "dead" and not self:no_chao(c.unit) then preso = true end end
	if preso then self:conta("esq_piedade") return false end -- alguem preso: espera ele voltar
	return math.random() < SORTE
end
-- HEIST DO CHEFE (Crime Spree, 1.7): o esquadrao que a pessoa escolheu no mapa vem com certeza, somado a policia de sempre. Vale tambem no heist 5, que e Overkill.
-- Nao usa a sorte nem a piedade; so espera se alguem esta preso ou se o assalto ja esta acabando.
local function seq() return Retold and Retold.seq and Retold.seq.chefe_agora and Retold.seq or nil end
function M:esq_chefe() local s = seq() return s and s:chefe_agora() end
function M:esq_hora_chefe(gs, T, t)
	if gs._hunt_mode or gs._phalanx_spawn_group or t - (self.E.ini or t) < 75 then return false end
	if T.phase == "sustain" and T.phase_end_t and T.phase_end_t - t < 40 then return false end
	return not (managers.trade and managers.trade._criminals_to_respawn and #managers.trade._criminals_to_respawn > 0)
end
function M:esq_corpos(esq)
	for _, g in ipairs(self.ESQ[esq].grupos) do for _, x in ipairs(g) do if not self:pool_seguro("c" .. x[1]) then return false end end end
	return true
end
-- Plano da volta do Turno: feito do que ele viu na primeira luta e do que a policia aprendeu na partida
function M:esq_aprendeu(gs)
	local p = { flanco = 1, gas = 0, escudo = 0, cerco = 0 }
	for k in pairs(humanos(gs)) do
		local f = self.FI and self.FI[k] or {}
		if f.estilo == "cauteloso" or f.para_t and self:agora() - f.para_t > 30 then p.gas = p.gas + 1.6 end
		if f.estilo == "agressivo" then p.cerco = p.cerco + 1.6 end
	end
	if (self.C and self.C.dist or 0) > 14 then p.escudo = p.escudo + 2 end
	for k in pairs(humanos(gs)) do if self:furo(k) == "principal" then p.escudo = -1 end end
	local m = self:melhor_tatica()
	if m == "finta" or m == "dupla" then p.flanco = p.flanco + 0.8 elseif m == "selar" or m == "ancora" then p.escudo = p.escudo + 0.8 end
	if not self:pool_seguro("gas") or not self:ativo("gas") then p.gas = -1 end
	local melhor
	for _, k in ipairs({ "flanco", "gas", "escudo", "cerco" }) do if not melhor or p[k] > p[melhor] then melhor = k end end
	return melhor, p
end

-- ---------- CHEGADA ----------
function M:esq_categorias(gs)
	local G = gs._groupai_tweak_data
	local U = G.unit_categories
	if U.iat_leve then return end
	local function acesso(...) for _, k in ipairs({ ... }) do if U[k] then return U[k].access end end end
	local ac = { leve = acesso("CS_swat_MP5", "FBI_swat_M4"), pesado = acesso("CS_heavy_M4", "FBI_heavy_G36"), escudo = acesso("CS_shield", "FBI_shield"), tanque = acesso("FBI_tank") }
	for k, u in pairs(CORPO) do
		local l = { Idstring(u) }
		U["iat_" .. k] = { access = ac[k] or ac.leve, unit_types = setmetatable({}, { __index = function() return l end }) }
	end
end
function M:esq_comeca(gs, esq, n, t, volta)
	local E, Q = self.E, self.ESQ[esq]
	self:esq_categorias(gs)
	local s = seq()
	local f = lim(1, (E.dps or DPS_MEIO) / DPS_MEIO, 1.6) * (E.vigor or 1) * (s and s:vigor(E.chefe == esq) or 1) -- so aumenta: na Scarface, com 34 a 71 de dano por segundo, a conta antiga tirava ate 25% da vida deles
	E.vigor = nil
	local modelo, gr, tot = Q.grupos, {}, 0
	for i, g in ipairs(modelo) do
		local G, ne = {}, 0
		for _, x in ipairs(g) do
			local corpo, papel, q = x[1], x[2], x[3]
			if volta and volta.plano == "escudo" and papel == "tropa" and ne < 2 and self:pool_seguro("cescudo") then corpo = "escudo" ne = ne + q end
			G[#G + 1] = { corpo, papel, q } tot = tot + q
		end
		gr[i] = G
	end
	E.at = { esq = esq, n = n, t = t, f = f, pend = gr, u = {}, g = {}, falta = tot, tot = tot, mortos = 0, quedas = 0, volta = volta, prox = t }
	E.ant = esq
	for _, k in ipairs(ORDEM) do E.nov[k] = k == esq and 0 or (E.nov[k] or 0) + 1 end
	self:esq_carrega(esq)
	self:esq_manda("C;" .. esq)
	self:conta("esq_" .. esq .. (volta and "_volta" or ""))
	anota({ ev = "vem", esq = esq, n = n, f = f, volta = volta and volta.plano or nil, dps = E.dps })
end
-- Todos pela MESMA porta, longe de jogadores e bots e fora da vista. Na Scarface, um terco da Matilha nasceu a 2 m e a Muralha em portas opostas.
function M:esq_porta(gs, A, serve, task)
	local gente, cabecas = {}, {}
	for _, c in pairs(gs._criminals or {}) do if alive(c.unit) and not c.is_deployable and c.status ~= "dead" then gente[#gente + 1] = c.m_pos cabecas[#cabecas + 1] = c.unit:movement():m_head_pos() end end
	local alvo = task.target_areas[1]
	local function perto(sg) local m = math.huge for _, p in ipairs(gente) do m = math.min(m, mvector3.distance(p, sg.pos)) end return m end
	local function visto(sg)
		for _, h in ipairs(cabecas) do if not World:raycast("ray", h, sg.pos + math.UP * 120, "slot_mask", managers.slot:get_mask("world_geometry"), "report") then return true end end
		return false
	end
	if A.porta and serve(A.porta) and perto(A.porta) > SEM_VER then return A.porta end
	local boa, nota, longe, d = nil, nil, nil, nil
	for _, a in pairs(gs._area_data or {}) do for _, sg in ipairs(a.spawn_groups or {}) do
		if serve(sg) then
			local p = perto(sg)
			if not d or p > d then longe, d = sg, p end
			if p >= LONGE and not visto(sg) then
				local c = managers.navigation:search_coarse({ id = "iat_porta", from_seg = sg.nav_seg, to_seg = alvo.pos_nav_seg, access_pos = "swat" })
				local m = c and 0
				if c then local u = sg.pos for i = 2, #c do local q = c[i][2] or u m = m + mvector3.distance(u, q) u = q end end
				-- perto da ultima porta usada vale mais: o esquadrao continua junto
				if m and m >= CAMINHO then
					local n = m + 3000 / #sg.spawn_pts + (A.porta and mvector3.distance(A.porta.pos, sg.pos) * 3 or 0)
					if not nota or n < nota then boa, nota = sg, n end
				end
			end
		end
	end end
	boa = boa or A.tent > 12 and d and d > SEM_VER and longe or A.tent > 22 and longe or nil
	if boa then A.porta = boa end
	return boa
end
function M:esq_nasce_grupo(gs, t)
	local A = self.E.at
	local Q, G, task = self.ESQ[A.esq], A.pend[1], gs._task_data.assault
	if not G or t < A.prox or not task.target_areas or not task.target_areas[1] then return end
	A.prox = t + 1
	A.tent = (A.tent or 0) + 1
	local U = gs._groupai_tweak_data.unit_categories
	local usados = A.portas or {}
	A.portas = usados
	local function serve(sg)
		for _, x in ipairs(G) do
			local ok = false
			for _, sp in ipairs(sg.spawn_pts) do if (not sp.mission_element or sp.mission_element:enabled()) and (sp.accessibility == "any" or U["iat_" .. x[1]].access[sp.accessibility]) and (not sp.amount or sp.amount > 0) then ok = true break end end
			if not ok then return false end -- sem isto o jogo pula em silencio quem nao cabe na porta
		end
		return true
	end
	local sg = self:esq_porta(gs, A, serve, task)
	if not sg then
		if A.tent > 30 then for _, x in ipairs(G) do A.falta = A.falta - x[3] A.tot = A.tot - x[3] end table.remove(A.pend, 1) A.tent = 0 self:conta("esq_sem_porta") end
		return
	end
	usados[sg] = true
	A.tent = 0
	local id = "iat_e_" .. A.esq .. "_" .. (#Q.grupos - #A.pend + 1)
	local desc, tot, papeis = { spawn = {} }, 0, {}
	for i, x in ipairs(G) do
		local cat = "iat_" .. x[1]
		local e
		for _, y in ipairs(desc.spawn) do if y.unit == cat then e = y end end
		if e then e.amount_min, e.amount_max = e.amount_min + x[3], e.amount_max + x[3] else desc.spawn[#desc.spawn + 1] = { unit = cat, freq = 1, amount_min = x[3], amount_max = x[3], rank = 3, tactics = x[1] ~= "escudo" and Q.atras or x[1] == "escudo" and { "shield", "ranged_fire", "provide_coverfire" } or Q.tatica } end
		for _ = 1, x[3] do papeis[#papeis + 1] = { x[1], x[2] } end
		tot = tot + x[3]
	end
	desc.amount = { tot, tot }
	gs._groupai_tweak_data.enemy_spawn_groups[id] = desc
	self.esq_meu = true
	local ok, g = pcall(gs._spawn_in_group, gs, sg, id, { attitude = "avoid", pose = "crouch", stance = "hos", type = "assault_area", area = sg.area, coarse_path = { { sg.area.pos_nav_seg, sg.area.pos } } }, task)
	self.esq_meu = nil
	if not ok then error(g, 0) end
	if type(g) ~= "table" then return end
	g.type = "tac_swat_rifle_flank" -- o resto do jogo precisa de um tipo que ele conheca
	g.iat_esq, g.iat_papeis, g.iat_time = A.esq, papeis, #Q.grupos - #A.pend + 1
	g.iat_cerebro, g.iat_fixo = true, true -- o cerebro.lua manda neles; ondas, agua e invasao comuns nao mexem
	table.remove(A.pend, 1)
	A.g[#A.g + 1] = g
	A.t0 = A.t0 or t
end
-- A barra e a voz so entram com o esquadrao ja reunido: quando voce ouve, eles vem juntos
function M:esq_anuncia()
	local A = self.E and self.E.at
	if not A or A.anunciou then return end
	A.anunciou = self:agora()
	self:esq_acende(A.esq)
	self:esq_diz(A.esq, A.volta and "volta_" .. A.volta.plano or "chegada_" .. math.random(2))
end
-- Enquanto o esquadrao entra, os grupos comuns esperam a vaga: o total continua no teto de sempre
function M:esq_reserva(gs, sg, obj)
	local A = self.E and self.E.at
	if self.esq_meu or not A or A.caiu or A.falta <= 0 or not obj or obj.type ~= "assault_area" then return false end
	if (gs._police_force or 0) + A.falta < 46 then return false end -- conta quem ainda vai nascer
	sg.delay_t = gs._t + 1
	return true
end
-- O policial acabou de ser criado e ainda nao tem arma: ganha papel, e o escudeiro ganha o escudo do Winters
function M:esq_nasce(base)
	local g = self.nasce_g
	if base.iat_papel or not g or not g.iat_esq or not g.iat_papeis then return end
	local nome = base._unit:name()
	for i, x in ipairs(g.iat_papeis) do
		if nome == Idstring(CORPO[x[1]]) then
			table.remove(g.iat_papeis, i)
			base.iat_esq, base.iat_papel, base.iat_corpo, base.iat_time = g.iat_esq, x[2], x[1], g.iat_time
			if x[1] == "escudo" and g.iat_esq == "muralha" and self:pool_seguro("escudo") and base._unit:inventory() then base._unit:inventory()._shield_unit_name = ESCUDO end
			local A = self.E and self.E.at
			if A then A.novos = A.novos or {} A.novos[#A.novos + 1] = base._unit end
			return
		end
	end
end
function M:esq_arma(base, g)
	local Q, pp = self.ESQ[g.iat_esq], base.iat_papel or "tropa"
	local l = pp == "tropa" and Q.arma_time and Q.arma_time[base.iat_time or 0] or Q.arma[pp]
	if not l then return end
	local ini, A = 1, self.E and self.E.at
	if A and Q.alterna and Q.alterna[pp] then A.alt = A.alt or {} A.alt[pp] = (A.alt[pp] or 0) + 1 ini = (A.alt[pp] - 1) % #l + 1 end -- um de cada, em ordem
	for i = 0, #l - 1 do
		local k = l[(ini + i - 1) % #l + 1]
		if k == "padrao" then return end
		if self:pode_arma(k, base._tweak_table) then if k == "fogo" then self.azul_t = self:agora() self:conta("dozer_azul") end self:conta("arma_" .. k) return k end
	end
end
function M:esq_batiza() -- vida e roupa, assim que o corpo esta pronto
	local A = self.E.at
	for _, u in ipairs(A.novos or {}) do
		if vivo(u) then
			local b = u:base()
			local vida = self.ESQ[b.iat_esq].vida[b.iat_papel] or self.ESQ.muralha.vida.escudo * 0.6
			if b.iat_corpo == "escudo" and b.iat_esq == "turno" then vida = 190 end
			vida = vida * A.f
			local x = { u = u, id = u:id(), esq = b.iat_esq, corpo = b.iat_corpo, papel = b.iat_papel, vida = vida, time = b.iat_time, arma = b.iat_arma }
			A.u[u:key()] = x
			A.houve = A.houve or {} A.houve[x.time or 1] = true
			A.falta = A.falta - 1
			if x.papel == "lider" then A.lider = u end
			self:esq_veste(u, x.esq, x.corpo, x.papel, vida)
			self:esq_manda(ficha_rede(x))
		else A.falta = A.falta - 1 end
	end
	A.novos = nil
end

-- ---------- LUTA ----------
local function alvo(self, gs, esq)
	local l = self:onde_viram(gs)
	local a = l[1]
	if esq == "matilha" then for _, x in ipairs(l) do if self:sozinho(x.k) then a = x break end end end
	local seg = a and (a.seg or a.area and a.area.pos_nav_seg)
	return a, seg and gs._nav_seg_to_area_map[seg]
end
function M:esq_fumaca(gs, de)
	local a = self:onde_viram(gs)[1]
	if a and de and gs.detonate_smoke_grenade then gs:detonate_smoke_grenade(mvector3.copy(de), mvector3.copy(a.pos), tweak_data.group_ai.smoke_grenade_lifetime or 7.5, false) end
end
local function gas_volta(self, gs, t)
	local A = self.E.at
	local a = alvo(self, gs, A.esq)
	if A.gas_cai then
		if t < A.gas_cai.t then return end
		local x = A.gas_cai
		A.gas_cai = nil
		local r = World:raycast("ray", x.p + math.UP * 100, x.p - math.UP * 400, "slot_mask", managers.slot:get_mask("world_geometry"))
		if r then gs:detonate_cs_grenade(mvector3.copy(r.position), x.de, 8, false) self:conta("gas") end
		return
	end
	if t < (A.gas_t or 0) or not a or (A.gas_n or 0) >= 3 or not self:pool_seguro("gas") or gs:is_cs_grenade_active() or self:indefeso(a.k) or not vivo(A.lider) then return end
	A.gas_t, A.gas_n = t + 30, (A.gas_n or 0) + 1
	A.gas_cai = { t = t + 2, p = mvector3.copy(a.pos), de = mvector3.copy(A.lider:movement():m_pos()) }
	self:radio("GAS lancado. Segurem as saidas e aguardem", "gas")
end
function M:esq_luta(gs, t)
	local A = self.E.at
	self:cerebro(gs, t)
	if A.cer and A.volta and A.volta.plano == "gas" and A.anunciou and t - A.anunciou > 8 then gas_volta(self, gs, t) end
end
-- Para marcha() em ideias.lua: hora marcada do esquadrao, e a Mira Fria que nao entra
function M:esq_marcha(g, t)
	if g.iat_refaz then
		if t < g.iat_refaz then return "espera" end
		if t - g.iat_refaz < 15 then return "final" end
		g.iat_refaz = nil
	end
end

-- ---------- FIM: lider caiu, sobraram poucos ou todos mortos ----------
local function encerra(self, como, t)
	local E = self.E
	local A = E.at
	self:cer_solta(A)
	if not A.caiu and self.esq_barra then self:esq_acende(nil) end
	local dura = t - (A.t0 or t)
	if dura < 30 and A.t0 then E.vigor = 1.2 end
	E.sobra, E.fim_t = {}, t
	for _, x in pairs(A.u) do if vivo(x.u) then E.sobra[#E.sobra + 1] = x.u end end
	for _, g in ipairs(A.g) do g.iat_papeis = nil g.iat_esq = nil end -- quem ainda ia nascer vem como policial comum
	if A.chefe and como ~= "lider" and como ~= "mortos" and seq() then seq():chefe_veio(false) end -- o assalto acabou e o lider escapou: ele volta
	anota({ ev = "fim", esq = A.esq, como = como, dura = dura, mortos = A.mortos, tot = A.tot, quedas = A.quedas })
	E.at = nil
end
-- Quem sobrou do esquadrao mais os policiais que ficaram sozinhos viram grupos novos, e todos entram juntos quando o respiro acaba
function M:esq_reagrupa(gs, t)
	local A, l = self.E.at, {}
	self:cer_solta(A)
	local time_ = nil
	for _, g in pairs(gs._groups) do
		local o = g.objective
		local meu = g.iat_esq == A.esq
		if g.has_spawned and o and o.type == "assault_area" and (meu or (g.size or 0) == 1) and (g.size or 0) > 0 then
			for k, c in pairs(g.units) do
				local tw = alive(c.unit) and c.unit:base()._tweak_table or ""
				if vivo(c.unit) and not tw:find("phalanx") and not tw:find("tank") and tw ~= "sniper" then l[#l + 1] = { k = k, g = g, p = c.m_pos } time_ = time_ or g.team end
			end
		end
	end
	self:conta("esq_reagrupou", #l)
	time_ = time_ or gs._teams and gs._teams[tweak_data.levels:get_default_team_ID("combatant")]
	if #l < 2 or not time_ then return 0 end -- policial sem time fecha o jogo no primeiro tiro que leva
	local m = Vector3()
	for _, x in ipairs(l) do mvector3.add(m, x.p) end
	mvector3.multiply(m, 1 / #l)
	table.sort(l, function(a, b) return mvector3.distance(a.p, m) < mvector3.distance(b.p, m) end)
	local area
	for _, x in ipairs(l) do local a = x.g.objective.area if a and not next(a.criminal.units) and gs:is_area_safe(a) then area = a break end end
	local fim, n, novo = t + 8, 0, nil
	for i, x in ipairs(l) do
		if (i - 1) % 5 == 0 and #l - i >= 1 or not novo then
			novo = gs:_create_group({ size = math.min(5, #l - i + 1), type = "tac_swat_rifle_flank" })
			novo.team, novo.iat_refaz, novo.iat_novo = time_, fim, true
			novo.objective = x.g.objective
			n = n + 1
			novo.iat_primeiro = x
		end
		x.g.iat_papeis = nil
		gs:_remove_group_member(x.g, x.k)
		if x.g.units then x.g.units[x.k] = nil end
		gs:_add_group_member(novo, x.k)
		novo.has_spawned = true
		x.novo = novo
	end
	local feito = {}
	for _, x in ipairs(l) do
		local g = x.novo
		if not feito[g] then
			feito[g] = true
			g.iat_primeiro = nil
			local a = area or g.objective.area
			gs:_set_objective_to_enemy_group(g, { attitude = "avoid", pose = "crouch", stance = "hos", type = "assault_area", area = a, iat_fixo = true, coarse_path = { { a.pos_nav_seg, mvector3.copy(a.pos) } } })
		end
	end
	-- dozer que sobrou nao fica sozinho: entra no grupo novo mais perto, e volta a ter escolta
	for k, x in pairs(A.u) do
		local c = gs._police[k]
		if x.corpo == "tanque" and vivo(x.u) and c and c.group and (c.group.size or 0) == 1 then
			local m, md
			for _, y in ipairs(l) do local d = mvector3.distance(y.p, c.m_pos) if y.novo.size < 6 and not y.novo.iat_dozer and (not md or d < md) then m, md = y.novo, d end end
			if m then
				local g = c.group
				gs:_remove_group_member(g, k)
				if g.units then g.units[k] = nil end
				gs:_add_group_member(m, k)
				m.iat_dozer = true
			end
		end
	end
	return n
end
function M:esq_morreu(u, quem)
	local A = self.E and self.E.at
	local x = A and A.u[u:key()]
	if not x then return end
	A.u[u:key()] = nil
	A.mortos = A.mortos + 1
	if quem and alive(quem) then A.vinga = { k = quem:key(), t = self:agora() } end -- Mira Fria: a divida e de quem matou
	if x.papel ~= "lider" then return end
	A.caiu = true
	self:conta("esq_lider_caiu")
	if self:ativo("premio") then self.premio_t = self:agora() + 8 self:conta("premio") end
	self:esq_acende(nil)
	self:esq_diz("central:" .. A.esq, "caiu_" .. A.esq)
end
-- Sobraram poucos: cada um entra no grupo comum onde melhor se encaixa (perto e do mesmo oficio). Quem nao achar grupo se junta aos sozinhos.
local function oficio(self, esq, g)
	if esq == "mira" then return self:tema_longe(g) end
	if esq == "matilha" or esq == "turno" then local k = g.iat_ars or g.iat_tema return k == "flanco" or k == "silencio" or k == "entrada" end
	for _, c in pairs(g.units) do
		local tw = alive(c.unit) and c.unit:base()._tweak_table or ""
		if esq == "muralha" and tw == "shield" or esq == "fornalha" and tw:find("tank") then return true end
	end
	return false
end
function M:esq_encaixa(gs, t)
	local A = self.E.at
	self:cer_solta(A)
	local l, sobra, entrou = {}, 0, 0
	for k, x in pairs(A.u) do local c = gs._police[k] if vivo(x.u) and c and c.group then l[#l + 1] = { k = k, c = c } end end
	for _, x in ipairs(l) do
		local melhor, nota
		for _, g in pairs(gs._groups) do
			local o = g.objective
			if g ~= x.c.group and not g.iat_esq and g.has_spawned and o and o.type == "assault_area" and (g.size or 0) > 0 and g.size < 7 and not tostring(g.type):find("halanx") and not tostring(g.type):find("spooc") and g.type ~= "custom" then -- cloaker trabalha sozinho; "custom" obedece a missao, nao ao assalto
				local d
				for _, c in pairs(g.units) do if vivo(c.unit) then local y = mvector3.distance(c.m_pos, x.c.m_pos) if not d or y < d then d = y end end end
				if d and d < 6000 then
					local s = d - (oficio(self, A.esq, g) and 2000 or 0) + math.max(0, g.size - 4) * 400
					if not nota or s < nota then melhor, nota = g, s end
				end
			end
		end
		if melhor then
			local g = x.c.group
			gs:_remove_group_member(g, x.k)
			if g.units then g.units[x.k] = nil end
			gs:_add_group_member(melhor, x.k)
			entrou = entrou + 1
		else sobra = sobra + 1 end
	end
	self:conta("esq_encaixou", entrou)
	anota({ ev = "encaixa", esq = A.esq, n = entrou, sobra = sobra })
	if sobra > 0 then self:esq_reagrupa(gs, t) end
end
local function de_pe(A) local n = 0 for _, x in pairs(A.u) do if vivo(x.u) then n = n + 1 end end return n end
-- Um mini esquadrao inteiro caiu (sem contar o lider, que tem a fala dele): o lider avisa qual foi. Uma vez cada, sem atropelar a fala anterior
function M:esq_times(A, t)
	local F = self.FALAS_ESQ[A.esq]
	if not F or not F.time_1 or #A.pend > 0 or A.falta > 0 or not vivo(A.lider) or t < (A.time_t or 0) then return end
	A.time_caiu = A.time_caiu or {}
	local tem = {}
	for _, x in pairs(A.u) do if x.papel ~= "lider" and vivo(x.u) then tem[x.time or 1] = true end end
	for i = 1, #self.ESQ[A.esq].grupos do
		if not tem[i] and A.houve and A.houve[i] and not A.time_caiu[i] and F["time_" .. i] then
			A.time_caiu[i], A.time_t = true, t + 5
			self:conta("esq_time_caiu")
			return self:esq_diz(A.esq, "time_" .. i)
		end
	end
end
-- Fim sem o lider morto: sobraram poucos, ou o assalto acabou. Ninguem some.
function M:esq_desfaz(gs, t, como)
	local A = self.E.at
	local volta = A.esq == "turno" and not A.volta and vivo(A.lider)
	if volta then
		local plano, p = self:esq_aprendeu(gs)
		self.E.volta = { plano = plano }
		anota({ ev = "volta_marcada", plano = plano, notas = p })
	end
	if vivo(A.lider) and (como == "poucos" or volta) then
		self:esq_diz(A.esq, "poucos_" .. (A.esq == "turno" and A.volta and 3 or math.random(2)))
		if A.esq == "turno" then self:esq_fumaca(gs, A.lider:movement():m_pos()) end
	end
	if como == "poucos" then self:conta("esq_poucos") self:tenta("lideres", self.esq_encaixa, self, gs, t) end
	return encerra(self, como, t)
end

-- ---------- COMANDO: chamado a cada quadro, trabalha 4 vezes por segundo ----------
function M:esq_passo(gs, t)
	if self.ep_t and t >= self.ep_t and t - self.ep_t < 0.25 then return end
	if self.ep_t and t < self.ep_t then self.E, self.esq_barra = nil, nil end
	self.ep_t = t
	if self.leg and t >= (self.leg_t or 0) then self:tira_legenda() end
	self:esq_costura(t)
	if self.nome_na_barra and not self.nome_ok then self:tenta("lideres", self.nome_na_barra, self) end
	if self.assina_passo then self:tenta("lideres", self.assina_passo, self, t) end
	if self.mira_passo then self:tenta("lideres", self.mira_passo, self, t) end
	if not servidor() then return self:esq_entrega(t) end
	if not gs or not gs._groups or not self:ativo("lideres") then return end
	if not self.E then
		Global.iat_esq = Global.iat_esq or { nov = {} }
		local g = Global.iat_esq
		if not next(g.nov) then for _, k in ipairs(ORDEM) do g.nov[k] = math.random() end end
		self.E = { nov = g.nov, quedas = {}, mortes = {}, sep = 0, dano = 0 }
	end
	local E = self.E
	if t >= (E.olho or 0) then E.olho = t + 1 self:esq_olha(gs, t) self:esq_atrasados() end
	while E.mortes[1] and (t - E.mortes[1] > 60 or t < E.mortes[1]) do table.remove(E.mortes, 1) end
	local T = gs._task_data and gs._task_data.assault
	if not T then return end
	local n, fase = gs._assault_number or 0, T.active and T.phase or nil
	if E.fase ~= fase then -- mede o dano do time na sustentacao
		if fase == "sustain" then E.d0, E.dt = E.dano, t elseif E.fase == "sustain" and E.d0 and t - E.dt > 20 then E.dps = (E.dano - E.d0) / (t - E.dt) end
		E.fase = fase
	end
	-- E um evento: um de cada vez, com folga entre um e outro, e pode haver mais de um no mesmo assalto. Heist de 10 min: em geral 1; de 30 min: 3 ou 4.
	for i = #(E.sobra or {}), 1, -1 do if not vivo(E.sobra[i]) then table.remove(E.sobra, i) end end
	if fase and not E.ini then E.ini = t end
	if (fase == "build" or fase == "sustain") and not E.at and #(E.sobra or {}) == 0 and t >= (E.vez or 0) then
		local forca = self.esq_forca -- so a bancada de testes usa
		E.vez = t + PASSO
		local chefe = not forca and self:esq_chefe() or nil
		if forca or chefe and self:esq_hora_chefe(gs, T, t) or not chefe and self:esq_hora(gs, T, t) then -- enquanto o chefe nao veio, nenhum outro esquadrao entra na frente
			local v = not chefe and E.volta or nil
			local esq, notas = forca or chefe or v and "turno", nil
			E.chefe = chefe
			if not esq then esq, notas = self:esq_escolhe(gs, n, t) end
			if notas then local q = {} for k in pairs(humanos(gs)) do q[#q + 1] = self:esq_jogador(k) end anota({ ev = "escolha", esq = esq, notas = notas, joga = q, area = E.area, dano = E.dano_min, mantem = E.mantem }) end
			if esq and self:esq_corpos(esq) then E.volta = nil self:esq_comeca(gs, esq, n, t, forca and self.esq_forca_volta or v) if chefe then E.at.chefe = true seq():chefe_veio(true) end
			elseif esq then self:conta("esq_sem_corpo") end
		end
	end
	local A = E.at
	if not A then return end
	if A.novos then self:esq_batiza() end
	-- a porta do esquadrao solta um a cada 0,9 s por ponto; no ritmo comum, a Muralha levava 45 s para nascer
	if A.porta and A.falta > 0 then for _, sp in ipairs(A.porta.spawn_pts) do if sp.delay_t and sp.delay_t > t + 0.9 then sp.delay_t = t + 0.9 end end end
	if A.caiu then
		if not A.regrupou then A.regrupou = true self:tenta("lideres", de_pe(A) <= POUCOS and self.esq_encaixa or self.esq_reagrupa, self, gs, t) end
		return encerra(self, "lider", t)
	end
	if not fase or fase == "fade" then return self:esq_desfaz(gs, t, "acabou") end
	if fase == "sustain" or t - A.t > 15 then self:esq_nasce_grupo(gs, t) end
	if not A.t0 then return end
	local nv = 0
	for k, x in pairs(A.u) do if vivo(x.u) then nv = nv + 1 else A.u[k] = nil end end
	if #A.pend == 0 and A.falta <= 0 and nv == 0 then return encerra(self, "mortos", t) end
	if #A.pend == 0 and A.falta <= 0 and nv <= POUCOS then return self:esq_desfaz(gs, t, "poucos") end
	self:esq_times(A, t)
	self:esq_luta(gs, t)
end
if NetworkHelper then NetworkHelper:AddReceiveHook(CANAL, "IATatica_esq", function(d, id) M:tenta("lideres", M.esq_recebe, M, d, id) end) end
