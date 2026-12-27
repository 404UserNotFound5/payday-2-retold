dofile(ModPath .. "base.lua")
local M, ID = MotorLeve, "motor_leve_menu"
local T = {
	ml_titulo = "Motor Leve", ml_desc = "Menos processamento por quadro, com o mesmo visual.",
	ml_ligado = "Ligar o Motor Leve", ml_ligado_d = "Chave geral. Vale na hora.",
	ml_conquistas = "1. Conquistas sem peso", ml_conquistas_d = "O jogo relia todas as conquistas a cada quadro. Agora, duas vezes por segundo.",
	ml_fila = "2. Fila da IA enxuta", ml_fila_d = "Mesmas decisoes, na mesma ordem, sem reler a lista a cada tarefa.",
	ml_ritmo = "3. Ritmo por tempo", ml_ritmo_d = "Policial longe ou fora da vista pensa por tempo, nao por quadro. A dificuldade deixa de mudar com o seu FPS.",
	ml_chao = "4. Chao mais barato", ml_chao_d = "Menos raios para achar o piso de quem esta longe ou fora da vista.",
	ml_fraco = "Modo PC fraco", ml_fraco_d = "Baixa sombra, texturas, efeitos e filtros. Desligar devolve as suas opcoes. Para ganhar mais, diminua tambem a resolucao no menu do jogo.",
	ml_vida = "5. Conta de vida e colete", ml_vida_d = "O jogo refazia a conta das pericias a cada quadro. Agora 10 vezes por segundo, e na hora quando voce toma dano ou cura."
}
Hooks:Add("LocalizationManagerPostInit", "MotorLeve_textos", function(loc) loc:add_localized_strings(Retold and Retold.menu and Retold:menu(T, loc) or T) end)
Hooks:Add("MenuManagerSetupCustomMenus", "MotorLeve_cria", function() MenuHelper:NewMenu(ID) end)
Hooks:Add("MenuManagerPopulateCustomMenus", "MotorLeve_itens", function()
	MenuCallbackHandler.ml_chave = function(_, item) M.cfg[item:name():gsub("^ml_item_", "")] = item:value() == "on" M:salva() end
	local p = 50
	local function chave(k) p = p - 1 MenuHelper:AddToggle({ id = "ml_item_" .. k, title = "ml_" .. k, desc = "ml_" .. k .. "_d", callback = "ml_chave", value = M.cfg[k], menu_id = ID, priority = p }) end
	chave("ligado")
	p = p - 1 MenuHelper:AddDivider({ id = "ml_div", size = 16, menu_id = ID, priority = p })
	for _, k in ipairs(M.partes) do chave(k) end
	p = p - 1 MenuHelper:AddDivider({ id = "ml_div2", size = 16, menu_id = ID, priority = p })
	MenuCallbackHandler.ml_fraco = function(_, item) if item:value() == "on" then M:fraco_liga() else M:fraco_desliga() end end
	p = p - 1 MenuHelper:AddToggle({ id = "ml_item_fraco", title = "ml_fraco", desc = "ml_fraco_d", callback = "ml_fraco", value = M.cfg.fraco_antes ~= "", menu_id = ID, priority = p })
end)
Hooks:Add("MenuManagerBuildCustomMenus", "MotorLeve_monta", function(_, nodes)
	nodes[ID] = MenuHelper:BuildMenu(ID)
	MenuHelper:AddMenuItem(Retold:no(nodes), ID, "ml_titulo", "ml_desc")
end)
