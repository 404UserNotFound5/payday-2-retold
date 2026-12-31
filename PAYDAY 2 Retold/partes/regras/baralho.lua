-- TROCAR O BARALHO NA TELA ANTES DO HEIST (1.12, pedido do usuario em 30/12/2026). O jogo so deixava pelos perfis, que trocam o inventario inteiro.
-- Um setimo quadro na aba de equipamento abre a tela de baralhos do proprio jogo; escolher, conferir DLC e avisar a sala sao dele. Na Crime Spree do Retold o quadro mostra o baralho da build, trancado como o resto.
Retold = Retold or {}
local S = Retold.seq
local NO = "retold_baralho"
local R = {}
Retold.baralho = R
local function trancado() return S and S.trancada and S:trancada() or false end
R.trancado = trancado

function R.dados() -- nome e desenho do baralho em uso
	local id = trancado() and S.E.B.deck or managers.skilltree:get_specialization_value("current_specialization")
	local d = id and tweak_data.skilltree.specializations[id]
	if not d then return nil end
	local c = d[#d] or {}
	return {
		id = id, nome = managers.localization:to_upper_text(d.name_id),
		textura = "guis/" .. (c.texture_bundle_folder and "dlcs/" .. tostring(c.texture_bundle_folder) .. "/" or "") .. "textures/pd2/specialization/icons_atlas",
		rect = { (c.icon_xy and c.icon_xy[1] or 0) * 64, (c.icon_xy and c.icon_xy[2] or 0) * 64, 64, 64 }
	}
end

function R.no() -- a tela de baralhos existe no menu principal; no menu da partida ela e posta na primeira vez
	local m = managers.menu:active_menu()
	if not m or not m.logic or m.id ~= "kit_menu" then return false end
	local nos = m.data and m.data._nodes
	if not nos then return false end
	if not nos[NO] then
		core:import("CoreMenuNode")
		local n = CoreMenuNode.MenuNode:new({ _meta = "node", name = NO, menu_components = "skilltree", no_item_parent = true, no_menu_wrapper = true, topic_id = "menu_specialization", hide_bg = true })
		n:set_callback_handler(m.callback_handler)
		nos[NO] = n
	end
	return true
end
function R.abre()
	local est = game_state_machine and game_state_machine:current_state()
	if trancado() or est and est.blackscreen_started and est:blackscreen_started() or not R.no() then managers.menu_component:post_event("menu_error") return false end
	R.registra()
	managers.menu_component:post_event("menu_enter")
	managers.menu:open_node(NO, { { hide_skilltree = true } })
	managers.menu_component:on_ready_pressed_mission_briefing_gui(false) -- como nas armas: quem mexe no equipamento deixa de estar pronto
	return true
end

-- o jogo so refaz estes registros ao carregar a partida; quem troca aqui ficaria sem parte do baralho (Copycat, por exemplo)
function R.registra()
	if R.registrado or not SkillTreeManager then return end
	R.registrado = true
	if SpecializationGuiNew then Hooks:PostHook(SpecializationGuiNew, "init", "Retold_baralho_fundo", function(g) local ok, e = pcall(R.fundo, g) if not ok then log("[Retold] fundo do baralho: " .. tostring(e)) end end) end
	Hooks:PostHook(SkillTreeManager, "set_current_specialization", "Retold_baralho_registros", function()
		if game_state_machine and game_state_machine:current_state_name() == "ingame_waiting_for_players" and managers.player then managers.player:check_skills() end
	end)
end

if NewLoadoutTab and NewLoadoutItem and not R.ligado then
	R.ligado = true
	-- seis quadros em 3x2 viram sete em 4x2, na mesma ordem. O jogo monta colunas x linhas e FECHA se faltar item: ele monta os seis dele em 3 colunas, e so o lugar de cada um muda
	local montando = false
	local cria = NewLoadoutItem.init
	function NewLoadoutItem:init(painel, colunas, linhas, x, y, ...)
		if montando then local n = (y - 1) * colunas + x colunas, x, y = 4, (n - 1) % 4 + 1, math.ceil(n / 4) end
		return cria(self, painel, colunas, linhas, x, y, ...)
	end
	local function quadro(self)
		local d = R.dados()
		if not d or #self._items ~= 6 then return end
		local i = NewLoadoutItem:new(self._panel, 4, 2, 3, 2, { info_text = d.nome, loadout_item_type = NO })
		if DB:has(Idstring("texture"), Idstring(d.textura)) then
			local p = i._item_panel
			local l = math.min(p:w(), p:h()) * 0.8
			local b = p:bitmap({ layer = 1, texture = d.textura, texture_rect = d.rect, w = l, h = l })
			b:set_center(p:w() * 0.5, p:h() * 0.5)
			i._item_image = b
		end
		self._items[7] = i
		if self._my_menu_component_data.selected == 7 then
			if self._item_selected and self._items[self._item_selected] then self._items[self._item_selected]:deselect_item() end
			i:select_item() self._item_selected = 7
		end
	end
	local monta = NewLoadoutTab.init
	function NewLoadoutTab:init(...)
		NewLoadoutTab.columns, montando = 3, true
		local ok, e = pcall(monta, self, ...)
		NewLoadoutTab.columns, montando = 4, false
		if not ok then error(e, 0) end
		local bom, m = pcall(quadro, self) -- sem o quadro, a tela segue a do jogo
		if not bom then log("[Retold] quadro do baralho: " .. tostring(m)) end
	end
	-- no menu principal nao ha nada atras da tela de baralhos; aqui ha a preparacao. O mesmo fundo escuro e borrado que o jogo poe na troca de armas
	function R.fundo(g)
		local n = g._node and g._node:parameters().name
		if n ~= NO or not alive(g._fullscreen_panel) then return end
		local f = g._fullscreen_panel
		g._panel:set_layer(g._panel:layer() + 60) f:set_layer(f:layer() + 50)
		f:rect({ layer = -2, color = Color.black, alpha = 0.92, w = f:w(), h = f:h() })
		f:bitmap({ layer = -3, texture = "guis/textures/test_blur_df", render_template = "VertexColorTexturedBlur3D", w = f:w(), h = f:h() })
	end
	local o = NewLoadoutTab.open_node
	function NewLoadoutTab:open_node(n, ...) if n == 7 then return R.abre() end return o(self, n, ...) end
end
