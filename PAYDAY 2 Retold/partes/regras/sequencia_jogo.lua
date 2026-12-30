-- Liga a sequencia roguelite (sequencia.lua) ao jogo. Cada bloco roda quando o script do jogo correspondente carrega.
if not Retold then return end
if not (Retold.seq and Retold.seq.pronta) then dofile(ModPath .. "sequencia.lua") dofile(ModPath .. "premios.lua") dofile(ModPath .. "extras.lua") dofile(ModPath .. "gente.lua") dofile(ModPath .. "rumo.lua") Retold.seq.pronta = true end
local S, R = Retold.seq, RequiredScript:lower()
local function L2(pt, en) return Retold:L(pt, en) end
local function novo(c, nome, f) local o = c[nome] c[nome] = function(self, ...) if S:ligada() then return f(self, o, ...) end return o(self, ...) end end

if R == "lib/tweak_data/crimespreetweakdata" and CrimeSpreeTweakData then
	Hooks:PostHook(CrimeSpreeTweakData, "init", "Retold_seq_dados", function(self, td)
		S:poe_mapas(self, td and td.narrative and td.narrative.stages) -- antes do desvio: o convidado precisa conhecer os mapas mesmo com a sequencia dele desligada
		if not S:ligada() then return end
		-- a build vem da sequencia, entao nao ha motivo para exigir nivel nem moeda
		self.unlock_level, self.starting_levels, self.initial_cost, self.cost_per_level = 0, { 0 }, 0, 0
		self.allow_highscore_continue = false
		for _, l in pairs(self.missions) do for _, m in ipairs(l) do S.DURA[m.id] = m.add or 5 m.add = 1 end end -- cada heist vale 1, e e isso que as telas do jogo mostram
		for _, x in ipairs(S.REF) do if x.icone then table.insert(self.modifiers.loud, { class = "RetoldMod_" .. x.k, icon = x.icone, id = x.id, data = {} }) end end
	end)

elseif R == "lib/modifiers/basemodifier" and BaseModifier then
	-- os reforcos novos existem para o jogo como modificadores comuns, para ele mostrar e mandar pela rede; o efeito esta na IA do dono
	for _, x in ipairs(S.REF) do if x.icone then local n = "RetoldMod_" .. x.k local c = class(BaseModifier) c._type, c.name_id, c.desc_id = n, "ret_mod_" .. x.k, "ret_mod_" .. x.k .. "_d" _G[n] = c end end

