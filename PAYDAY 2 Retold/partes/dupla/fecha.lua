-- FECHAR O JOGO DE DENTRO DE UM HEIST COM DOIS JOGADORES: a engine cai ao fechar com o corpo de jogador que criamos (medido em 31/12/2026). Passando pelo menu inicial ela desmonta tudo certo; entao o jogo volta ao menu e fecha sozinho de la
if not Global.retold_fecha then return end
Hooks:PostHook(MenuSetup, "update", "Retold_dupla_fecha", function()
	if not Global.retold_fecha then return end
	Global.retold_fecha = nil
	setup:quit()
end)
