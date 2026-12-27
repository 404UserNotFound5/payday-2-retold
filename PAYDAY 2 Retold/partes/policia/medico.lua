-- PARTE 44, medico com prioridade (1.0). No jogo o medico cura o primeiro que estiver morrendo, e a cura dele demora 3 s para voltar:
-- um policial comum gasta a cura que salvaria um dozer. Aqui ele guarda a cura para quem vale mais e anda atras dessa pessoa.
-- Nada de cura extra: mesmo alcance (4 m), mesma espera. O comum que ele deixou de curar morre.
local M = IATatica
if M.triagem then return end
local VALE = { tank = 5, tank_hw = 5, tank_mini = 5, taser = 3, shield = 3 }
local FERIDO, PERTO, LONGE, REFAZ = 0.6, 300, 2500, 3

function M:valor(u)
	local tw = u:base()._tweak_table or ""
	return u:base().iat_arma == "fogo" and 6 or VALE[tw] or 1
end
-- Deve negar a cura a "quem" porque alguem melhor, ferido, esta no alcance do mesmo medico?
function M:triagem(medico, quem)
	local v = self:valor(quem)
	if v >= 3 then return false end
	local p, r = medico:movement():m_pos(), medico:character_damage():get_healing_radius()
	for _, c in pairs(managers.groupai:state()._police) do
		local u = c.unit
		if alive(u) and u ~= quem and u ~= medico and self:valor(u) >= 3 then
			local d = u:character_damage()
			if not d:dead() and d:health_ratio() < FERIDO and mvector3.distance(c.m_pos, p) <= r and medico:character_damage():verify_heal_requesting_unit(u) then return true end
		end
	end
	return false
end
-- Quem o medico acompanha: o mais valioso do grupo dele; sem ninguem, o dozer mais perto
local function protegido(self, gs, c)
	local m, v
	for k, u in pairs(c.group and c.group.units or {}) do if alive(u.unit) and u.unit ~= c.unit and not u.unit:character_damage():dead() then local x = self:valor(u.unit) if x >= 3 and (not v or x > v) then m, v = gs._police[k], x end end end
	if m then return m end
	local d
	for _, o in pairs(gs._police) do if alive(o.unit) and self:valor(o.unit) >= 5 and not o.unit:character_damage():dead() then local x = mvector3.distance(o.m_pos, c.m_pos) if x < LONGE and (not d or x < d) then m, d = o, x end end end
	return m
end
function M:medicos(gs)
	local t, A = self:agora(), gs._task_data and gs._task_data.assault
	if not A or not A.active or A.phase ~= "build" and A.phase ~= "sustain" or not managers.enemy or not managers.enemy._medic_units then return end
	for k, u in pairs(managers.enemy._medic_units) do
		local c = alive(u) and u:base()._tweak_table == "medic" and gs._police[k]
		local o = c and c.group and c.group.objective
		if o and o.type == "assault_area" and not (gs._converted_police and gs._converted_police[k]) and not (c.iat_med and t >= c.iat_med and t - c.iat_med < REFAZ) then
			local a = protegido(self, gs, c)
			local vi = self:visto_de(c.group.iat_para)
			local eu = vi and vi.pos or self:onde()
			local ld = u:brain()._logic_data
			if a and mvector3.distance(a.m_pos, c.m_pos) > PERTO and not u:movement():chk_action_forbidden("walk") and not (ld.path_fail_t and t - ld.path_fail_t < 4) then
				c.iat_med = t
				-- dois metros atras dele, do lado oposto a voces
				local p = mvector3.copy(a.m_pos)
				if eu then local v = a.m_pos - eu mvector3.set_z(v, 0) if mvector3.distance(a.m_pos, eu) > 1 then mvector3.normalize(v) p = a.m_pos + v * 200 end end
				local tr = managers.navigation:create_nav_tracker(p, false)
				local seg, onde = tr:nav_segment(), mvector3.copy(tr:field_position())
				managers.navigation:destroy_nav_tracker(tr)
				local area = seg and gs:get_area_from_nav_seg_id(seg)
				local ob = area and math.abs(onde.z - a.m_pos.z) < 150 and gs._create_objective_from_group_objective(o, u)
				if ob and u:brain():is_available_for_assignment(ob) then
					ob.area, ob.nav_seg, ob.pos = area, seg, onde
					ob.interrupt_dis, ob.follow_unit, ob.distance, ob.path_style, ob.path_data = nil, nil, nil, nil, nil
					ob.attitude, ob.haste, ob.pose = "avoid", "run", "crouch"
					gs:set_enemy_assigned(area, k)
					u:brain():set_objective(ob)
					self:conta("medico_segue")
				end
			end
		end
	end
end
