-- a ultima da fila: com tudo carregado, liga o segundo jogador ao jogo
local D = Retold and Retold.j2
if D and D.liga_jogo then local ok, e = pcall(D.liga_jogo) if not ok then log("[Retold] dupla: ligar " .. tostring(e)) end end
