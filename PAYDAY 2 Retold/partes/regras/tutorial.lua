-- TUTORIAL (1.3): onze paginas curtas para quem chega agora, com o mapa animado de cada esquadrao, e um treino contra o que voce quiser.
-- Abre sozinho uma vez (perguntando antes) e fica em Opcoes > Opcoes de mods > PAYDAY 2 Retold > Tutorial.
if not Retold then return end
local R = RequiredScript:lower()
local function L(pt, en) return Retold:L(pt, en) end
local NO, MARCA = "retold_tutorial", SavePath .. "retold_tutorial.txt"

-- ---------- o treino, ja dentro do heist ----------
if R == "lib/setups/gamesetup" and GameSetup then
	Hooks:PostHook(GameSetup, "update", "Retold_treino", function()
		local esq, I = Global.retold_treino, IATatica
		if not esq or not I or not I.ESQ or not I.ESQ[esq] then return end
		local T = Retold.treino or { fase = 0 }
		Retold.treino = T
		local t = TimerManager:game():time()
		local p = managers.player:player_unit()
		if not p or not alive(p) or T.fase == 9 then return end
		if T.fase == 0 then T.t, T.fase = t, 1
		elseif T.fase == 1 and t - T.t > 4 then
			T.fase = 2
			I:aviso(L("Treino: ", "Practice: ") .. I:tr(I.ESQ[esq].nome) .. L(". Pegue uma posição. Eles chegam logo.", ". Pick a position. They'll be here soon."), 7)
		elseif T.fase == 2 and t - T.t > 12 then
			T.fase = 3
			if p:movement() and managers.player:current_state() == "mask_off" then managers.player:set_player_state("standard") end
			local gs = managers.groupai:state()
			gs:on_police_called("alarm_pager_bluff_failed")
			gs:on_enemy_weapons_hot()
		elseif T.fase == 3 then
			I.esq_forca = esq
			-- a missao da Joalheria segura o primeiro assalto; no treino ele comeca logo
			local gs = managers.groupai:state()
			local A = gs._task_data and gs._task_data.assault
			if A and t > (T.puxa or 0) then
				T.puxa = t + 1
				if (gs._difficulty_value or 0) < 1 then gs:set_difficulty(1) end
				if not A.active and A.next_dispatch_t and A.next_dispatch_t > gs._t + 2 then A.next_dispatch_t = gs._t - 1 end
				if A.active and A.phase == "anticipation" and A.phase_end_t and A.phase_end_t > gs._t + 12 then A.phase_end_t = gs._t + 12 end
			end
			if I.E and I.E.at then T.fase, I.esq_forca = 4, nil end
		elseif T.fase == 4 and I.E and not I.E.at then
			T.fase = 9
			I:aviso(L("Treino completo. Continue o heist ou saia quando quiser.", "Practice done. Carry on with the heist or leave whenever you want."), 8)
		end
	end)
	return
end
if R == "lib/setups/menusetup" and MenuSetup then
	Hooks:PostHook(MenuSetup, "update", "Retold_tutorial_convite", function()
		if not Retold.treino_limpo then Retold.treino_limpo, Global.retold_treino = true, nil end -- uma vez, ao voltar do heist; a cada quadro apagaria o pedido antes de o mapa carregar
		if Retold.convidou then return end
		if not managers.menu or not managers.menu:active_menu() or not game_state_machine or game_state_machine:current_state_name() ~= "menu_main" then return end
		local n = managers.menu:active_menu().logic:selected_node()
		if not n or n:parameters().name ~= "main" or managers.system_menu:is_active() then return end
		Retold.conv_t = Retold.conv_t or Application:time() + 2.5
		if Application:time() < Retold.conv_t then return end
		Retold.convidou = true
		if Retold.tela.tutorial == false or io.file_is_readable(MARCA) then return end
		local function marca() local a = io.open(MARCA, "w") if a then a:write("visto") a:close() end end
		managers.system_menu:show({ title = "PAYDAY 2 RETOLD", text = L("Primeira vez por aqui? A polícia pensa diferente, há cinco esquadrões novos e a Crime Spree mudou. Quer ver o que mudou em dois minutos?\n\nDepois, fica em Opções > Opções de mods > PAYDAY 2 Retold.", "First time here? The police think differently, there are five new squads, and Crime Spree has changed. Want to see what's new in two minutes?\n\nLater on, you'll find it in Options > Mod Options > PAYDAY 2 Retold."), button_list = {
			{ text = managers.localization:text("dialog_yes"), callback_func = function() marca() managers.menu:open_node(NO) end },
			{ text = managers.localization:text("dialog_no"), callback_func = marca, cancel_button = true } } })
	end)
	return
end

