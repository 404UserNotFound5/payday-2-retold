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
local AZUL, ESCURO, CLARO, AMAR, LAR, MUDO = Color(1, 0.30, 0.64, 1), Color(0.62, 0.02, 0.03, 0.055), Color(1, 0.937, 0.925, 0.894), Color(1, 1, 0.843, 0.416), Color(1, 1, 0.616, 0.361), Color(1, 0.62, 0.65, 0.70)
local T = class()
S.Tela = T
local function mapa_fonte(n) return tweak_data.menu["pd2_" .. n .. "_font"], tweak_data.menu["pd2_" .. n .. "_font_size"] end

function T:init(ws, fws, node)
	self._ws, self._fws, self._node = ws, fws, node
	self._camada = ws:panel():layer() + 60
	S.tela = self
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
	local sinal = tostring(p and p.id) .. #(p and p.mods or {}) .. tostring(s and s.id) .. #(s and s.mods or {}) .. tostring(c) .. tostring(m._character_unit and alive(m._character_unit) and m._character_unit:key())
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
	local f = mapa_fonte(tam >= 28 and "large" or tam >= 20 and "medium" or "small")
	o = o or {}
	local a = p:text({ text = t, font = f, font_size = tam, color = cor or Color.white, x = x, y = y, w = w, h = h, layer = 3, align = o.align or "left", vertical = o.vertical or "center", wrap = o.wrap or false, word_wrap = o.wrap or false })
	-- cabe sempre: diminui ate caber
	for _ = 1, 14 do
		local _, _, tw, th = a:text_rect()
		if tw <= w + 1 and th <= h + 1 then break end
		tam = tam * 0.94
		a:set_font_size(tam)
	end
	return a
end
function T:figura(p, tex, rect, x, y, w, h, cor)
	if not tex or not DB:has(Idstring("texture"), Idstring(tex)) then return end
	return p:bitmap({ texture = tex, texture_rect = rect, x = x, y = y, w = w, h = h, color = cor or Color.white, layer = 2, stream = true })
end
function T:botao(x, y, w, h, faz, o)
	o = o or {}
	local p = self._p:panel({ x = x, y = y, w = w, h = h, layer = 2 })
	local b = { p = p, faz = faz, morto = o.morto, cor = o.cor or ESCURO, forte = o.forte or Color(0.85, 0.10, 0.16, 0.26), som = o.som }
	b.f = p:rect({ color = b.cor, layer = 0 })
	if o.risca then p:rect({ color = o.risca, w = 4, layer = 1 }) end
	if o.morto then p:set_alpha(0.42) end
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
	local B = tweak_data.blackmarket
	local d = slot == "colete" and B.armors[v] or slot == "granada" and B.projectiles[v] or B.deployables[v]
	return pasta(d and d.texture_bundle_folder) .. (slot == "colete" and "armors/" or slot == "granada" and "grenades/" or "deployables/") .. v, nil, slot == "granada" and 1 or 1
end
function S:nome(slot, v)
	local l = managers.localization
	if slot == "prim" or slot == "sec" then return managers.weapon_factory:get_weapon_name_by_weapon_id(v.id) or l:text(tweak_data.weapon[v.id].name_id) end
	if slot == "deck" then return l:text(tweak_data.skilltree.specializations[v].name_id) end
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
function S:dif_nome(h) return managers.localization:text(tweak_data.difficulty_name_ids[self.DIF(h)]) end

