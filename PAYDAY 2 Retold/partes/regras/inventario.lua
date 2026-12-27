-- INVENTARIO DO RETOLD: moeda continental so serve para o Crime Spree (que tem os precos dele em outra tabela), e todo conjunto de pericias ja vem aberto e de graca.
-- Nao mexe em conteudo de DLC nem em peca de evento: o que esta trancado por isso continua trancado.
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
end