-- ---------- entrada no menu ----------
if R == "lib/managers/menumanager" then
	Hooks:Add("LocalizationManagerPostInit", "Retold_tutorial_textos", function(loc)
		Retold:pt(loc)
		loc:add_localized_strings({ ret_tutorial = L("Tutorial: o que mudou", "Tutorial: what's new"), ret_tutorial_d = L("Páginas curtas: a polícia, os cinco esquadrões, as armas deles, a Crime Spree nova. Dá para treinar contra cada esquadrão.", "Short pages: the police, the five squads, their weapons, the new Crime Spree. You can practice against each squad."),
			ret_contrato = L("Contrato nos heists comuns", "Contracts in regular heists"), ret_contrato_d = L("Um desafio por heist, fora da Crime Spree. Cumprir paga 20% a mais.", "One challenge per heist, outside Crime Spree. Meeting it pays 20% more."),
			ret_sequencia = L("Crime Spree roguelite", "Roguelite Crime Spree"), ret_sequencia_d = L("Desligado: a Crime Spree normal do jogo. Vale depois de reiniciar o jogo.", "Off: the game's normal Crime Spree. Takes effect after restarting the game.") })
	end)
	Hooks:Add("MenuManagerSetupCustomMenus", "Retold_tutorial_cria", function() MenuHelper:NewMenu(NO) end)
	Hooks:Add("MenuManagerPopulateCustomMenus", "Retold_tutorial_itens", function()
		MenuCallbackHandler.ret_sequencia = function(_, i) Retold.tela.sequencia_nova = i:value() == "on" Retold:tela_salva() end
		MenuHelper:AddToggle({ id = "ret_item_sequencia", title = "ret_sequencia", desc = "ret_sequencia_d", callback = "ret_sequencia", value = Retold.tela.sequencia_nova, menu_id = "retold_menu", priority = 90 })
		MenuCallbackHandler.ret_contrato = function(_, i) Retold.tela.contrato = i:value() == "on" Retold:tela_salva() end
		MenuHelper:AddToggle({ id = "ret_item_contrato", title = "ret_contrato", desc = "ret_contrato_d", callback = "ret_contrato", value = Retold.tela.contrato, menu_id = "retold_menu", priority = 89 })
	end)
	Hooks:Add("MenuManagerBuildCustomMenus", "Retold_tutorial_monta", function(_, nodes)
		nodes[NO] = MenuHelper:BuildMenu(NO)
		if nodes[NO] then nodes[NO]:parameters().menu_components = { NO } nodes[NO]:parameters().name = NO end
		MenuHelper:AddMenuItem(Retold:no(nodes), NO, "ret_tutorial", "ret_tutorial_d", 1)
	end)
	return
end
if R ~= "lib/managers/menu/menucomponentmanager" or not MenuComponentManager then return end

-- ---------- paginas ----------
-- (o A sem nenhum botao em foco vai para o ultimo, "Proxima")
local ART = ModPath .. "arte/tutorial/"
local COR = { turno = Color(1, 0.788, 0.847, 1), fornalha = Color(1, 0.302, 0.639, 1), muralha = Color(1, 1, 0.365, 0.424), matilha = Color(1, 0.718, 0.608, 1), mira = Color(1, 0.373, 0.941, 0.816) }
local AMAR, ESC = Color(1, 1, 0.843, 0.416), Color(0.72, 0.02, 0.03, 0.055)
-- mapa animado: cada gente = { tipo, { {t, x, y}, ... } }, de 0 a 1; voce = o ponto branco. nuvem/fogo = { t0, t1, x, y, raio }
local function vai(...) return { ... } end
local function grupo(n, raio, pts, tipo) -- n pessoas em volta do mesmo caminho
	local r = {}
	for i = 1, n do
		local a = i / n * 360 -- o jogo mede angulo em graus
		local l = {}
		for q, p in ipairs(pts) do l[q] = { p[1] + (i - 1) * 0.06, p[2] + math.cos(a) * raio, p[3] + math.sin(a) * raio * 1.3 } end
		r[i] = { tipo or "gente", l }
	end
	return r
