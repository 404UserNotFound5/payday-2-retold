-- RECARGA DE ARREMESSAVEL (pedido do usuario, 29/12/2026): vale em qualquer heist, nao so na Crime Spree.
-- A mesma ideia do bonus de equipe "Generoso" do jogo (uma carga a cada 35 mortes suas). O preco e pela FORCA de cada uma, e nao pelo tamanho do bolso:
-- a de luz (concussao) para o grupo inteiro e leva 6, entao e a mais cara. Ate a 1.8.2 ela saia por 13 mortes, forte demais (relato do usuario).
-- Faca, estrela, machadinha e carta matam um por vez: continuam pelo bolso (75 mortes enchem tudo).
-- TRAVAS: so morte sua (civil nao conta); bolso cheio nao junta mortes; quem ja recarrega sozinho (habilidade, ou pela municao) fica como no jogo;
-- em sala publica fica desligado, e convidado so recarrega se o dono da sala tambem tem o Retold.
if not Retold then return end
local R = RequiredScript:lower()
local G = Retold.gr or { CHEIO = 75, PADRAO = 35, PRECO = {
	concussion = 45, poison_gas_grenade = 45, wpn_gre_electric = 40, -- param ou prendem um grupo
	molotov = 30, fir_com = 30, -- fecham passagem
	frag = 25, frag_com = 25, dada_com = 25, dynamite = 25, sticky_grenade = 25, no69 = 25 -- so dano
} }
Retold.gr = G
local function L(pt, en) return Retold:L(pt, en) end

local function seq() local s = Retold.seq return s and s.E and s.E.jogando and s.poderes and s:poderes() and s or nil end
function G:preco(id) -- com o jeito do assaltante e o pacto da Crime Spree
	local c, s = self:custo(id), seq()
	if not c or not s then return c end
	return math.max(1, math.ceil(c * (s:poderes().j.gran or 1) * (s:pac("furado") and 1.5 or 1) - 0.001))
end
function G:custo(id) -- mortes por carga, ou nil quando este nao entra
	local d = id and tweak_data.blackmarket.projectiles[id]
	if not d or d.base_cooldown or d.ability or d.pickup_amount then return end
	local max = managers.player:get_max_grenades(id) or 0
	if max < 1 then return end
	if self.PRECO[id] then return self.PRECO[id] end
	if d.is_a_grenade then return self.PADRAO end -- granada nova que o jogo ganhar: o preco do proprio jogo
	return math.max(1, math.ceil(self.CHEIO / max))
end
function G:vale()
	if Retold.tela.recarga == false then return false end
	local gs = Global.game_settings or {}
	if gs.single_player then return true end
	if gs.permission == "public" then return false end
	return Network:is_server() or self.dono_tem == true
end
function G:matou(pm, alvo, tipo, _, id)
	if not pm:player_unit() or not self:vale() then return end
	local q = seq()
	if q and (q:pac("furado") or 0) >= 2 then return end
	local b = alvo and alive(alvo) and alvo:base()
	if not b or CopDamage.is_civilian(b._tweak_table) then return end
	local s = Retold.seq
	if s and s.E and s.E.jogando and s:vale() and s:sem_granada() then return end -- reliquia ou kit que tira o arremessavel
	if not pm:has_grenade() then return end
	if pm:got_max_grenades() then pm.ret_gr = 0 return end
	local c = self:preco(managers.blackmarket:equipped_grenade())
	if not c then return end
	pm.ret_gr = (pm.ret_gr or 0) + (q and tipo == "explosion" and q.EXPLODE[id or ""] and q:poderes().c.estouro and 2 or 1)
	if pm.ret_gr < c then return end
	pm.ret_gr = pm.ret_gr - c
	pm:add_grenade_amount(1, true) -- o mesmo caminho do jogo: avisa os outros jogadores e a contagem do dono
	if managers.hud.animate_grenade_flash then managers.hud:animate_grenade_flash(HUDManager.PLAYER_PANEL) end
end

if G[R] then return end -- o jogo repete o require: um gancho por script
G[R] = true
if R == "lib/managers/playermanager" and PlayerManager then
	Hooks:PostHook(PlayerManager, "on_killshot", "Retold_recarga", function(self, alvo, ...) G:matou(self, alvo, ...) end)
elseif R == "lib/states/ingamewaitingforplayers" and IngameWaitingForPlayersState then
	Hooks:PostHook(IngameWaitingForPlayersState, "at_exit", "Retold_recarga_pergunta", function()
		G.dono_tem = nil
		if LuaNetworking and Network:is_client() then LuaNetworking:SendToPeer(1, "retold_gr", "tem?") end
	end)
	Hooks:Add("NetworkReceivedData", "Retold_recarga_rede", function(de, id, t)
		if id ~= "retold_gr" then return end
		if t == "tem?" and Network:is_server() then
			if Retold.tela.recarga ~= false then LuaNetworking:SendToPeer(de, "retold_gr", "tem") end
		elseif t == "tem" and de == 1 and Network:is_client() then G.dono_tem = true end
	end)
elseif R == "lib/managers/menumanager" then
	Hooks:Add("LocalizationManagerPostInit", "Retold_recarga_textos", function(loc)
		loc:add_localized_strings({ ret_recarga = L("Recarga de arremessável", "Throwable refill"), ret_recarga_d = L("Suas mortes devolvem granadas e facas em qualquer heist. Quanto mais forte, mais mortes: 25 a de fragmentação, 45 a de concussão.", "Your kills give back grenades and knives in any heist. The stronger it is, the more kills it takes: 25 for a frag, 45 for a concussion.") })
	end)
	Hooks:Add("MenuManagerPopulateCustomMenus", "Retold_recarga_item", function()
		MenuCallbackHandler.ret_recarga = function(_, i) Retold.tela.recarga = i:value() == "on" Retold:tela_salva() end
		MenuHelper:AddToggle({ id = "ret_item_recarga", title = "ret_recarga", desc = "ret_recarga_d", callback = "ret_recarga", value = Retold.tela.recarga ~= false, menu_id = "retold_menu", priority = 88 })
	end)
end
