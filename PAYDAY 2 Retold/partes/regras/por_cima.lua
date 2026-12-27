-- O que o Retold muda na tela do VanillaHUD Plus, por cima do mod original: nenhum arquivo dele e copiado ou editado, e ele se atualiza sozinho (pedido do autor, 27/12/2026).
-- Cada peca confere se o que ela precisa existe. Se uma versao nova do HUD mudar aquilo, so aquela peca fica de fora, com aviso no log.
if not Retold or not Retold.hud or not VHUDPlus then return end
local R, V = Retold, VHUDPlus
R.pecas = R.pecas or {}
local function peca(nome, pronto, faz)
	if R.pecas[nome] or not pronto then return end
	local ok, e = pcall(faz)
	R.pecas[nome] = ok and "ok" or "erro"
	if not ok then log("[Retold] HUD, " .. nome .. ": " .. tostring(e)) end
end
local S = RequiredScript and RequiredScript:lower() or ""
local function tipo3() local ok, v = pcall(V.getSetting, V, { "CustomHUD", "HUDTYPE" }, 2) return ok and v == 3 end

-- idioma: portugues so com o jogo em portugues. Vale apenas enquanto o HUD carrega os textos; a opcao de idioma dele nao muda
peca("idioma", S == "lib/managers/localizationmanager" and LocalizationManager and LocalizationManager.init and type(V.getSetting) == "function", function()
	local o = V.getSetting
	function V:getSetting(t, d, ...)
		local v = o(self, t, d, ...)
		if R.loc_agora and type(t) == "table" and t[1] == "LANGUAGE" and t[2] == nil then return R:lingua_hud(v, R.loc_agora) end
		return v
	end
	local ini = LocalizationManager.init
	function LocalizationManager:init(...)
		R.loc_agora = self
		local r = { pcall(ini, self, ...) }
		R.loc_agora = nil
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2)
	end
end)

-- versao na tela inicial: a do HUD continua, a nossa entra ao lado
peca("versao", MenuNodeMainGui and MenuNodeMainGui._add_version_string, function()
	local o = MenuNodeMainGui._add_version_string
	function MenuNodeMainGui:_add_version_string(...)
		local r = o(self, ...)
		if alive(self._version_string) then self._version_string:set_text(self._version_string:text() .. " | PAYDAY 2 Retold v" .. R.versao .. R:aviso()) end
		return r
	end
end)

-- um atalho para o menu inteiro do HUD dentro do menu do Retold; o lugar original dele continua
peca("menu", S == "lib/managers/menumanager" and type(V.options_menu_data) == "table" and V.options_menu_data.menu_id, function()
	local d = V.options_menu_data
	Hooks:Add("MenuManagerBuildCustomMenus", "Retold_hud_atalho", function(_, nodes) if nodes[d.menu_id] then MenuHelper:AddMenuItem(R:no(nodes), d.menu_id, d.name_id, d.desc_id, 2) end end)
end)

-- municao: embaixo so a reserva, sem contar o pente. A opcao parecida do jogo (alt_hud_ammo) ja faz isso no HUD; aqui so quando ela esta desligada
if S == "lib/managers/hudmanagerpd2" then peca("municao", HUDManager and HUDManager.set_teammate_ammo_amount, function()
	local o = HUDManager.set_teammate_ammo_amount
	function HUDManager:set_teammate_ammo_amount(id, sel, pente_max, pente, resta, max, ...)
		if R.tela.reserva and tipo3() and not managers.user:get_setting("alt_hud_ammo") and type(resta) == "number" and type(pente) == "number" and resta >= pente then resta, max = resta - pente, max - pente end
		return o(self, id, sel, pente_max, pente, resta, max, ...)
	end
end) end

-- desenho da arma: foto ou silhueta. Guarda o que esta na tela para a troca valer na hora
local P = rawget(_G, "PlayerInfoComponent")
peca("arma", P and P.Weapon and P.Weapon.set_weapon and P.Base and P.Base.get_item_icon_data, function()
	local o = P.Weapon.set_weapon
	function P.Weapon:set_weapon(arma, pele, silenc, ...)
		R.armas[self] = { arma, pele, silenc }
		local so = R.tela.arma == 2
		local r = o(self, arma, not so and pele or nil, silenc, ...)
		local i = so and alive(self._icon_panel) and self._icon_panel:child("icon")
		if i then local t = P.Base.get_item_icon_data("weapon", arma, arma) if t then i:set_image(R:arma_textura(t)) end end
		return r
	end
end)

-- listas: desligar uma ao vivo apagava o painel de dentro da animacao dele mesmo, e o jogo fechava
local I = rawget(_G, "HUDList") and HUDList.ItemBase
peca("listas", I and I.delete and I._delete and I._animate_fade, function()
	local del, apaga, some = I.delete, I._delete, I._animate_fade
	function I:delete(agora, ...)
		if alive(self._panel) and (agora or self._panel:alpha() == 0) then
			self._scheduled_for_deletion, self._active = true, false
			self._panel:stop()
			self._active_fade, self._active_move, self._ret_fio = nil, nil, nil
			return self:_delete()
		end
		return del(self, agora, ...)
	end
	function I:_animate_fade(...) self._ret_fio = coroutine.running() return some(self, ...) end
	function I:_delete(...)
		if self._ret_fio and self._ret_fio == coroutine.running() then -- nunca no mesmo instante em que a animacao comecou
			coroutine.yield()
			if not self._scheduled_for_deletion then return end
		end
		return apaga(self, ...)
	end
end)

-- sair no meio de um heist: o painel da suspeita ja morreu quando o HUD tenta esconder
if S == "lib/managers/hud/hudsuspicion" then peca("suspeita", HUDSuspicion and HUDSuspicion.hide, function()
	local o = HUDSuspicion.hide
	function HUDSuspicion:hide(...)
		if self._text_animation and not alive(self._suspicion_text_panel) then self._text_animation = nil end
		if self._suspicion_panel and not alive(self._suspicion_panel) then self._suspicion_panel = nil end
		return o(self, ...)
	end
end) end
