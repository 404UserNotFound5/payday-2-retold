dofile(ModPath .. "base.lua")
local M = IATatica
local ID = "ia_tatica_menu"
local T = {
	iat_titulo = "Policia (IA Tatica " .. M.versao .. ")", iat_desc = "Policia nova. Cada parte liga e desliga separada; vale na hora.",
	iat_ligado = "Ligar a IA Tatica", iat_ligado_d = "Chave geral. Na partida, F8 faz o mesmo.",
	iat_nivel = "Nivel", iat_nivel_d = "Muda tudo: pressa dos grupos, reforco e quanto demoram para achar voce. Tatico = o que voce ja jogou.",
	iat_n1 = "Leve", iat_n2 = "Tatico", iat_n3 = "Brutal",
	iat_fila = "1. Reacao mais rapida", iat_fila_d = "Triplica o limite de decisoes por segundo da policia. Desligue se o jogo ficar pesado.",
	iat_grupos = "2. Grupos nao empacam", iat_grupos_d = "O grupo segue quando 60% chegaram, sem esperar o ultimo.",
	iat_invasao = "3. Invadir juntos", iat_invasao_d = "Um grupo pronto espera ate 6 s por outro. Sozinho, so entra na hora se voce cair.",
	iat_granadas = "4. Granadas na invasao", iat_granadas_d = "Fumaca e luz perto de voce quando invadem, no intervalo normal do jogo.",
	iat_esquadroes = "5. Esquadroes mistos", iat_esquadroes_d = "Escudo ou medico junto dos rifles, e medico junto dos dozers.",
	iat_reposicao = "6. Reforco pelo seu ritmo", iat_reposicao_d = "Ate 3 grupos nascem ao mesmo tempo enquanto faltar gente. Quem encalha sai de cena.",
	iat_frentes = "7. Comandante de rotas", iat_frentes_d = "Divide a policia pelos caminhos do mapa: nenhum leva mais de 40% se houver outro.",
	iat_escolta = "8. Dozer com escolta", iat_escolta_d = "O dozer espera ate 8 s pelo grupo. A menos de 8 m de voce, ataca na hora.",
	iat_estimada = "9. Policia nao adivinha", iat_estimada_d = "Se ninguem ve nem ouve voce, eles vao para onde voce foi visto por ultimo.",
	iat_adapta = "10. Descobrir seu perk deck", iat_adapta_d = "Eles testam, observam e avisam por radio. Mate quem viu antes do radio e a informacao se perde.",
	iat_armas = "11. Descobrir sua arma", iat_armas_d = "Lembram das duas armas que voce mais usa: distancia, cadencia e se furam escudo. A principal fura? Quase nao mandam escudo.",
	iat_letreiros = "Letreiros de teste", iat_letreiros_d = "Mostra a estrategia da policia e o que ela acha que voce usa. Na partida, F9 faz o mesmo.",
	iat_lugar = "Lugar dos letreiros", iat_lugar_d = "Mude se ficar em cima de outra coisa do HUD.",
	iat_l1 = "Esquerda", iat_l2 = "Direita", iat_l3 = "Topo, no meio",
	iat_avisos = "Mostrar o radio na tela", iat_avisos_d = M.LIMPA and "Mostra so o perigo: gas, dozer azul, cerco, minigun, metralhadora e cloaker." or "Mostra so o importante: gas, dozer azul, cerco e no maximo uma estrategia por assalto. O resto fica no letreiro.",
	iat_voz = "Voz da central", iat_voz_d = "Falas em ingles so no que importa: gas, dozer azul, cerco, prisao e no maximo uma estrategia por assalto.",
	iat_selar = "12. Selar e invadir", iat_selar_d = "Escudos tomam uma porta sem entrar, e outro grupo entra pela outra.",
	iat_recuar = "13. Recuar e juntar", iat_recuar_d = "Grupo que perdeu mais da metade volta e tenta de novo com outro.",
	iat_aprender = "14. Aprender taticas", iat_aprender_d = "Medem qual tatica te machuca mais e evitam a entrada que falhou.",
	iat_alvo = "15. Trocar de alvo", iat_alvo_d = "Se voce acampar 50 s, um grupo vai atras de refens ou bolsas.",
	iat_alto = "16. Trancar ponto alto", iat_alto_d = "Se voce esta em cima, nao sobem sozinhos: seguram e esperam outro grupo ou uma brecha.",
	iat_moral = "17. Respiro entre assaltos", iat_moral_d = "No fim do assalto todos vao embora. No Leve e no Tatico, matar o lider para o grupo.",
	iat_dozer = "18. Dozer certo", iat_dozer_d = "Primeiro o dozer certo para a sua distancia, depois os outros: verde, preto e caveira se revezam. Nasce do lado com menos policia.",
	iat_formacao = "19. Formacao", iat_formacao_d = "Medico entra por ultimo. Se seu tiro pega varios, guardam mais distancia.",
	iat_combo = "20. Taser e cloaker", iat_combo_d = "Quando um taser te pega, chamam cloaker, com aviso de voz.",
	iat_relatorio = "21. Relatorio", iat_relatorio_d = "No fim de cada assalto, mostra no chat o que descobriram e o que funcionou.",
	iat_agua = "26. Agua", iat_agua_d = "A menos de 35 m andando, em lugar fechado, cada policial escorre para a area vizinha que ainda tem lugar e tranca as portas.",
	iat_pool = "27. Armas pelo lugar", iat_pool_d = "Cada grupo nasce com um tema pelo lugar: entrada, flanco, silencioso, base, supressao, vigia ou fogo.",
	iat_gas = "28. Gas", iat_gas_d = "Parado 15 s no mesmo lugar fechado, com gente te vendo: avisam e jogam gas. No maximo uma vez por minuto.",
	iat_fogo = "29. Dozer azul", iat_fogo_d = "Dozer com lanca-chamas, com 75% da vida do minigun, que cola em voce e te mantem no fogo. Um por vez, nasce so em lugar fechado, com aviso no radio.",
	iat_guarda = "22. Guardar objetivo", iat_guarda_d = "Mandam gente esperar no marcador da missao antes de voce chegar.",
	iat_ancora = "23. Minigun ancora", iat_ancora_d = "Um por vez: fica de longe negando o espaco, enquanto outros entram.",
	iat_refugio = "24. Tomar seu refugio", iat_refugio_d = "Aprendem para onde voce foge e mandam um grupo para la.",
	iat_respiro = "25. Respiro", iat_respiro_d = "Limita quantos miram em voce, e menos ainda quando voce esta mal. FACILITA: ligue so se achar injusto.",
	iat_direto = "30. Andar sem parar", iat_direto_d = "Longe de voces, o policial calcula o proximo trecho enquanto anda, em vez de parar em cada area. Perto, nada muda.",
	iat_foco = "31. Foco nos jogadores", iat_foco_d = "Bots e jokers ainda distraem alguns policiais, mas a maioria prefere jogadores de verdade.",
	iat_botfraco = "32. Bots mais fracos", iat_botfraco_d = "Contra a policia, bots dao metade do dano de tiro e jokers 80%. Mais policiais chegam ate voce. Desligue se seu time ficar fraco demais.",
	iat_joker = "33. Jokers aguentam mais", iat_joker_d = "Joker sofre no maximo um golpe a cada 0,8 s, como voce tem protecao entre golpes. As pericias continuam valendo.",
	iat_folego = "34. Folego ao levantar", iat_folego_d = "Por 6 s depois que voce levanta, nenhum grupo novo invade e nao cai granada nem gas. Quem ja estava dentro continua.",
	iat_onda = "35. Ataque em ondas", iat_onda_d = "Os grupos prontos seguram e entram todos na mesma batida: 9 s de entrada a cada 20 s.",
	iat_final = "36. Empurrao final", iat_final_d = "Nos ultimos 25 s do ataque total, todo grupo pronto entra na hora, sem esperar ninguem.",
	iat_premio = "37. Premio do dozer", iat_premio_d = "Se um jogador mata um dozer, nenhum grupo novo invade por 8 s.",
	iat_papel = "38. Papel pela arma", iat_papel_d = "Grupo de precisao ou metralhadora segura de longe ate 25 s, enquanto os outros entram.",
	iat_semlider = "39. Sem lider, recua", iat_semlider_d = "Se o lider morre no meio da invasao, o grupo volta e se reorganiza. Uma vez por grupo.",
	iat_cacada = "40. Cacada", iat_cacada_d = "Se te veem correr para outro lugar, os dois grupos mais perto vao atras na hora.",
	iat_lado = "41. Trocar de lado", iat_lado_d = "Entrada onde morreu gente pesa quatro vezes mais: tentam outro caminho mais cedo.",
	iat_pinca = "42. Pinca", iat_pinca_d = "Quem invade escolhe parceiro do lado oposto ao seu.",
	iat_sufoco = "43. Sem folga", iat_sufoco_d = "Se ninguem te ve ha 5 s, mandam reforco e dois grupos para onde te viram.",
	iat_medico = "44. Medico com prioridade", iat_medico_d = "O medico anda atras do dozer, taser ou escudo e guarda a cura para eles. Mesmo alcance e mesma espera do jogo.",
	iat_perfil = "45. Perfil por jogador", iat_perfil_d = "Com mais gente na sala, cada jogador tem uma ficha: quem nao fura escudo ou esta sozinho recebe a tropa que mais o incomoda.",
	iat_estilo = "46. Personalidade", iat_estilo_d = "Avancou sem parar: minigun a frente. Parou: gas, dozers de perto e tasers. Na hora de fugir: tasers e cloakers, quase sem dozer.",
	iat_giro = "47. Minigun avisa", iat_giro_d = "Quando o minigun volta a mirar em voce, a primeira rajada de 0,8 s passa ao lado. Depois, dano normal.",
	iat_lideres = "48. Esquadroes com lider", iat_lideres_d = "Do Mayhem para cima. Vem o que mais incomoda o seu jeito de jogar e a sua arma. Derrubar o lider da 8 s de respiro.",
	iat_disputa = "49. Disputar o objetivo", iat_disputa_d = "Um terco dos grupos cuida do que voces vieram fazer: segura o lugar, o caminho ate la e as portas em volta.",
	iat_sabota = "50. Sabotar a furadeira", iat_sabota_d = "Furadeira sozinha pode ser desligada por um policial. O radio avisa, ele leva 6 s e qualquer tiro nele interrompe.",
	iat_chegada = "51. Chegar mais rapido", iat_chegada_d = "Longe de voces, os grupos saem logo da porta onde nasceram e correm em pe. Antes ficavam uns 10 s parados e corriam agachados.",
	iat_forca = "52. Forca justa", iat_forca_d = "O jogo conta quem esta de pe no segundo em que o assalto comeca. Quem estava no chao cortava o assalto inteiro pela metade.",
	iat_gensec = "53. Seguranca particular", iat_gensec_d = "Nos bancos, os primeiros a chegar sao os segurancas da GenSec: poucos, e so para segurar um lugar entre voces e o dinheiro.",
	iat_barra_turno = "TURNO DA NOITE EM SERVIÇO", iat_barra_fornalha = "FORNALHA ACESA", iat_barra_muralha = "MURALHA AVANÇANDO", iat_barra_matilha = "MATILHA À SOLTA", iat_barra_mira = "MIRA FRIA EM POSIÇÃO",
	iat_publico = "Permitir em salas publicas", iat_publico_d = "Desligado: em sala publica, a policia fica original."
}
Hooks:Add("LocalizationManagerPostInit", "IATatica_textos", function(loc) loc:add_localized_strings(Retold and Retold.menu and Retold:menu(T, loc) or T) end)
Hooks:Add("MenuManagerSetupCustomMenus", "IATatica_cria", function() MenuHelper:NewMenu(ID) end)
Hooks:Add("MenuManagerPopulateCustomMenus", "IATatica_itens", function()
	MenuCallbackHandler.iat_chave = function(_, item) M.cfg[item:name():gsub("^iat_item_", "")] = item:value() == "on" M.vt = nil M:salva() end
	MenuCallbackHandler.iat_nivel = function(_, item) M.cfg.nivel = tonumber(item:value()) M:salva() end
	MenuCallbackHandler.iat_lugar = function(_, item) M.cfg.lugar = tonumber(item:value()) M:salva() end
	local p = 100
	local function chave(k) p = p - 1 MenuHelper:AddToggle({ id = "iat_item_" .. k, title = "iat_" .. k, desc = "iat_" .. k .. "_d", callback = "iat_chave", value = M.cfg[k], menu_id = ID, priority = p }) end
	chave("ligado")
	p = p - 1
	MenuHelper:AddMultipleChoice({ id = "iat_item_nivel", title = "iat_nivel", desc = "iat_nivel_d", callback = "iat_nivel", items = { "iat_n1", "iat_n2", "iat_n3" }, value = M.cfg.nivel, menu_id = ID, priority = p })
	p = p - 1
	MenuHelper:AddDivider({ id = "iat_div", size = 16, menu_id = ID, priority = p })
	local ordem = {} -- pela numeracao do texto; as novas ficavam no meio e ninguem achava
	for _, k in ipairs(M.partes) do ordem[#ordem + 1] = k end
	table.sort(ordem, function(a, b) return tonumber(T["iat_" .. a]:match("^%d+")) < tonumber(T["iat_" .. b]:match("^%d+")) end)
	for _, k in ipairs(ordem) do chave(k) end
	p = p - 1
	MenuHelper:AddDivider({ id = "iat_div2", size = 16, menu_id = ID, priority = p })
	if not M.LIMPA then
	chave("letreiros")
	p = p - 1
	MenuHelper:AddMultipleChoice({ id = "iat_item_lugar", title = "iat_lugar", desc = "iat_lugar_d", callback = "iat_lugar", items = { "iat_l1", "iat_l2", "iat_l3" }, value = M.cfg.lugar, menu_id = ID, priority = p })
	end
	chave("avisos")
	chave("voz")
	chave("publico")
end)
Hooks:Add("MenuManagerBuildCustomMenus", "IATatica_monta", function(_, nodes)
	nodes[ID] = MenuHelper:BuildMenu(ID)
	MenuHelper:AddMenuItem(Retold:no(nodes), ID, "iat_titulo", "iat_desc")
end)
