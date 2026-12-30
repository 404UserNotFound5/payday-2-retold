-- ORDENS PARA OS BOTS (1.9, escolha do usuario em 29/12/2026). O jogo so tem "vem" e "fica". O mesmo botao de "fica", sem nenhum bot na mira, manda o mais perto do lugar ir para la e segurar:
-- olhando para a furadeira, ele cobre a furadeira; para uma porta, a porta; para o chao perto de voce, o ponto onde voce esta. "Vem" chama de volta, como sempre.
-- Vale em qualquer heist, para quem e dono da sala (os bots sao dele). Em silencio nao funciona, porque ali o jogo nao deixa os bots andarem. Ninguem ganha arma, vida nem dano por isso.
if not Retold then return end
local R = RequiredScript:lower()
local O = Retold.ordens or { LONGE = 2800 }
Retold.ordens = O
local function L(pt, en) return Retold:L(pt, en) end
function O:livre(u)
	if not u or not alive(u) or not u:brain() or not u:movement() then return false end
	local d, o = u:character_damage(), u:brain():objective()
	if not d or d:need_revive() or d:arrested() or d:dead() or u:brain():player_ignore() then return false end
	return not (o and (o.type == "revive" or o.forced)) and not u:movement():chk_action_forbidden("walk")
end
-- para onde a pessoa olha, ja no chao em que se anda
function O:ponto(pl)
	local cam = pl:camera()
	local de, dir = cam:position(), cam:forward()
	local mask = managers.slot:get_mask("world_geometry", "vehicles")
	local r = World:raycast("ray", de, de + dir * self.LONGE, "slot_mask", mask)
	if not r then return end
	local p = r.position - dir * 60
	local b = World:raycast("ray", p, p - math.UP * 450, "slot_mask", mask)
	if b then p = b.position end
	local tr = managers.navigation:create_nav_tracker(p, true)
	local f, s = mvector3.copy(tr:field_position()), tr:nav_segment()
	managers.navigation:destroy_nav_tracker(tr)
	if mvector3.distance(f, p) > 250 or not s then return end
	return f, s, r.unit
end
function O:manda(pl)
	local gs = managers.groupai:state()
	if Retold.tela.ordens == false or not Network:is_server() or gs:whisper_mode() then return false end
	local p, s = self:ponto(pl)
	if not p then return false end
	local u, d
	for _, c in pairs(gs:all_AI_criminals()) do
		if self:livre(c.unit) then
			local x = mvector3.distance(c.unit:movement():m_pos(), p) + (c.unit:movement():should_stay() and 1500 or 0) -- quem ja segura um lugar fica por ultimo
			if not d or x < d then u, d = c.unit, x end
		end
	end
	if not u then return false end
	u:movement():set_should_stay(false)
	u:brain():set_objective({ type = "free", called = true, destroy_clbk_key = false, scan = true, haste = "run", nav_seg = s, pos = p, ret_ordem = true,
		complete_clbk = function(x) if x and alive(x) and x:movement() then x:movement():set_should_stay(true) end end })
	u:sound():say("r01x_sin", true)
	self.ultima = { u = u, p = p }
	return true
end
if O[R] then return end
O[R] = true
if R == "lib/units/beings/player/states/playerstandard" and PlayerStandard then
	local o = PlayerStandard._start_action_intimidate
	function PlayerStandard:_start_action_intimidate(t, segunda, ...)
		if segunda and (not self._intimidate_t or t - self._intimidate_t > tweak_data.player.movement_state.interaction_delay) then
			local ok, feito = pcall(function()
				local _, _, alvo = self:_get_unit_intimidation_action(false, false, true, false, true, nil, nil, true, true) -- so pergunta quem esta na mira
				return not alvo and O:manda(self._unit)
			end)
			if not ok and not O.falhou then O.falhou = true log("[Retold] ordens: " .. tostring(feito)) end
			if ok and feito then self:_do_action_intimidate(t, "cmd_stop", "f48x_any", true) return end
		end
		return o(self, t, segunda, ...)
	end
elseif R == "lib/managers/menumanager" then
	Hooks:Add("LocalizationManagerPostInit", "Retold_ordens_textos", function(loc)
		loc:add_localized_strings({ ret_ordens = L("Ordens para os bots", "Bot orders"), ret_ordens_d = L("Use o botão de mandar um bot ficar, mas olhando para um lugar: o mais perto vai para lá e segura. Só na sua sala.", "Use the button that tells a bot to stay, but look at a spot instead: the closest one goes there and holds it. Only in your own lobby.") })
	end)
	Hooks:Add("MenuManagerPopulateCustomMenus", "Retold_ordens_item", function()
		MenuCallbackHandler.ret_ordens = function(_, i) Retold.tela.ordens = i:value() == "on" Retold:tela_salva() end
		MenuHelper:AddToggle({ id = "ret_item_ordens", title = "ret_ordens", desc = "ret_ordens_d", callback = "ret_ordens", value = Retold.tela.ordens ~= false, menu_id = "retold_menu", priority = 87 })
	end)
end
