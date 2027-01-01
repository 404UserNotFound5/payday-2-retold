-- SEGUNDO JOGADOR NA MESMA MAQUINA (1.13, pedido do usuario em 31/12/2026). So offline e so heist comum por enquanto.
-- Ideia: O JOGADOR DA VEZ. O jogo pergunta "quem e o jogador local?" em 389 lugares. Enquanto roda codigo do jogador 2, os gerentes que respondem por ele tomam o lugar dos do jogador 1
-- (managers.player, managers.hud, managers.interaction, o par local e as tabelas de pericia). Ao sair, tudo volta. O estudo esta em plano/tela_dividida/ESTUDO.md
Retold = Retold or {}
local D = Retold.j2 or {} -- Retold.dupla e a chave do carregador
Retold.j2 = D
if D.pronto then return end
D.pronto = true
D.dono = {} -- corpo (key) -> 1 ou 2
D.erros = {}
local function diz(t) t = tostring(t) if not D.erros[t] then D.erros[t] = true log("[Retold] dupla: " .. t) end end
D.diz = diz
local function pt() return managers.localization and managers.localization:text("menu_yes") ~= "Yes" end
D.pt = pt
function D.L(p, e) return pt() and p or e end

-- ---------- PEDIDO: o que foi escolhido na preparacao ----------
-- Global.retold_dupla = { ligado, perfil } ; sobrevive ao carregamento, nao vai para o save
function D.cfg() Global.retold_dupla = Global.retold_dupla or { ligado = false } return Global.retold_dupla end
function D.pode() -- so sozinho, e fora da Crime Spree e do Holdout
	local g = Global.game_settings
	if not g or not g.single_player then return false, "online" end
	if managers.crime_spree and managers.crime_spree:is_active() or managers.skirmish and managers.skirmish:is_skirmish() then return false, "modo" end
	return true
end
function D.ligado() return D.pode() and D.cfg().ligado == true end
function D.pronto_para_dois() -- na hora de nascer. Ligada num heist e sem controle no seguinte, os dois responderiam ao mesmo teclado
	if not D.ligado() then return false end
	if D.teste or D.divide() then return true end
	D.sem_controle = true
	return false
