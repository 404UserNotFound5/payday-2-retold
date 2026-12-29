dofile(ModPath .. "base.lua")
local M, ID = ControlePro, "controle_pro_menu"
local T = {
	cp_titulo = "Controle Pro", cp_desc = "Mira de controle para Xbox e PlayStation. So muda algo se voce joga com controle.",
	cp_ligado = "Ligar o Controle Pro", cp_ligado_d = "Desligado: a mira de controle original do jogo.",
	cp_zona = "Zona morta (%)", cp_zona_d = "Quanto mexer antes de responder. Comece em 5. Se a mira andar sozinha, suba de 1 em 1.",
	cp_curva = "Curva", cp_curva_d = "Dinamica responde logo no comeco e acelera na borda. Linear e um para um. Precisa comeca devagar.",
	cp_c1 = "Linear", cp_c2 = "Dinamica", cp_c3 = "Precisa",
	cp_geral = "Velocidade (%)", cp_geral_d = "Sem mirar. Soma com a sensibilidade do proprio jogo.",
	cp_mirando = "Velocidade mirando (%)", cp_mirando_d = "Com a mira levantada.",
	cp_zoom = "Ajustar ao zoom", cp_zoom_d = "Com luneta, a mira anda a mesma distancia na tela, sem disparar.",
	cp_giro = "Giro rapido na borda", cp_giro_d = "Perto do limite para o lado, a virada acelera aos poucos, sem degrau.",
	cp_ajuda = "Ajuda de mira (%)", cp_ajuda_d = "Freia de leve perto do inimigo e acompanha quem anda, so enquanto voce mexe. Empurrou forte, ela solta. 0 desliga.",
	cp_botoes = "Nome dos botoes", cp_botoes_d = "Automatico reconhece o PlayStation direto. Pelo Steam Input ele aparece como Xbox: escolha PlayStation aqui.",
	cp_b1 = "Automatico", cp_b2 = "Xbox", cp_b3 = "PlayStation"
}
Hooks:Add("LocalizationManagerPostInit", "ControlePro_textos", function(loc) loc:add_localized_strings(Retold and Retold.menu and Retold:menu(T, loc) or T) end)
Hooks:Add("MenuManagerSetupCustomMenus", "ControlePro_cria", function() MenuHelper:NewMenu(ID) end)
Hooks:Add("MenuManagerPopulateCustomMenus", "ControlePro_itens", function()
	local function nome(i) return i:name():gsub("^cp_item_", "") .. "" end
	MenuCallbackHandler.cp_chave = function(_, i) M.cfg[nome(i)] = i:value() == "on" M:salva() end
	MenuCallbackHandler.cp_numero = function(_, i) M.cfg[nome(i)] = math.floor(tonumber(i:value()) + 0.5) M:salva() end
	local p = 60
	local function base(k, d) p = p - 1 d.id, d.title, d.desc, d.value, d.menu_id, d.priority = "cp_item_" .. k, "cp_" .. k, "cp_" .. k .. "_d", M.cfg[k], ID, p return d end
	local function chave(k) MenuHelper:AddToggle(base(k, { callback = "cp_chave" })) end
	local function barra(k, a, b, s) MenuHelper:AddSlider(base(k, { callback = "cp_numero", min = a, max = b, step = s, show_value = true })) end
	local function lista(k, l) MenuHelper:AddMultipleChoice(base(k, { callback = "cp_numero", items = l })) end
	chave("ligado")
	barra("zona", 0, 25, 1) lista("curva", { "cp_c1", "cp_c2", "cp_c3" })
	barra("geral", 40, 220, 5) barra("mirando", 40, 220, 5) chave("zoom") chave("giro")
	barra("ajuda", 0, 100, 5) lista("botoes", { "cp_b1", "cp_b2", "cp_b3" })
end)
Hooks:Add("MenuManagerBuildCustomMenus", "ControlePro_monta", function(_, nodes)
	nodes[ID] = MenuHelper:BuildMenu(ID)
	MenuHelper:AddMenuItem(Retold:no(nodes), ID, "cp_titulo", "cp_desc")
end)
