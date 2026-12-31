-- O QUE O MUNDO FAZ COM "O JOGADOR", PARA OS DOIS. O jogo offline so conhece um: a bala testa se acertou ele, a explosao machuca ele, a area de fuga procura ele. Aqui cada uma dessas perguntas e feita tambem para o outro
-- Medido em 31/12/2026: com 38% da mira da policia, o jogador 2 levava zero balas em 60 segundos
local D = Retold.j2
if not D or D.liga_mundo then return end
local function vivo2() return D.u2 and alive(D.u2) end
local function outro() return 3 - D.vez end
local function tem_outro() if not D.pm then return false end local u = D.unidade(outro()) return u and alive(u) end
local function troca(C, k, f) if C and C[k] then local o = C[k] C[k] = function(self, ...) return f(o, self, ...) end return true end D.diz("mundo: falta " .. tostring(k)) end
local function seguro(q, n, f, ...) local r = { pcall(D.com, n, f, ...) } if not r[1] then D.diz("mundo " .. q .. ": " .. tostring(r[2])) return end return unpack(r, 2) end

function D.liga_mundo()
	if D.mundo then return end
	D.mundo = true
	-- ---------- BALA ----------
	-- quem esta mais perto do atirador e testado primeiro; quem for acertado e quem apanha
	troca(RaycastWeaponBase, "damage_player", function(o, self, col, de, ...)
		self._ret_alvo = nil
		if not vivo2() or D.vez == 2 then return o(self, col, de, ...) end
		local u1 = D.unidade(1)
		local a, b = 1, 2
		if not u1 or not alive(u1) or mvector3.distance_sq(de, D.u2:movement():m_head_pos()) < mvector3.distance_sq(de, u1:movement():m_head_pos()) then a, b = 2, 1 end
		local hit, dado = D.com(a, o, self, col, de, ...)
		if hit then self._ret_alvo = a return hit, dado end
		local h2, d2 = D.com(b, o, self, col, de, ...)
		if h2 then self._ret_alvo = b return h2, d2 end
		return hit, dado or d2
	end)
	for _, C in ipairs({ InstantBulletBase, rawget(_G, "FlameBulletBase"), rawget(_G, "DragonBreathBulletBase"), rawget(_G, "ConcussiveInstantBulletBase"), rawget(_G, "DOTBulletBase"), rawget(_G, "ProjectilesPoisonBulletBase") }) do
		if rawget(C, "on_hit_player") then troca(C, "on_hit_player", function(o, self, col, arma, ...)
			local n = arma and alive(arma) and arma:base() and arma:base()._ret_alvo
			if n and n ~= D.vez and D.pm then return D.com(n, o, self, col, arma, ...) end
			return o(self, col, arma, ...)
		end) end
	end
	-- ---------- EXPLOSAO, FOGO, GAS, LUZ ----------
	for _, x in ipairs({ { ExplosionManager, "explosao" }, { FireManager, "fogo" } }) do
		local dar = x[1].give_local_player_dmg
		troca(x[1], "detect_and_give_dmg", function(o, self, p, ...)
			local dano = p.player_damage or p.damage
			if dano and dano ~= 0 and tem_outro() then seguro(x[2], outro(), dar, self, p.hit_pos, p.range, dano) end
			return o(self, p, ...)
		end)
	end
	troca(ExplosionManager, "player_feedback", function(o, self, ...) o(self, ...) if tem_outro() then seguro("tremor", outro(), o, self, ...) end end)
	troca(EnvironmentFire, "_do_damage", function(o, self, ...)
		if tem_outro() and self._molotov_damage_effect_table then
			local p = D.unidade(outro()):position()
			local m = managers.slot:get_mask("molotov_raycasts")
			for i, e in pairs(self._molotov_damage_effect_table) do if e.body ~= nil then
				local r = (self._range or 0) * (i == 1 and 1.5 or 1)
				local c = e.effect_current_position + Vector3(0, 0, 5)
				if mvector3.distance(e.effect_current_position, p) <= r and (not World:raycast("ray", c, p + Vector3(0, 0, 30), "slot_mask", m) or not World:raycast("ray", c, p, "slot_mask", m)) then
					seguro("fogo no chao", outro(), managers.fire.give_local_player_dmg, managers.fire, e.effect_current_position, r, self._player_damage) break
				end
			end end
		end
		return o(self, ...)
	end)
	for _, x in ipairs({ { "ConcussionGrenade", "_flash_player" }, { "ElectricGrenade", "_tase_player" }, { "QuickCsGrenade", "_do_damage" }, { "ShieldFlashBase", "_flash_local_player" } }) do
		local C = rawget(_G, x[1])
		if C and rawget(C, x[2]) then troca(C, x[2], function(o, self, ...) o(self, ...) if tem_outro() then seguro(x[1], outro(), o, self, ...) end end) end
	end
	if rawget(_G, "QuickFlashGrenade") then troca(QuickFlashGrenade, "make_flash", function(o, self, pos, r, ig, ...)
		o(self, pos, r, ig, ...)
		if tem_outro() then seguro("luz", outro(), function()
			local ok, ver, viagem, reto = self:_chk_dazzle_local_player(pos, r or 1000, ig or { self._unit })
			if ok then managers.environment_controller:set_flashbang(pos, ver, viagem, reto, tweak_data.character.flashbang_multiplier, nil, true) managers.player:player_unit():character_damage():on_flashbanged(math.clamp(1 - (viagem or reto) / (r or 1000), 0.3, 1)) end
		end) end
	end) end
	if rawget(_G, "TearGasGrenade") then troca(TearGasGrenade, "update", function(o, self, u, t, dt)
		if self._damage_t and t > self._damage_t and tem_outro() then
			local x = D.unidade(outro())
			if mvector3.distance_sq(x:position(), self._unit:position()) <= self.radius * self.radius then seguro("gas", outro(), function() x:character_damage():damage_killzone({ variant = "killzone", damage = self.damage, col_ray = { ray = math.UP } }) end) end
		end
		return o(self, u, t, dt)
	end) end
	troca(KillzoneManager, "_add_unit", function(o, self, u, ...) if u == D.u2 and D.vez == 1 then return D.com2(o, self, u, ...) end return o(self, u, ...) end)
	-- ---------- MISSAO ----------
	local ACEITA = { player = true, player_not_in_vehicle = true, criminals = true, player_criminals = true, local_criminals = true, persons = true, player2 = true }
	troca(ElementAreaTrigger, "project_instigators", function(o, self, ...)
		local l = o(self, ...)
		if vivo2() and self._values and ACEITA[self._values.instigator] and not table.contains(l, D.u2) then l[#l + 1] = D.u2 end
		return l
	end)
	-- o que e feito "com quem provocou" roda na vez dele
	for _, k in ipairs({ "ElementKillZone", "ElementDangerZone", "ElementEquipment", "ElementModifyPlayer", "ElementTeleportPlayer", "ElementPlayerState", "ElementHint", "ElementWaypoint", "ElementActionMessage", "ElementMoney", "ElementDialogue" }) do
		local C = rawget(_G, k)
		if C and rawget(C, "on_executed") then troca(C, "on_executed", function(o, self, quem, ...) if quem and quem == D.u2 and D.vez == 1 and vivo2() then return D.com2(o, self, quem, ...) end return o(self, quem, ...) end) end
	end
	-- o que e feito "com o jogador", seja quem for que provocou, vale para os dois
	troca(ElementPlayerState, "set_state", function(o, self, ...) o(self, ...) if tem_outro() then seguro("estado", outro(), o, self, ...) end end)
	local function so_efeito(k, quando) -- repete para o outro sem disparar a corrente da missao de novo
		local C = rawget(_G, k)
		if not C or not rawget(C, "on_executed") then return end
		troca(C, "on_executed", function(o, self, quem, ...)
			if tem_outro() and self._values.enabled and (not quando or quando(self, quem)) then
				local s, m = C.super, managers.explosion
				C.super = setmetatable({ on_executed = function() end }, { __index = s })
				seguro(k, outro(), o, self, quem, ...)
				C.super = s
			end
			return o(self, quem, ...)
		end)
	end
	so_efeito("ElementFeedback") so_efeito("ElementExplosionDamage") so_efeito("ElementHint", function(self) return not self._values.instigator_only end)
	if rawget(_G, "ElementExplosion") then troca(ElementExplosion, "on_executed", function(o, self, ...)
		if tem_outro() and self._values.enabled and (self._values.player_damage or 0) ~= 0 then local p = self:get_orientation() seguro("explosao da missao", outro(), managers.explosion.give_local_player_dmg, managers.explosion, p, self._values.range, self._values.player_damage) end
		return o(self, ...)
	end) end
	if rawget(_G, "ElementLookAtTrigger") and rawget(ElementLookAtTrigger, "update_lookat") then troca(ElementLookAtTrigger, "update_lookat", function(o, self, ...) o(self, ...) if tem_outro() and self._values.enabled then seguro("olhar", outro(), o, self, ...) end end) end
	-- ---------- AGGRO ----------
	-- o policial escolhe quem esta mais perto e gruda nele. Com dois no mesmo lugar, um levava tudo. Quem ja tem mais gente em cima pesa menos, quem tem menos pesa mais: a distancia continua mandando,
	-- mas o outro vale como se estivesse ate 2,3 vezes mais perto. So entre jogadores, e so quando o policial ve os dois
	local conta, quando = { 0, 0 }, 0
	local function pesos()
		local t = Application:time()
		if t - quando > 0.4 or t < quando then
			quando = t conta[1], conta[2] = 0, 0
			local k1, k2 = D.unidade(1), D.u2 k1, k2 = k1 and alive(k1) and k1:key(), k2 and alive(k2) and k2:key()
			for _, e in pairs(managers.enemy:all_enemies()) do local l = alive(e.unit) and e.unit:brain() and e.unit:brain()._logic_data local a = l and l.attention_obj if a then if a.u_key == k1 then conta[1] = conta[1] + 1 elseif a.u_key == k2 then conta[2] = conta[2] + 1 end end end
		end
		local s = conta[1] + conta[2]
		if s == 0 then return 1, 1 end
		return math.clamp(1.5 - conta[1] / s, 0.6, 1.4), math.clamp(1.5 - conta[2] / s, 0.6, 1.4)
	end
	D.conta_mira = conta
	local function rei(n) return D.com(n, function() local p = managers.player return p:has_activate_temporary_upgrade("temporary", "chico_injector") and p:upgrade_value("player", "chico_preferred_target", false) and true or false end) end
	local copias = setmetatable({}, { __mode = "k" })
	local gp = CopLogicIdle._get_priority_attention
	CopLogicIdle._get_priority_attention = function(data, lista, ...)
		if not lista or not vivo2() or data.is_converted then return gp(data, lista, ...) end
		local u1 = D.unidade(1)
		local a, b = u1 and alive(u1) and lista[u1:key()], lista[D.u2:key()]
		if not (a and b and a.settings and b.settings and a.identified and b.identified and a.verified and b.verified) then return gp(data, lista, ...) end
		local p1, p2 = pesos()
		if rei(1) then p2 = p2 / 1000 end if rei(2) then p2 = p2 * 1000 end -- o Kingpin chama a policia para quem usou, e so para ele
		local sa, sb = a.settings, b.settings
		local function com(s, w)
			w = math.floor(w * 20 + 0.5) / 20 if w <= 0 then w = 0.001 end
			local c = copias[s] or {} copias[s] = c
			if not c[w] then local x = {} for k, v in pairs(s) do x[k] = v end x.weight_mul = (s.weight_mul or 1) * w c[w] = x end
			return c[w]
		end
		a.settings, b.settings = com(sa, p1), com(sb, p2)
		local r = { pcall(gp, data, lista, ...) }
		a.settings, b.settings = sa, sb
		if not r[1] then error(r[2], 0) end
		return r[2], r[3], r[4]
	end
	-- ---------- POLICIA A VISTA ----------
	-- o jogo apaga quem o jogador 1 nao ve, para poupar a placa. Com dois olhando, ninguem e apagado
	troca(EnemyManager, "_update_gfx_lod", function(o, self, ...)
		local e = self._gfx_lod_data and self._gfx_lod_data.entries
		if not D.pm or not e then
			if D.lod_solto and e then D.lod_solto = nil for i, s in ipairs(e.states) do if s then e.states[i] = false if alive(e.units[i]) then e.units[i]:base():set_visibility_state(false) end end end end
			return o(self, ...)
		end
		if not D.lod_solto then D.lod_solto = true self._gfx_lod_data.prio_i, self._gfx_lod_data.prio_weights = {}, {} end
		for i, s in ipairs(e.states) do if s ~= 1 and alive(e.units[i]) then e.states[i] = 1 e.units[i]:base():set_visibility_state(1) end end
	end)
end
