-- PAYDAY 2 Retold: um mod so. O SuperBLT chama este arquivo para cada script do jogo, e ele roda as partes, sempre na mesma ordem.
-- Cada parte continua com a pasta dela: por isso o ModPath muda antes de cada uma e volta no fim.
if not Retold then
	Retold = { raiz = ModPath, versao = "1.13.3", falta = {}, duplo = {} }
	local R = Retold
	-- a mesma ordem em que os mods separados carregavam. Entre a primeira e a segunda metade roda o VanillaHUD Plus, que e um mod a parte (ver ordem.lua)
	R.cedo, R.tarde = { "policia", "medidor", "motor" }, { "controle", "regras", "dupla" }
	R.ordem = { "policia", "medidor", "motor", "controle", "regras", "dupla" }
	R.antigos = { policia = "IA Tatica", medidor = "Medidor IA", motor = "Motor Leve", controle = "Controle Pro" }
	R.opcional = { medidor = true } -- so vai na copia de quem grava as partidas
	dofile(R.raiz .. "mapa.lua")
	dofile(R.raiz .. "lingua.lua")
	-- O mod antigo ainda ligado rodaria tudo em dobro: quem cede e a parte daqui
	local ligados = {}
	pcall(function() for _, m in ipairs(BLT.Mods:Mods()) do if m:IsEnabled() then ligados[m:GetName()] = true end end end)
	R.hud = ligados["VanillaHUDPlus"] or false
	if not R.hud then R.falta[#R.falta + 1] = "VanillaHUD Plus" log("[Retold] VanillaHUD Plus ausente ou desligado: a tela fica a do jogo") end
	for _, p in ipairs(R.ordem) do
		local tem = io.file_is_readable(R.raiz .. "partes/" .. p .. "/" .. R.sinal[p])
		if ligados[R.antigos[p]] then R.duplo[#R.duplo + 1] = R.antigos[p] log("[Retold] " .. R.antigos[p] .. " separado ainda esta ligado: a parte '" .. p .. "' daqui nao carrega")
		elseif not tem then
			if not R.opcional[p] then R.falta[#R.falta + 1] = p log("[Retold] parte ausente: " .. p) end
		else R[p] = true end
	end
	-- O que e do Retold na tela, e nao do VanillaHUD Plus: municao separada, desenho da arma (1 foto, 2 silhueta) e barra de vida so para chefes
	R.tela, R.armas = { reserva = true, arma = 1, chefes = true, sequencia_nova = true, tutorial = true, contrato = true }, setmetatable({}, { __mode = "k" })
	do local a = io.open(SavePath .. "retold_hud.json", "r") if a then local ok, d = pcall(json.decode, a:read("*all")) a:close() if ok and type(d) == "table" then for k, v in pairs(d) do if type(R.tela[k]) == type(v) then R.tela[k] = v end end end end end
	if R.tela.arma ~= 2 then R.tela.arma = 1 end
	if Global.retold_seq_liga == nil then Global.retold_seq_liga = R.tela.sequencia_nova end
	R.tela.sequencia = Global.retold_seq_liga -- vale do inicio ao fim do jogo aberto; o menu muda o proximo inicio
	function R:tela_salva() local a = io.open(SavePath .. "retold_hud.json", "w") if a then a:write(json.encode(self.tela)) a:close() end end
	function R:arma_textura(t) -- a silhueta que o jogo guarda ao lado de cada foto
		if self.tela.arma ~= 2 or type(t) ~= "string" then return t end
		local nome = t:match("([^/]+)$")
		-- quase toda silhueta de arma de DLC fica na pasta comum, e nao na da DLC
		for _, o in ipairs({ (t:gsub("icons/weapons/", "icons/weapons/outline/")), "guis/textures/pd2/blackmarket/icons/weapons/outline/" .. nome }) do if DB:has(Idstring("texture"), Idstring(o)) then return o end end
		return t
	end
	function R:aviso()
		if #self.duplo > 0 then return self:L(" | DESLIGUE: ", " | TURN OFF: ") .. table.concat(self.duplo, ", ") end
		if #self.falta > 0 then return self:L(" | FALTA: ", " | MISSING: ") .. table.concat(self.falta, ", ") end
		return ""
	end
	-- Um menu so: Opcoes > Opcoes de mods > PAYDAY 2 Retold, com as partes dentro
	local MENU = "retold_menu"
	Hooks:Add("LocalizationManagerPostInit", "Retold_textos", function(loc) local l = R:menu({ ret_titulo = "PAYDAY 2 Retold " .. R.versao, ret_desc = "Policia, HUD, desempenho e controle no mesmo lugar." }, loc) l.ret_desc = l.ret_desc .. R:aviso() loc:add_localized_strings(l) end)
	Hooks:Add("MenuManagerSetupCustomMenus", "Retold_cria", function() MenuHelper:NewMenu(MENU) end)
	function R:no(nodes)
		if not nodes[MENU] then
			nodes[MENU] = MenuHelper:BuildMenu(MENU)
			MenuHelper:AddMenuItem(nodes.blt_options, MENU, "ret_titulo", "ret_desc", 1)
		end
		return nodes[MENU]
	end
	function R:roda(S, partes)
		local tipo = S and self.mapa[S]
		if not tipo then return end
		for _, p in ipairs(partes) do
			if self[p] and tipo[p] then
				ModPath = self.raiz .. "partes/" .. p .. "/"
				for _, f in ipairs(tipo[p]) do dofile(ModPath .. f) end
			end
		end
		ModPath = self.raiz
	end
end

local S = RequiredScript and RequiredScript:lower()
Retold:roda(S, Retold.cedo)
if not (RetoldTarde and RetoldTarde[S]) then Retold:roda(S, Retold.tarde) end -- sem a fila de ordem.lua, a segunda metade roda aqui mesmo