elseif R == "lib/managers/crimespreemanager" and CrimeSpreeManager then
	local C = CrimeSpreeManager
	Hooks:Add("LocalizationManagerPostInit", "Retold_seq_textos", function(loc) Retold:pt(loc) local t = {} for _, x in ipairs(S.REF) do t["ret_mod_" .. x.k], t["ret_mod_" .. x.k .. "_d"] = S:t(x.t), S:t(x.t) .. ": " .. S:t(x.d) end t.cn_crime_spree_brief = L2("Sequência de Crimes roguelite. Você começa sem perícia e com arma pelada, e escolhe o que levar depois de cada heist vencido.\n\nCada heist aumenta o pote. A cada 10, dá para parar e levar tudo. Desistiu, leva 60%. Perdeu, 40%. O seu inventário de sempre não muda.", "Roguelite Crime Spree. You start with no skills and a bare weapon, and pick what to take after every heist you clear.\n\nEach heist grows the pot. Every 10, you can stop and take it all. Give up and you keep 60%. Lose and you keep 40%. Your usual inventory never changes.") loc:add_localized_strings(t) end)
	Hooks:PostHook(C, "init", "Retold_seq_nasce", function(self) if S:ligada() then S:le_arquivo() if S.E or not self._global.ret_save then S:espelha_em(self) end end end)
	-- o save guarda a Crime Spree normal como estava; a nossa fica no arquivo dela
	novo(C, "load", function(self, o, data, v)
		self._global.ret_save = data.crime_spree or false
		self._global.highest_level = data.crime_spree and data.crime_spree.highest_level or data.highest_level or 0
		S:le_arquivo()
		S:espelha_em(self)
	end)
	novo(C, "save", function(self, o, data)
		if self._global.ret_save then data.crime_spree = self._global.ret_save elseif self._global.ret_save == nil then o(self, data) end
	end)
	novo(C, "reset_crime_spree", function(self, o) o(self) S:espelha_em(self) end)
	novo(C, "can_start_spree", function() return S.E == nil end)
	novo(C, "start_crime_spree", function(self) if S.E then return false end S:novo() S:espelha_em(self) return true end)
	novo(C, "generate_new_mission_set", function(self)
		S:espelha_em(self)
		if self:_is_host() then for i, m in pairs(self._global.available_missions) do self:send_crime_spree_mission_data(i, m.id, false, false) end end
	end)
	novo(C, "modifiers_to_select", function() return 0 end)
	-- a linha do tempo do fim do heist marca os heists em que da para parar; nas listas nao ha "proximo modificador"
	novo(C, "next_modifier_level", function(self, o, _, h, mais)
		local e = game_state_machine and game_state_machine:current_state_name()
		if e ~= "victoryscreen" and e ~= "gameoverscreen" then return nil end
		return (math.floor((h or self:server_spree_level()) / 10) + 1 + (mais or 0)) * 10
	end)
	novo(C, "check_forced_modifiers", function() end)
	novo(C, "check_achievements", function() end)
	novo(C, "calculate_rewards", function() return {} end)
	novo(C, "get_start_cost", function() return 0 end)
	novo(C, "get_continue_cost", function() return 0 end)
	novo(C, "can_refund_entry_fee", function() return false end)
	-- dificuldade pelo heist que vem, e nao fixa
	novo(C, "_setup_global_from_mission_id", function(self, o, id)
		o(self, id)
		if S:vale() and S.E and self:get_mission(id) then Global.game_settings.difficulty = S:dif(S:heist_da_vez()) end
	end)
	novo(C, "on_mission_completed", function(self, o, id)
		if not self:is_active() then return end
		if not S:vale() then return end -- convidado na Crime Spree normal de outra pessoa: so ajuda
		managers.mission:clear_job_values()
		self._mission_completion_gain, self._spree_add, self._catchup_bonus, self._winning_streak = 1, 1, 0, 0
		self._global.current_mission, self._global._start_data, self._global.start_data = nil, self._global.start_data, nil
		local x = {}
		pcall(function()
			local e = managers.statistics
			local gi = managers.groupai:state()
			x.assalto = not gi:whisper_mode()
			x.bots = next(gi:all_AI_criminals()) ~= nil
			local fim = managers.game_play_central:get_heist_timer()
			if fim > 60 and S.entrou then x.parte = 1 - S.entrou / fim end
			x.bolsas = managers.loot:get_secured_bonus_bags_amount()
			x.mortes, x.cabeca, x.especiais = e:session_total_kills(), e:session_total_head_shots(), e:session_total_specials_kills()
		end)
		S:vence(id, x)
		self:generate_new_mission_set()
		MenuCallbackHandler:save_progress()
		if Network:is_server() then MenuCallbackHandler:update_matchmake_attributes() end
	end)
	novo(C, "_on_mission_failed", function(self)
		if not self._global.start_data then return end
		self._global._start_data, self._global.start_data, self._global.current_mission = self._global.start_data, nil, nil
		if S:vale() then S:acaba("perdeu") end
		MenuCallbackHandler:save_progress()
	end)
	novo(C, "on_mission_started", function(self, o, id)
		if not self:is_active() then return end
		self._global.start_data = { mission_id = id, spree_level = self:spree_level(), server_spree_level = self:server_spree_level(), reward_level = 0 }
		if S:vale() then S:comecou() end
	end)
	-- voltou ao menu principal com um heist aberto: o jogo fechou no meio
	novo(C, "update", function(self, o, ...)
		local estado = game_state_machine and game_state_machine:current_state_name()
		if estado == "menu_main" then
			self._global.start_data = nil
			if S.E and S.E.jogando then S.E.jogando = nil self._ret_aviso = S:voltou_do_nada() S:espelha_em(self) end
		end
		return o(self, ...)
	end)
	novo(C, "_send_crime_spree_level_to_peers", function(self, o, ...)
		S:anuncia(true)
		return o(self, ...)
	end)
	-- TRAVA (1.7): sair pelo menu no meio do heist nao contava como nada. O dono da sala perde; o convidado gasta o perdao de queda, e na segunda perde. Conexao caida nao conta
	Hooks:PostHook(C, "on_left_lobby", "Retold_seq_saiu", function(self)
		local dono, e = S:dono(), game_state_machine and game_state_machine:current_state_name()
		if S.E and S.E.jogando then
			S.E.jogando = nil
			if e ~= "disconnected" and e ~= "server_left" then if dono then S:acaba("perdeu") else S:voltou_do_nada() end end
			S:guarda_arquivo() S:espelha_em(self)
		end
		S.outros, Global.retold_seq_dono, Global.retold_seq_sala = {}, nil, nil if managers.blackmarket then managers.blackmarket:clean_weapon_equipped_cache() end end)
	Hooks:Add("NetworkReceivedData", "Retold_seq_rede", function(quem, id, t)
		if id == "retold_seq2" and S:ligada() then if S:ouve_extra(quem, t) and S.chegou_aviso then S:chegou_aviso() end return end
		if id ~= "retold_seq" or quem ~= 1 or not S:ligada() or S:dono() then return end -- so vale o que vem do dono da sala
		if not S:ouve(t) then return end
		if S.chegou_aviso then S:chegou_aviso() end
	end)