-- ---------- a tela ----------
function T:refaz()
	local raiz = self._ws:panel()
	if alive(self._p) then raiz:remove(self._p) end
	self._p = raiz:panel({ layer = self._camada })
	self._bt = {}
	local E = S.E
	local W, H = raiz:w(), raiz:h()
	local x0 = math.floor(W * 0.47)
	local w = W - x0
	if not E then return end
	if E.fim then self:fim(x0, w, H) return self:pinta() end
	local b = self:botao(0, 0, 190, 34, function() self._sala = not self._sala self:refaz() end)
	self:texto(b, self._sala and L("Voltar para a build", "Back to the build") or L("Sala e opções", "Lobby and options"), 18, Color.white, 6, 0, 178, 34, { align = "center" })
	self:menu_da_sala()
	if self._sala then return self:pinta() end
	local y = 0
	local comeco = E.fase == "comeco"
	self:texto(self._p, comeco and L("VISTA-SE", "SUIT UP") or L("HEIST " .. E.h, "HEIST " .. E.h), 34, CLARO, x0, y, w * 0.34, 36)
	self:texto(self._p, comeco and L("nova sequência, primeiro no ", "new run, first one on ") .. S:dif_nome(S:heist_da_vez()) or L("vencido, próximo no ", "cleared, next on ") .. S:dif_nome(S:heist_da_vez()), 18, Color.white, x0 + w * 0.27, y + 6, w * 0.44, 28)
	self:texto(self._p, L("pote: ", "pot: ") .. E.pote .. (E.pote == 1 and L(" moeda", " coin") or L(" moedas", " coins")), 20, AMAR, x0 + w * 0.7, y + 4, w * 0.3, 30, { align = "right" })
	y = 42
	local meio = (w - 6) / 2
	if E.sk then
		for i, k in ipairs(E.sk) do
			local d, sel = tweak_data.skilltree.skills[k.k], E.skPos == i
			local p = self:botao(x0 + (i - 1) * (meio + 6), y, meio, 92, function() E.skPos = i S:guarda_arquivo() self:refaz() end, { cor = sel and CLARO or nil, forte = sel and CLARO or nil })
			local xy = d.icon_xy or { 0, 0 }
			self:figura(p, "guis/" .. (d.texture_bundle_folder and "dlcs/" .. d.texture_bundle_folder .. "/" or "") .. "textures/pd2/skilltree_2/icons_atlas_2", { xy[1] * 80, xy[2] * 80, 80, 80 }, 6, 18, 56, 56)
			if sel then p:rect({ color = Color(1, 0.05, 0.07, 0.11), x = 4, y = 16, w = 60, h = 60, layer = 1 }) end
			local pr = S:preco(k.k, k.ace)
			local nome = managers.localization:text(d.name_id) .. (k.ace and " (ace)" or "")
			self:texto(p, nome, 19, sel and Color.black or Color.white, 68, 5, meio - 150, 22)
			self:texto(p, S:t(S.RARO[pr]), 16, sel and Color(1, 0.45, 0.30, 0) or AMAR, meio - 80, 5, 74, 22, { align = "right" })
			self:texto(p, S:descricao(k.k, k.ace), 16, sel and Color(1, 0.2, 0.2, 0.2) or Color(1, 0.81, 0.83, 0.86), 68, 27, meio - 76, 62, { wrap = true, vertical = "top" })
		end
		y = y + 98
	end
	if E.pol then
		self:texto(self._p, L("A polícia também melhora. Escolha o que você prefere enfrentar.", "The police get better too. Pick what you'd rather face."), 16, LAR, x0, y, w, 20)
		y = y + 22
		for i, k in ipairs(E.pol) do
			local d, sel = S:ref(k), E.polPos == i
			local p = self:botao(x0 + (i - 1) * (meio + 6), y, meio, 74, function() E.polPos = i S:guarda_arquivo() self:refaz() end, { cor = sel and CLARO or nil, forte = sel and CLARO or nil, risca = LAR })
			self:texto(p, S:t(d.t), 19, sel and Color.black or Color.white, 14, 5, meio - 100, 22)
			self:texto(p, S:t(S.PESO[d.p]), 16, sel and Color(1, 0.6, 0.25, 0) or LAR, meio - 82, 5, 74, 22, { align = "right" })
			self:texto(p, S:t(d.d), 16, sel and Color(1, 0.2, 0.2, 0.2) or Color(1, 0.81, 0.83, 0.86), 14, 27, meio - 22, 44, { wrap = true, vertical = "top" })
		end
		y = y + 80
	end
	-- pecas
	local pe_h = 146 -- heists e botoes de baixo
	local lh = math.min(66, math.floor((H - y - pe_h - (#E.B.sk > 0 and 40 or 0) - (#S:policia() > 0 and 20 or 0)) / 6) - 3)
	for _, s in ipairs(S.SLOT) do
		self:linha(s, x0, y, w, lh)
		y = y + lh + 3
	end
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
	local POL = S:policia()
	if #POL > 0 then
		local n = {}
		for i, k in ipairs(POL) do n[i] = S:t((S:ref(k) or { t = { k, k } }).t) end
		self:texto(self._p, L("Polícia: ", "Police: ") .. table.concat(n, ", "), 16, LAR, x0, y, w, 18)
		y = y + 20
	end
	self:pe(x0, H - pe_h + 4, w)
	S:anuncia()
	self:pinta()
	self:veste_boneco()
end
function T:linha(s, x0, y, w, h)
	local E = S.E
	local op, v = E.O[s], S:atual(s)
	local ab = op and #op > 1
	local p = self._p:panel({ x = x0, y = y, w = w, h = h, layer = 1 })
	p:rect({ color = ESCURO, layer = 0 })
	local nova = E.fase ~= "comeco" and ab and (E.pos[s] or 1) > 1
	if not ab and E.fase ~= "comeco" then p:set_alpha(0.55) end
	local seta = 34
	if ab then
		for _, d in ipairs({ -1, 1 }) do
			local q = self:botao(d < 0 and x0 or x0 + w - seta, y, seta, h, function() self:gira(s, d) end, { cor = Color(0, 0, 0, 0), forte = Color(0.9, 0.16, 0.30, 0.48) })
			self:texto(q, d < 0 and "<" or ">", 30, Color.white, 0, 0, seta, h, { align = "center" })
		end
	end
	if v == nil then return end
	local tex, rect, prop = S:icone(s, v)
	local ih = h - 8
	local iw = math.min(110, ih * prop)
	self:figura(p, tex, rect, seta + 8 + (110 - iw) / 2, (h - iw / prop) / 2, iw, iw / prop)
	local tx, tw = seta + 128, w - seta - 128 - 118
	self:texto(p, S:t(S.NOME[s]), 15, MUDO, tx, 2, tw, 16)
	local sub = s == "prim" or s == "sec" or s == "deck"
	self:texto(p, S:nome(s, v), 21, nova and AMAR or Color.white, tx, 17, tw, 24)
	if s == "deck" then
		local n = E.fase ~= "comeco" and nova and 5 or E.B.cartas
		for i = 1, 9 do p:rect({ x = tx + (i - 1) * 13, y = 45, w = 11, h = math.max(5, h - 52), color = i <= n and AZUL or Color(1, 0.18, 0.21, 0.27), layer = 2 }) end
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
function T:pe(x0, y, w)
	local E = S.E
	local falta = S:falta()
	local dono = S:dono()
	local tw = (w - 12) / 3
	self:texto(self._p, falta == "pericia" and L("Escolha uma perícia para seguir", "Pick a skill to go on") or falta == "policia" and L("Escolha o reforço da polícia para seguir", "Pick the police upgrade to go on") or dono and L("Escolha o próximo heist", "Pick the next heist") or sala_diz(), 17, Color.white, x0, y, w, 20)
	y = y + 22
	local preso = falta == "pericia" or falta == "policia"
	local sala = S:da_sala()
	for i, id in ipairs(dono and E.prox or sala and sala.prox or {}) do
		local m, nome = S:heist(id)
		local sel = (dono and E.qual or sala and sala.qual) == i
		local p = self:botao(x0 + (i - 1) * (tw + 6), y, tw, 66, function() if dono then self:escolhe(i) end end, { morto = preso and dono or not dono and not sel, cor = sel and AZUL or nil, forte = sel and AZUL or nil })
		if m then
			local tex, r = tweak_data.hud_icons:get_icon_data(m.icon)
			local b = self:figura(p, tex, r, 0, 0, tw, 66, Color(sel and 0.9 or 0.5, 1, 1, 1))
			if b then b:set_blend_mode("add") b:set_layer(1) end
		end
		p:rect({ color = sel and AZUL or Color(0.8, 0.02, 0.03, 0.05), y = 42, h = 24, layer = 2 })
		self:texto(p, nome .. (S.SO_SILENCIO[id] and L(" (em silêncio)", " (stealth)") or ""), 17, sel and Color.black or Color.white, 4, 43, tw - 8, 22, { align = "center" })
	end
	y = y + 72
	local bh, bx = 40, x0
	local function b(txt, larg, faz, o)
		local p = self:botao(bx, y, larg, bh, faz, o)
		self:texto(p, txt, 18, o and o.letra or Color.white, 6, 0, larg - 12, bh, { align = "center" })
		bx = bx + larg + 6
	end
	local pronto = not falta
	local n = 2 + (S:pode_sortear() and 1 or 0) + (S:pode_parar() and 1 or 0)
	local resto = (w - 150 - n * 6) / n
	if S:pode_sortear() then b(L("Sortear de novo (", "Reroll (") .. E.custo .. ")", resto, function() S:pergunta("sortear") end, { morto = E.pote < E.custo }) end
	if S:pode_parar() then b(L("Parar e levar ", "Stop and take ") .. E.pote, resto, function() S:pergunta("parar") end, { letra = AMAR }) end
	b(L("Pausar", "Pause"), resto, function() S:pergunta("pausar") end)
	b(L("Desistir", "Give up"), resto, function() S:pergunta("desistir") end)
	if dono then b(L("COMEÇAR", "START"), 150, function() S:joga() end, { morto = not pronto, cor = pronto and AZUL or nil, forte = pronto and Color(1, 0.45, 0.75, 1) or nil, letra = pronto and Color.black or nil }) end
end
function T:escolhe(i)
	S.E.qual = i
	local id = S.E.prox[i]
	managers.crime_spree:select_mission(id)
	managers.crime_spree:send_crime_spree_mission_data(i, id, true)
	self:refaz()
end
function T:fim(x0, w, H)
	local E, f = S.E, S.E.fim
	local t = f.como == "parou" and L("VOCÊ PAROU NO HEIST ", "YOU STOPPED AT HEIST ") .. E.h or f.como == "desistiu" and L("DESISTIU NO HEIST ", "GAVE UP AT HEIST ") .. E.h or L("PERDEU NO HEIST ", "LOST ON HEIST ") .. (E.h + 1)
	local y = H * 0.28
	self._p:rect({ color = ESCURO, x = x0, y = y - 14, w = w, h = 250, layer = 1 })
	self:texto(self._p, t, 34, CLARO, x0 + 20, y, w - 40, 40)
	self:texto(self._p, f.como == "parou" and L("Pote inteiro: ", "Whole pot: ") .. f.m .. L(" moedas.", " coins.") or L("Metade do pote: ", "Half the pot: ") .. f.m .. L(" moedas.", " coins."), 22, AMAR, x0 + 20, y + 48, w - 40, 28)
	self:texto(self._p, L("Vale ", "Worth ") .. dinheiro(f.m * S.PAGA) .. L(" na mão e ", " in cash and ") .. managers.experience:cash_string(f.m * S.XP, "") .. L(" de experiência.", " experience."), 20, Color.white, x0 + 20, y + 80, w - 40, 28)
	local p = self:botao(x0 + 20, y + 150, w - 40, 56, function()
		local m = S:saca()
		if WalletGuiObject then pcall(WalletGuiObject.refresh) end
		MenuCallbackHandler:save_progress()
		S:novo()
		S:espelha()
		self._sinal = nil
		self:refaz()
	end, { cor = AZUL, forte = Color(1, 0.45, 0.75, 1) })
	self:texto(p, f.m > 0 and L("Sacar e começar outra", "Cash out and start another") or L("Começar outra", "Start another"), 24, Color.black, 0, 0, w - 40, 56, { align = "center" })
end

-- ---------- mouse, teclado e controle ----------
function T:pinta()
	for i, b in ipairs(self._bt) do b.f:set_color(self._foco == i and not b.morto and b.forte or b.cor) end
end
function T:foca(i)
	if self._foco == i then return end
	self._foco = i
	self:pinta()
	if i and not self._bt[i].morto then managers.menu_component:post_event("highlight") end
end
function T:mouse_moved(o, x, y)
	if not alive(self._p) then return end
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
	if b.morto then managers.menu_component:post_event("menu_error") return true end
	managers.menu_component:post_event("menu_enter")
	local ok, e = pcall(b.faz)
	if not ok then log("[Retold] tela da sequencia: " .. tostring(e)) end
	return true
end
function T:confirm_pressed() if self._foco then return self:aperta(self._foco) end end
function T:anda(dx, dy)
	local a = self._foco and self._bt[self._foco]
	if not a then self:foca(#self._bt > 0 and #self._bt or nil) return true end
	local ax, ay = a.p:center()
	local m, melhor
	for i, b in ipairs(self._bt) do if i ~= self._foco and not b.morto then
		local x, y = b.p:center()
		local vx, vy = x - ax, y - ay
		local frente, lado = vx * dx + vy * dy, math.abs(vx * dy) + math.abs(vy * dx)
		if frente > 4 then local n = frente + lado * 2.2 if not m or n < m then m, melhor = n, i end end
	end end
	if melhor then self:foca(melhor) end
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
	local meio = math.floor(E.pote / 2)
	local d = {
		sortear = { L("Sortear de novo", "Reroll"), L("Troca tudo que foi oferecido depois deste heist, menos os heists. Custa " .. E.custo .. " do pote, e o próximo sorteio custa o dobro.", "Replaces everything offered after this heist, except the heists. Costs " .. E.custo .. " from the pot, and the next reroll costs double."), function() S:sorteia_de_novo() end },
		parar = { L("Parar aqui", "Stop here"), L("Você leva o pote inteiro: " .. E.pote .. " moedas. A sequência acaba.", "You take the whole pot: " .. E.pote .. " coins. The run ends."), function() S:acaba("parou") end },
		pausar = { L("Pausar", "Pause"), L("A sequência fica guardada do jeito que está. Jogue outros modos com o seu inventário de sempre e volte pela Crime Spree quando quiser.", "The run is kept exactly as it is. Play other modes with your usual inventory and come back through Crime Spree whenever you want."), function() MenuCallbackHandler:save_progress() MenuCallbackHandler:_dialog_leave_lobby_yes() return true end },
		desistir = { L("Desistir", "Give up"), L("A sequência acaba e você leva metade do pote: " .. meio .. " moedas.", "The run ends and you take half the pot: " .. meio .. " coins."), function() S:acaba("desistiu") end }
	}
	d = d[q]
	managers.system_menu:show({ title = d[1], text = d[2], button_list = {
		{ text = managers.localization:text("dialog_yes"), callback_func = function() local saiu = d[3]() if S.tela and not saiu then S.tela._sinal = nil S.tela:refaz() end end },
		{ text = managers.localization:text("dialog_no"), cancel_button = true }
	} })
end
function S:joga()
	if not self.E or self.E.fim or self:falta() or not self:dono() then managers.menu_component:post_event("menu_error") return end
	local id = self.E.prox[self.E.qual]
	self:fecha()
	managers.crime_spree:select_mission(id)
	if MenuCallbackHandler._update_outfit_information then pcall(MenuCallbackHandler._update_outfit_information, MenuCallbackHandler) end
	MenuCallbackHandler:start_the_game()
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
for _, k in ipairs({ "create_crime_spree_details_gui", "create_crime_spree_mission_end_gui", "refresh_crime_spree_details_gui" }) do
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
