if ControlePro then return end
ControlePro = { arquivo = SavePath .. "controle_pro.json", erros = 0, cfg = { ligado = true, zona = 5, curva = 2, geral = 100, mirando = 100, zoom = true, giro = true, ajuda = 60, botoes = 1 } }
local M = ControlePro
M.CURVAS = { -- do quanto empurrou (0 a 1) para o quanto da velocidade
	function(m) return m end, -- linear
	function(m) return 0.7 * m + 0.3 * m * m * m end, -- dinamica: responde ja no comeco e guarda o resto para a borda
	function(m) return m * m end -- precisa: a curva de potencia dos jogos que comecam devagar
}
local f = io.open(M.arquivo, "r")
if f then local ok, d = pcall(json.decode, f:read("*all")) f:close() if ok and type(d) == "table" then for k, v in pairs(d) do if type(M.cfg[k]) == type(v) then M.cfg[k] = v end end end end
M.cfg.curva = math.max(1, math.min(3, math.floor(M.cfg.curva))) M.cfg.botoes = math.max(1, math.min(3, math.floor(M.cfg.botoes)))
function M:salva() local a = io.open(self.arquivo, "w") if a then a:write(json.encode(self.cfg)) a:close() end end
function M:ativo() return self.cfg.ligado and self.erros < 3 end
