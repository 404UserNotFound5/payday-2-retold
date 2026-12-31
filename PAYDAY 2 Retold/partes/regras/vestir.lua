-- TELA DE VESTIR (1.3): a build empilhada a direita, uma seta de cada lado, e o seu personagem a esquerda, na cena do inventario.
if not Retold or not Retold.seq then return end
local S, R = Retold.seq, RequiredScript:lower()
local function L(pt, en) return Retold:L(pt, en) end

if R == "lib/managers/menu/menuscenemanager" and MenuSceneManager then
	Hooks:PostHook(MenuSceneManager, "_set_up_templates", "Retold_seq_cena", function(self)
		local a = self._scene_templates.inventory
		local n = deep_clone(a)
		local lado = Rotation(a.target_pos - a.camera_pos, math.UP):x()
		n.target_pos = a.target_pos + lado * 58 -- olha mais para a direita: o personagem fica todo a esquerda, fora da coluna das pecas
		n.use_character_pan, n.can_change_fov = false, false
		self._scene_templates.ret_vestir = n
	end)
	return
end

if R ~= "lib/managers/menu/menucomponentmanager" or not MenuComponentManager then return end
-- VISUAL DO PROPRIO PAYDAY (1.8, pedido do usuario). Medido em CrimeSpreeButton, CrimeSpreeMissionButton e BoxGuiObject:
-- acao e TEXTO em maiuscula, azul apagado (button_stage_3), que clareia no foco (button_stage_2) com um brilho de 20% atras; nada de bloco cheio.
-- Caixa e preto a 40% com desfoque e cantos finos; escolhido ganha contorno inteiro. Amarelo e o de risco, vermelho e o de aviso.
local AZUL, ESCURO, CLARO, AMAR, LAR, MUDO = Color(1, 0.30, 0.64, 1), Color(0.4, 0, 0, 0), Color(1, 0.99, 0.99, 0.99), Color(1, 1, 0.8, 0), Color(1, 1, 0.2, 0.2), Color(1, 0.57, 0.57, 0.57)
local function tom(k) local c = tweak_data and tweak_data.screen_colors return c and c[k] or Color.white end
local function maiuscula(t) return utf8 and utf8.to_upper and utf8.to_upper(t) or t end
local function moldura(p, tipo, camada) if BoxGuiObject then return BoxGuiObject:new(p, { sides = { tipo, tipo, tipo, tipo }, layer = camada or 5 }) end end
local T = class()
S.Tela = T
local function mapa_fonte(n) return tweak_data.menu["pd2_" .. n .. "_font"], tweak_data.menu["pd2_" .. n .. "_font_size"] end

-- 1.8.1: na sequencia o equipamento e o da build. Abrir o inventario de sempre pela sala trocava arma branca e colete no meio dela
S.PORTAS = { inventory = true, loadout = true, skilltree = true, skilltree_new = true, crew_management = true }
function S:tranca_menu(m)
	m = m or managers.menu:active_menu()
	local l = m and m.logic
	if not l or l.ret_tranca or not l.select_node then return end
	l.ret_tranca = true
	local abre = l.select_node
	l.select_node = function(eu, nome, ...)
		if S.PORTAS[nome or ""] and S:trancada() then
			managers.menu_component:post_event("menu_error")
			S:recado(L("Na sequência, o equipamento é o da sua build. Para mexer no inventário de sempre, pause a sequência.", "During a run, your gear is the one in your build. Pause the run to change your usual inventory."))
			return
		end
		return abre(eu, nome, ...)
	end
end
function T:init(ws, fws, node)
	self._ws, self._fws, self._node = ws, fws, node
	self._camada = ws:panel():layer() + 60
	S.tela = self
	S:tranca_menu()
	if not S.E and S:dono() then S:novo() S:espelha() end
	self:refaz()
	local av = managers.crime_spree._ret_aviso
	managers.crime_spree._ret_aviso = nil
	if av == "perdoou" then S:recado(L("O jogo fechou no meio de um heist. Desta vez não contou: você está onde estava. Se acontecer de novo nesta sequência, conta como derrota.", "The game closed in the middle of a heist. This one didn't count: you are right where you were. If it happens again in this run, it counts as a loss.")) end
end
-- o menu da sala (convites, opcoes, lista de jogadores) fica atras de um botao, para nao cobrir a build
function T:menu_da_sala()
	pcall(function()
		local g = managers.menu:active_menu().renderer:active_node_gui()
		local p = g and (g._item_panel_parent or g.item_panel)
		if p and alive(p) then p:set_visible(self._sala and true or false) end
		if g and g._list_arrows then for _, s in pairs(g._list_arrows) do if alive(s) and not self._sala then s:set_visible(false) end end end
	end)
end
function T:close()
	self._sala = true
	self:trava_voltar(false)
	self:menu_da_sala()
	if alive(self._p) then self._ws:panel():remove(self._p) end
	if S.tela == self then S.tela = nil end
end
function T:veste_boneco()
	local m = managers.menu_scene
	if not m then return end
	if m:get_current_scene_template() ~= "ret_vestir" and m._scene_templates and m._scene_templates.ret_vestir then m:set_scene_template("ret_vestir") end
	local E = S.E
	if not E then return end
	local p, s, c = S:atual("prim"), S:atual("sec"), S:atual("colete")
	local sinal = tostring(p and p.id) .. #(p and p.mods or {}) .. tostring(s and s.id) .. #(s and s.mods or {}) .. tostring(c) .. tostring(S:quem_agora()) .. tostring(managers.blackmarket:equipped_mask_slot()) .. tostring(m._character_unit and alive(m._character_unit) and m._character_unit:key())
	if sinal == self._sinal then return end
	self._sinal = sinal
	managers.blackmarket:clean_weapon_equipped_cache()
	S.montada = nil
	local u = m:get_character_unit()
	if not alive(u) then return end
	local ok, e = pcall(function()
		m:set_character_player_style("none", "default", u) -- roupa por cima esconde o colete
		m:set_character_armor(c, u)
		local a, b = managers.blackmarket:equipped_primary(), managers.blackmarket:equipped_secondary()
		m:set_character_equipped_weapon(u, b.factory_id, b.blueprint, "secondary")
		m:set_character_equipped_weapon(u, a.factory_id, a.blueprint, "primary")
	end)
	if not ok then log("[Retold] boneco: " .. tostring(e)) end
	if MenuCallbackHandler._update_outfit_information then pcall(MenuCallbackHandler._update_outfit_information, MenuCallbackHandler) end
end