end
function D.controles() -- indices dos controles ligados na tomada (xbox e playstation)
	local r, m = {}, managers.controller
	pcall(function() m:update_controller_wrapper_mappings() for i, c in ipairs(m._wrapper_class_map) do if c.TYPE ~= "pc" then local q = m._wrapper_to_controller_list[i] if q and q[1] and Input:controller(q[1]):connected() then r[#r + 1] = i end end end end)
	return r
end
function D.teclado() for i, c in ipairs(managers.controller._wrapper_class_map) do if c.TYPE == "pc" then return i end end return 1 end
local function ligado(i, l) return i == D.teclado() or table.contains(l, i) end
function D.pares() -- todas as divisoes possiveis agora, na ordem em que a aba oferece
	local l, t, r = D.controles(), D.teclado(), {}
	for _, i in ipairs(l) do r[#r + 1] = { t, i } end
	for _, i in ipairs(l) do for _, j in ipairs(l) do if i ~= j then r[#r + 1] = { i, j } end end end
	for _, i in ipairs(l) do r[#r + 1] = { i, t } end
	return r
end
function D.divide() -- qual aparelho e de quem: { do 1, do 2 }. O escolhido na aba, se ainda estiver ligado; senao, o mais provavel
	if D.aparelho then return D.aparelho[1], D.aparelho[2] end -- combinado no comeco do heist: ninguem troca de controle ao voltar da custodia
	if D.teste then return D.teclado(), D.teclado() end
	local l, p = D.controles(), D.cfg().par
	if #l == 0 then return nil end
	if p and p[1] ~= p[2] and ligado(p[1], l) and ligado(p[2], l) then return p[1], p[2] end
	local meu = managers.controller:get_default_wrapper_index() or D.teclado()
	if #l >= 2 and table.contains(l, meu) then for _, i in ipairs(l) do if i ~= meu then return meu, i end end end -- voce esta usando um controle e ha outro: um para cada
	return D.teclado(), l[1]
end
function D.troca_par() -- a proxima divisao da lista
	local r, a, b = D.pares(), D.divide()
	local q = 0 for k, x in ipairs(r) do if x[1] == a and x[2] == b then q = k end end
	if #r > 0 then D.cfg().par = r[q % #r + 1] end
end
function D.nome_aparelho(i)
	if i == D.teclado() then return D.L("teclado", "keyboard") end
	local k = 0 for n, x in ipairs(D.controles()) do if x == i then k = n end end
	local c = managers.controller._wrapper_class_map[i]
	return D.L("controle ", "controller ") .. k .. (c and c.TYPE == "ps4" and " (PlayStation)" or " (Xbox)")
end
function D.perfis() -- os kits que o jogador 2 pode usar: todos menos o do dono da partida
	local r, m = {}, managers.multi_profile
	local meu = m:current_profile_index()
	for i = 1, m:profile_count() do local p = m:profile(i) if i ~= meu and p and p.primary and p.secondary and p.perk_deck then r[#r + 1] = i end end
	return r
end
function D.perfil() -- o escolhido, se ainda valer; senao o primeiro que pode
	local l, q = D.perfis(), D.cfg().perfil
	for _, i in ipairs(l) do if i == q then return i end end
	return l[1]
end

-- ---------- O JOGADOR DA VEZ ----------
D.vez = 1
local GUARDA = nil
local function entra()
	local s = managers.network:session()
	GUARDA = { managers.player, Global.player_manager, managers.interaction, managers.hud, s and s._local_peer, managers.environment_controller }
	managers.player, Global.player_manager = D.pm, D.g
	managers.interaction, managers.hud = D.int or managers.interaction, D.hud
	managers.environment_controller = D.amb or managers.environment_controller
	if s then s._local_peer = D.par end
	D.vez = 2
end
local function sai()
	local s = managers.network:session()
	managers.player, Global.player_manager, managers.interaction, managers.hud = GUARDA[1], GUARDA[2], GUARDA[3], GUARDA[4]
	managers.environment_controller = GUARDA[6]
	if s then s._local_peer = GUARDA[5] end
	D.vez = 1
end
function D.zera() if D.vez == 2 then sai() end end -- uma queda no meio da vez do 2 nao pode deixar o 1 trocado
local function volta(...) sai() return ... end
function D.com2(f, ...) if D.vez == 2 or not D.pm then return f(...) end entra() return volta(f(...)) end
function D.com1(f, ...) -- o contrario: algo do jogador 1 chamado durante a vez do 2
	if D.vez == 1 then return f(...) end
	sai()
	local function re(...) entra() return ... end
	return re(f(...))
end
function D.com(n, f, ...) if n == 2 then return D.com2(f, ...) end return D.com1(f, ...) end
function D.unidade(n) if n == 2 then return D.u2 end return D.pm1 and D.pm1._players[1] or managers.player:player_unit() end
function D.de(u) -- de quem e esta unidade: 1, 2 ou nil
	if not u then return end
	if u == D.u2 then return 2 end
	if D.pm1 and u == D.pm1._players[1] then return 1 end
end

-- toda funcao das classes do jogador roda na vez do dono da unidade
local function embrulha(C, campo)
	if not C then return end
	for k, f in pairs(C) do
		if type(f) == "function" and k ~= "new" and k ~= "super" and rawget(C, k) == f and not tostring(k):find("^__") then
			C[k] = function(self, ...)
				if D.u2 then
					local u = type(self) == "table" and rawget(self, campo)
					if u == D.u2 then if D.vez == 1 then return D.com2(f, self, ...) end
					elseif D.vez == 2 and u and u == D.pm1._players[1] then return D.com1(f, self, ...) end
				end
				return f(self, ...)
			end
		end
	end
end
function D.prepara() -- uma vez por carregamento, e so quando ha segundo jogador: sozinho, nada disto existe
	if D.embrulhado then return end
	D.embrulhado = true
	for _, C in ipairs({ PlayerBase, PlayerMovement, PlayerDamage, PlayerInventory, PlayerEquipment, PlayerCamera, PlayerSound, PlayerMovementState, PlayerStandard, PlayerCarry, PlayerMaskOff, PlayerClean, PlayerCivilian, PlayerBleedOut, PlayerFatal, PlayerArrested, PlayerTased, PlayerIncapacitated, PlayerBipod, PlayerDriving, PlayerEmpty, PlayerTurret, PlayerFreefall, PlayerParachuting }) do embrulha(C, "_unit") end
	embrulha(FPCameraPlayerBase, "_parent_unit")
	-- tarefa atrasada criada na vez do 2 roda na vez do 2
	local a = EnemyManager.add_delayed_clbk
	-- alguns temporizadores tem nome fixo, porque o jogo so espera um jogador. Com dois, quem se soltava do choque apagava o do outro, e o que sobrava derrubava alguem depois (queda achada pelo testador)
	local function meu(id) if D.vez == 2 and type(id) == "string" and (id:find("^PlayerTased_") or id:find("^PlayerArrested_") or id:find("^PlayerManager") or id:find("^copr_ability")) then return id .. "#2" end return id end
	D.nome_do_relogio = meu
	for _, k in ipairs({ "add_delayed_clbk", "remove_delayed_clbk", "reschedule_delayed_clbk", "force_delayed_clbk", "is_clbk_registered", "get_delayed_clbk_exec_t" }) do local o = EnemyManager[k] if o then EnemyManager[k] = function(self, id, ...) return o(self, meu(id), ...) end end end
	a = EnemyManager.add_delayed_clbk
	function EnemyManager:add_delayed_clbk(id, f, t, ...) if D.vez == 2 and f then local g = f f = function(...) return D.com2(g, ...) end end return a(self, id, f, t, ...) end
	-- dano causado pelo 2 (tiro que demora, explosao, fogo) conta com as pericias dele
	for _, k in ipairs({ "damage_bullet", "damage_fire", "damage_explosion", "damage_melee", "damage_simple", "damage_tase", "damage_dot" }) do
		local o = CopDamage[k]
		if o then CopDamage[k] = function(self, x, ...) if D.u2 and D.vez == 1 and x and x.attacker_unit == D.u2 then return D.com2(o, self, x, ...) end return o(self, x, ...) end end
	end
end

-- ---------- O KIT DO JOGADOR 2 ----------
local SERVE = { feature = true, equipment_upgrade = true, temporary = true, cooldown = true, team = true }
local function dig(v) if type(v) == "number" then return v end local ok, n = pcall(function() return Application:digest_value(v, false) end) return ok and n or 0 end
function D.kit_de(i)
	local p = managers.multi_profile:profile(i)
	if not p then return nil end
	local C = Global.blackmarket_manager.crafted_items
	return { i = i, p = p, prim = C.primaries and C.primaries[p.primary], sec = C.secondaries and C.secondaries[p.secondary], mask = C.masks and C.masks[p.mask], nome = managers.multi_profile:profile_name(i) }
end
function D.veste(p) -- pericias e baralho do perfil, direto na tabela do jogador 2. Chamada ja na vez dele
	local function da(id) local d = tweak_data.upgrades.definitions[id] if d and SERVE[d.category] then managers.upgrades:_aquire_upgrade(d, id, true) end end
	for id, quem in pairs(Global.upgrades_manager.aquired) do for _, n in pairs(quem) do n = tostring(n) if not n:find("^SkillTree") and not n:find("^Specialization") and not n:find("^MultiChoice") then da(id) end end end
	local K = Global.skilltree_manager
	local troca = K.skill_switches and K.skill_switches[p.skillset or 1]
	for id, x in pairs(troca and troca.skills or {}) do
		local d = tweak_data.skilltree.skills[id]
		for i = 1, x.unlocked or 0 do for _, u in ipairs(d and d[i] and d[i].upgrades or {}) do da(u) end end
	end
	local deck, meu = tweak_data.skilltree.specializations[p.perk_deck], K.specializations and K.specializations[p.perk_deck]
	for i = 1, meu and meu.tiers and dig(meu.tiers.current_tier) or 0 do
		local c = deck and deck[i]
		for _, u in ipairs(c and c.upgrades or {}) do da(u) end
		local e = c and c.multi_choice and p.perk_deck_choices and p.perk_deck_choices[i]
		for _, u in ipairs(e and c.multi_choice[e] and c.multi_choice[e].upgrades or {}) do da(u) end
	end
end
function D.troca_inventario() -- na vez do 2, "o que esta equipado?" responde com o kit dele. Nada e equipado de verdade nem salvo
	if D.inv then return end
	D.inv = true
	local B = BlackMarketManager
	local function poe(n, f) local o = B[n] B[n] = function(self, ...) if D.vez == 2 and D.kit then local a, b = f(self, ...) if a ~= nil then return a, b end end return o(self, ...) end end
	poe("equipped_primary", function() return D.kit.prim end)
	poe("equipped_secondary", function() return D.kit.sec end)
	poe("equipped_weapon", function(_, c) if c == "primaries" then return D.kit.prim elseif c == "secondaries" then return D.kit.sec end end)
	poe("equipped_weapon_slot", function(_, c) if c == "primaries" then return D.kit.p.primary elseif c == "secondaries" then return D.kit.p.secondary elseif c == "masks" then return D.kit.p.mask end end)
	poe("equipped_mask", function() return D.kit.mask end)
	poe("equipped_mask_slot", function() return D.kit.mask and D.kit.p.mask end)
	poe("equipped_melee_weapon", function() return D.kit.p.melee end)
	poe("equipped_grenade", function() local g = Global.blackmarket_manager.grenades[D.kit.p.throwable or ""] local t = tweak_data.blackmarket.projectiles[D.kit.p.throwable or ""] if g and t then return D.kit.p.throwable, g.amount or t.max_amount or 0 end end)
	poe("equipped_armor", function(self, kit, estado)
		if estado and managers.player:current_state() == "civilian" then return self._defaults.armor end
		if kit and managers.player:equipment_slot("armor_kit") and managers.player:get_equipment_amount("armor_kit") > 0 then return self._defaults.armor end
		return D.kit.p.armor
	end)
	poe("equipped_armor_slot", function() return D.kit.p.armor end)
	poe("equipped_grenade_slot", function() return D.kit.p.throwable end)
end

-- ---------- O GERENTE DO JOGADOR 2 ----------
local function copia(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
function D.cria_gerente(kit)
	local G1 = Global.player_manager
	D.g1, D.pm1 = G1, managers.player
	local g = copia(G1)
	g.upgrades, g.team_upgrades, g.synced_upgrades, g.cooldown_upgrades, g.ret_orig = {}, {}, {}, { cooldown = {} }, nil
	g.kit = { weapon_slots = copia(G1.kit.weapon_slots or {}), equipment_slots = { kit.p.deployable, kit.p.deployable_secondary }, special_equipment_slots = copia(G1.kit.special_equipment_slots or {}) }
	D.g, D.kit = g, kit
	local juntos = {} for k, v in pairs(G1) do if type(k) == "string" and k:find("^synced_") and k ~= "synced_upgrades" then juntos[k] = v end end
	local um = managers.player
	Global.player_manager = g
	local ok, pm = pcall(PlayerManager.new, PlayerManager)
	if not ok then Global.player_manager = G1 managers.player = um diz("gerente " .. tostring(pm)) return false end
	for k, v in pairs(juntos) do g[k] = v end -- bolsa, granada, equipamento: guardados pelo numero do jogador, e todos precisam ver os dois
	Global.player_manager = G1
	D.pm = pm
	pm._last_id, pm._ret2, pm._players = 2, true, {}
	pm._current_state, pm._current_sync_state = um._current_state, um._current_sync_state
	-- o estado do JOGO (menus, telas, fim) e um so e pertence ao jogador 1; o do 2 vale so para ele
	function pm:_change_player_state()
		local u = self:player_unit() if not u then return end
		self._listener_holder:call(self._current_state, u)
		u:movement():change_state(self._current_state)
		self:send_message("player_state_changed", nil, self._current_state)
		D.estado_do_2(self._current_state)
	end
	function pm:player_destroyed() self._players = {} self._respawn = true end
	function pm:setup_viewports() end
	return true
end
function D.estado_do_2(e) -- o que os estados do jogo fazem por quem e unico: ligar o controle e a camera
	local u = D.u2 if not u or not alive(u) then return end
	local c = u:base():controller() if c then c:set_enabled(true) end
	u:base():set_enabled(true)
	D.tela.estado(e)
end
