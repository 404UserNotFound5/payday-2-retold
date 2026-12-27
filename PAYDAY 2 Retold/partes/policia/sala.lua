-- SALA (1.1.1). Arma ou gas que o mapa nao traz so existe em quem carregou; se o jogo de um amigo tentar criar sem ter, ele fecha.
-- Em 26/12/2026 a pistola dupla fechou o jogo de um cliente assim. Aqui o dono da sala so usa o que TODOS confirmaram ter.
local M = IATatica
if M.pool_seguro then return end
local OLA, TENHO = "iat_ola", "iat_tenho"
local function idu() return Idstring("unit") end
local function sessao() local n = managers.network return n and n.session and n:session() or nil end
local function dyn() return managers.dyn_resource, DynamicResourceManager and DynamicResourceManager.DYN_RESOURCES_PACKAGE end

-- O mapa trouxe mesmo? O que o proprio mod (ou o jogo) carregou a parte continua na memoria no mapa seguinte e pareceria "do mapa".
function M:do_mapa(k, ids)
	local d, p = dyn()
	return PackageManager:has(idu(), ids) and not (Global.iat_pedidos and Global.iat_pedidos[k]) and not (d and d.has_resource and d:has_resource(idu(), ids, p)) or false
end
function M:pediu(k) Global.iat_pedidos = Global.iat_pedidos or {} Global.iat_pedidos[k] = true end

-- Pode usar k com quem esta na sala agora?
function M:pool_seguro(k)
	local e = self.pool_ok and self.pool_ok[k]
	if not e then return false end
	if e == "mapa" then return true end
	local s = not (Global.game_settings and Global.game_settings.single_player) and sessao()
	if not s then return true end
	for id, p in pairs(s:peers()) do
		local c = self.prontos and self.prontos[id]
		if not c or c.p ~= p or not c.tem[k] then return false end -- c.p: outra pessoa na mesma vaga comeca do zero
	end
	return true
end

-- DONO: chama quem ainda nao confirmou, a cada 5 s, no maximo 40 vezes por pessoa
function M:chama_sala(t)
	if self.ola_t and t < self.ola_t and self.ola_t - t <= 5 then return end
	self.ola_t = t + 5
	local s = NetworkHelper and not (Global.game_settings and Global.game_settings.single_player) and sessao()
	if not s then return end
	self.prontos, self.chamei = self.prontos or {}, self.chamei or {}
	for id, p in pairs(s:peers()) do
		local h = self.chamei[id]
		if not h or h.p ~= p then h = { p = p, n = 0 } self.chamei[id] = h end
		local c = self.prontos[id]
		if not (c and c.p == p and c.fim) and h.n < 40 then h.n = h.n + 1 NetworkHelper:SendToPeer(id, OLA, "1") end
	end
end
function M:confirmou(id, texto)
	local s = sessao()
	local p = s and s:peers()[id]
	if not p or not Network:is_server() then return end
	local fim, l = tostring(texto):match("^(%d)|([%w,]*)$")
	if not fim then return end
	local tem, n = {}, 0
	for k in l:gmatch("[^,]+") do if self.POOL[k] or k == "gas" or k == "esq" then tem[k] = true n = n + 1 end end
	self.prontos = self.prontos or {}
	self.prontos[id] = { p = p, tem = tem, fim = fim == "1" }
	if fim == "1" then log("[IA Tatica] jogador " .. id .. " tem " .. n .. " armas do mod prontas") end
end

-- CLIENTE: o dono chamou; carrega as armas e responde quais tem
function M:responde(id)
	local s = sessao()
	if Network:is_server() or not s or not s:server_peer() or s:server_peer():id() ~= id or not self.cfg.ligado then return end
	local d, p = dyn()
	if not d then return end
	local function manda()
		local l = {}
		for k in pairs(self.tenho) do l[#l + 1] = k end
		table.sort(l)
		NetworkHelper:SendToPeer(id, TENHO, (self.falta == 0 and "1|" or "0|") .. table.concat(l, ","))
	end
	if self.tenho then return manda() end
	self.tenho, self.falta = {}, 1
	if self.cfg.lideres and self:esq_arquivos() then self.tenho.esq = true end
	local function pega(k, ids)
		if DB and DB.has and not DB:has(idu(), ids) then return end
		self.falta = self.falta + 1
		self:pediu(k)
		d:load(idu(), ids, p, function(certo)
			if certo ~= false then self.tenho[k] = true end
			self.falta = self.falta - 1
			if self.falta == 0 then manda() end
		end)
	end
	for k, a in pairs(self.POOL) do pega(k, Idstring(a.unit)) end
	pega("gas", Idstring(self.GAS))
	self.falta = self.falta - 1
	if self.falta == 0 then manda() end
end

-- CLIENTE, ultima protecao: antes de criar a arma de um policial, garante o modelo. Vale mesmo com o mod desligado.
-- O jogo solta uma carga do modelo a cada arma que some; por isso as nossas trazem a sua sempre, e nao so quando faltam.
function M:garante(ids, k)
	local d, p = dyn()
	if d and (k and self.tenho or not PackageManager:has(idu(), ids)) and (not DB or not DB.has or DB:has(idu(), ids)) then d:load(idu(), ids, p, false) end
	return PackageManager:has(idu(), ids)
end
function M:chave_da(ids)
	if not self.por_ids then self.por_ids = {} for k, a in pairs(self.POOL) do self.por_ids[Idstring(a.unit):key()] = k end end
	return self.por_ids[ids:key()]
end

-- DONO: se alguem da sala nao tem a arma deste policial, para a rede ele segura a arma normal
function M:indice_da_rede(inv)
	local b = alive(inv._unit) and inv._unit:base()
	local k = b and b.iat_arma
	if not k or self:pool_seguro(k) or not self.arma_normal then return end
	return inv._get_weapon_sync_index(self.arma_normal(b, "primary"))
end

if NetworkHelper then
	NetworkHelper:AddReceiveHook(OLA, "IATatica_ola", function(_, id) M:tenta("sala", M.responde, M, id) end)
	NetworkHelper:AddReceiveHook(TENHO, "IATatica_tenho", function(d, id) M:tenta("sala", M.confirmou, M, id, d) end)
end
