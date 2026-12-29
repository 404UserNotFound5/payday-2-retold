-- INVENTARIO DO RETOLD: moeda continental so serve para o Crime Spree (que tem os precos dele em outra tabela), e todo conjunto de pericias ja vem aberto e de graca.
-- Nao mexe em conteudo de DLC nem em peca de evento: o que esta trancado por isso continua trancado.
-- SEM ESTOQUE (1.6): acessorio de arma nao tem quantidade. Quem tem a DLC (ou se a peca e do jogo base) compra com dinheiro na hora de colocar, em quantas armas quiser. O save guarda os numeros de sempre.
local R = Retold.inventario or {}
Retold.inventario = R -- Retold.regras ja e a chave do carregador
local S = RequiredScript:lower()

if S == "lib/tweak_data/tweakdata" and tweak_data and tweak_data.skilltree and not R.pronto then
	R.pronto = true
	local p = tweak_data.safehouse and tweak_data.safehouse.prices
	if p then
		for _, k in ipairs({ "weapon_mod", "event_weapon_mod", "crew_boost", "crew_ability" }) do if p[k] then p[k] = 0 end end
		for i in ipairs(p.rooms or {}) do p.rooms[i] = 0 end
	end
	for _, c in ipairs(tweak_data.skilltree.skill_switches or {}) do c.locks = nil end
	for _, c in ipairs(tweak_data.money_manager.skill_switch_cost or {}) do c.spending, c.offshore = 0, 0 end

elseif S == "lib/managers/skilltreemanager" and SkillTreeManager then
	function R.abre(g)
		if not g or not g.skill_switches then return end
		local antes = 0
		for _, d in ipairs(g.skill_switches) do
			if d.unlocked then antes = antes + 1
			else d.unlocked = true d.specialization = d.specialization or g.specializations and g.specializations.current_specialization or false end
		end
		R.antes = R.antes or antes
	end
	-- save carregado, save novo e infamia passam por aqui. Pontos e nomes de cada conjunto ficam como estavam
	Hooks:PostHook(SkillTreeManager, "load", "Retold_conjuntos", function(self) R.carregou = true R.antes = nil R.abre(self._global) end)
	Hooks:PostHook(SkillTreeManager, "infamy_reset", "Retold_conjuntos_infamia", function(self) R.abre(self._global) end)
	Hooks:PostHook(SkillTreeManager, "init", "Retold_conjuntos_novo", function(self) R.abre(self._global) end)

elseif S == "lib/managers/customsafehousemanager" and CustomSafehouseManager then
	-- com tudo a preco zero, o jogo avisaria "da para melhorar" para sempre, ate no refugio completo
	local o = CustomSafehouseManager.can_afford_any_upgrade
	function CustomSafehouseManager:can_afford_any_upgrade(...)
		for sala in pairs(self._global.rooms or {}) do if self:get_next_tier_unlocked(sala) then return o(self, ...) end end
		return false
	end

elseif S == "lib/managers/blackmarketmanager" and BlackMarketManager then
	local B = BlackMarketManager
	local conta = B.get_item_amount
	local function real(self, gv, id) local g = self._global.inventory[gv] return g and g.weapon_mods and g.weapon_mods[id] or 0 end
	-- da para comprar sem nunca ter ganho uma? A mesma lista que o jogo vendia por moeda continental: tudo da DLC que voce tem, ate peca de conquista. Infamia, evento e peca de desafio ele nao vendia, e continuam pedindo a peca
	function R.liberada(self, gv, id)
		local t = tweak_data.blackmarket.weapon_mods[id]
		local peca = tweak_data.weapon.factory.parts[id]
		if not t or not peca or not (t.pcs or t.pc) or t.is_a_unlockable or peca.is_event_mod or peca.inaccessible or peca.unatainable or t.unatainable then return false end
		local D = managers.dlc
		local dlc = gv and D:global_value_to_dlc(gv)
		if dlc and not D:is_dlc_unlocked(dlc) then return false end
		if D:is_content_infamy_locked("weapon_mods", id) then return false end
		local e = managers.event_jobs and managers.event_jobs:get_challenge_from_reward("weapon_mods", id)
		return not (e and not e.completed)
	end
	function B:get_item_amount(gv, cat, id, ...)
		if cat == "weapon_mods" then
			local n = real(self, gv, id)
			if n > 0 then return n end
			local ok, v = pcall(R.liberada, self, gv, id)
			if ok and v then return 1 end
			if not ok and not R.falhou then R.falhou = true log("[Retold] acessorios: " .. tostring(v)) end
		end
		return conta(self, gv, cat, id, ...)
	end
	-- colocar nao gasta, tirar nao devolve: quem tinha uma continua com uma
	local tira = B.remove_item
	function B:remove_item(gv, cat, id, ...) if cat == "weapon_mods" then return real(self, gv, id) > 0 end return tira(self, gv, cat, id, ...) end
	local poe = B.add_to_inventory
	function B:add_to_inventory(gv, cat, id, velho, ...) if cat == "weapon_mods" and velho and gv and id and real(self, gv, id) > 0 then return end return poe(self, gv, cat, id, velho, ...) end

elseif S == "lib/managers/menu/blackmarketgui" and BlackMarketGui then
	-- a compra de estoque com moeda continental sai da tela; fica so "colocar", pago em dinheiro
	local p = BlackMarketGui.populate_mods
	if p then function BlackMarketGui:populate_mods(data, ...)
		local r = p(self, data, ...)
		for _, d in pairs(data) do if type(d) == "table" then for i = #d, 1, -1 do if d[i] == "wm_buy_mod" then table.remove(d, i) end end end end
		return r
	end end
	-- "no estoque: 1" vira "desbloqueado"
	local u = BlackMarketGui.update_info_text
	if u then function BlackMarketGui:update_info_text(...)
		local L = managers.localization
		local antes = rawget(L, "to_upper_text")
		local f = L.to_upper_text
		L.to_upper_text = function(z, k, m, ...) if k == "bm_menu_item_amount" and m and tonumber(m.amount) and tonumber(m.amount) > 0 then k, m = "bm_menu_item_unlocked", nil end return f(z, k, m, ...) end
		local r = { pcall(u, self, ...) }
		L.to_upper_text = antes
		if not r[1] then error(r[2], 0) end
		return unpack(r, 2)
	end end
end
