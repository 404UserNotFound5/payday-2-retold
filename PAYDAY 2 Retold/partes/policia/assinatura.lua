-- ASSINATURAS (1.6): cada esquadrao com a arma do jeito que ele ataca, como a Mira Fria. Dano por tiro na faixa da policia comum; muda o ritmo e o que o tiro faz.
-- FILOSOFIA (inspirada nos capitulos do Warhammer 40k; o defeito de cada um e a brecha):
-- Turno da Noite (Raven Guard, Night Lords): "Quem nao ve, nao luta." Cega, entra pelo ponto fraco e some. Defeito: sem a surpresa, sao poucos.
-- Fornalha (Iron Hands): "O que e fraco, derrete." Vai de frente com maquina pesada e nao para. Defeito: lenta, nao sabe mudar de lado.
-- Muralha (Imperial Fists): "Nem um passo atras." Tiro disciplinado, so de pe firme. Defeito: teimosa, nao recua nem quando devia.
-- Matilha (Carcharodons): "Sangue mostra a brecha." Sonda, recua, bate por outro lado; na terceira solta tudo. Defeito: as sondagens sao fracas.
-- Mira Fria (Templo Vindicare): "Um tiro, uma divida." Paciencia, e quem matou um deles vira o alvo. Defeito: espera demais.
-- Escolha do usuario em 27/12/2026: cacadores silenciosos com mais fuzis, rolo compressor, falange pesada, enxame, longa distancia. dragao, lobog18 e loboserrada ficaram de reserva.
-- Vale no dono e no amigo: cada PC calcula os tiros que o proprio jogador leva.
local M = IATatica
if M.assina_fichas then return end
local EFEITO = "effects/payday2/particles/weapons/shotgun/sho_muzzleflash_dragons_breath"
local QUEIMA, PULSO, ARDE = 2, 0.5, 1 -- segundos queimando, um pulso a cada, dano de cada pulso (10 na tela)

function M:assina_fichas()
	if self.assina_ok then return end
	self.assina_ok = true
	for _, k in ipairs({ "dragao", "muro", "lobog18", "loboserrada", "noiteval", "noitesvd", "noitefuzil", "enxamemac", "enxamesr" }) do self:cria_arma(k) end
	local F = self.ficha_de_tiro
	for n in pairs(self.TROPA_COMUM) do
		local w = tweak_data.character[n] and tweak_data.character[n].weapon
		if w then
			-- muro: rajada de 18 a 36, pausa curta. Prende voce; o dano por tiro e 25% menor
			local m = F(w, "is_lmg", "iat_muro", { 18, 36 })
			if m then for _, r in ipairs(m.FALLOFF or {}) do r.mode = { 0, 0, 0, 1 } if r.recoil then r.recoil = { r.recoil[1] * 0.7, r.recoil[2] * 0.7 } end end end
			-- lobos: "close" e ate onde atiram correndo
			local g = F(w, w.iat_g18 and "iat_g18" or "akimbo_pistol", "iat_lobo_g18", { 6, 14 })
			if g then g.range = { close = 1300, optimal = 900, far = 2500 } end
			local s = F(w, w.iat_doze and "iat_doze" or "is_shotgun_pump", "iat_lobo_serrada")
			if s then
				s.range = { close = 1000, optimal = 600, far = 1800 }
				s.RELOAD_SPEED = (s.RELOAD_SPEED or 1) * 0.75 -- os dois canos sairam: e a sua hora
				for _, r in ipairs(s.FALLOFF or {}) do r.recoil = { 0.3, 0.45 } end
			end
			-- noite: precisao de fuzil em arma silenciada, rajada curta
			local v = F(w, "is_rifle", "iat_noite", { 4, 8 })
			F(w, "is_rifle", "iat_noite_fuzil", { 3, 6 })
			local e = F(w, "is_smg", "iat_enxame")
			if e then e.range = { close = 1300, optimal = 900, far = 2500 } end -- enxame atira correndo
			if v and w.is_smg then v.melee_speed, v.melee_dmg, v.melee_retry_delay = w.is_smg.melee_speed, w.is_smg.melee_dmg, w.is_smg.melee_retry_delay end
		end
	end
	local d = managers.dyn_resource
	if d and DB and DB.has and DB:has(Idstring("effect"), Idstring(EFEITO)) then pcall(function() d:load(Idstring("effect"), Idstring(EFEITO), DynamicResourceManager.DYN_RESOURCES_PACKAGE, function() self.fogo_efeito = true end) end) end