elseif R == "lib/managers/menu/walletguiobject" and WalletGuiObject and not WalletGuiObject.ret_viva then
	-- As outras funcoes da carteira conferem se o painel esta vivo; estas duas, nao. O proprio jogo tambem as chama nos menus da Crime Spree
	WalletGuiObject.ret_viva = true
	for _, k in ipairs({ "refresh", "hide_wallet" }) do
		local o = WalletGuiObject[k]
		if o then WalletGuiObject[k] = function(...) if not alive(Global.wallet_panel) then Global.wallet_panel = nil return end return o(...) end end
	end

elseif R == "lib/managers/playermanager" and PlayerManager then
	-- cada carga de mapa comeca com as pericias do save; as da sequencia entram so quando a partida comeca
	Hooks:PostHook(PlayerManager, "_setup", "Retold_seq_devolve", function() S:tira_poderes() end)
	-- contratos: o que o jogador usou neste heist
	Hooks:PostHook(PlayerManager, "on_throw_grenade", "Retold_seq_granada", function() S:fez("granada") end)
	Hooks:PostHook(PlayerManager, "remove_equipment", "Retold_seq_equip", function() S:fez("equip") end)

elseif R == "lib/managers/statisticsmanager" and StatisticsManager then
	Hooks:PostHook(StatisticsManager, "shot_fired", "Retold_seq_tiro", function(_, d)
		if not S.E or not S.E.jogando or S.E.hoje and S.E.hoje.primaria then return end
		local u = d and d.weapon_unit
		local b = u and alive(u) and u:base()
		if b and b.selection_index and b:selection_index() == 2 and b._setup and b._setup.user_unit == managers.player:player_unit() then S:fez("primaria") end
	end)

elseif R == "lib/managers/upgradesmanager" and UpgradesManager then
	-- o que o jogo der ou tirar de voce durante a sequencia (subir de nivel, por exemplo) vai para as pericias de verdade
	for _, n in ipairs({ "_aquire_upgrade", "_unaquire_upgrade" }) do
		local o = UpgradesManager[n]
		UpgradesManager[n] = function(self, ...)
			local G = Global.player_manager
			if S.dando or not G or not G.ret_orig then return o(self, ...) end
			local nossas, orig = {}, G.ret_orig
			for k in pairs(orig) do nossas[k] = G[k] end
			S:troca_tabelas(orig)
			local ok, e = pcall(o, self, ...)
			S:troca_tabelas(nossas)
			if not ok then error(e, 0) end
		end
	end

elseif R == "lib/states/ingamewaitingforplayers" and IngameWaitingForPlayersState then
	-- 1.4: as pericias entram quando a partida e dada (tela preta), antes de o boneco nascer. So no at_exit ele ja tinha nascido com as quedas, a vida e o equipamento do inventario normal
	Hooks:PreHook(IngameWaitingForPlayersState, "sync_start", "Retold_seq_veste_antes", function() if S:ligada() then S:veste_poderes() end end)
	Hooks:PreHook(IngameWaitingForPlayersState, "at_exit", "Retold_seq_veste", function() S.entrou = managers.game_play_central and managers.game_play_central:get_heist_timer() or 0 if S:ligada() then S:veste_poderes() end end)