-- ---------- pecas de desenho ----------
function T:texto(p, t, tam, cor, x, y, w, h, o)
	o = o or {}
	local bt = self._bt and self._bt[#self._bt]
	bt = bt and p.key and bt.p.key and bt.p:key() == p:key() and bt or nil
	local acao = bt and bt.acao
	if acao then t, cor = maiuscula(t), bt.morto and tom("item_stage_2") or tom("button_stage_3")
	elseif bt and bt.sel and (cor == Color.black or cor == nil) then cor = Color.white end
	if tam >= 28 then t = maiuscula(t) end
	local f = mapa_fonte(tam >= 25 and "large" or tam >= 20 and "medium" or "small")
	local a = p:text({ text = t, font = f, font_size = tam, color = cor or Color.white, x = x, y = y, w = w, h = h, layer = 3, blend_mode = acao and "add" or nil, align = o.align or "left", vertical = o.vertical or "center", wrap = o.wrap or false, word_wrap = o.wrap or false })
	-- cabe sempre: diminui ate caber
	for _ = 1, 14 do
		local _, _, tw, th = a:text_rect()
		if tw <= w + 1 and th <= h + 1 then break end
		tam = tam * 0.94
		a:set_font_size(tam)
	end
	if acao then bt.letras[#bt.letras + 1] = a end
	return a
end
-- a caixa do jogo: desfoque do fundo, preto a 40% e cantos finos
function T:caixa(x, y, w, h)
	local p = self._p:panel({ x = x, y = y, w = w, h = h, layer = 0 })
	p:bitmap({ texture = "guis/textures/test_blur_df", render_template = "VertexColorTexturedBlur3D", w = w, h = h, layer = -1 })
	p:rect({ color = Color.black, alpha = 0.4, layer = 0 })
	moldura(p, 1, 1)
	return p
end
function T:figura(p, tex, rect, x, y, w, h, cor)
	if not tex or not DB:has(Idstring("texture"), Idstring(tex)) then return end
	return p:bitmap({ texture = tex, texture_rect = rect, x = x, y = y, w = w, h = h, color = cor or Color.white, layer = 2, stream = true })
end
function T:botao(x, y, w, h, faz, o)
	o = o or {}
	local p = self._p:panel({ x = x, y = y, w = w, h = h, layer = 2 })
	local b = { p = p, faz = faz, morto = o.morto, som = o.som, id = o.id, letras = {}, acao = o.acao or o.cor == AZUL and not o.cartao, sel = o.cor == CLARO or o.cartao and o.cor == AZUL }
	if not b.acao and not o.limpo then p:rect({ color = ESCURO, layer = 0 }) end
	b.f = p:rect({ color = tom("button_stage_2"), alpha = 0.2, blend_mode = "add", layer = 1, visible = false })
	if o.risca then p:rect({ color = o.risca, w = 2, layer = 2 }) end
	if b.sel then moldura(p, 2, 6) end
	if o.morto and not b.acao then p:set_alpha(0.42) end
	b.n = #self._bt + 1
	self._bt[b.n] = b
	return p, b
end
local function pasta(b) return "guis/" .. (b and "dlcs/" .. b .. "/" or "") .. "textures/pd2/blackmarket/icons/" end
function S:icone(slot, v)
	if slot == "prim" or slot == "sec" then return managers.blackmarket:get_weapon_icon_path(v.id), nil, 2 end
	if slot == "deck" then
		local d = tweak_data.skilltree.specializations[v]
		local c = d and d[9]
		local xy = c and c.icon_xy or { 0, 0 }
		return "guis/" .. (c and c.texture_bundle_folder and "dlcs/" .. c.texture_bundle_folder .. "/" or "") .. "textures/pd2/specialization/icons_atlas", { xy[1] * 64, xy[2] * 64, 64, 64 }, 1
	end
	if slot == "melee" then return managers.blackmarket:get_melee_weapon_icon(v), nil, 1.6 end
	local B = tweak_data.blackmarket
	local d = slot == "colete" and B.armors[v] or slot == "granada" and B.projectiles[v] or B.deployables[v]
	return pasta(d and d.texture_bundle_folder) .. (slot == "colete" and "armors/" or slot == "granada" and "grenades/" or "deployables/") .. v, nil, slot == "granada" and 1 or 1
end
function S:nome(slot, v)
	local l = managers.localization
	if slot == "prim" or slot == "sec" then return managers.weapon_factory:get_weapon_name_by_weapon_id(v.id) or l:text(tweak_data.weapon[v.id].name_id) end
	if slot == "deck" then return l:text(tweak_data.skilltree.specializations[v].name_id) end
	if slot == "melee" then local d = tweak_data.blackmarket.melee_weapons[v] return d and d.name_id and l:text(d.name_id) or v end
	local B = tweak_data.blackmarket
	local d = slot == "colete" and B.armors[v] or slot == "granada" and B.projectiles[v] or B.deployables[v]
	return d and l:text(d.name_id) or v
end
-- o que a pericia faz: o texto do proprio jogo, na lingua dele, sem o cabecalho e sem as notas
function S:descricao(k, ace)
	local d = tweak_data.skilltree.skills[k]
	if not d then return "" end
	local c = S.CURTA[k]
	if c then return self:t(c[ace and 2 or 1]) end
	local m = { basic = "\1", pro = "\2" }
	for i, v in pairs(tweak_data.upgrades.skill_descs[k] or {}) do m[i] = v end
	for i, v in pairs(tweak_data.upgrades.skill_btns and tweak_data.upgrades.skill_btns[k] or {}) do local ok, x = pcall(v) m[i] = ok and x or "" end
	local t = managers.localization:text(d.desc_id, m)
	local a, b = t:find("\1", 1, true), t:find("\2", 1, true)
	if not a or not b then return (t:gsub("#", "")) end
	if ace then t = t:sub(b + 1) else t = t:sub(a + 1, b - 1):gsub("[^\n]*$", "") end
	return (t:gsub("\n%s*N[oO][tT][eEaA]:.*$", ""):gsub("#", ""):gsub("^[%s:]+", ""):gsub("%s+$", ""):gsub("%s*\n%s*", " "))
end
S.CURTA = { -- so as que nao cabem no botao
	overkill = { { "Matar com escopeta ou serra dá 75% de dano a mais nelas por 20 s.", "Killing with a shotgun or saw gives them 75% more damage for 20 s." }, { "O bônus vale para todas as armas, e você troca de arma 80% mais rápido.", "The bonus works on every weapon, and you swap weapons 80% faster." } },
	underdog = { { "Com 3 inimigos ou mais mirando em você a até 18 m, ganha 15% de dano por 7 s.", "With 3 or more enemies targeting you within 18 m, deal 15% more damage for 7 s." }, { "Na mesma situação, leva 10% menos dano por 7 s.", "In the same situation, take 10% less damage for 7 s." } },
	tea_cookies = { { "Você leva 7 Kits de Primeiros Socorros a mais.", "Carry 7 more First Aid Kits." }, { "Mais 3 kits. Quem cair a até 5 m de um kit no chão é curado sozinho, uma vez a cada 20 s.", "3 more kits. Going down within 5 m of a placed kit uses it by itself, once every 20 s." } },
	bandoliers = { { "Pega 25% mais munição do chão.", "Pick up 25% more ammo." }, { "Pega 75% mais munição, com 5% de chance de vir uma granada junto.", "Pick up 75% more ammo, with a 5% chance of a throwable." } },
	awareness = { { "Anda 10% mais rápido e sobe escadas 20% mais rápido.", "Move 10% faster and climb ladders 20% faster." }, { "Corre para qualquer direção e recarrega correndo.", "Sprint in any direction and reload while sprinting." } },
	perseverance = { { "Ao cair, continua lutando por 3 s, 60% mais lento.", "Instead of going down, keep fighting for 3 s, 60% slower." }, { "Mais 3 s, e a munição não acaba nesse tempo.", "3 more seconds, and ammo doesn't run out meanwhile." } },
	frenzy = { { "Sua vida fica em 30% e não passa disso, mas você leva 10% menos dano.", "Your health is capped at 30%, but you take 10% less damage." }, { "Leva 25% menos dano, e a cura volta ao normal.", "Take 25% less damage, and healing goes back to normal." } },
	sprinter = { { "O vigor volta 25% antes, e você corre 25% mais rápido.", "Stamina recovers 25% sooner, and you sprint 25% faster." }, { "10% de esquiva correndo e 15% na tirolesa.", "10% dodge while sprinting and 15% on ziplines." } },
	iron_man = { { "O seu colete e o do time voltam 25% mais rápido.", "Your armor and your team's recover 25% faster." }, { "Suas armas podem atordoar escudeiros. Corpo a corpo atordoa sempre.", "Your weapons can stagger Shields. Melee always does." } },
	hitman = { { "Inimigo marcado por você leva 15% mais dano.", "Enemies you mark take 15% more damage." }, { "Marcado a mais de 10 m leva 50% mais, e basta mirar para marcar.", "Marked beyond 10 m they take 50% more, and aiming is enough to mark." } },
	martial_arts = { { "Leva 50% menos dano de golpes corpo a corpo.", "Take 50% less melee damage." }, { "50% de chance de atordoar com um golpe corpo a corpo.", "50% chance to knock down with a melee hit." } },
	expert_handling = { { "Cada acerto de pistola dá 10% de precisão, até 4 vezes.", "Each pistol hit gives 10% accuracy, up to 4 times." }, { "Recarrega pistolas 50% mais rápido.", "Reload pistols 50% faster." } },
	trigger_happy = { { "Acertar com a pistola dá 120% de dano nela por 2 s.", "Pistol hits give it 120% more damage for 2 s." }, { "O bônus dura 4 s.", "The bonus lasts 4 s." } },
	close_by = { { "Corre e atira ao mesmo tempo com escopetas.", "Hip-fire shotguns while sprinting." }, { "Semiautomáticas atiram 35% mais rápido sem mirar. As de carregador ganham 15 balas.", "Semi-autos fire 35% faster from the hip. Magazine-fed ones get 15 more rounds." } },
	rifleman = { { "Mira 100% mais rápido, e mirar não deixa você lento.", "Aim 100% faster, and aiming doesn't slow you down." }, { "Zoom 25% maior e 16 de precisão andando.", "25% more zoom and 16 accuracy while moving." } },
	speedy_reload = { { "Recarrega submetralhadoras e rifles 15% mais rápido.", "Reload SMGs and rifles 15% faster." }, { "Tiro na cabeça faz recarregar 100% mais rápido por 4 s, no semiautomático.", "In semi-auto, a headshot makes you reload 100% faster for 4 s." } },
	fast_fire = { { "Mais 15 balas no pente de submetralhadoras, rifles e metralhadoras.", "15 more rounds in SMG, rifle and LMG magazines." }, { "Seus tiros atravessam o colete dos inimigos.", "Your shots pierce enemy armor." } },
	body_expertise = { { "No automático, acertar o corpo conta 30% do bônus de tiro na cabeça.", "In full auto, body shots get 30% of the headshot bonus." }, { "Acertar o corpo conta 90% do bônus de tiro na cabeça.", "Body shots get 90% of the headshot bonus." } },
	shock_and_awe = { { "Corre e atira ao mesmo tempo.", "Hip-fire while sprinting." }, { "Matar 2 no automático faz recarregar até 100% mais rápido. Pente grande diminui o bônus.", "Killing 2 in full auto makes you reload up to 100% faster. Big magazines get less." } },
	up_you_go = { { "Leva 30% menos dano por 10 s depois de ser levantado.", "Take 30% less damage for 10 s after being revived." }, { "Levanta com 40% mais vida.", "Get up with 40% more health." } },
	messiah = { { "Caído, matar um inimigo levanta você. Uma vez só.", "While down, killing an enemy gets you up. Once." }, { "Usar a Bolsa Médica devolve o Messias.", "Using a Doctor Bag gives it back." } }
}

local function dinheiro(n) return managers.experience:cash_string(n) end
function S:heist(id) local m = managers.crime_spree:get_mission(id) return m, m and managers.localization:text((tweak_data.levels[m.level.level_id] or {}).name_id or "?") or id end
function S:dif_nome(h) return managers.localization:text(tweak_data.difficulty_name_ids[self:dif(h)]) end

-- ---------- a tela ----------
-- CONTROLE (1.6.1): a mesma regra em toda tela. Cima e baixo mudam de linha; os lados andam dentro da linha e nunca descem;
-- a linha de equipamento e um item so, e os lados trocam a peca. Cada botao tem um nome (id): quando a tela e refeita, o foco volta para ele.
function T:lugar_do_foco()
	local b = self._foco and self._bt and self._bt[self._foco]
	if b and alive(b.p) then local x, y = b.p:center() return { x, y, b.id } end
end
T.TOPO = { sala = true, almanaque = true, quem = true } -- os botoes do alto: o foco nunca cai neles sozinho
function T:pelo_id(id) for i, b in ipairs(self._bt) do if id and b.id == id and not b.morto then return i end end end
function T:devolve_foco(l)
	self._foco = l and self:pelo_id(l[3]) or nil
	if self._foco or not l then return end
	local m -- o botao sumiu ou apagou: a linha viva mais proxima e, nela, o mais perto para os lados
	for i, b in ipairs(self._bt) do if not b.morto and not self.TOPO[b.id] then
		local x, y = b.p:center()
		local d = math.abs(y - l[2]) * 1000 + math.abs(x - l[1])
		if not m or d < m then m, self._foco = d, i end
	end end
end
-- as linhas da tela, de cima para baixo, so com o que esta aceso. A linha de equipamento entra uma vez, pela seta da direita
function T:linhas()
	local L = {}
	for i, b in ipairs(self._bt) do if not b.morto and not (b.slot and b.lado < 0) then
		local x, y = b.p:center()
		local l
		for _, k in ipairs(L) do if math.abs(k.y - y) < 8 then l = k end end
		if not l then l = { y = y } L[#L + 1] = l end
		l[#l + 1] = { i = i, x = x, slot = b.slot }
	end end
	table.sort(L, function(p, q) return p.y < q.y end)
	for _, l in ipairs(L) do table.sort(l, function(p, q) return p.x < q.x end) end
	return L
end
-- Onde o controle comeca: na primeira escolha que falta; sem nada faltando, no botao que segue em frente
function T:primeiro()
	local f = S.E and not S.E.fim and S:falta()
	if self._loja or self._frente or self._outra then f = nil
	elseif S.E and S.E.fim then return self:pelo_id("sacar") end
	local i = f == "reliquia" and self:pelo_id("rel1") or not (self._loja or self._frente or self._outra) and (f == "pericia" and self:pelo_id("sk1") or f == "policia" and self:pelo_id("pol1") or f == "bots" and self:pelo_id("bot1") or f == "heist" and self:pelo_id("heist1") or self:pelo_id("segue") or self:pelo_id("comecar"))
	if i then return i end
	for k, b in ipairs(self._bt) do if not b.morto and not self.TOPO[b.id] then return k end end
	return self:pelo_id("sala")
end
-- com o controle na mao, a tela ja abre com o foco a vista; com o mouse, so quando ele passa por cima
function T:foco_inicial() if not self._foco and managers.menu and managers.menu.is_pc_controller and not managers.menu:is_pc_controller() then self._foco = self:primeiro() end end
-- Com o painel da sala aberto, os itens sao do jogo: B (ou Esc) volta para a build, em vez de sair da sala
function T:trava_voltar(v)
	local p = self._node and self._node.parameters and self._node:parameters()
	if not p then return end
	if v then if not self._travou then self._travou, p.block_back = true, true end
	elseif self._travou then self._travou, p.block_back = nil, nil end
end
-- abrir comeca no primeiro item; fechar devolve o foco ao botao de onde a pessoa saiu
function T:troca_tela(k, v, id)
	self[k], self._foco, self._col = v or nil, nil, nil
	self:refaz()
	if v then self._foco = self:primeiro() else self._foco = self:pelo_id(id) or self._foco end
	self:pinta()
end
-- KIT, PACTO, CONTATO e REGRAS: a mesma lista da loja, uma tela por nome
function T:abre_outra(k) local de = self._outra self._pag = nil self:troca_tela("_outra", k, de) end
function T:cabeca(x0, w, titulo, lado, sub)
	self:texto(self._p, titulo, 34, CLARO, x0, 0, w * 0.55, 36)
	if lado then self:texto(self._p, lado, 20, AMAR, x0 + w * 0.4, 4, w * 0.6, 30, { align = "right" }) end
	if sub then self:texto(self._p, sub, 16, MUDO, x0, 38, w, 20) end
end
function T:item(id, x0, y, w, h, nome, desc, lado, o)
	o.id = id
	local p = self:botao(x0, y, w, h, o.faz or function() end, o)
	self:texto(p, nome, 20, o.tinta or Color.white, 16, 5, w - 190, 24)
	self:texto(p, desc, 16, Color(1, 0.81, 0.83, 0.86), 16, 28, w - (lado and lado ~= "" and 200 or 32), h - 32, { wrap = true, vertical = "top" })
	if lado then self:texto(p, lado, 18, AMAR, w - 180, 0, 168, h, { align = "right" }) end
	return y + h + 5
end
function T:volta(x0, w, H, f) local p = self:botao(x0, H - 46, w, 40, f or function() self:abre_outra(nil) end, { id = "volta", cor = AZUL, forte = Color(1, 0.45, 0.75, 1) }) self:texto(p, L("Voltar para a build", "Back to the build"), 30, Color.black, 0, 0, w - 8, 40, { align = "right" }) end
function T:t_kit(x0, w, H)
	local E, y = S.E, 64
	self:cabeca(x0, w, L("KIT DE SAÍDA", "STARTING KIT"), nil, L("Vale para a sequência inteira. Os trancados abrem vencendo heists seguidos.", "Lasts the whole run. Locked ones open by clearing heists in a row."))
	for _, k in ipairs(S.KIT) do
		local ab, sel = S:kit_aberto(k.k), (E.kit or "padrao") == k.k
		y = self:item("kit_" .. k.k, x0, y, w, 74, S:t(k.t), S:t(k.d), sel and L("escolhido", "picked") or not ab and L("vença ", "clear ") .. k.abre .. L(" seguidos", " in a row") or "", { sel = sel, morto = not ab, cor = sel and CLARO or nil, forte = sel and CLARO or nil, faz = function() if S:poe_kit(k.k) then self._sinal = nil self:abre_outra(nil) end end })
	end
	self:volta(x0, w, H)
end
-- so leitura: nada aqui e botao, menos o Voltar. A que falta descobrir nao diz nome, efeito nem peca, so o que falta na build de agora
local POR_PAGINA = 7
function T:t_almanaque(x0, w, H)
	local n, pg = 0, math.ceil(#S.COMBO / POR_PAGINA)
	for _, c in ipairs(S.COMBO) do if S:descoberta(c.k) then n = n + 1 end end
	self._pag = ((self._pag or 1) - 1) % pg + 1
	self:cabeca(x0, w, L("ALMANAQUE", "ALMANAC"), n .. L(" de ", " of ") .. #S.COMBO, L("Sinergia é o equipamento certo (arma, colete ou bolsa) mais uma perícia. Jogue um heist com ela para descobrir.", "A synergy is the right gear (weapon, vest or bag) plus one skill. Play a heist with one to discover it."))
	local y, h = 64, math.floor((H - 64 - 100) / POR_PAGINA) - 4
	for i = (self._pag - 1) * POR_PAGINA + 1, math.min(#S.COMBO, self._pag * POR_PAGINA) do
		local c = S.COMBO[i]
		local ja, p, peca = S:descoberta(c.k), S:falta_combo(c)
		local tudo = p == 0 and not peca
		self:caixa(x0, y, w, h)
		local falta = tudo and (ja and L("valendo", "active") or L("vale no próximo heist", "active next heist")) or c.seg and not ja and L("secreta", "secret") or p > 0 and peca and L("falta 1 perícia e o equipamento certo", "needs 1 skill and the right gear") or p > 0 and L("falta 1 perícia", "needs 1 skill") or c.seg and L("falta a build certa", "needs the right build") or L("falta o equipamento certo", "needs the right gear")
		self:texto(self._p, ja and S:t(c.t) or "???", 20, ja and Color.white or MUDO, x0 + 14, y + 3, w * 0.55, 22)
		self:texto(self._p, falta, 16, tudo and AMAR or MUDO, x0 + w * 0.5, y + 4, w * 0.5 - 12, 20, { align = "right" })
		if ja then
			self:texto(self._p, S:t(c.d), 15, Color(1, 0.81, 0.83, 0.86), x0 + 14, y + 24, w - 28, 18)
			local l = {} for _, k in ipairs(c.sk or {}) do if S:pericias()[k] then l[#l + 1] = S:sk_nome(k) end end
			self:texto(self._p, l[1] and L("Perícias: ", "Skills: ") .. table.concat(l, ", ") or L("Secreta: não pede perícia.", "Secret: needs no skill."), 13, MUDO, x0 + 14, y + 41, w - 28, 16)
		else
			self:texto(self._p, L("Ainda não descoberta.", "Not discovered yet."), 15, MUDO, x0 + 14, y + 26, w - 28, 18)
		end
		y = y + h + 4
	end
	self:paginas(x0, H - 92, w, pg)
	self:volta(x0, w, H)
end
function T:vira(d) self._pag = (self._pag or 1) + d self:refaz() self:pinta() end
function T:paginas(x0, y, w, pg) -- "<  2 de 3  >": os lados, o LB e o RB viram
	if pg < 2 then return end
	local a = self:botao(x0, y, 60, 38, function() self:vira(-1) end, { id = "pag_a", acao = true })
	self:texto(a, "<", 30, Color.white, 0, 0, 60, 38, { align = "center" })
	self:texto(self._p, self._pag .. L(" de ", " of ") .. pg, 18, MUDO, x0 + 60, y, w - 120, 38, { align = "center" })
	local b = self:botao(x0 + w - 60, y, 60, 38, function() self:vira(1) end, { id = "pag_b", acao = true })
	self:texto(b, ">", 30, Color.white, 0, 0, 60, 38, { align = "center" })
end
-- ASSALTANTE (1.9): o personagem traz o jeito dele, e so se escolhe antes do primeiro heist. A mascara e so visual, e troca quando quiser
local POR_LINHA, MASCARAS = 6, 14
function T:t_quem(x0, w, H)
	local E = S.E
	local comeco, quem = E.fase == "comeco", S:quem()
	self:cabeca(x0, w, L("ASSALTANTE", "HEISTER"), comeco and L("escolha antes do primeiro heist", "pick before the first heist") or L("vale até o fim da sequência", "stays for the whole run"))
	local y, tw, th = 44, math.floor((w - (POR_LINHA - 1) * 5) / POR_LINHA), 62
	for i, k in ipairs(S:lista_quem()) do
		local cx, cy = (i - 1) % POR_LINHA, math.floor((i - 1) / POR_LINHA)
		local sel = k == quem
		local p = self:botao(x0 + cx * (tw + 5), y + cy * (th + 5), tw, th, function() if S:troca_quem(k) then self._sinal = nil self:refaz() self:pinta() end end, { id = "quem_" .. k, morto = not comeco and not sel, cor = sel and CLARO or nil })
		self:figura(p, tweak_data.blackmarket:get_character_icon(k), nil, (tw - 42) / 2, 1, 42, 42)
		self:texto(p, managers.localization:text("menu_" .. k), 15, Color.white, 2, 42, tw - 4, 18, { align = "center" })
	end
	y = y + math.ceil(#S:lista_quem() / POR_LINHA) * (th + 5) + 2
	self:caixa(x0, y, w, 44)
	self:texto(self._p, S:t(S:ref_quem(quem).d), 18, AMAR, x0 + 12, y, w - 24, 44, { wrap = true })
	y = y + 50
	local l = S:mascaras()
	local pg = math.max(1, math.ceil(#l / MASCARAS))
	if not self._pag then for i, m in ipairs(l) do if m.usa then self._pag = math.ceil(i / MASCARAS) end end end -- abre na pagina da que esta em uso
	self._pag = ((self._pag or 1) - 1) % pg + 1
	self:texto(self._p, L("MÁSCARA", "MASK"), 18, CLARO, x0, y, w * 0.4, 22)
	y = y + 24
	local mw = math.floor((w - 6 * 5) / 7)
	for i = 1, MASCARAS do
		local m = l[(self._pag - 1) * MASCARAS + i]
		if m then
			local cx, cy = (i - 1) % 7, math.floor((i - 1) / 7)
			local p = self:botao(x0 + cx * (mw + 5), y + cy * 61, mw, 56, function() managers.blackmarket:equip_mask(m.i) self._sinal = nil self:refaz() self:pinta() end, { id = "masc_" .. m.i, cor = m.usa and CLARO or nil })
			self:figura(p, managers.blackmarket:get_mask_icon(m.id, S:quem_agora()), nil, (mw - 52) / 2, 2, 52, 52)
		end
	end
	self:paginas(x0, H - 92, w, pg)
	self:volta(x0, w, H)
end
function T:t_pacto(x0, w, H)
	local E, y = S.E, 64
	local soma = math.floor((S:bonus(1, false) - 1) * 100 + 0.5)
	self:cabeca(x0, w, L("PACTO", "PACT"), soma > 0 and "+" .. soma .. "%" or nil, S:pacto_aberto() and L("Cada toque sobe um grau; depois do último, zera. A soma para em 100%. Só antes do primeiro heist.", "Each press adds a rank; after the last one it resets. The total stops at 100%. Only before the first heist.") or L("Abre quando você vencer 10 heists numa mesma sequência.", "Opens once you clear 10 heists in a single run."))
	local h = math.floor((H - 64 - 52) / #S.PACTO) - 4
	for _, k in ipairs(S.PACTO) do
		local n, dele, inutil = S:pac(k.k) or 0, not k.meu and not S:dono(), not S:pacto_serve(k.k)
		local sel = n > 0
		local p = self:botao(x0, y, w, h, function() if S:troca_pacto(k.k) then S:anuncia() self:refaz() self:pinta() end end, { id = "pacto_" .. k.k, sel = sel, morto = not S:pacto_aberto() or dele or inutil, cor = sel and CLARO or nil })
		self:texto(p, S:t(k.t) .. (k.g > 1 and "  " .. n .. "/" .. k.g or ""), 19, Color.white, 14, 2, w * 0.6, 22)
		self:texto(p, S:t(k.d), 15, Color(1, 0.81, 0.83, 0.86), 14, 23, w - 28, h - 25)
		self:texto(p, dele and L("o dono da sala escolhe", "the host picks") or inutil and L("não pesa nesta build", "no cost for this build") or "+" .. math.floor(k.m * 100 + 0.5) .. "%" .. (k.g > 1 and L(" por grau", " per rank") or "") .. (k.chefe and L(", heist de chefe", ", boss heists") or k.ate and L(", heists 1 a 9", ", heists 1 to 9") or ""), 16, AMAR, w * 0.5, 2, w * 0.5 - 12, 22, { align = "right" })
		y = y + h + 4
	end
	self:volta(x0, w, H)
end
function T:t_contato(x0, w, H)
	local quem, txt, custo = S:contato_txt()
	self:cabeca(x0, w, (quem or ""):upper(), L("pote: ", "pot: ") .. S.E.pote .. L(" moedas", " coins"), L("A proposta vale até o próximo heist. Recusar não custa nada.", "The offer stands until the next heist. Turning it down costs nothing."))
	local y = 84
	if quem then
		self:texto(self._p, txt, 22, Color.white, x0, y, w, 120, { wrap = true, vertical = "top" })
		self:item("aceita", x0, y + 136, w, 58, L("Aceitar", "Accept"), custo > 0 and L("Custa ", "Costs ") .. custo .. L(" do pote.", " from the pot.") or L("Não dá para voltar atrás.", "This can't be undone."), "", { morto = S.E.pote < custo, risca = AMAR, faz = function() if S:aceita_contato() then self._sinal = nil self:abre_outra(nil) end end })
	end
	self:volta(x0, w, H)
end
-- reliquia do chefe: a unica tela que nao deixa seguir sem escolher
function T:reliquia(x0, w, H)
	self:cabeca(x0, w, L("O CHEFE CAIU", "THE BOSS IS DOWN"), nil, L("Escolha uma relíquia. Ela muda uma regra até o fim da sequência.", "Pick a relic. It changes one rule until the run ends."))
	local y = 74
	for i, k in ipairs(S.E.rel) do local x = S:ref_rel(k) y = self:item("rel" .. i, x0, y, w, 96, S:t(x.t), S:t(x.d), "", { risca = AMAR, faz = function() S:escolhe_rel(i) self._foco = nil self:refaz() self:foca(self:primeiro()) end }) end
	self:texto(self._p, L("Você tem ", "You have ") .. #(S.E.B.rel or {}) .. L(" de ", " of ") .. S.REL_MAX .. ".", 16, MUDO, x0, y + 4, w, 20)
end
function T:abre_frente(v)
	if v and S.E.sk and not S.E.skPos then managers.menu_component:post_event("menu_error") return S:recado(L("Escolha primeiro a sua perícia do começo.", "Pick your starting skill first.")) end
	self:troca_tela("_frente", v or nil, "frente")
end
-- COMECAR NA FRENTE: paga da offshore
function T:frente(x0, w, H)
	self:texto(self._p, L("COMEÇAR NA FRENTE", "HEAD START"), 34, CLARO, x0, 0, w * 0.6, 36)
	self:texto(self._p, L("offshore: ", "offshore: ") .. dinheiro(managers.money:offshore()), 20, AMAR, x0 + w * 0.5, 4, w * 0.5, 30, { align = "right" })
	self:texto(self._p, L("Você faz as escolhas de build dos rounds pulados, mas eles não dão pote, cartas nem marcos. O preço dobra a cada round.", "You make the build choices of the skipped rounds, but they give no pot, cards or milestones. The price doubles each round."), 16, MUDO, x0, 40, w, 40, { wrap = true, vertical = "top" })
	local y = 90
	for k = 1, S.PULO_MAX do
		local p = self:botao(x0, y, w, 54, function()
			managers.system_menu:show({ title = L("COMEÇAR NO HEIST ", "START AT HEIST ") .. (k + 1), text = L("Isto custa ", "This costs ") .. dinheiro(S:preco_pulo(k)) .. L(" da sua offshore e não tem volta. O equipamento que está nas setas é o que vale.", " from your offshore and can't be undone. The gear on the arrows is what you take."), button_list = {
				{ text = managers.localization:text("dialog_yes"), callback_func = function() if S:pula(k) then MenuCallbackHandler:save_progress() if S.tela then S.tela._frente, S.tela._sinal, S.tela._foco = nil, nil, nil S.tela:refaz() end end end },
				{ text = managers.localization:text("dialog_no"), cancel_button = true } } })
		end, { morto = not S:pode_pular(k), id = "pulo" .. k })
		self:texto(p, L("Heist ", "Heist ") .. (k + 1), 20, Color.white, 16, 0, 120, 54)
		self:texto(p, S:dif_nome(k + 1), 17, MUDO, 140, 0, 200, 54)
		self:texto(p, dinheiro(S:preco_pulo(k)), 20, AMAR, w - 230, 0, 218, 54, { align = "right" })
		y = y + 59
	end
	local p = self:botao(x0, H - 46, w, 40, function() self:abre_frente(false) end, { id = "volta", cor = AZUL, forte = Color(1, 0.45, 0.75, 1) })
	self:texto(p, L("Voltar para a build", "Back to the build"), 30, Color.black, 0, 0, w - 8, 40, { align = "right" })
end
function T:abre_loja(v)
	self:troca_tela("_loja", v or nil, "loja")
end
-- LOJA E CONTRATO: ocupa o lado da build. Cada linha e um botao; as que nao valem agora ficam apagadas e dizem por que
local NAO = { ja = { "já comprado neste heist", "already bought this heist" }, nada = { "não serve agora", "no use right now" }, caro = { "falta pote", "not enough pot" } }
function T:loja(x0, w, H)
	local E = S.E
	self:texto(self._p, L("LOJA", "SHOP"), 34, CLARO, x0, 0, w * 0.4, 36)
	self:texto(self._p, L("pote: ", "pot: ") .. E.pote .. L(" moedas, valem ", " coins, worth ") .. dinheiro((S:valor(E, E.pote))), 20, AMAR, x0 + w * 0.4, 4, w * 0.6, 30, { align = "right" })
	self:texto(self._p, L("Cada compra sai do que você levaria, e a próxima custa 1 a mais.", "Every purchase comes out of what you'd take home, and the next one costs 1 more."), 16, MUDO, x0, 38, w, 20)
	local y, lh = 60, #(E.B.rel or {}) > 1 and 48 or 56
	local function l(id, nome, desc, lado, morto, faz, cor)
		local p = self:botao(x0, y, w, lh, faz, { morto = morto, risca = cor, id = id })
		self:texto(p, nome, 20, Color.white, 16, lh > 50 and 5 or 1, w - 190, 24)
		self:texto(p, desc, 16, Color(1, 0.81, 0.83, 0.86), 16, lh - 26, w - 190, 22)
		self:texto(p, lado, 19, AMAR, w - 176, 0, 164, lh, { align = "right" })
		y = y + lh + 5
	end
	l("sortear", L("Sortear de novo", "Reroll"), L("Troca o que foi oferecido depois deste heist, menos os heists.", "Replaces what was offered after this heist, except the heists."), E.gratis and L("grátis", "free") or E.custo .. "", not S:pode_sortear() or not E.gratis and E.pote < E.custo, function() if S:sorteia_de_novo() then self:abre_loja(false) self._foco = nil self:foca(self:primeiro()) end end)
	local V = {}
	if E.vitrine then for _, k in ipairs(E.vitrine) do V[#V + 1] = S:item(k) end else V = S.LOJA end -- sequencia de antes da 1.7: tudo a venda
	for _, x in ipairs(V) do
		local pq = S:por_que_nao(x.k)
		local pr = S:preco_loja(x.k)
		l("item_" .. x.k, S:t(x.t), S:t(x.d), pq and pq ~= "caro" and S:t(NAO[pq]) or pr == 0 and L("grátis", "free") or E.promo == x.k and L("metade: ", "half price: ") .. pr or pr .. "", pq ~= nil, function()
			local ok, o = S:compra(x.k)
			if ok then
				if x.k == "pericia" or x.k == "ace" then S:recado((x.k == "ace" and L("Agora é ace: ", "Now aced: ") or L("Perícia nova: ", "New skill: ")) .. S:sk_nome(o) .. "\n\n" .. S:descricao(o, x.k == "ace")) end
				if x.k == "reliquia" then local q = S:ref_rel(o) S:recado(L("Relíquia: ", "Relic: ") .. S:t(q.t) .. "\n\n" .. S:t(q.d)) end
				self._sinal = nil
				self:refaz()
			end
		end)
	end
	local c = E.ct and S:contrato(E.ct)
	if c then
		self:texto(self._p, L("CONTRATO DESTE HEIST", "THIS HEIST'S CONTRACT"), 18, CLARO, x0, y + 4, w, 22)
		y = y + 28
		l("contrato", S:t(c.t), S:t(c.d), E.ct_ok and L("aceito, paga ", "on, pays ") .. S:paga_ct(c) or L("aposta ", "stake ") .. S:aposta() .. L(", paga ", ", pays ") .. S:paga_ct(c), E.ct_ok or E.pote < S:aposta(), function() if S:aceita_contrato() then self:refaz() end end, LAR)
	end
	if #(E.B.rel or {}) > 0 then
		self:texto(self._p, L("SUAS RELÍQUIAS (vende 1 por heist)", "YOUR RELICS (sell 1 per heist)"), 18, CLARO, x0, y + 4, w, 22)
		y = y + 28
		for _, k in ipairs(E.B.rel) do local q = S:ref_rel(k) if q then l("vende_" .. k, S:t(q.t), S:t(q.d), S:pode_vender(k) and L("vender por ", "sell for ") .. S.REL_VENDE or L("fica", "keep"), not S:pode_vender(k), function() if S:vende(k) then self:refaz() end end, AMAR) end end
	end
	self:volta(x0, w, H, function() self:abre_loja(false) end)
end
function T:abre_sala(v)
	local b = self._foco and self._bt[self._foco]
	if v and not self._sala then self._de = b and b.id ~= "sala" and b.id or nil end
	self._sala, self._loja, self._frente, self._outra = v or nil, nil, nil, nil
	self:trava_voltar(self._sala)
	self._foco, self._col = nil, nil
	self:refaz()
	if not self._sala then self._foco = self:pelo_id(self._de) or self._foco self:pinta() end
end
function T:back_pressed()
	local t = Application:time()
	if self._volta_t and t >= self._volta_t and t - self._volta_t < 0.25 then return true end -- "back" e "cancel" sao o mesmo botao e chegam juntos
	self._volta_t = t
	if S.E and S.E.fim then return true end
	managers.menu_component:post_event("menu_exit")
	if self._loja then self:abre_loja(false) return true end
	if self._frente then self:abre_frente(false) return true end
	if self._outra then self:abre_outra(nil) return true end
	self:abre_sala(not self._sala)
	return true
end
function T:refaz()
	local lugar = self:lugar_do_foco()
	local raiz = self._ws:panel()
	if alive(self._p) then raiz:remove(self._p) end
	self._p = raiz:panel({ layer = self._camada })
	self._bt = {}
	local E = S.E
	local W, H = raiz:w(), raiz:h()
	local x0 = math.floor(W * 0.47)
	local w = W - x0
	if not E then return end
	if E.fim and (self._sala or self._loja or self._frente or self._outra) then self._sala, self._loja, self._frente, self._outra = nil, nil, nil, nil self:trava_voltar(nil) end -- a tela final nunca abre por baixo do painel da sala
	if E.fim then self:menu_da_sala() self:fim(x0, w, H) self:devolve_foco(lugar) self:foco_inicial() return self:pinta() end
	local b = self:botao(0, 0, 190, 34, function() self:abre_sala(not self._sala) end, { id = "sala", acao = true })
	self:texto(b, self._sala and L("Voltar para a build", "Back to the build") or L("Sala e opções", "Lobby and options"), 18, Color.white, 6, 0, 178, 34, { align = "center" })
	if not self._sala and not E.rel then
		local q = self:botao(196, 0, 150, 34, function() self._loja, self._frente = nil, nil self:abre_outra(self._outra ~= "almanaque" and "almanaque" or nil) end, { id = "almanaque", acao = true })
		self:texto(q, L("Almanaque", "Almanac"), 18, Color.white, 6, 0, 138, 34, { align = "center" })
		local z = self:botao(352, 0, 150, 34, function() self._loja, self._frente = nil, nil self:abre_outra(self._outra ~= "quem" and "quem" or nil) end, { id = "quem", acao = true })
		self:texto(z, L("Assaltante", "Heister"), 18, Color.white, 6, 0, 138, 34, { align = "center" })
	end
	self:menu_da_sala()
	if self._sala then self._foco = nil return self:pinta() end
	S:confere_chefe()
	local function pronta() self:devolve_foco(lugar) self:foco_inicial() self:pinta() return self:veste_boneco() end
	if E.rel then self._loja, self._outra = nil, nil self:reliquia(x0, w, H) return pronta() end
	if self._outra then
		if self["t_" .. self._outra] and (self._outra == "almanaque" or self._outra == "quem" or (E.fase == "comeco") == (self._outra ~= "contato") and (self._outra ~= "contato" or E.contato)) then self["t_" .. self._outra](self, x0, w, H) return pronta() end
		self._outra = nil
	end
	if self._frente and E.fase == "comeco" then self:frente(x0, w, H) self:devolve_foco(lugar) self:foco_inicial() self:pinta() return self:veste_boneco() end
	if self._loja and E.fase ~= "comeco" then self:loja(x0, w, H) self:devolve_foco(lugar) self:foco_inicial() self:pinta() return self:veste_boneco() end
	local y = 0
	local comeco = E.fase == "comeco"
	self:texto(self._p, comeco and L("VISTA-SE", "SUIT UP") or L("HEIST " .. E.h, "HEIST " .. E.h), 34, CLARO, x0, y, w * 0.34, 36)
	self:texto(self._p, comeco and L("nova sequência, primeiro no ", "new run, first one on ") .. S:dif_nome(S:heist_da_vez()) or (E.pulo and L("pulado, próximo no ", "skipped, next on ") or L("vencido, próximo no ", "cleared, next on ")) .. S:dif_nome(S:heist_da_vez()), 18, Color.white, x0 + w * 0.27, y + 6, w * 0.44, 28)
	self:texto(self._p, L("pote: ", "pot: ") .. E.pote .. (E.pote == 1 and L(" moeda", " coin") or L(" moedas", " coins")), 20, AMAR, x0 + w * 0.7, y + 4, w * 0.3, 30, { align = "right" })
	local ru, ru2, _, fr = S:dupla()
	if ru then self:texto(self._p, L("rumo: ", "build: ") .. S:t(ru.t) .. (ru2 and fr > 0 and " + " .. S:t(ru2.t) or ""), 14, MUDO, x0 + w * 0.27, 28, w * 0.24, 16) end
	local g = E.ganhou
	if g then
		local l = { L("heist ", "heist ") .. g.heist }
		if g.lider > 0 then l[#l + 1] = L("líder ", "leader ") .. g.lider end
		if g.bolsas > 0 then l[#l + 1] = L("bolsas ", "bags ") .. g.bolsas end
		if (g.juros or 0) > 0 then l[#l + 1] = L("juros ", "interest ") .. g.juros end
		if (g.divida or 0) > 0 then l[#l + 1] = "Locke " .. g.divida end
		if g.premio then l[#l + 1] = g.premio end
		if g.chefe4 then l[#l + 1] = L("chefe 4", "boss 4") end
		if g.fugiu then l[#l + 1] = L("o chefe escapou", "the boss got away") end
		if g.meia then l[#l + 1] = L("entrou no fim, metade", "joined late, half") end
		if (g.vinga or 0) > 0 then l[#l + 1] = L("vingança ", "payback ") .. g.vinga end
		if g.contrato > 0 then l[#l + 1] = L("contrato ", "contract ") .. g.contrato elseif g.falhou then l[#l + 1] = L("contrato não cumprido", "contract not met") end
		self:texto(self._p, "+ " .. table.concat(l, ", "), 14, MUDO, x0 + w * 0.5, 28, w * 0.5, 16, { align = "right" })
	end
	local ti = S:titulo()
	if ti then self:texto(self._p, ti, 14, AMAR, x0, 32, w * 0.4, 16) end
	y = 48
	local meio = (w - 6) / 2
	if E.sk then
		for i, k in ipairs(E.sk) do
			local d, sel = tweak_data.skilltree.skills[k.k], E.skPos == i
			local p = self:botao(x0 + (i - 1) * (meio + 6), y, meio, 92, function() E.skPos = i S:guarda_arquivo() self:refaz() end, { id = "sk" .. i, cor = sel and CLARO or nil, forte = sel and CLARO or nil })
			local xy = d.icon_xy or { 0, 0 }
			self:figura(p, "guis/" .. (d.texture_bundle_folder and "dlcs/" .. d.texture_bundle_folder .. "/" or "") .. "textures/pd2/skilltree_2/icons_atlas_2", { xy[1] * 80, xy[2] * 80, 80, 80 }, 6, 18, 56, 56)
			if sel then p:rect({ color = Color(1, 0.05, 0.07, 0.11), x = 4, y = 16, w = 60, h = 60, layer = 1 }) end
			local pr = S:preco(k.k, k.ace)
			local nome = managers.localization:text(d.name_id) .. (k.ace and " (ace)" or "")
			self:texto(p, nome, 19, Color.white, 68, 5, meio - 150, 22)
			self:texto(p, S:t(S.RARO[pr]), 16, AMAR, meio - 80, 5, 74, 22, { align = "right" })
			local cb = not k.ace and S:combo_de(k.k)
			self:texto(p, S:descricao(k.k, k.ace), 16, Color(1, 0.81, 0.83, 0.86), 68, 27, meio - 76, cb and 44 or 62, { wrap = true, vertical = "top" })
			if cb then self:texto(p, S:descoberta(cb.k) and L("Completa: ", "Completes: ") .. S:t(cb.t) or L("Completa uma sinergia nova", "Completes a new synergy"), 15, AMAR, 68, 72, meio - 76, 18) end
		end
		y = y + 98
	end
	if E.pol then
		self:texto(self._p, L("A polícia também melhora. Escolha o que você prefere enfrentar.", "The police get better too. Pick what you'd rather face."), 16, LAR, x0, y, w, 20)
		y = y + 22
		for i, k in ipairs(E.pol) do
			local d, sel = S:ref(k), E.polPos == i
			local p = self:botao(x0 + (i - 1) * (meio + 6), y, meio, 74, function() E.polPos = i S:guarda_arquivo() self:refaz() end, { id = "pol" .. i, cor = sel and CLARO or nil, forte = sel and CLARO or nil, risca = LAR })
			self:texto(p, S:t(d.t), 19, Color.white, 14, 5, meio - 100, 22)
			self:texto(p, S:t(S.PESO[d.p]), 16, LAR, meio - 82, 5, 74, 22, { align = "right" })
			self:texto(p, S:t(d.d), 16, Color(1, 0.81, 0.83, 0.86), 14, 27, meio - 22, 44, { wrap = true, vertical = "top" })
		end
		y = y + 80
	end
	if E.bt then
		self:texto(self._p, L("Um dos bots ensina alguma coisa a você. Escolha uma.", "One of your bots teaches you something. Pick one."), 16, AMAR, x0, y, w, 20)
		y = y + 22
		local tb = (w - (#E.bt - 1) * 6) / #E.bt
		for i, k in ipairs(E.bt) do
			local d, sel = S:ref_bot(k), E.btPos == i
			local p = self:botao(x0 + (i - 1) * (tb + 6), y, tb, 58, function() E.btPos = i S:guarda_arquivo() self:refaz() end, { id = "bot" .. i, cor = sel and CLARO or nil })
			if d then
				self:texto(p, S:t(d.t), 17, Color.white, 10, 4, tb - 20, 20)
				self:texto(p, S:t(d.d), 15, Color(1, 0.81, 0.83, 0.86), 10, 25, tb - 20, 30, { wrap = true, vertical = "top" })
			end
		end
		y = y + 64
	end
	-- pecas
	local pe_h = 146 + (self:com_contrato() and 30 or 0) -- heists, contrato e botoes de baixo
	local linhas = #S.SLOT - (E.O.melee and 0 or 1) -- a arma branca so tem linha enquanto da para escolher
	local regras = S:fundo_txt()
	local lh = math.min(66, math.floor((H - y - pe_h - (regras and 20 or 0) - (#E.B.sk > 0 and 40 or 0) - (#S:policia() > 0 and 20 or 0) - ((#(E.B.rel or {}) > 0 or #S:combos() > 0 or not E.O.melee and E.B.melee) and 20 or 0)) / linhas) - 3)
	self:caixa(x0, y - 2, w, (lh + 3) * linhas + 1)
	for _, s in ipairs(S.SLOT) do if s ~= "melee" or E.O.melee then
		self:linha(s, x0, y, w, lh)
		y = y + lh + 3
	end end
	if #E.B.sk > 0 then
		local t = math.min(36, math.floor(w / #E.B.sk) - 3)
		for i, k in ipairs(E.B.sk) do
			local d = tweak_data.skilltree.skills[k.k]
			local xy = d.icon_xy or { 0, 0 }
			local q = self._p:panel({ x = x0 + (i - 1) * (t + 3), y = y, w = t, h = t, layer = 2 })
			q:rect({ color = ESCURO, layer = 0 })
			self:figura(q, "guis/" .. (d.texture_bundle_folder and "dlcs/" .. d.texture_bundle_folder .. "/" or "") .. "textures/pd2/skilltree_2/icons_atlas_2", { xy[1] * 80, xy[2] * 80, 80, 80 }, 1, 1, t - 2, t - 2)
			if k.ace then q:rect({ color = AMAR, h = 2, y = t - 2, layer = 4 }) end
		end
		y = y + t + 3
	end
	local meu = {}
	if not E.O.melee and E.B.melee then meu[1] = S:nome("melee", E.B.melee) end
	for _, c in ipairs(S:combos()) do meu[#meu + 1] = S:t(c.t) end
	for _, k in ipairs(E.B.rel or {}) do local q = S:ref_rel(k) if q then meu[#meu + 1] = S:t(q.t) end end
	if #meu > 0 then self:texto(self._p, L("Valendo: ", "Active: ") .. table.concat(meu, ", "), 16, AMAR, x0, y, w, 18) y = y + 20 end
	local POL = S:policia()
	if #POL > 0 then
		local n = {}
		for i, k in ipairs(POL) do n[i] = S:t((S:ref(k) or { t = { k, k } }).t) end
		self:texto(self._p, L("Polícia: ", "Police: ") .. table.concat(n, ", "), 16, LAR, x0, y, w, 18)
		y = y + 20
	end
	if regras then self:texto(self._p, regras, 15, LAR, x0, y, w, 18) y = y + 20 end
	self:pe(x0, H - pe_h + 4, w)
	S:anuncia()
	self:devolve_foco(lugar)
	self:foco_inicial()
	self:pinta()
	self:veste_boneco()
end
function T:linha(s, x0, y, w, h)
	local E = S.E
	local op, v = E.O[s], S:atual(s)
	local ab = op and #op > 1
	local p = self._p:panel({ x = x0, y = y, w = w, h = h, layer = 1 })
	p:rect({ color = Color(0.25, 0, 0, 0), layer = 0 })
	local fundo = p:rect({ color = tom("button_stage_2"), alpha = 0.2, blend_mode = "add", layer = 1, visible = false })
	local nova = E.fase ~= "comeco" and ab and (E.pos[s] or 1) > 1
	if not ab and E.fase ~= "comeco" then p:set_alpha(0.55) end
	local seta = 34
	if ab then
		for _, d in ipairs({ -1, 1 }) do
			local q, bt = self:botao(d < 0 and x0 or x0 + w - seta, y, seta, h, function() self:gira(s, d) end, { acao = true, id = "slot_" .. s })
			bt.slot, bt.lado, bt.fundo = s, d, fundo
			self:texto(q, d < 0 and "<" or ">", 30, Color.white, 0, 0, seta, h, { align = "center" })
		end
	end
	if v == nil then return end
	local tex, rect, prop = S:icone(s, v)
	local ih = h - 8
	local iw = math.min(110, ih * prop)
	self:figura(p, tex, rect, seta + 8 + (110 - iw) / 2, (h - iw / prop) / 2, iw, iw / prop)
	local tx, tw = seta + 128, w - seta - 128 - 118
	local oc = s == "colete" and self:diz_risco()
	local tipo = oc or s == "melee" and (S:tipo_melee(v) == "util" and L("utilidade: choque ou veneno", "utility: shock or poison") or L("dano alto", "high damage"))
	local baixa = h < 46 -- tela cheia (heist 15, 25): rotulo e nome na mesma linha, senao o nome sai cortado
	if not baixa then self:texto(p, S:t(S.NOME[s]) .. (tipo and h < 58 and ", " .. tipo or ""), 15, MUDO, tx, 2, tw, 16) end -- linha baixa: o tipo vai junto do nome da peca
	local sub = s == "prim" or s == "sec" or s == "deck"
	if baixa then
		self:texto(p, S:t(S.NOME[s]), 14, MUDO, tx - 14, (h - 16) / 2, 92, 16)
		self:texto(p, S:nome(s, v), 19, nova and AMAR or Color.white, tx + 80, (h - 22) / 2, tw - 80, 22)
		if oc then self:texto(p, oc, 13, MUDO, tx + 200, (h - 16) / 2, tw - 90, 16) end
	else self:texto(p, S:nome(s, v), 21, nova and AMAR or Color.white, tx, 17, tw, 24) end
	if baixa then -- sem lugar para a segunda linha
	elseif s == "deck" then
		local n = E.fase ~= "comeco" and nova and 5 or E.B.cartas
		for i = 1, 9 do p:rect({ x = tx + (i - 1) * 13, y = 45, w = 11, h = math.max(5, h - 52), color = i <= n and AZUL or Color(1, 0.18, 0.21, 0.27), layer = 2 }) end
	elseif tipo and h >= 58 then
		self:texto(p, tipo, 15, MUDO, tx, 41, tw, 16)
	elseif sub and h > 54 then
		local n = #(v.mods or {})
		self:texto(p, n == 0 and L("sem acessório", "no attachments") or n .. (n == 1 and L(" acessório", " attachment") or L(" acessórios", " attachments")) .. (S:calada(v) and L(", com silenciador", ", silenced") or ""), 15, MUDO, tx, 41, tw, 16)
	end
	local diz
	if E.fase == "comeco" then diz = (E.pos[s] or 1) .. L(" de ", " of ") .. #op
	elseif ab then diz = nova and L("trocar", "swap") or L("ficar", "keep")
	else local f = S.CADA[s] - E.h % S.CADA[s] diz = L("troca em ", "swap in ") .. f end
	self:texto(p, diz, 16, AMAR, w - 116 - (ab and seta or 0) + (ab and 0 or 0), 0, 108, h, { align = "right" })
end
function T:diz_risco() -- a ocultacao decide se critico e esquiva funcionam: mostrada na linha do colete
	local r = S:risco()
	if not r then return end
	local t = L("risco de detecção ", "detection risk ") .. r
	for _, y in ipairs(S.E.B.sk) do
		if y.k == "backstab" then t = t .. L(", crítico +", ", critical +") .. S:passos(r, y.ace) * 3 .. "%" elseif y.k == "jail_diet" then t = t .. L(", esquiva +", ", dodge +") .. S:passos(r, y.ace) .. "%" end
	end
	return t
end
function T:gira(s, d)
	local E = S.E
	local n = #E.O[s]
	E.pos[s] = ((E.pos[s] or 1) - 1 + d) % n + 1
	-- so uma arma nova por vez: trocar uma devolve a outra
	if E.fase ~= "comeco" and (s == "prim" or s == "sec") and E.pos[s] > 1 then local o = s == "prim" and "sec" or "prim" if E.O[o] then E.pos[o] = 1 end end
	S:guarda_arquivo()
	self:refaz()
end
local function sala_diz()
	local d = S:da_sala()
	local x = d and d.sel and S:ref(d.sel)
	return L("O dono da sala escolhe o heist e a polícia", "The host picks the heist and the police") .. (x and L(". Reforço marcado: ", ". Upgrade picked: ") .. S:t(x.t) or "")
end
function T:com_contrato() local E = S.E return E and E.ct and S:contrato(E.ct) and E.fase ~= "comeco" and not E.pulo and S:falta() ~= "chefe" and true or false end
function T:pe(x0, y, w)
	local E = S.E
	local falta = S:falta()
	local dono = S:dono()
	local tw = (w - 12) / 3
	self:texto(self._p, falta == "pericia" and L("Escolha uma perícia para seguir", "Pick a skill to go on") or falta == "policia" and L("Escolha o reforço da polícia para seguir", "Pick the police upgrade to go on") or falta == "bots" and L("Escolha o que aprender com os bots para seguir", "Pick what the bots teach you to go on") or E.pulo and L("Round pulado ", "Skipped round ") .. ((E.pulou or 0) - E.pulo) .. L(" de ", " of ") .. (E.pulou or 0) or S:tem_chefe(S:heist_da_vez()) and dono and L("Heist do chefe: escolha o esquadrão que vem junto. Derrube o líder e leve uma relíquia", "Boss heist: pick the squad that joins in. Take down the leader for a relic") or dono and L("Escolha o próximo heist", "Pick the next heist") or sala_diz(), 17, Color.white, x0, y, w, 20)
	if E.pulo then
		local ok = not (E.sk and not E.skPos or E.pol and not E.polPos or E.bt and not E.btPos)
		self:texto(self._p, L("Escolha o que quiser levar deste round. Ele não rende pote nem cartas.", "Pick what you want from this round. It gives no pot or cards."), 17, MUDO, x0, y + 28, w, 40, { wrap = true })
		local p = self:botao(x0, y + 94, w, 40, function() if S:segue() then self._sinal, self._foco, self._col = nil, nil, nil self:refaz() self:foca(self:primeiro()) end end, { id = "segue", acao = true, morto = not ok, cor = ok and AZUL or nil, forte = ok and Color(1, 0.45, 0.75, 1) or nil })
		self:texto(p, E.pulo == 1 and L("Próximo round (falta 1)", "Next round (1 left)") or L("Próximo round (faltam ", "Next round (") .. E.pulo .. L(")", " left)"), 30, nil, 0, 0, w - 8, 40, { align = "right" })
		return
	end
	y = y + 22
	if self:com_contrato() then -- vale em qualquer um dos tres: por isso fica em cima dos cartoes, e nao dentro de um. Um clique aceita
		local c = S:contrato(E.ct)
		local pode = not E.ct_ok and E.pote >= S:aposta()
		local p = self:botao(x0, y, w, 26, function() if S:aceita_contrato() then self:refaz() end end, { id = "contrato_pe", morto = not pode, risca = AMAR })
		self:texto(p, L("Contrato opcional: ", "Optional contract: ") .. S:t(c.t) .. ". " .. S:t(c.d), 16, E.ct_ok and AMAR or Color.white, 12, 3, w - 190, 20)
		self:texto(p, E.ct_ok and L("ACEITO, paga ", "ON, pays ") .. S:paga_ct(c) or not pode and L("falta pote", "not enough pot") or L("aceitar: aposta ", "accept: stake ") .. S:aposta() .. L(", paga ", ", pays ") .. S:paga_ct(c), 16, AMAR, w - 182, 3, 172, 20, { align = "right" })
		y = y + 30
	end
	local preso = falta == "pericia" or falta == "policia" or falta == "bots"
	local sala = S:da_sala()
	for i, id in ipairs(dono and E.prox or sala and sala.prox or {}) do
		local m, nome = S:heist(id)
		local sel = (dono and E.qual or sala and sala.qual) == i
		local p, bt = self:botao(x0 + (i - 1) * (tw + 6), y, tw, 66, function() if dono then self:escolhe(i) end end, { id = "heist" .. i, morto = preso and dono or not dono and not sel, cartao = true, cor = sel and AZUL or nil })
		bt.heist = true
		if m then
			local tex, r = tweak_data.hud_icons:get_icon_data(m.icon)
			local propria = m.ret_foto and DB:has(Idstring("texture"), Idstring(m.ret_foto)) -- a foto do contrato, para os heists que a Crime Spree do jogo nao tem
			if propria then tex, r = m.ret_foto, nil end
			local b = self:figura(p, tex, r, 0, propria and (66 - tw / 2) / 2 or 0, tw, propria and tw / 2 or 66, Color(sel and 0.9 or 0.5, 1, 1, 1))
			if b then b:set_blend_mode("add") b:set_layer(1) end
		end
		p:bitmap({ texture = "guis/dlcs/chill/textures/pd2/rooms/safehouse_room_preview_effect", wrap_mode = "wrap", texture_rect = { 0, 0, 512, 512 }, w = tw, h = 66, layer = 1 }) -- as linhas de TV dos cartoes do jogo
		p:rect({ color = sel and tom("button_stage_3") or Color(0.05, 0.05, 0.05), y = 42, h = 24, layer = 2 })
		local ch = S:tem_chefe(S:heist_da_vez()) and S:chefes()[i]
		local pr = ch and S:t(S.CHEFE_NOME[ch]) or S:premio_nome(i)
		local vale = S:heist_da_vez() -- o heist n vale n moedas, sempre
		if ch and E.ving == ch and dono then pr = pr .. L(" +" .. S.VINGA .. " vingança", " +" .. S.VINGA .. " payback") end
		if pr then pr = vale .. (vale == 1 and L(" moeda + ", " coin + ") or L(" moedas + ", " coins + ")) .. pr end
		if pr then p:rect({ color = Color(0.7, 0.02, 0.03, 0.05), y = 0, h = 20, layer = 2 }) self:texto(p, pr, 16, ch and S.CHEFE_COR[ch] or AMAR, 4, 1, tw - 8, 18, { align = "center" }) end
		local peso, np = S:peso_nome(id)
		self:texto(p, nome .. (S.SO_SILENCIO[id] and L(" (em silêncio)", " (stealth)") or ""), 17, Color.white, 4, 43, tw - 8, 22, { align = "center" })
		if peso then self:texto(p, peso, 14, np == 3 and LAR or np == 1 and Color.white or MUDO, 6, 23, tw - 12, 18, { align = "right" }) end
	end
	y = y + 72
	local bh, bx = 40, x0
	local function b(txt, larg, faz, o)
		o = o or {} o.acao = true
		local p = self:botao(bx, y, larg, bh, faz, o)
		self:texto(p, txt, o.id == "comecar" and 30 or 20, o and o.letra or Color.white, 6, 0, larg - 12, bh, { align = "center" })
		bx = bx + larg + 6
	end
	local pronto = not falta
	local loja = E.fase ~= "comeco"
	local cont = loja and E.contato and S:contato_txt()
	local n = (loja and 3 or 5) + (S:pode_parar() and 1 or 0) + (cont and 1 or 0)
	local resto = (w - 150 - n * 6) / n
	if loja then b(E.ct_ok and L("Loja (contrato)", "Shop (contract)") or L("Loja", "Shop"), resto, function() self:abre_loja(true) end, { letra = AMAR, id = "loja" }) end
	if cont then b(cont, resto, function() self:abre_outra("contato") end, { letra = LAR, id = "contato" }) end
	if S:pode_parar() then b(L("Parar e levar ", "Stop and take ") .. E.pote, resto, function() S:pergunta("parar") end, { letra = AMAR, id = "parar" }) end
	if not loja then
		local kt for _, q in ipairs(S.KIT) do if q.k == (E.kit or "padrao") then kt = S:t(q.t) end end
		b(L("Kit: ", "Kit: ") .. (kt or "?"), resto, function() self:abre_outra("kit") end, { letra = AMAR, id = "kit" })
		b(#(E.pac or {}) > 0 and L("Pacto: ", "Pact: ") .. #E.pac or L("Pacto", "Pact"), resto, function() self:abre_outra("pacto") end, { letra = AMAR, id = "pacto" })
	end
	if not loja then b(L("Avançar", "Head start"), resto, function() self:abre_frente(true) end, { letra = AMAR, id = "frente" }) end
	b(L("Pausar", "Pause"), resto, function() S:pergunta("pausar") end, { id = "pausar" })
	b(L("Desistir", "Give up"), resto, function() S:pergunta("desistir") end, { id = "desistir" })
	if dono then b(L("COMEÇAR", "START"), 150, function() S:joga() end, { id = "comecar", morto = not pronto, cor = pronto and AZUL or nil, forte = pronto and Color(1, 0.45, 0.75, 1) or nil, letra = pronto and Color.black or nil }) end
end
function T:escolhe(i)
	S:marca_heist(i)
	local id = S.E.prox[i]
	managers.crime_spree:select_mission(id)
	managers.crime_spree:send_crime_spree_mission_data(i, id, true)
	self:refaz()
end
function T:fim(x0, w, H)
	local E, f = S.E, S.E.fim
	local t = f.como == "parou" and L("VOCÊ PAROU NO HEIST ", "YOU STOPPED AT HEIST ") .. E.h or f.como == "desistiu" and L("DESISTIU NO HEIST ", "GAVE UP AT HEIST ") .. E.h or L("PERDEU NO HEIST ", "LOST ON HEIST ") .. (E.h + 1)
	local y = H * 0.28
	self:caixa(x0, y - 14, w, 250)
	self:texto(self._p, t, 34, CLARO, x0 + 20, y, w - 40, 40)
	self:texto(self._p, f.como == "parou" and L("Pote inteiro: ", "Whole pot: ") .. f.m .. L(" moedas.", " coins.") or math.floor(100 * f.m / math.max(1, E.pote) + 0.5) .. L("% do pote: ", "% of the pot: ") .. f.m .. L(" moedas.", " coins."), 22, AMAR, x0 + 20, y + 48, w - 40, 28)
	if not f.din then f.din, f.exp = S:valor(E, f.m) end
	self:texto(self._p, L("Vale ", "Worth ") .. dinheiro(f.din) .. L(" na mão e ", " in cash and ") .. managers.experience:cash_string(f.exp, "") .. L(" de experiência.", " experience."), 20, Color.white, x0 + 20, y + 78, w - 40, 26)
	local cards = (E.cards or 0) + (E.loot or 0)
	local extra = cards .. (cards == 1 and L(" carta de loot", " loot card") or L(" cartas de loot", " loot cards"))
	if (E.blocos or 0) > 0 then extra = extra .. (E.blocos == 1 and L(", e um visual raro ou 5 cartas", ", and a rare cosmetic or 5 cards") or L(", e " .. E.blocos .. " vezes um visual raro ou 5 cartas", ", and " .. E.blocos .. " times a rare cosmetic or 5 cards")) end
	self:texto(self._p, extra .. ".", 18, MUDO, x0 + 20, y + 106, w - 40, 24)
	local culpa = S:culpa_txt(f.por)
	if culpa then self:caixa(x0, y - 78, w, 58) self:texto(self._p, culpa, 18, LAR, x0 + 20, y - 76, w - 40, 54, { wrap = true }) end
	local p = self:botao(x0 + 20, y + 150, w - 40, 56, function()
		local m, pr = S:saca()
		MenuCallbackHandler:save_progress() -- primeiro o save: o dinheiro e as cartas ja entraram
		if WalletGuiObject and alive(Global.wallet_panel) then WalletGuiObject.refresh() end -- 1.7.1: vindo da Crime.Net a carteira ja morreu, e mexer nela derruba o motor (pcall nao segura)
		S:novo()
		S:espelha()
		self._sinal = nil
		self:refaz()
		local txt = pr and S:conta_premio(pr)
		if txt then S:recado(txt) end
	end, { id = "sacar", cor = AZUL, forte = Color(1, 0.45, 0.75, 1) })
	self:texto(p, (f.m > 0 or (E.cards or 0) > 0) and L("Sacar e começar outra", "Cash out and start another") or L("Começar outra", "Start another"), 34, Color.black, 0, 0, w - 48, 56, { align = "right" })
end

-- ---------- mouse, teclado e controle ----------
function T:pinta()
	local a = self._foco and self._bt[self._foco]
	for i, b in ipairs(self._bt) do
		local s = a and a.slot and a.slot == b.slot -- a linha de equipamento acende inteira
		local ac = (self._foco == i or s) and not b.morto
		b.f:set_visible(ac and not (b.slot and b.fundo) and true or false)
		for _, t in ipairs(b.letras) do t:set_color(b.morto and tom("item_stage_2") or ac and tom("button_stage_2") or tom("button_stage_3")) end
		if b.fundo then b.fundo:set_visible(s and true or false) end
	end
end
function T:foca(i)
	if self._foco == i then return end
	self._foco = i
	self:pinta()
	if i and not self._bt[i].morto then managers.menu_component:post_event("highlight") end
end
function T:mouse_moved(o, x, y)
	if not alive(self._p) then return end
	if self._mx == x and self._my == y then return self._mq, self._mi end -- o jogo repete a posicao a cada quadro: mouse parado nao rouba o foco do controle
	self._mx, self._my = x, y
	self._mq, self._mi = self:mouse_em(x, y)
	return self._mq, self._mi
end
function T:mouse_em(x, y)
	self._col = nil
	for i, b in ipairs(self._bt) do if b.p:inside(x, y) then self:foca(i) return true, b.morto and "arrow" or "link" end end
	self:foca(nil)
end
function T:mouse_pressed(botao, x, y) -- o jogo chama as telas vivas sem o primeiro argumento
	if botao ~= Idstring("0") or not alive(self._p) then return end
	for i, b in ipairs(self._bt) do if b.p:inside(x, y) then return self:aperta(i) end end
end
function T:aperta(i)
	local b = self._bt[i]
	if not b then return end
	if b.morto or S.partiu and Application:time() - S.partiu < 0.5 then managers.menu_component:post_event("menu_error") return true end -- partida dada: nenhum botao mexe mais na build
	managers.menu_component:post_event("menu_enter")
	local ok, e = pcall(b.faz)
	if not ok then log("[Retold] tela da sequencia: " .. tostring(e)) end
	return true
end
function T:confirm_pressed()
	if self._sala then return end -- os itens da sala sao do jogo: o A e deles
	if not self._foco then self:foca(self:primeiro()) return true end
	return self:aperta(self._foco)
end
-- LB e RB trocam a peca da linha em foco
local function troca(d) return function(self) local b = not self._sala and self._foco and self._bt[self._foco] if b and b.slot then managers.menu_component:post_event("menu_enter") self:gira(b.slot, d) return true end end end
local function lado(d)
	local f = troca(d)
	return function(self) if not self._sala and self:pelo_id("pag_a") then managers.menu_component:post_event("menu_enter") self:vira(d) return true end return f(self) end
end
T.previous_page, T.next_page = lado(-1), lado(1)
function T:anda(dx, dy)
	local a = self._foco and self._bt[self._foco]
	if not a or a.morto then self:foca(self:primeiro()) return true end
	local L, l, c = self:linhas()
	for i, k in ipairs(L) do for j, q in ipairs(k) do if q.i == self._foco or a.slot and q.slot == a.slot then l, c = i, j end end end
	if not l then self:foca(self:primeiro()) return true end
	if dx ~= 0 then
		if a.slot then managers.menu_component:post_event("menu_enter") self:gira(a.slot, dx) return true end
		local q = L[l][c + dx]
		if q then self:foca(q.i) self._col = q.x end
		return true
	end
	local alvo = L[l + dy]
	if not alvo then return true end
	if not self._col and not a.slot then self._col = L[l][c].x end -- a coluna fica guardada ao atravessar o equipamento
	local m, melhor
	for _, q in ipairs(alvo) do local d = math.abs(q.x - (self._col or 0)) if not m or d < m then m, melhor = d, q end end
	self:foca(melhor.i)
	return true
end
for _, k in ipairs({ { "move_up", 0, -1 }, { "move_down", 0, 1 }, { "move_left", -1, 0 }, { "move_right", 1, 0 } }) do T[k[1]] = function(self) if self._sala then return end return self:anda(k[2], k[3]) end end
function T:input_focus() return not self._sala or nil end
function T:update() self:menu_da_sala() if managers.menu_scene and managers.menu_scene:get_current_scene_template() ~= "ret_vestir" and not self._saindo then self._sinal = nil self:veste_boneco() end end
-- o jogo ainda chama estes, por causa da rede
function T:refresh() end
function T:update_mission() end
function T:randomize_crimespree() end
function T:is_randomizing() return false end
function T:get_selected_index() return S.E and S.E.qual end
function T:_select_mission() end

-- ---------- perguntas ----------
function S:recado(t) managers.system_menu:show({ title = L("SEQUÊNCIA DE CRIMES", "CRIME SPREE"), text = t, button_list = { { text = managers.localization:text("dialog_ok"), cancel_button = true } } }) end
function S:pergunta(q)
	local E = self.E
	if not E then return end
	local meio = math.floor(E.pote * S:parte("desistiu") + 0.001)
	local d = {
		sortear = { L("Sortear de novo", "Reroll"), L("Troca tudo que foi oferecido depois deste heist, menos os heists. Custa " .. E.custo .. " do pote, e o próximo sorteio custa o dobro.", "Replaces everything offered after this heist, except the heists. Costs " .. E.custo .. " from the pot, and the next reroll costs double."), function() S:sorteia_de_novo() end },
		parar = { L("Parar aqui", "Stop here"), L("Você leva o pote inteiro: " .. E.pote .. " moedas. A sequência acaba.", "You take the whole pot: " .. E.pote .. " coins. The run ends."), function() S:acaba("parou") end },
		pausar = { L("Pausar", "Pause"), L("A sequência fica guardada do jeito que está. Jogue outros modos com o seu inventário de sempre e volte pela Crime Spree quando quiser.", "The run is kept exactly as it is. Play other modes with your usual inventory and come back through Crime Spree whenever you want."), function() MenuCallbackHandler:save_progress() MenuCallbackHandler:_dialog_leave_lobby_yes() return true end },
		desistir = { L("Desistir", "Give up"), L("A sequência acaba e você leva " .. math.floor(100 * S:parte("desistiu") + 0.5) .. "% do pote: " .. meio .. " moedas.", "The run ends and you take " .. math.floor(100 * S:parte("desistiu") + 0.5) .. "% of the pot: " .. meio .. " coins."), function() S:acaba("desistiu") end }
	}
	d = d[q]
	managers.system_menu:show({ title = d[1], text = d[2], button_list = {
		{ text = managers.localization:text("dialog_yes"), callback_func = function() local saiu = d[3]() if S.tela and not saiu then S.tela._sinal = nil S.tela:refaz() end end },
		{ text = managers.localization:text("dialog_no"), cancel_button = true }
	} })
end
-- 1.5.1: comecar o heist fecha todos os menus na hora. No controle (e no Enter), o aperto chega de dentro do MenuInput:update do jogo, que logo depois ainda usa o menu aberto: fechar ali derrubava o jogo.
-- Por isso a partida so e dada no quadro seguinte, fora do update do menu. Enquanto isso, outro aperto em COMECAR nao faz nada.
local ESPERA = 3
function S:joga()
	local t = Application:time()
	if self.partiu and t >= self.partiu and t - self.partiu < ESPERA then return end
	if not self.E or self.E.fim or self:falta() or not self:dono() then managers.menu_component:post_event("menu_error") return end
	local id = self.E.prox[self.E.qual]
	self:fecha()
	managers.crime_spree:select_mission(id)
	if MenuCallbackHandler._update_outfit_information then pcall(MenuCallbackHandler._update_outfit_information, MenuCallbackHandler) end
	self.partiu = t
	DelayedCalls:Add("Retold_seq_parte", 0, function()
		if not managers.menu:active_menu() or not managers.network:session() or not S:dono() then S.partiu = nil return end -- saiu da sala nesse meio tempo
		MenuCallbackHandler:start_the_game()
	end)
end

-- ---------- entra no lugar das telas da Crime Spree ----------
local C = MenuComponentManager
local function no_fim() local n = game_state_machine and game_state_machine:current_state_name() return Global.game_settings.is_playing or n == "victoryscreen" or n == "gameoverscreen" end
local o = C.create_crime_spree_missions_gui
function C:create_crime_spree_missions_gui(node, ...)
	if not node or not S:vale() then return o(self, node, ...) end
	if no_fim() then return end -- depois do heist, a escolha e feita de volta na sala, vestindo
	self._crime_spree_missions = self._crime_spree_missions or T:new(self._ws, self._fullscreen_ws, node)
	self:register_component("crime_spree_missions", self._crime_spree_missions)
end
-- FIM DO HEIST (1.7.2): na Crime Spree o jogo tira o "continuar" dele, porque conta com o painel que o Retold esconde. Sem isto a pessoa ficava presa na tela de vitoria.
local F = class()
S.Fim = F
for _, k in ipairs({ "texto", "botao", "pinta", "foca", "aperta", "pelo_id", "mouse_em", "mouse_moved", "mouse_pressed" }) do F[k] = T[k] end
function F:init(ws)
	self._ws, self._desde = ws, Application:time()
	S.tela_fim = self
	self:refaz()
end
function F:close() if alive(self._p) then self._ws:panel():remove(self._p) end if S.tela_fim == self then S.tela_fim = nil end end
function F:refaz()
	local raiz, E = self._ws:panel(), S.E
	if alive(self._p) then raiz:remove(self._p) end
	self._p, self._bt = raiz:panel({ layer = raiz:layer() + 60 }), {}
	if not E then return end
	local W, H = raiz:w(), raiz:h()
	local w = 360
	local g = E.ganhou
	local t = E.fim and L("A sequência acabou no heist ", "The run ended on heist ") .. (E.h + 1)
		or g and L("Heist ", "Heist ") .. E.h .. L(" vencido. Pote: ", " cleared. Pot: ") .. E.pote .. (E.pote == 1 and L(" moeda", " coin") or L(" moedas", " coins")) or ""
	self:texto(self._p, t, 22, AMAR, W - w * 2, H - 118, w * 2, 28, { align = "right" })
	if g and g.premio and not E.fim then self:texto(self._p, L("Bônus: ", "Bonus: ") .. g.premio, 18, Color.white, W - w * 2, H - 92, w * 2, 24, { align = "right" }) end
	local culpa = E.fim and S:culpa_txt(E.fim.por)
	if culpa then self:texto(self._p, culpa, 18, Color.white, W - w * 2, H - 92, w * 2, 28, { align = "right" }) end
	if not S:dono() then self:texto(self._p, L("Esperando o dono da sala", "Waiting for the host"), 22, MUDO, W - w * 2, H - 60, w * 2, 56, { align = "right" }) return end
	local p = self:botao(W - w, H - 60, w, 56, function() self:segue() end, { id = "seguir", cor = AZUL, forte = Color(1, 0.45, 0.75, 1) })
	self:texto(p, E.fim and L("Ver resultado", "See results") or L("Próximo heist", "Next heist"), 40, Color.black, 0, 0, w - 4, 56, { align = "right" })
	self._foco = 1
	self:pinta()
end
-- como em COMECAR: trocar de mapa fecha os menus na hora, entao so no quadro seguinte
function F:segue()
	if self._foi or not S:dono() then return end
	self._foi = true
	DelayedCalls:Add("Retold_seq_volta", 0, function() if managers.network:session() then MenuCallbackHandler:load_start_menu_lobby() end end)
end
function F:confirm_pressed() if Application:time() - self._desde < 1 then return true end local i = self:pelo_id("seguir") if i then self:aperta(i) end return true end -- 1 s: o aperto do fim do heist nao pula a tela
function F:update() end
local fim_o = C.create_crime_spree_mission_end_gui
function C:create_crime_spree_mission_end_gui(node, ...)
	if not node or not S:vale() then return fim_o(self, node, ...) end
	if not no_fim() then return end
	self._crime_spree_mission_end = self._crime_spree_mission_end or F:new(self._ws)
	self:register_component("crime_spree_mission_end", self._crime_spree_mission_end, -1)
end
-- Enter e A chegam primeiro nas abas do jogo, que levariam para a tela de cartas do heist comum
if StageEndScreenGui and not StageEndScreenGui.ret_fim then
	StageEndScreenGui.ret_fim = true
	local cp = StageEndScreenGui.confirm_pressed
	function StageEndScreenGui:confirm_pressed(...) if S.tela_fim and S:vale() then return S.tela_fim:confirm_pressed() end return cp(self, ...) end
end
for _, k in ipairs({ "create_crime_spree_details_gui", "refresh_crime_spree_details_gui" }) do
	local f = C[k]
	C[k] = function(self, ...)
		local m = managers.menu:active_menu()
		if S:vale() and not (m and m.id == "kit_menu") then return end -- na preparacao do heist, a lista de reforcos do proprio jogo aparece para todos
		return f(self, ...)
	end
end
-- convidado: a sala abre com a tela normal, e troca pela de vestir quando o aviso do dono chega
function S:chegou_aviso()
	local c = managers.menu_component
	if not c or no_fim() then if managers.blackmarket then managers.blackmarket:clean_weapon_equipped_cache() end return end
	if self.tela then return self.tela:refaz() end
	local a = managers.menu:active_menu()
	local n = a and a.logic:selected_node()
	if not n or n:parameters().name ~= "crime_spree_lobby" then return end
	c:close_crime_spree_missions_gui(n)
	c:close_crime_spree_details_gui(n)
	c:create_crime_spree_missions_gui(n)
end