end

-- ---------- TURNO: silenciador em fuzil comum ----------
function M:assina_silencio(w)
	if w._sound_fire then w._sound_fire:set_switch("suppressed", "suppressed_a") end
	if w._muzzle_effect_table then w._muzzle_effect = Idstring("effects/payday2/particles/weapons/9mm_auto_silence") w._muzzle_effect_table.effect = w._muzzle_effect end
end

-- ---------- FORNALHA: o tiro continua queimando ----------
function M:assina_fogo(w)
	w.iat_queima = true
	if self.fogo_efeito and w._muzzle_effect_table then w._muzzle_effect = Idstring(EFEITO) w._muzzle_effect_table.effect = w._muzzle_effect end
end
function M:assina_acertou(a) -- o jogador deste PC levou um tiro
	local w = a and alive(a.weapon_unit) and a.weapon_unit:base()
	if not w or not w.iat_queima then return end
	local t = self:agora()
	local q = self.queimando
	self.queimando = { fim = t + QUEIMA, prox = q and q.prox or t + PULSO }
	if not q then self:conta("queimou") end
end
function M:assina_passo(t)
	local q = self.queimando
	if not q then return end
	local u = managers.player:player_unit()
	local d = u and alive(u) and u:character_damage()
	if not d or t > q.fim + 0.01 or q.fim - t > QUEIMA + 1 or d.bleed_out and d:bleed_out() or d:incapacitated() then self.queimando = nil return end
	if t >= q.prox then
		q.prox = t + PULSO
		d:damage_fire({ variant = "fire", damage = ARDE, range = 1000, position = mvector3.copy(u:position()) })
	end
end

-- ---------- NOME NA BARRA DE VIDA (VanillaHUD Plus) ----------
local VET = { vulto = "Vulto", sino = "Sino", cinza = "Cinza" }
local DUPLA = { "Ômega", "Alfa", "Beta", "Gama", "Delta" }
function M:nome_de(u)
	local b = u and alive(u) and u:base()
	local Q = b and b.iat_esq and self.ESQ[b.iat_esq]
	if not Q then return end
	if b.iat_papel == "lider" then return Q.lider .. ", " .. Q.nome, Q.cor end
	if VET[b.iat_papel] then return VET[b.iat_papel] .. ", " .. Q.nome, Q.cor end
	if b.iat_esq == "mira" and DUPLA[b.iat_time or 0] then return Q.nome .. ", " .. DUPLA[b.iat_time] end
	return Q.nome
end
local function na_mira()
	local p = managers.player:player_unit()
	local s = p and alive(p) and p:movement() and p:movement():current_state()
	if not s then return end
	local r = s._fwd_ray and s._fwd_ray.unit
	if r and type(r) == "userdata" and alive(r) then
		if r:in_slot(8) and alive(r:parent()) then r = r:parent() end
		if r:in_slot(12) or r:in_slot(21) or r:in_slot(22) or r:in_slot(16) then return r end
	end
	return s._last_unit
end
function M:nome_na_barra()
	local H = HUDManager
	if not H or not H.set_unit_health then if self:agora() > 30 then self.nome_ok = "sem barra" end return end
	self.nome_ok = true
	-- Retold: barra de vida so para o lider e os veteranos de um esquadrao
	local ve = H.set_unit_health_visible
	if ve then H.set_unit_health_visible = function(hud, mostra, ...)
		if mostra and Retold and Retold.tela and Retold.tela.chefes then
			local ok, chefe = pcall(function() local u = na_mira() local b = u and alive(u) and u:base() return b and b.iat_esq and (b.iat_papel == "lider" or VET[b.iat_papel]) and true or false end)
			if ok and not chefe then mostra = false end
		end
		return ve(hud, mostra, ...)
	end end
	local orig = H.set_unit_health
	H.set_unit_health = function(hud, ...)
		local r = orig(hud, ...)
		local txt = hud._unit_health_enemy_text
		if txt then
			local ok, nome, cor = pcall(function() return M:nome_de(na_mira()) end)
			nome = ok and nome or nil
			if nome then
				txt:set_text(M:tr(nome))
				local _, _, w, h = txt:text_rect()
				txt:set_size(w, h)
				if hud._unit_bar_bg then txt:set_left(hud._unit_bar_bg:left()) txt:set_bottom(hud._unit_bar_bg:top()) end
			end
			if nome or hud.iat_nome then txt:set_color(cor or Color.white) end
			hud.iat_nome = nome
		end
		return r
	end
end