elseif R == "lib/managers/blackmarketmanager" and BlackMarketManager then
	local B = BlackMarketManager
	local function da(slot) if S:ligada() and S.E and S:vale() then return S:atual(slot) end end
	local o = B.forced_weapon
	function B:forced_weapon(c, ...)
		local a = da(c == "primary" and "prim" or c == "secondary" and "sec")
		if not a then return o(self, c, ...) end
		S.montada = S.montada or {}
		local m = S.montada[c]
		if m and m.a == a then return m.d end
		m = { a = a, d = { equipped = true, factory_id = S:fabrica(a.id), blueprint = S:planta(a), weapon_id = a.id, global_values = {} } }
		S.montada[c] = m
		return m.d
	end
	for _, x in ipairs({ { "forced_armor", "colete" }, { "forced_deployable", "equip" }, { "forced_throwable", "granada" } }) do
		local f = B[x[1]]
		B[x[1]] = function(self, ...) return da(x[2]) or f(self, ...) end
	end
	-- 1.8.1: o jogo devolve o terno sem perguntar ao "forced_armor" em dois atalhos (bolsa de colete no inventario normal, ou nenhum colete marcado la).
	-- Na sequencia o colete e sempre o da build; so o disfarce antes de por a mascara continua sendo o terno
	local col = B.equipped_armor
	function B:equipped_armor(kit, estado, ...)
		local c = da("colete")
		if not c then return col(self, kit, estado, ...) end
		if estado and managers.player:current_state() == "civilian" then return self._defaults and self._defaults.armor or "level_1" end
		return c
	end
	local ml = B.equipped_melee_weapon
	function B:equipped_melee_weapon(...) return da("melee") or ml(self, ...) end
	-- EQUIPE DA CASA (pedido do usuario, 29/12/2026): os bots nao vem mais do seu inventario. Um de fuzil (vida), um de escopeta (colete), um de sniper (recarga). Mascara e roupa continuam as suas
	local hl = B.henchman_loadout
	function B:henchman_loadout(i, ...)
		local l = hl(self, i, ...)
		if not (S:ligada() and S.E and S:vale()) then return l end
		return S:bot(i, l) or l
	end
	-- o jogo guarda a ultima arma equipada; dentro da sequencia a resposta e sempre a da build
	for _, x in ipairs({ { "equipped_primary", "primary" }, { "equipped_secondary", "secondary" } }) do
		local f = B[x[1]]
		B[x[1]] = function(self, ...) if da("prim") then return self:forced_weapon(x[2]) end return f(self, ...) end
	end

elseif R == "lib/managers/multiprofilemanager" and MultiProfileManager then
	-- trocar de perfil trocaria o inventario inteiro no meio da sequencia
	for _, k in ipairs({ "set_current_profile", "next_profile", "previous_profile", "open_quick_select" }) do
		local o = MultiProfileManager[k]
		if o then MultiProfileManager[k] = function(self, ...) if S:trancada() then if managers.menu_component then managers.menu_component:post_event("menu_error") end return end return o(self, ...) end end
	end

elseif R == "lib/managers/jobmanager" and JobManager then
	local o = JobManager.is_forced
	local TUDO = { primary = true, secondary = true, armor = true, deployable = true, throwable = true, melee = true }
	function JobManager:is_forced(...) return S:ligada() and S.E and S:vale() and not S.desenhando and TUDO or o(self, ...) end -- a tela antes do heist mostra a build e nao deixa trocar

elseif R == "lib/managers/menu/missionbriefinggui" and NewLoadoutItem then
	-- o jogo pinta de preto o que e forcado; aqui queremos ver a build
	local o = NewLoadoutItem.init
	function NewLoadoutItem:init(...) S.desenhando = true local ok, e = pcall(o, self, ...) S.desenhando = nil if not ok then error(e, 0) end end

elseif R == "lib/managers/menu/menumanagercrimespreecallbacks" and MenuCallbackHandler then
	local M = MenuCallbackHandler
	for _, k in ipairs({ "show_crime_spree_select_modifier", "show_crime_spree_reroll", "show_crime_spree_claim_rewards" }) do novo(M, k, function() return false end) end
	novo(M, "not_show_crime_spree_claim_rewards", function() return false end)
	novo(M, "show_crime_spree_start", function() return false end) -- o botao de comecar esta na tela de vestir
	novo(M, "end_crime_spree", function() S:pergunta("desistir") end)
	novo(M, "crime_spree_start_game", function(self, o) S:joga() end)
	novo(M, "_restart_level_visible", function(self, o) return not S:vale() and o(self) end) -- TRAVA: recomecar o heist quando vai perder
end
