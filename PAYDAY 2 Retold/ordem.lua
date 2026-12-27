-- Roda uma vez, antes do primeiro script do jogo que nos interessa. O VanillaHUD Plus agora e um mod separado e intacto: a policia, o medidor e o Motor Leve
-- continuam rodando antes dele, e o controle, as regras e a camada do HUD (por_cima.lua) entram no fim da fila de cada script, depois dele.
if RetoldTarde then return end
RetoldTarde = {}
-- Em um PC novo o HUD ja comeca com a tela limpa do Retold. Quem ja tem opcoes dele fica com as suas. Tem de ser antes de o HUD ler o arquivo
if not io.file_is_readable(SavePath .. "VanillaHUD_v3.json") then
	local a = io.open(ModPath .. "hud_padrao.json", "r")
	if a then local s = a:read("*all") a:close() local b = io.open(SavePath .. "VanillaHUD_v3.json", "w") if b then b:write(s) b:close() end end
end
local T, M = BLT and BLT.hook_tables and BLT.hook_tables.post, ModInstance
if type(T) ~= "table" or not M then return end -- SuperBLT mudou por dentro: retold.lua roda tudo de uma vez
dofile(ModPath .. "tarde.lua") -- o dofile do SuperBLT nao devolve nada: a lista vem em RetoldFila
for _, id in ipairs(RetoldFila) do
	T[id] = T[id] or {}
	table.insert(T[id], { mod = M, script = "retold_tarde.lua" })
	RetoldTarde[id] = true
end
