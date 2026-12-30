-- PARTES 49 e 50 (1.3.0): a policia sabe o que voces vieram fazer e disputa o OBJETIVO, nao so a sua vida.
-- Medido nas gravacoes: so 2 a 27 ordens de guardar objetivo por partida, contra 300 a 1.000 no total, e a guarda largava o posto quando voce chegava perto.
-- 49 disputa: cerca de um terco dos grupos cuida do objetivo. Longe dele, seguram o lugar e o caminho ate la. Com voce nele, tomam as portas e entram juntos.
-- 50 sabotagem: broca sozinha pode ser desligada por um policial. Avisa no radio, leva 6 s ao lado dela e QUALQUER tiro nele interrompe.
-- Ninguem adivinha onde voce esta: a posicao usada e a ultima vista. O objetivo eles conhecem.
local M = IATatica
if M.disputa then return end
local PARTE, MAX, POSTO, LONGE, CONTATO = 0.35, 4, 45, 1500, 20
local MEXE, FOLGA_BROCA, SOZINHA, ALCANCE = 6, 100, 1000, 220
local function vivo(u) return alive(u) and u:character_damage() and not u:character_damage():dead() end

-- Onde cada jogador foi visto por ultimo, em qualquer lugar. (M:alvos serve a parte da agua e pula lugar aberto: na rua, a disputa e o cerco dos esquadroes nao aconteciam)
function M:onde_viram(gs)
	self:alvos(gs) -- atualiza self.vistos, com as mesmas regras de testemunha
	local l = {}
	for k, c in pairs(gs._player_criminals or {}) do
		local v = self.vistos and self.vistos[k]
		if v and v.area and alive(c.unit) and c.status ~= "dead" then l[#l + 1] = { k = k, area = v.area, pos = v.area.pos, seg = v.area.pos_nav_seg } end
	end
	return l
end
-- Aparelhos com contagem que estao funcionando agora (furadeira, serra, computador)
function M:broca_ligou(g) self.brocas = self.brocas or {} self.brocas[g] = self:agora() end
function M:pontos_disputa(gs)
	local l = {}
	for g, desde in pairs(self.brocas or {}) do
		if not alive(g._unit) or g._done then self.brocas[g] = nil
		elseif g._started and not g._jammed and g._powered and g._visible ~= false then l[#l + 1] = { id = g, p = g._unit:position(), v = 4, broca = g, desde = desde } end
	end
	for _, w in ipairs(self:marcadores()) do
		local junto = false
		for _, x in ipairs(l) do if mvector3.distance(x.p, w.p) < 500 then junto = true end end
		if not junto then l[#l + 1] = w end
	end
	for i = #l, 1, -1 do
		local s = self:segmento(l[i].p)
		l[i].seg, l[i].area = s, s and gs._nav_seg_to_area_map[s]
		if not l[i].area then table.remove(l, i) end
	end
	return l
end
-- Quantos grupos cuidam do objetivo agora. Com poucos em campo, todos lutam
function M:cota_disputa(gs)
	local n, ja = 0, 0
	for _, g in pairs(gs._groups) do
		local o = g.objective
		if g.has_spawned and o and o.type == "assault_area" and (g.size or 0) > 0 and not g.iat_esq then
			n = n + 1
			if g.iat_disputa and (g.iat_guarda and g.iat_guarda.motivo == "disputa" or g.iat_refaz) then ja = ja + 1 end
		end
	end
	local e = self:estilo_da_vez()
	local parte = PARTE + (e == "agressivo" and 0.08 or e == "cauteloso" and -0.08 or 0)
	return n >= 3 and math.min(MAX, math.max(1, math.floor(n * parte + 0.5))) or 0, ja
end
-- O gargalo: a area a mais ou menos dois tercos do caminho entre onde te viram e o objetivo
local function gargalo(gs, de, ate)
	local c = managers.navigation:search_coarse({ id = "IATatica_disputa", from_seg = de, to_seg = ate, access_pos = "swat" })
	if not c or #c < 4 then return end
	for i = math.max(2, math.floor(#c * 0.66)), #c - 1 do
		local a = gs._nav_seg_to_area_map[c[i][1]]
		if a and not next(a.criminal.units) then return a end
	end
end
function M:disputa(gs, t)
	local D = self.D or {}
	if D.t and t >= D.t and t - D.t < 2 then return end
	if D.t and t < D.t then D = {} end
	D.t, self.D = t, D
	local quer, ja = self:cota_disputa(gs)
	if ja >= quer then return end
	local alvos, L = self:onde_viram(gs), self:pontos_disputa(gs)
	if not alvos[1] or not L[1] then return end
	-- vale mais: broca ligada, serra, luz; entre iguais, o que esta mais perto de voces (e o que voces vao fazer agora)
	for _, w in ipairs(L) do
		w.d = math.huge
		for _, a in ipairs(alvos) do local d = mvector3.distance(a.pos, w.p) if d < w.d then w.d, w.quem = d, a end end
		w.nota = w.v - math.min(3, w.d / 3000)
	end
	table.sort(L, function(a, b) return a.nota > b.nota end)
	D.usa = D.usa or {}
	for a, ate in pairs(D.usa) do if t > ate then D.usa[a] = nil end end
	for i = 1, math.min(2, #L) do
		local w, postos = L[i], {}
		local cerca = w.d < LONGE
		if cerca then
			for _, v in pairs(self:entradas(gs, w.area)) do if math.abs(v.pos.z - w.area.pos.z) < 300 then postos[#postos + 1] = v end end
			table.sort(postos, function(a, b) return mvector3.distance(a.pos, w.quem.pos) > mvector3.distance(b.pos, w.quem.pos) end) -- primeiro as portas do outro lado
		else
			postos[1] = w.area
			postos[2] = w.quem.seg and gargalo(gs, w.quem.seg, w.seg) or nil
		end
		for _, a in ipairs(postos) do
			if ja >= quer then break end
			if not D.usa[a] and not next(a.criminal.units) then
				for _, g in ipairs(self.mais_perto(gs, a.pos, 6)) do
					local dura = cerca and 16 or POSTO
					if not g.iat_esq and not g.iat_disputa and (a == g.objective.area or self.manda_guardar(gs, g, a, dura, "disputa")) then
						if a == g.objective.area then g.iat_guarda = { area = a, ate = t + dura, motivo = "disputa" } end
						g.iat_guarda.t0 = t
						g.iat_disputa, g.iat_refaz = t, cerca and t + dura or nil
						D.usa[a] = t + dura
						ja = ja + 1
						self:conta(cerca and "disputa_portas" or a == w.area and "disputa_posto" or "disputa_caminho")
						if w.v >= 3 and t - (D.fala or -99) > 90 then D.fala = t self:radio("eles querem " .. (w.broca and "a furadeira" or "o objetivo") .. ". Nao deixem chegar", "objetivo") end
						break
					end
				end
			end
		end
	end
end
-- O posto acabou? Diferente das outras guardas: ver voce por perto nao tira ninguem do lugar. Depois de 20 s brigando ali, ou com voce dentro da area, vao para cima
function M:disputa_solta(gs, g, gd, t)
	local function larga() if self.D and self.D.usa then self.D.usa[gd.area] = nil end return true end -- o lugar volta a ficar livre para outro grupo
	if next(gd.area.criminal.units) then return larga() end
	if (g.size or 0) <= math.max(1, (g.iat_max or 0) * 0.4) then return larga() end
	if g.objective and g.objective.moving_out then gd.ate = math.max(gd.ate, t + 1) if t - gd.t0 > 60 then return larga() end return false end -- ainda a caminho: o relogio so corre depois de chegar
	if not gd.chegou then gd.chegou = t if not g.iat_refaz then gd.ate = t + POSTO if self.D and self.D.usa then self.D.usa[gd.area] = gd.ate end self:conta("disputa_chegou") end end
	for _, v in pairs(gd.area.neighbours) do if next(v.criminal.units) then gd.contato = gd.contato or t end end
	return gd.contato ~= nil and t - gd.contato > CONTATO and larga() or false
end
-- Limpa a marca de quem terminou, para o proximo turno poder ser de outro grupo
function M:disputa_limpa(gs, t) for _, g in pairs(gs._groups) do if g.iat_disputa and not g.iat_guarda and not g.iat_refaz and t - g.iat_disputa > 25 then g.iat_disputa = nil end end end

-- ---------- PARTE 50, sabotagem ----------
local function perto_de(gs, p, raio) for _, c in pairs(gs._criminals or {}) do if alive(c.unit) and c.status ~= "dead" and not c.is_deployable and mvector3.distance(c.m_pos, p) < raio then return true end end return false end
function M:larga_sabotagem(motivo)
	local S = self.S
	self.S = nil
	self.S_t = self:agora() + (motivo == "feito" and 0 or 15)
	if not S then return end
	-- "sabotagem em dupla": caiu o primeiro, o que cobria assume na hora
	if (motivo == "morto" or motivo == "impedido") and vivo(S.u2) then self.S_t, self.S_vez = self:agora() + 1, S.u2 end
	if vivo(S.u2) and S.u2:brain():objective() == S.o2 then S.u2:brain():set_objective(nil) end
	self:conta("sabotagem_" .. motivo)
	if vivo(S.u) and S.u:brain():objective() == S.o then S.u:brain():set_objective(nil) end
end
function M:sabota(gs, t)
	if self.sab_t and t >= self.sab_t and t - self.sab_t < 0.5 then return end
	self.sab_t = t
	local A, S = gs._task_data and gs._task_data.assault, self.S
	local luta = A and A.active and (A.phase == "build" or A.phase == "sustain")
	if S then
		local g = S.g
		if not luta or not vivo(S.u) then return self:larga_sabotagem(vivo(S.u) and "fim" or "morto") end
		if not alive(g._unit) or g._jammed or g._done or not g._powered then return self:larga_sabotagem("fim") end
		if t - S.t > 45 then return self:larga_sabotagem("tempo") end
		local v = S.u:character_damage()._health
		if v < S.v then return self:larga_sabotagem("impedido") end -- levou tiro: desiste
		if S.u:brain():objective() ~= S.o then return self:larga_sabotagem("distraido") end
		if mvector3.distance(S.u:movement():m_pos(), S.p) > ALCANCE then S.ini = nil return end
		if not S.ini then
			S.ini = t
			self:radio(S.nome .. ": um policial esta desligando! Atire nele", "sabotagem")
			if S.u:contour() then S.u:contour():add("mark_enemy", false) end
		elseif t - S.ini >= MEXE then
			g:set_jammed(true)
			self.sab_foi = self.sab_foi or {}
			self.sab_foi[g] = t
			self:larga_sabotagem("feito")
		end
		return
	end
	if not luta or t < (self.S_t or 0) and self.S_t - t < 20 then return end
	for k in pairs(gs._player_criminals or {}) do if gs._player_criminals[k].status then return end end -- alguem caido: nao e hora
	for g, desde in pairs(self.brocas or {}) do
		if alive(g._unit) and g._can_jam and g._started and not g._jammed and not g._done and g._powered and g._unit:interaction() and t - desde > 25 and t - ((self.sab_foi or {})[g] or -999) > FOLGA_BROCA then
			local p = g._unit:position()
			if not perto_de(gs, p, SOZINHA) then
				local cand, u, d = {}, nil, nil
				for _, c in pairs(gs._police) do
					local tw = vivo(c.unit) and c.unit:base()._tweak_table or ""
					if c.group and not c.unit:base().iat_esq and (tw:find("swat") or tw:find("fbi")) and not tw:find("tank") and math.abs(c.m_pos.z - p.z) < 250 then local x = mvector3.distance(c.m_pos, p) if x < 2500 then cand[#cand + 1] = { u = c.unit, x = x, seg = c.tracker and c.tracker:nav_segment() } end end
				end
				table.sort(cand, function(a, b) return a.x < b.x end)
				local ate = self:segmento(p)
				for i = 1, math.min(5, #cand) do -- em linha reta engana: quem esta do outro lado da parede da a volta no quarteirao
					local c = cand[i]
					local r = c.seg and ate and (c.seg == ate and {} or managers.navigation:search_coarse({ id = "IATatica_sabota", from_seg = c.seg, to_seg = ate, access_pos = "swat" }))
					if r and #r <= 6 and (not d or #r < d) then u, d = c.u, #r end
				end
				local seg = self.S_vez
				self.S_vez = nil
				if vivo(seg) and mvector3.distance(seg:movement():m_pos(), p) < 2500 then u = seg end
				if u then
					local tr = managers.navigation:create_nav_tracker(p + g._unit:rotation():y() * -60, true)
					local pos, seg = mvector3.copy(tr:field_position()), tr:nav_segment()
					managers.navigation:destroy_nav_tracker(tr)
					if mvector3.distance(pos, p) < 200 and math.abs(pos.z - p.z) < 180 then
						local v = p - pos
						mvector3.set_z(v, 0)
						local o = { type = "act", pos = pos, rot = Rotation(v, math.UP), nav_seg = seg, area = gs:get_area_from_nav_seg_id(seg), haste = "run", pose = "stand", stance = "hos", interrupt_dis = 350, interrupt_health = 0.95, action_duration = MEXE + 1, action = { type = "act", body_part = 1, variant = "e_so_interact_mid", align_sync = true, blocks = { action = -1, walk = -1, light_hurt = -1 } } }
						if u:brain():is_available_for_assignment(o) then
							u:brain():set_objective(o)
							self.S = { g = g, u = u, o = o, p = pos, t = t, v = u:character_damage()._health, nome = g._unit:base() and g._unit:base().is_drill and "Furadeira" or "Aparelho" }
							self:conta("sabotagem_foi")
							if self:reforco("dupla") then for _, c in ipairs(cand) do if c.u ~= u and vivo(c.u) then
								local o2 = { type = "defend_area", nav_seg = seg, area = gs:get_area_from_nav_seg_id(seg), attitude = "engage", stance = "hos", haste = "run", interrupt_dis = 700, interrupt_health = 0.8 }
								if c.u:brain():is_available_for_assignment(o2) then c.u:brain():set_objective(o2) self.S.u2, self.S.o2 = c.u, o2 self:conta("sabotagem_dupla") break end
							end end end
							return
						end
					end
				end
			end
		end
	end
end

-- ---------- REFORCOS DA SEQUENCIA ----------
-- "Cerco na fuga": quando a missao manda ir embora, dois grupos vao para a saida e seguram o lugar. Uma vez por minuto, enquanto a ordem de sair valer
function M:cerco_fuga(gs, t)
	if not self:reforco("fuga") or self.cf_t and t >= self.cf_t and t - self.cf_t < 2 then return end
	self.cf_t = t
	local manda, icone = self:hora_de_sair(t)
	if not manda and not icone then return end
	if self.cf_foi and t >= self.cf_foi and t - self.cf_foi < 60 then return end
	for _, d in pairs(managers.hud and managers.hud._hud and managers.hud._hud.waypoints or {}) do
		if type(d) == "table" and tostring(d.init_data and d.init_data.icon or ""):find("escape") then
			local p = d.position or d.init_data.position or d.unit and alive(d.unit) and d.unit:position()
			local seg = p and self:segmento(p)
			local a = seg and gs:get_area_from_nav_seg_id(seg)
			if a and not next(a.criminal.units) then
				local n = 0
				for _, g in ipairs(self.mais_perto(gs, a.pos, 4)) do if n < 2 and not g.iat_esq and self.manda_guardar(gs, g, a, 60, "fuga") then n = n + 1 end end
				if n > 0 then self.cf_foi = t self:conta("cerco_fuga", n) return true end
			end
		end
	end
end
-- "Ficha na policia": a central ja comeca conhecendo a arma e o jeito de cada um. O jeito vem do heist anterior
function M:abre_ficha(gs)
	if self.ficha_aberta or not self:reforco("ficha") then return end
	local E = Retold.seq.E
	local viu
	for k, c in pairs(gs._player_criminals or {}) do if alive(c.unit) and c.unit:inventory() then
		local eu = c.unit == managers.player:player_unit()
		for _, x in pairs(c.unit:inventory().available_selections and c.unit:inventory():available_selections() or {}) do
			local b = alive(x.unit) and x.unit:base()
			local cls = b and self:classe_arma(b)
			if cls then
				viu = true
				if eu then local ok, fp = pcall(function() return b:can_shoot_through_shield() or false end) self:nota_arma({ id = b.get_name_id and b:get_name_id() or cls, cls = cls, peso = 4, fp = ok and fp or nil })
				else local f = self:ficha(k) f.n = math.max(f.n, 2) end
			end
		end
		if eu and E and E.jeito then local f = self:ficha(k) f.nota = E.jeito f.estilo = E.jeito > 0.3 and "agressivo" or E.jeito < -0.15 and "cauteloso" or nil end
	end end
	if viu then self.ficha_aberta = true self:conta("ficha_aberta") end
end
function M:guarda_jeito()
	local u = managers.player and managers.player:player_unit()
	local f = u and alive(u) and self.FI and self.FI[u:key()]
	if f and f.nota and Retold and Retold.seq and Retold.seq.E then Retold.seq.E.jeito = f.nota end
end

-- ---------- PARTES 51 e 52 ----------
-- Longe de todo mundo? Usa a posicao real so para NAO parar a toa: nao diz a ninguem onde voce esta.
function M:longe_de_todos(gs, p, raio)
	for _, c in pairs(gs._criminals or {}) do if alive(c.unit) and not c.is_deployable and mvector3.distance(c.m_pos, p) < raio then return false end end
	return true
end
-- A mesma conta do jogo, mas com quem esta na partida, e nao so com quem esta de pe naquele segundo. 85% para nao tirar o alivio de quem perdeu gente
function M:forca_justa(gs)
	local a = gs._task_data.assault
	local h, b = 0, 0
	for _, c in pairs(gs:all_player_criminals() or {}) do if alive(c.unit) then h = h + 1 end end
	for _, c in pairs(gs:all_AI_criminals() or {}) do if alive(c.unit) then b = b + 1 end end
	local mul = gs._tweak_data.assault.force_balance_mul
	local n = math.max(1, math.min(#mul, h + (b > 0 and math.max(1, math.floor(b / 2)) or 0)))
	local s = Retold and Retold.seq
	local h = s and s.E and s.vale and s:vale() and s:heist_da_vez() or 0
	local f = math.ceil(gs:_get_difficulty_dependent_value(gs._tweak_data.assault.force) * mul[n] * (h >= 10 and 1 or h >= 7 and 0.93 or 0.85)) -- no fim da sequencia, quem perde gente nao ganha desconto
	if a.force and f > a.force then self:conta("forca_corrigida") a.force = f end
end