end
local function junta(...) local r = {} for _, l in ipairs({ ... }) do for _, x in ipairs(l) do r[#r + 1] = x end end return r end
local MAPA = {
	turno = { dura = 9, voce = { { 0, 0.5, 0.58 } }, muros = { { 0.28, 0.36, 0.16, 0.015 }, { 0.56, 0.36, 0.16, 0.015 }, { 0.28, 0.36, 0.012, 0.44 }, { 0.708, 0.36, 0.012, 0.16 }, { 0.708, 0.64, 0.012, 0.16 }, { 0.28, 0.80, 0.16, 0.015 }, { 0.56, 0.80, 0.16, 0.015 } },
		gente = junta(grupo(4, 0.035, vai({ 0, 0.5, 0.02 }, { 2, 0.5, 0.24 }, { 7.5, 0.5, 0.24 }, { 8.6, 0.5, 0.02 })), grupo(4, 0.03, vai({ 0, 0.3, 0.02 }, { 1.6, 0.14, 0.5 }, { 3, 0.5, 0.95 }, { 4.6, 0.5, 0.95 }, { 5.6, 0.5, 0.72 }, { 7.5, 0.5, 0.72 }, { 8.6, 0.5, 1.02 })), grupo(4, 0.03, vai({ 0, 0.7, 0.02 }, { 2.4, 0.88, 0.58 }, { 4.6, 0.86, 0.58 }, { 5.6, 0.63, 0.58 }, { 7.5, 0.63, 0.58 }, { 8.6, 1.02, 0.58 }))),
		nuvem = { { 3.6, 7.4, 0.5, 0.38, 0.16 }, { 4.2, 7.6, 0.70, 0.58, 0.12 }, { 7.3, 8.9, 0.5, 0.80, 0.14 } } },
	fornalha = { dura = 10, voce = { { 0, 0.5, 0.5 } }, muros = { { 0.24, 0.24, 0.52, 0.015 }, { 0.24, 0.76, 0.52, 0.015 }, { 0.24, 0.24, 0.012, 0.18 }, { 0.24, 0.60, 0.012, 0.17 }, { 0.75, 0.24, 0.012, 0.18 }, { 0.75, 0.60, 0.012, 0.17 } },
		gente = junta({ { "tanque", vai({ 0, 0.5, 0.0 }, { 2.4, 0.08, 0.5 }, { 3.4, 0.10, 0.5 }, { 8, 0.38, 0.5 }, { 10, 0.38, 0.5 }) }, { "tanque", vai({ 0, 0.5, 0.0 }, { 2.4, 0.92, 0.5 }, { 3.4, 0.90, 0.5 }, { 8, 0.62, 0.5 }, { 10, 0.62, 0.5 }) } }, grupo(4, 0.055, vai({ 0, 0.46, 0.0 }, { 2.4, 0.04, 0.5 }, { 3.4, 0.05, 0.5 }, { 8, 0.31, 0.5 }, { 10, 0.31, 0.5 })), grupo(4, 0.055, vai({ 0, 0.54, 0.0 }, { 2.4, 0.96, 0.5 }, { 3.4, 0.95, 0.5 }, { 8, 0.69, 0.5 }, { 10, 0.69, 0.5 }))),
		fogo = { { 5.6, 10, 0.43, 0.5, 0.10 }, { 5.6, 10, 0.57, 0.5, 0.10 } } },
	muralha = { dura = 10, voce = { { 0, 0.5, 0.84 } }, muros = { { 0.16, 0.0, 0.012, 1 }, { 0.83, 0.0, 0.012, 1 } },
		gente = (function() local r = {} local P = { { 0, -0.06 }, { 1.4, 0.10 }, { 3, 0.10 }, { 3.7, 0.24 }, { 5.2, 0.24 }, { 5.9, 0.38 }, { 7.4, 0.38 }, { 8.1, 0.52 }, { 10, 0.52 } }
			for i = 1, 6 do local l = {} for q, p in ipairs(P) do l[q] = { p[1], 0.25 + (i - 1) * 0.1, p[2] } end r[#r + 1] = { "escudo", l } end
			for i = 1, 5 do local l = {} for q, p in ipairs(P) do l[q] = { p[1] + 0.08, 0.30 + (i - 1) * 0.1, p[2] - 0.09 } end r[#r + 1] = { "gente", l } end return r end)(), tiro = { { 1.6, 2.9 }, { 3.9, 5.1 }, { 6.1, 7.3 }, { 8.3, 9.9 } } },
	matilha = { dura = 12, voce = { { 0, 0.5, 0.5 } }, muros = { { 0.0, 0.20, 0.30, 0.012 }, { 0.70, 0.20, 0.30, 0.012 }, { 0.0, 0.80, 0.30, 0.012 }, { 0.70, 0.80, 0.30, 0.012 } },
		gente = junta(grupo(5, 0.045, vai({ 0, 0.1, 0.05 }, { 1.4, 0.5, 0.08 }, { 2.4, 0.5, 0.36 }, { 3.6, 0.5, 0.36 }, { 4.4, 0.86, 0.10 }, { 7.6, 0.93, 0.42 }, { 8.4, 0.93, 0.42 }, { 9.3, 0.64, 0.48 }, { 11.4, 0.64, 0.48 }, { 12, 0.66, 0.48 })), grupo(5, 0.045, vai({ 0, 0.05, 0.4 }, { 1.4, 0.10, 0.5 }, { 2.4, 0.36, 0.5 }, { 3.6, 0.36, 0.5 }, { 4.4, 0.08, 0.90 }, { 7.6, 0.10, 0.5 }, { 8.4, 0.10, 0.5 }, { 9.3, 0.37, 0.5 }, { 12, 0.37, 0.5 })), grupo(5, 0.045, vai({ 0, 0.95, 0.95 }, { 1.4, 0.8, 0.92 }, { 4.6, 0.72, 0.92 }, { 7.6, 0.5, 0.93 }, { 8.4, 0.5, 0.93 }, { 9.3, 0.5, 0.66 }, { 12, 0.5, 0.66 }))),
		nuvem = { { 3.4, 5.2, 0.5, 0.33, 0.13 }, { 3.4, 5.2, 0.33, 0.5, 0.13 } } },
	mira = { dura = 11, voce = { { 0, 0.5, 0.55 } }, muros = { { 0.36, 0.40, 0.10, 0.02 }, { 0.58, 0.64, 0.10, 0.02 }, { 0.40, 0.72, 0.02, 0.12 } }, laser = true,
		gente = (function() local r = {} for i, p in ipairs({ { 0.10, 0.12, 0.05, 0.42 }, { 0.42, 0.05, 0.62, 0.06 }, { 0.92, 0.18, 0.95, 0.50 }, { 0.08, 0.86, 0.26, 0.95 }, { 0.90, 0.86, 0.68, 0.95 } }) do for q = 0, 1 do local dx = q * 0.045 r[#r + 1] = { q == 0 and "atirador" or "gente", vai({ 0, p[1] + dx, -0.05 }, { 1.2 + i * 0.12, p[1] + dx, p[2] }, { 5 + i * 0.25, p[1] + dx, p[2] }, { 6.4 + i * 0.25, p[3] + dx, p[4] }, { 11, p[3] + dx, p[4] }) } end end return r end)() }
}
local function PAG() return {
	{ t = L("BEM-VINDO AO RETOLD", "WELCOME TO RETOLD"), figuras = { "turno", "fornalha", "muralha", "matilha", "mira" }, l = {
		L("O jogo é o mesmo: mesmos heists, mesmas armas, mesmo save. O que mudou é quem está do outro lado.", "Same game: same heists, same weapons, same save. What changed is who's on the other side."),
		L("A polícia pensa, cinco esquadrões caçam você, a tela ficou limpa e a Crime Spree virou roguelite.", "The police think, five squads hunt you, the screen is clean, and Crime Spree is now a roguelite."),
		L("Passe as páginas no botão Próxima. No controle, LB e RB também viram. Esc ou B sai quando quiser.", "Turn pages with the Next button. On a controller, LB and RB work too. Esc or B leaves whenever you want.") } },
	{ t = L("ELES APRENDEM COM VOCÊ", "THEY LEARN FROM YOU"), armas = { "new_m4", "huntsman", "m134", "new_mp5" }, l = {
		L("Ninguém nasce sabendo. O policial que vê a sua arma ou o seu baralho leva alguns segundos para avisar no rádio.", "Nobody knows you at first. An officer who sees your weapon or perk deck takes a few seconds to radio it in."),
		L("Mate a testemunha antes do aviso e a informação morre com ela.", "Kill the witness before the call and the information dies too."),
		L("Se a sua arma fura escudo, vêm menos escudos. Se você não sai do lugar, vem gás. Se só avança, no Death Wish uma minigun espera adiante.", "If your weapon pierces shields, fewer shields come. If you never move, gas comes. If you only push, on Death Wish a minigun waits ahead.") } },
	{ t = L("O ALVO DELES É O OBJETIVO", "THEY FIGHT FOR THE OBJECTIVE"), armas = { "saw", "flamethrower_mk2" }, l = {
		L("Um terço dos grupos segura o que você veio fazer: a broca, o cofre, o caminho até lá.", "A third of the groups hold what you came for: the drill, the vault, the way there."),
		L("Broca sozinha pode ser desligada. O rádio avisa, leva 6 segundos, e qualquer tiro no policial interrompe.", "An unattended drill can be shut down. The radio warns you, it takes 6 seconds, and any hit on the officer stops it."),
		L("Dozer azul usa lança-chamas: só do Mayhem para cima e em lugar fechado. Saia da sala: ele nega o espaço, não o corredor.", "The blue dozer has a flamethrower: only on Mayhem and up, only indoors. Leave the room: it denies the space, not the corridor.") } },
	{ e = "matilha", t = L("MATILHA", "THE PACK"), sub = L("Quinze com submetralhadora. Líder: Presa.", "Fifteen with SMGs. Leader: Fang."), l = {
		L("Três bandos por lados diferentes. Dois atacam, um descansa, e somem na fumaça.", "Three packs from different sides. Two attack, one rests, and they vanish in smoke."),
		L("Na terceira vez, vêm os três juntos.", "The third time, all three come together."),
		L("Como vencer: costas na parede, ninguém sozinho, e guarde munição para a terceira ida.", "How to win: back to a wall, nobody alone, and save ammo for the third run.") } },
	{ e = "muralha", t = L("MURALHA", "THE WALL"), sub = L("Seis escudos e a tropa atrás. Líder: Bastião.", "Six shields with troops behind. Leader: Bastion."), l = {
		L("Avançam 3,5 metros calados, param e atiram. Só atiram parados.", "They advance 3.5 meters in silence, stop and shoot. They only fire standing still."),
		L("Dando a volta, a parede precisa girar: essa é a brecha.", "Go around and the wall has to turn: that's your opening."),
		L("Como vencer: flanco, granada atrás dos escudos, ou arma que fura escudo.", "How to win: flank, throw a grenade behind the shields, or use a weapon that pierces them.") } },
	{ e = "fornalha", t = L("FORNALHA", "FURNACE"), sub = L("Dois dozers de fogo com escolta. Líder: Brasa.", "Two flamethrower dozers with escorts. Leader: Ember."), l = {
		L("Vêm por dois lados e fecham a sala. O dozer não anda sem a escolta.", "They come from two sides and close the room. The dozer won't move without its escort."),
		L("O fogo alcança 10 metros. Longe dele, não passa de uma lanterna.", "The fire reaches 10 meters. Beyond that, it's just a light."),
		L("Como vencer: mate a escolta para parar o dozer, e saia antes que as duas portas fechem.", "How to win: kill the escort to stop the dozer, and leave before both doors close.") } },
	{ e = "turno", t = L("TURNO DA NOITE", "NIGHT SHIFT"), sub = L("Doze silenciados, em três times. Líder: Véspera.", "Twelve silenced officers in three teams. Leader: Vespera."), l = {
		L("Véspera prende você pela frente, Vulto vem pelos fundos, Sino pela porta. Luz, fumaça e entram juntos.", "Vespera pins you from the front, Shade takes the back, Bell the door. Flash, smoke, and they go in together."),
		L("Se Véspera sobreviver, voltam completos com um plano feito do que viram.", "If Vespera survives, they come back in full with a plan made from what they saw."),
		L("Como vencer: vigie os fundos e mate Véspera. Sem Véspera, não há volta.", "How to win: watch your back and kill Vespera. Without Vespera, there's no second visit.") } },
	{ e = "mira", t = L("MIRA FRIA", "COLD AIM"), sub = L("Dois snipers, quatro DMR e quatro fuzis. Líder: Norte.", "Two snipers, four DMRs and four rifles. Leader: North."), l = {
		L("Cinco duplas, cada uma num ângulo. O laser azul aparece antes do tiro.", "Five pairs, each on its own angle. The blue laser shows before the shot."),
		L("Mudam de lugar a cada 16 segundos, ou quando você acerta alguém.", "They move every 16 seconds, or when you hit one of them."),
		L("Como vencer: quebre a linha de visão, ande por dentro e pegue uma dupla de cada vez.", "How to win: break line of sight, move indoors and take one pair at a time.") } },
	{ t = L("ARMAS NOVAS NA MÃO DELES", "NEW WEAPONS IN THEIR HANDS"), armas = { "benelli", "x_g18c", "peacemaker", "rpk", "siltstone", "asval" }, l = {
		L("Cada assalto tem um tema: escopetas para arrombar, pistolas duplas nos flancos, revólveres, metralhadoras ou fuzis de precisão.", "Each assault has a theme: breaching shotguns, akimbo pistols on the flanks, revolvers, machine guns or marksman rifles."),
		L("O rádio diz qual é. Os esquadrões só aparecem do Mayhem para cima, um de cada vez.", "The radio tells you which. Squads only show up on Mayhem and above, one at a time."),
		L("A faixa embaixo do objetivo diz qual esquadrão está em campo e quantos restam.", "The strip under the objective tells which squad is in the field and how many are left.") } },
	{ t = L("CRIME SPREE ROGUELITE", "ROGUELITE CRIME SPREE"), armas = { "r870", "amcar", "glock_17", "m95" }, l = {
		L("Começa com uma perícia à escolha e arma pelada. Os três primeiros heists vêm do começo do modo carreira: joalheria, banco e afins. A cada heist vencido, você escolhe o que levar: perícia, arma, colete, baralho.", "You start with one skill of your choice and a bare weapon. The first three heists come from the start of career mode: jewelry store, bank and the like. After every heist you pick what to take: a skill, a weapon, armor, a deck."),
		L("Cada heist mostra o prêmio que dá. A cada 5, um esquadrão que você escolhe vem junto: derrube o líder e leve uma relíquia.", "Each heist shows the prize it gives. Every 5, a squad you pick joins in: take down its leader for a relic."),
		L("A loja gasta o pote para deixar você mais forte, e pote guardado rende juros. Peças que se completam ganham um bônus, e a build puxa mais coisas do mesmo estilo.", "The shop spends the pot to make you stronger, and a saved pot earns interest. Pieces that fit together earn a bonus, and your build attracts more of the same style."),
		L("A cada 10 heists, dá para parar e levar tudo, com cartas de loot e um visual raro em jogo. Desistiu, leva 60% do pote. Perdeu, 40%. Seu inventário de sempre não muda.", "Every 10 heists you can stop and take it all, with loot cards and a rare cosmetic at stake. Give up and you keep 60% of the pot. Lose, 40%. Your usual inventory never changes.") } },
	{ t = L("QUEM VOCÊ É, E QUEM VAI JUNTO", "WHO YOU ARE, AND WHO COMES ALONG"), armas = { "new_m4", "r870", "m95" }, l = {
		L("No alto da tela, ASSALTANTE: cada personagem tem um ganho e um preço, e vale a sequência inteira. A máscara troca quando quiser.", "At the top of the screen, HEISTER: every character has a perk and a price for the whole run. Change the mask any time."),
		L("Os três bots são fixos: fuzil, escopeta e sniper. A cada 5 heists, um deles ensina alguma coisa a você.", "The three bots are fixed: rifle, shotgun and sniper. Every 5 heists, one of them teaches you something."),
		L("Ordem para o bot: use o botão de mandar ficar, mas olhando para um lugar. O mais perto vai para lá e segura.", "Bot orders: use the stay button while looking at a spot. The closest bot goes there and holds it."),
		L("São 20 sinergias, e 3 são secretas. O ALMANAQUE guarda as que você já jogou.", "There are 20 synergies, and 3 are secret. The ALMANAC keeps the ones you have played.") } },
	{ t = L("A TELA É SUA", "THE SCREEN IS YOURS"), l = {
		L("O HUD começa limpo. Bônus, contadores, precisão e marcas voltam um por um em PAYDAY 2 Retold > HUD.", "The HUD starts clean. Buffs, counters, accuracy and markers come back one by one in PAYDAY 2 Retold > HUD."),
		L("Munição: em cima, o pente. Embaixo, só o que sobra com você.", "Ammo: the magazine on top. Below, only what's left on you."),
		L("Cada parte da polícia tem uma chave em PAYDAY 2 Retold > Polícia. Pesou no PC? Motor Leve tem um modo para PC fraco. Bom roubo.", "Every part of the police has a switch in PAYDAY 2 Retold > Police. Slow PC? The Light Engine has a weak PC mode. Good heisting.") } }
} end

local T = class()
Retold.Tutorial = T
local function tex(n) return "guis/retold/tutorial/" .. n end
local function registra()
	for _, n in ipairs({ "capacete_turno", "capacete_fornalha", "capacete_muralha", "capacete_matilha", "capacete_mira", "ponto", "nuvem" }) do
		if not DB:has(Idstring("texture"), Idstring(tex(n))) and io.file_is_readable(ART .. n .. ".dds") then BLT.AssetManager:CreateEntry(Idstring(tex(n)), Idstring("texture"), ART .. n .. ".dds") end
	end
end
function T:init(ws, fws, node)
	registra()
	self._ws, self._fws, self.n = ws, fws, Retold.tut_pag or 1
	self.pg = PAG()
	self._cheio = fws:panel():panel({ layer = ws:panel():layer() + 40 })
	self._cheio:rect({ color = Color(0.93, 0.01, 0.015, 0.03) })
	self:refaz()
end
function T:close()
	if alive(self._p) then self._ws:panel():remove(self._p) end
	if alive(self._cheio) then self._fws:panel():remove(self._cheio) end
end
for _, k in ipairs({ "texto", "botao", "pinta", "foca", "aperta", "pelo_id", "mouse_em", "mouse_moved", "mouse_pressed" }) do T[k] = function(self, ...) return Retold.seq.Tela[k](self, ...) end end
function T:input_focus() return self._foco and true or nil end -- fora dos nossos botoes, o "Voltar" do proprio jogo funciona
function T:muda(d) local n = math.max(1, math.min(#self.pg, self.n + d)) if n ~= self.n then self.n, Retold.tut_pag = n, n self:refaz() end return true end
function T:previous_page() return self:muda(-1) end
function T:next_page() return self:muda(1) end
-- os botoes ficam lado a lado: os lados andam entre eles, LB e RB viram a pagina, cima e baixo nao fazem nada
function T:passa(d)
	local a = self._foco and self._bt[self._foco]
	if not a then self:foca(self:pelo_id("proxima")) return true end
	local x, m, melhor = a.p:x()
	for i, b in ipairs(self._bt) do local v = (b.p:x() - x) * d if not b.morto and v > 0 and (not m or v < m) then m, melhor = v, i end end
	if melhor then self:foca(melhor) end
	return true
end
function T:move_left() return self:passa(-1) end
function T:move_right() return self:passa(1) end
function T:move_up() return true end
T.move_down = T.move_up
-- com um botao em foco o jogo nao deixa voltar: a saida e por aqui, na fila do menu
function T:sai()
	if self._saiu then return true end
	self._saiu = true
	Retold.tut_pag = self.n == #self.pg and 1 or self.n
	local m = managers.menu:active_menu()
	if m then m.logic:navigate_back(true) end
	return true
end
function T:back_pressed() if self._foco then return self:sai() end end
function T:confirm_pressed() if not self._foco then return self:passa(-1) end return self:aperta(self._foco) end
function T:refaz()
	local raiz = self._ws:panel()
	if alive(self._p) then raiz:remove(self._p) end
	self._p = raiz:panel({ layer = raiz:layer() + 60 })
	local antes = self._foco and self._bt and self._bt[self._foco]
	self._bt, self._foco, self.an = {}, nil, nil
	local W, H, g = raiz:w(), raiz:h(), self.pg[self.n]
	local cor = g.e and COR[g.e] or Color.white
	self:texto(self._p, g.t, 44, cor, 0, 6, W * 0.75, 50)
	self:texto(self._p, self.n .. "/" .. #self.pg, 22, AMAR, W - 120, 14, 120, 30, { align = "right" })
	local ty, tw = 74, W * 0.46
	if g.sub then self:texto(self._p, g.sub, 22, AMAR, 0, 58, tw + 60, 28) ty = 100 end
	for i, l in ipairs(g.l) do
		local venc = g.e and i == #g.l
		local p = self._p:panel({ x = 0, y = ty, w = tw, h = 118, layer = 2 })
		p:rect({ color = ESC })
		p:rect({ color = venc and AMAR or cor, w = 4, layer = 1 })
		self:texto(p, l, 27, venc and AMAR or Color.white, 18, 8, tw - 32, 102, { wrap = true })
		ty = ty + 126
	end
	local px, pw, ph = W * 0.5, W * 0.5, H - 150
	if g.e then
		local m = self._p:panel({ x = px, y = 74, w = pw, h = ph, layer = 2 })
		m:rect({ color = Color(0.9, 0.035, 0.045, 0.07) })
		m:bitmap({ texture = tex("capacete_" .. g.e), x = pw * 0.5 - ph * 0.42, y = ph * 0.08, w = ph * 0.84, h = ph * 0.84, alpha = 0.22, layer = 1 })
		self:monta_mapa(m, MAPA[g.e], cor)
		self._p:bitmap({ texture = tex("capacete_" .. g.e), x = W - 212, y = -6, w = 78, h = 78, layer = 5 })
		self:texto(m, L("O ponto branco é você", "The white dot is you"), 16, Color(0.8, 1, 1, 1), 10, ph - 26, 300, 20)
	elseif g.figuras then
		for i, e in ipairs(g.figuras) do
			local c, l = (i - 1) % 3, math.floor((i - 1) / 3)
			local s = pw / 3
			self._p:bitmap({ texture = tex("capacete_" .. e), x = px + c * s + (l == 1 and s / 2 or 0), y = 84 + l * s * 1.05, w = s, h = s, layer = 2 })
		end
	elseif g.armas then
		local s = pw / 2
		for i, id in ipairs(g.armas) do
			local ok, t = pcall(function() return managers.blackmarket:get_weapon_icon_path(id) end)
			local p = self._p:panel({ x = px + ((i - 1) % 2) * s + 6, y = 80 + math.floor((i - 1) / 2) * (s * 0.5 + 10), w = s - 12, h = s * 0.5, layer = 2 })
			p:rect({ color = ESC })
			if ok and t and DB:has(Idstring("texture"), Idstring(t)) then p:bitmap({ texture = t, x = 14, y = 8, w = s - 40, h = (s - 40) / 2, layer = 1, stream = true }) end
		end
	end
	local y = H - 58
	local function b(txt, x, w, f, o) o = o or {} o.acao = true local p = self:botao(x, y, w, 46, f, o) self:texto(p, txt, 22, o and o.letra or Color.white, 6, 0, w - 12, 46, { align = "center" }) end
	b(L("< Anterior", "< Back"), 0, 150, function() self:muda(-1) end, { morto = self.n == 1, id = "anterior" })
	if g.e and not (managers.network and managers.network:session()) then b(L("Treinar contra eles", "Practice against them"), 366, 250, function() self:treina(g.e) end, { letra = cor, id = "treinar" }) end
	local fim = self.n == #self.pg
	b(fim and L("Fim", "Done") or L("Próxima >", "Next >"), 158, 200, function() if fim then self:sai() else self:muda(1) end end, { id = "proxima", cor = Color(1, 0.30, 0.64, 1), forte = Color(1, 0.45, 0.75, 1), letra = Color.black })
	self._foco = self:pelo_id(antes and antes.id == "anterior" and "anterior" or "proxima") -- A (ou Enter) segue virando para o mesmo lado
	self:pinta()
end
function T:monta_mapa(p, M, cor)
	local w, h = p:w(), p:h()
	local A = { p = p, M = M, w = w, h = h, g = {}, n = {}, f = {}, r = {}, t = 0 }
	for _, m in ipairs(M.muros or {}) do p:rect({ x = m[1] * w, y = m[2] * h, w = math.max(3, m[3] * w), h = math.max(3, m[4] * h), color = Color(1, 0.42, 0.46, 0.55), layer = 2 }) end
	for i, x in ipairs(M.gente) do
		local k = x[1]
		local s = k == "tanque" and 26 or 13
		A.g[i] = k == "escudo" and p:rect({ w = w * 0.082, h = 8, color = cor, layer = 5 }) or p:bitmap({ texture = tex("ponto"), w = s, h = s, color = k == "tanque" and Color(1, 0.25, 0.5, 1) or cor, layer = 5 })
		if M.laser and k == "atirador" then A.r[i] = p:polyline({ line_width = 2, color = Color(0.75, 0.45, 0.85, 1), layer = 3 }) end
		if M.tiro and k == "gente" then A.r[i] = p:polyline({ line_width = 1.5, color = Color(0.8, 1, 0.85, 0.4), layer = 3 }) end
	end
	for i, x in ipairs(M.nuvem or {}) do A.n[i] = p:bitmap({ texture = tex("nuvem"), w = x[5] * w * 2, h = x[5] * w * 2, color = Color(1, 0.8, 0.82, 0.86), layer = 6 }) A.n[i]:set_center(x[3] * w, x[4] * h) end
	for i, x in ipairs(M.fogo or {}) do A.f[i] = p:bitmap({ texture = tex("nuvem"), w = x[5] * w * 2, h = x[5] * w * 2, color = Color(1, 1, 0.45, 0.12), layer = 6 }) A.f[i]:set_center(x[3] * w, x[4] * h) end
	A.voce = p:bitmap({ texture = tex("ponto"), w = 18, h = 18, color = Color.white, layer = 7 })
	self.an = A
	self:anima(0)
end
local function onde(l, t)
	local a = l[1]
	if t <= a[1] then return a[2], a[3] end
	for i = 2, #l do local b = l[i] if t < b[1] then local f = (t - a[1]) / math.max(0.01, b[1] - a[1]) f = f * f * (3 - 2 * f) return a[2] + (b[2] - a[2]) * f, a[3] + (b[3] - a[3]) * f end a = b end
	return a[2], a[3]
end
local function brilho(x, t) return t < x[1] and 0 or t > x[2] and 0 or math.min(1, (t - x[1]) / 0.5, (x[2] - t) / 0.5) end
function T:anima(dt)
	local A = self.an
	if not A or not alive(A.p) then return end
	local M = A.M
	A.t = (A.t + dt) % M.dura
	local t, w, h = A.t, A.w, A.h
	local vx, vy = onde(M.voce, t)
	A.voce:set_center(vx * w, vy * h)
	for i, g in ipairs(A.g) do
		local x, y = onde(M.gente[i][2], t)
		g:set_center(x * w, y * h)
		g:set_visible(x > 0 and x < 1 and y > -0.01 and y < 1.01)
		local r = A.r[i]
		if r then
			local liga = false
			if M.tiro then for _, z in ipairs(M.tiro) do if t > z[1] and t < z[2] and math.floor(t * 7 + i * 1.7) % 3 == 0 then liga = true end end
			else local x2, y2 = onde(M.gente[i][2], math.max(0, t - 0.15)) liga = math.abs(x - x2) + math.abs(y - y2) < 0.001 and y > 0 end
			r:set_visible(liga)
			if liga then r:set_points({ Vector3(x * w, y * h, 0), Vector3(vx * w, vy * h, 0) }) end
		end
	end
	for i, x in ipairs(M.nuvem or {}) do A.n[i]:set_alpha(0.95 * brilho(x, t)) end
	for i, x in ipairs(M.fogo or {}) do A.f[i]:set_alpha(brilho(x, t) * (0.6 + 0.35 * math.abs(math.sin(t * 520 + i * 57)))) end
end
function T:update(t, dt) self:anima(math.min(dt or 0.016, 0.1)) end
function T:treina(e)
	managers.system_menu:show({ title = L("TREINO", "PRACTICE"), text = L("Abre a Joalheria sozinho, em Mayhem, com os bots e o seu equipamento. O esquadrão chega no primeiro assalto. Saia quando quiser.", "Opens Jewelry Store in single player, on Mayhem, with bots and your own loadout. The squad arrives in the first assault. Leave whenever you want."), button_list = {
		{ text = managers.localization:text("dialog_yes"), callback_func = function()
			Global.retold_treino = e
			Global.game_settings.team_ai, Global.game_settings.team_ai_option = true, 1
			MenuCallbackHandler:play_single_player()
			MenuCallbackHandler:start_single_player_job({ job_id = "jewelry_store", difficulty = "easy_wish" })
		end },
		{ text = managers.localization:text("dialog_no"), cancel_button = true } } })
end
Hooks:PostHook(MenuComponentManager, "init", "Retold_tutorial_tela", function(self)
	self._active_components[NO] = {
		create = function(node) if node and not self._ret_tut then self._ret_tut = T:new(self._ws, self._fullscreen_ws, node) self:register_component(NO, self._ret_tut) end end,
		close = function() if self._ret_tut then self._ret_tut:close() self._ret_tut = nil self:unregister_component(NO) end end
	}
end)
