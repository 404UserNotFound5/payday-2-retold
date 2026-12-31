-- ABA DO JOGADOR 2 na preparacao do heist, logo depois de Equipamentos (pedido do usuario, 31/12/2026): liga a tela dividida e escolhe o kit dele, que nunca e o seu
local D = Retold.j2
if not D or not MissionBriefingTabItem or D.aba then return end
D.aba = true
local L = D.L
local CLARO, AZUL, MUDO, VERM = tweak_data.screen_colors.text, tweak_data.screen_colors.button_stage_3, Color(0.6, 0.6, 0.6), tweak_data.screen_colors.important_1
local M = tweak_data.menu
RetoldAbaDupla = RetoldAbaDupla or class(MissionBriefingTabItem)
local A = RetoldAbaDupla
local solo
function A:init(p, t, i)
	if solo ~= nil then Global.game_settings.single_player = solo solo = nil end
	RetoldAbaDupla.super.init(self, p, utf8.to_upper(L("Jogador 2", "Player 2")), i)
	self.linhas, self.sel = {}, 1
	self:refaz()
end
function A:refaz()
	local p = self._panel
	if self.c then p:remove(self.c) end
	self.c = p:panel({ x = 14, y = 14, w = p:w() - 28, h = p:h() - 20 })
	self.linhas = {}
	local y = 0
	local function linha(t, cor, f, tam) local o = self.c:text({ font = M.pd2_medium_font, font_size = tam or 22, text = t, color = cor, x = 0, y = y, w = self.c:w(), h = (tam or 22) + 4, blend_mode = "add", layer = 1 }) y = y + (tam or 22) + 6 if f then self.linhas[#self.linhas + 1] = { o = o, f = f, cor = cor } end return o end
	local lig = D.cfg().ligado
	local n = #D.controles()
	local l = D.perfis()
	linha(L("Tela dividida: ", "Split screen: ") .. (lig and L("LIGADA", "ON") or L("DESLIGADA", "OFF")), lig and CLARO or AZUL, function() D.alterna() end)
	if n == 0 and not D.teste then linha(L("Ligue um controle para o jogador 2.", "Connect a controller for player 2."), VERM, nil, 18)
	elseif n >= 2 then linha(L("Você: ", "You: ") .. (D.cfg().dois_controles and L("controle", "controller") or L("automático", "automatic")), AZUL, function() D.cfg().dois_controles = not D.cfg().dois_controles end, 18)
	else linha(L("Você no teclado, jogador 2 no controle.", "You on the keyboard, player 2 on the controller."), MUDO, nil, 18) end
	y = y + 6
	linha(L("Kit do jogador 2 (diferente do seu):", "Player 2's kit (not yours):"), MUDO, nil, 18)
	if #l == 0 then linha(L("Crie outro perfil no inventário.", "Create another profile in the inventory."), VERM, nil, 18) end
	local at = D.perfil()
	local cabe = math.max(1, math.floor((self.c:h() - y - 24) / 26))
	local ini = 1 for k, i in ipairs(l) do if i == at then ini = math.max(1, math.min(k - math.floor(cabe / 2), #l - cabe + 1)) end end
	for k = ini, math.min(#l, ini + cabe - 1) do local i = l[k]
		linha((i == at and "> " or "   ") .. managers.multi_profile:profile_name(i), i == at and CLARO or AZUL, function() D.cfg().perfil = i end, 20)
	end
	local kit = at and D.kit_de(at)
	if kit then
		local function nw(c, a) return a and managers.weapon_factory:get_weapon_name_by_factory_id(a.factory_id) or "?" end
		local dk = tweak_data.skilltree.specializations[kit.p.perk_deck]
		self.c:text({ font = M.pd2_small_font, font_size = 17, color = MUDO, text = nw("primaries", kit.prim) .. "  |  " .. nw("secondaries", kit.sec) .. "  |  " .. (dk and managers.localization:text(dk.name_id) or ""), x = 0, y = self.c:h() - 20, w = self.c:w(), h = 20, layer = 1 })
	end
	self.sel = math.max(1, math.min(self.sel, #self.linhas))
	self:marca()
end
function A:marca() for k, x in ipairs(self.linhas) do x.o:set_color(k == self.sel and self._selected and tweak_data.screen_colors.button_stage_2 or x.cor) end end
function A:aperta(k) local x = self.linhas[k] if not x then return end self.sel = k x.f() managers.menu_component:post_event("menu_enter") self:refaz() end
function A:select(...) RetoldAbaDupla.super.select(self, ...) if self.c then self:refaz() end end
function A:mouse_moved(x, y)
	local a, b = RetoldAbaDupla.super.mouse_moved(self, x, y)
	if not self._selected then return a, b end
	for k, l in ipairs(self.linhas) do if l.o:inside(x, y) then if self.sel ~= k then self.sel = k self:marca() managers.menu_component:post_event("highlight") end return false, true end end
	return a, b
end
function A:mouse_pressed(bt, x, y)
	local d = RetoldAbaDupla.super.mouse_pressed(self, bt, x, y)
	if d == false then return false end
	for k, l in ipairs(self.linhas) do if l.o:inside(x, y) then self:aperta(k) return true end end
	return d
end
function A:move_up() self.sel = math.max(1, self.sel - 1) self:marca() managers.menu_component:post_event("highlight") end
function A:move_down() self.sel = math.min(#self.linhas, self.sel + 1) self:marca() managers.menu_component:post_event("highlight") end
function A:move_left() end
function A:move_right() end
function A:confirm_pressed() self:aperta(self.sel) return true end
function A:set_slot_outfit() end -- o jogo trata esta aba como a de equipe
function D.alterna()
	local c = D.cfg()
	if c.ligado then c.ligado = false return end
	if (#D.controles() == 0 and not D.teste) or #D.perfis() == 0 then managers.menu_component:post_event("menu_error") return end
	c.ligado = true c.perfil = D.perfil()
end

-- o jogo so cria a aba "equipe" online, e exatamente neste lugar. Por um instante ele acha que e online, e quem nasce e a nossa
local gi = MissionBriefingGui.init
function MissionBriefingGui:init(...)
	if not D.pode() then return gi(self, ...) end
	local real = TeamLoadoutItem
	D.montando = true
	TeamLoadoutItem = RetoldAbaDupla
	local ok, e = pcall(gi, self, ...)
	TeamLoadoutItem = real D.montando = nil
	if solo ~= nil then Global.game_settings.single_player = solo solo = nil end
	if not ok then error(e, 0) end
end
local ni = NewLoadoutTab.init
function NewLoadoutTab:init(...)
	local r = ni(self, ...)
	if D.montando then solo = Global.game_settings.single_player Global.game_settings.single_player = false end
	return r
end
for _, k in ipairs({ "next_profile", "previous_profile", "set_current_profile" }) do Hooks:PostHook(MultiProfileManager, k, "Retold_dupla_kit_" .. k, function() local g = managers.menu_component and managers.menu_component._mission_briefing_gui local a = g and g._team_loadout_item if a and a.refaz then pcall(a.refaz, a) end end) end
