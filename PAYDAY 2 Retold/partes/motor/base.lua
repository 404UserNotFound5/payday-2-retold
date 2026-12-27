if MotorLeve then return end
local PASTA = ModPath
MotorLeve = { arquivo = SavePath .. "motor_leve.json", erros = {}, cfg = { ligado = true, conquistas = true, fila = true, ritmo = true, chao = true, vida = true, fraco_antes = "" } }
local M = MotorLeve
M.partes = { "conquistas", "fila", "ritmo", "chao", "vida" }
local f = io.open(M.arquivo, "r")
if f then local ok, d = pcall(json.decode, f:read("*all")) f:close() if ok and type(d) == "table" then for k, v in pairs(d) do if type(M.cfg[k]) == type(v) then M.cfg[k] = v end end end end
-- L guarda direto se cada parte vale: estas funcoes rodam dezenas de vezes por quadro
M.L = {}
function M:aplica() for _, p in ipairs(self.partes) do self.L[p] = self.cfg.ligado and self.cfg[p] and (self.erros[p] or 0) < 3 end end
function M:salva() self:aplica() local a = io.open(self.arquivo, "w") if a then a:write(json.encode(self.cfg)) a:close() end end
function M:falhou(p, e)
	self.erros[p] = (self.erros[p] or 0) + 1
	log("[Motor Leve] erro em " .. p .. ": " .. tostring(e))
	self:aplica()
end
M:aplica()
dofile(PASTA .. "fraco.lua")
