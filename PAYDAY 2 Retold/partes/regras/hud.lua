-- Menu "HUD: o que aparece": o Retold comeca cru, e cada detalhe volta por uma chave. As chaves mexem nas opcoes do proprio VanillaHUD Plus, entao os dois menus sempre concordam.
if not Retold or not Retold.hud or not VHUDPlus then return end
local C, ID = Retold.tela, "retold_hud"
local function vh(c) local t = {} for k in c:gmatch("[^%.]+") do t[#t + 1] = k end return t end
local function le(c) return VHUDPlus:getSetting(vh(c), nil) end
local function poe(c, v)
	local t = vh(c)
	if VHUDPlus:getSetting(t, nil) == v or not VHUDPlus:setSetting(t, v) then return end
	local quem = table.remove(t, 1)
	local f = VHUDPlus.apply_settings_clbk and VHUDPlus.apply_settings_clbk[quem]
	if f then local ok, e = pcall(f, t, v) if not ok then log("[Retold] " .. c .. ": " .. tostring(e)) end end -- sem isto so valeria no proximo heist
end
local R = "HUDList.RIGHT_LIST."
Retold.DETALHES = { -- chave, titulo, explicacao, opcoes do HUD que ela liga
	{ "policia", "Contador de policiais", "Quantos de cada tipo estão vivos, no canto direito.", { R .. "show_enemies", R .. "show_turrets" } },
	{ "refens", "Contador de reféns e civis", "Reféns, civis, coringas, câmeras e pagers.", { R .. "show_hostages", R .. "show_civilians", R .. "show_minion_count", R .. "show_cam_count", R .. "show_pager_count" } },
	{ "saque", "Contador de saque e itens", "Bolsas, dinheiro solto e itens da missão.", { R .. "show_loot", R .. "show_special_pickups", R .. "show_bodybags_count" } },
	{ "bonus", "Bônus no meio da tela", "Ícones das perícias e do baralho que estão valendo.", { "HUDList.BUFF_LIST.show_buffs" } },
	{ "abates", "Abates e precisão", "Conta de abates sua e do time, e a sua precisão.", { "CustomHUD.PLAYER.SHOW_ACCURACY", "!CustomHUD.PLAYER.KILLCOUNTER.HIDE", "!CustomHUD.TEAMMATE.KILLCOUNTER.HIDE" } },
	{ "assalto", "Reforços e tempo do assalto", "Fase, policiais que faltam nascer e tempo restante, correndo no aviso do assalto.", { "AssaultBanner.USE_ADV_ASSAULT", "AssaultBanner.WAVE_COUNTER" } },
	{ "bolsas", "Marcas nas bolsas", "Marca no lugar onde há bolsa de munição, médica, de granadas e de corpos.", { "CustomWaypoints.SHOW_AMMO_BAG", "CustomWaypoints.SHOW_DOC_BAG", "CustomWaypoints.SHOW_BODY_BAG", "CustomWaypoints.SHOW_GRENADE_CRATE" } },
	{ "coringas", "Vida e abates dos coringas", "Texto em cima dos policiais convertidos.", { "CustomWaypoints.ENABLE_JOKER_FLOATING_HP", "CustomWaypoints.ENABLE_JOKER_FLOATING_KILLS" } },
	{ "dano", "Direção do dano", "Risco que aponta de onde veio o tiro.", { "DamageIndicator.ENABLED" } }
}
function Retold:detalhe(k, v) -- sem v: le. Ligado = todas as opcoes dele ligadas
	for _, d in ipairs(self.DETALHES) do if d[1] == k then
		local tudo = true
		for _, c in ipairs(d[4]) do
			local nao = c:sub(1, 1) == "!"
			c = nao and c:sub(2) or c
			if v == nil then if (le(c) == true) == nao then tudo = false end else poe(c, v ~= nao) end
		end
		return tudo
	end end
end
function Retold:lugar_hud(v)
	if v then poe("CustomHUD.PLAYER.POSITION", v == 1 and 3 or 2) poe("AssaultBanner.USE_CENTER_ASSAULT", v ~= 1) end
	return le("CustomHUD.PLAYER.POSITION") == 3 and 1 or 2
end
function Retold:barra_vida(v) -- 1 nenhuma, 2 so chefes, 3 todos
	if v then C.chefes = v == 2 poe("EnemyHealthbar.ENABLED_ALT", v > 1) end
	return not le("EnemyHealthbar.ENABLED_ALT") and 1 or C.chefes and 2 or 3
end
function Retold:arma_hud(v)
	if v then C.arma = v for x, a in pairs(self.armas or {}) do local ok, e = pcall(x.set_weapon, x, unpack(a, 1, 3)) if not ok then log("[Retold] desenho da arma: " .. tostring(e)) end end end
	return C.arma
end

local T = {
	ret_hud = "HUD: o que aparece", ret_hud_d = "O HUD começa cru. Ligue de volta só o que fizer falta.",
	ret_lugar = "Sua vida e arma", ret_lugar_d = "Nos cantos, o meio da tela fica vazio. O aviso do assalto muda de lugar no próximo heist.", ret_lugar1 = "No canto", ret_lugar2 = "No meio",
	ret_reserva = "Munição: pente e reserva", ret_reserva_d = "Em cima, o que está no pente. Embaixo, só o que está com você, sem contar o pente. Desligado, o de baixo soma os dois.",
	ret_arma = "Desenho da arma", ret_arma_d = "Foto: a arma como no inventário. Desenho: a silhueta branca.", ret_arma1 = "Foto", ret_arma2 = "Desenho",
	ret_barra = "Barra de vida do inimigo", ret_barra_d = "Só chefes: aparece com o nome quando você mira no líder ou num veterano de um esquadrão.", ret_barra1 = "Nenhuma", ret_barra2 = "Só chefes", ret_barra3 = "Todos"
}
for _, d in ipairs(Retold.DETALHES) do T["ret_" .. d[1]], T["ret_" .. d[1] .. "_d"] = d[2], d[3] end
Hooks:Add("LocalizationManagerPostInit", "Retold_hud_textos", function(loc) loc:add_localized_strings(Retold and Retold.menu and Retold:menu(T, loc) or T) end)
Hooks:Add("MenuManagerSetupCustomMenus", "Retold_hud_cria", function() MenuHelper:NewMenu(ID) end)
Hooks:Add("MenuManagerPopulateCustomMenus", "Retold_hud_itens", function()
	local function fim() VHUDPlus:Save() Retold:tela_salva() end
	MenuCallbackHandler.ret_detalhe = function(_, i) Retold:detalhe(i:name():gsub("^ret_item_", "") .. "", i:value() == "on") fim() end
	MenuCallbackHandler.ret_reserva = function(_, i) C.reserva = i:value() == "on" fim() end
	MenuCallbackHandler.ret_lista = function(_, i) local k, v = i:name():gsub("^ret_item_", "") .. "", tonumber(i:value()) if k == "lugar" then Retold:lugar_hud(v) elseif k == "arma" then Retold:arma_hud(v) else Retold:barra_vida(v) end fim() end
	local p = 50
	local function n() p = p - 1 return p end
	local function lista(k, q, v) local l = {} for j = 1, q do l[j] = "ret_" .. k .. j end MenuHelper:AddMultipleChoice({ id = "ret_item_" .. k, title = "ret_" .. k, desc = "ret_" .. k .. "_d", callback = "ret_lista", items = l, value = v, menu_id = ID, priority = n() }) end
	lista("lugar", 2, Retold:lugar_hud())
	MenuHelper:AddToggle({ id = "ret_item_reserva", title = "ret_reserva", desc = "ret_reserva_d", callback = "ret_reserva", value = C.reserva, menu_id = ID, priority = n() })
	lista("arma", 2, C.arma)
	lista("barra", 3, Retold:barra_vida())
	MenuHelper:AddDivider({ id = "ret_div", size = 16, menu_id = ID, priority = n() })
	for _, d in ipairs(Retold.DETALHES) do MenuHelper:AddToggle({ id = "ret_item_" .. d[1], title = "ret_" .. d[1], desc = "ret_" .. d[1] .. "_d", callback = "ret_detalhe", value = Retold:detalhe(d[1]), menu_id = ID, priority = n() }) end
end)
Hooks:Add("MenuManagerBuildCustomMenus", "Retold_hud_monta", function(_, nodes) nodes[ID] = MenuHelper:BuildMenu(ID) MenuHelper:AddMenuItem(Retold:no(nodes), ID, "ret_hud", "ret_hud_d", 1) end)
