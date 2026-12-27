-- PARTES 35 a 43 (0.9.2): nove ideias para o assalto ter mais cara. No simulador nenhuma mudou os numeros; entraram a pedido, porque ele nao mede graca.
-- Quando duas se contradizem, vale a ordem: voce caido > folego > premio > final > papel > onda.
local M = IATatica
if M.marcha then return end
local CICLO, ABERTA, FINAL, PREMIO, APOIO, SUMIU = 20, 9, 25, 8, 25, 5
local LONGE = { vigia = true, supressao = true }

function M:tema_longe(g) return self:ativo("papel") and LONGE[g.iat_ars or g.iat_tema or ""] or false end

-- Um grupo esta pronto na porta: entra ("final"), segura ("espera") ou segue a regra de sempre (nil)?
function M:marcha(gs, g, t)
	if self:indefeso(g.iat_para) then return end
	if self.premio_t and t < self.premio_t and self.premio_t - t <= PREMIO and self:ativo("premio") then self:conta("premio_segurou") return "espera" end
	local e = g.iat_refaz or g.iat_mira
	e = e and self:esq_marcha(g, t)
	if e then return e end
	local A = gs._task_data and gs._task_data.assault
	local falta = A and A.phase == "sustain" and A.phase_end_t and A.phase_end_t - t
	if falta and falta > 0 and falta < FINAL and not gs._hunt_mode and self:ativo("final") then return "final" end
	if self:tema_longe(g) then
		g.iat_papel = g.iat_papel or t
		if t - g.iat_papel < APOIO then
			for _, o in pairs(gs._groups) do
				local b = o.objective
				if o ~= g and o.has_spawned and (o.size or 0) > 0 and b and b.type == "assault_area" and not self:tema_longe(o) then self:conta("papel_apoio") return "espera" end
			end
		end
	end
	if g.iat_aperto and t - g.iat_aperto < 35 then return end -- PARTE 46: quem veio fechar as saidas nao espera a onda
	if self:ativo("onda") and t % CICLO >= ABERTA then self:conta("onda_segurou") return "espera" end
end

-- Pinca: entre os grupos prontos, prefere o que esta do lado oposto ao seu
function M:melhor_par(g, a, b, alvo)
	if not a or not alvo or not self:ativo("pinca") then return a or b end
	local p, q = alvo.pos, g.objective.area.pos
	local function lado(o)
		local r = o.objective.area.pos
		local ax, ay, bx, by = q.x - p.x, q.y - p.y, r.x - p.x, r.y - p.y
		local m = math.sqrt(ax * ax + ay * ay) * math.sqrt(bx * bx + by * by)
		return m > 1 and (ax * bx + ay * by) / m or 1
	end
	if lado(b) < lado(a) then self:conta("pinca") return b end
	return a
end

-- Quanto pesa uma entrada onde morreu gente: com "trocar de lado", quatro vezes mais
function M:peso_falha() return self:ativo("lado") and 4 or 1 end

function M:dozer_caiu(gs, morto, quem)
	if not self:ativo("premio") or not (morto:base()._tweak_table or ""):find("tank") then return end
	local c = gs._player_criminals and gs._player_criminals[quem:key()]
	if not c then return end
	self.premio_t = self:agora() + PREMIO
	self:conta("premio")
	if self.cfg.avisos and not self.LIMPA then self:aviso("Dozer abatido: a policia hesita por " .. PREMIO .. " s", 3) end
end

-- Uma vez por meio segundo: alguem ve um jogador? E o jogador mudou de lugar?
function M:olheiro(gs)
	local t = self:agora()
	if self.olheiro_t and t >= self.olheiro_t and t - self.olheiro_t < 0.5 then return end
	if self.olheiro_t and t < self.olheiro_t then self.viram_t, self.rastro, self.cacada_t, self.premio_t = nil, nil, nil, nil end -- partida nova
	self.olheiro_t = t
	for _, c in pairs(gs._police) do
		local at = alive(c.unit) and c.unit:brain() and c.unit:brain()._logic_data
		at = at and at.detected_attention_objects
		if at then for k in pairs(gs._player_criminals or {}) do if at[k] and at[k].verified then self.viram_t = t break end end end
		if self.viram_t == t then break end
	end
	self.viram_t = self.viram_t or t
	local v = self.visto
	if v and v.pos then
		self.rastro = self.rastro or {}
		self.rastro[#self.rastro + 1] = { t = t, p = v.pos }
		while self.rastro[1] and (t - self.rastro[1].t > 7 or self.rastro[1].t > t) do table.remove(self.rastro, 1) end
	end
end
-- Nenhum policial ve voces ha 5 s
function M:sumiu() return self:ativo("sufoco") and self.viram_t ~= nil and self:agora() - self.viram_t > SUMIU or false end
-- Hora de cacar: voce andou mais de 14 m em 7 s, ou sumiu. No maximo a cada 12 s. Devolve a area onde te viram.
-- Segundo valor: quem correu. Com amigos na sala, so os grupos dele vao atras
function M:para_eu() local gs, u = managers.groupai:state(), managers.player:player_unit() return self:varios(gs) and u and alive(u) and u:key() or nil end
function M:hora_cacada()
	local t, v, r = self:agora(), self.visto, self.rastro
	-- amigos: cada um com o seu rastro e a sua espera de 12 s
	if self:ativo("cacada") and self:ativo("estilo") then
		for k, f in pairs(self.FI or {}) do
			local q = self:outro(k)
			local z = q and not q.status and f.rast
			if z and #z >= 2 and f.visto and t - z[#z].t < 2 and not self:folego(k) and not (self.cacada_t and t >= self.cacada_t and t - self.cacada_t < 12) and not (f.cac and t >= f.cac and t - f.cac < 24) then
				local a
				for i = #z, 1, -1 do if z[#z].t - z[i].t <= 7 then a = z[i] end end
				if a and z[#z].t - a.t > 4 and mvector3.distance(a.p, z[#z].p) > 1400 then f.cac, self.cacada_t = t, t self:conta("cacada_amigo") return f.visto.area, k end
			end
		end
	end
	if self:folego() then return end
	if not v or not v.area or self.cacada_t and t >= self.cacada_t and t - self.cacada_t < 12 then return end
	local correu = self:ativo("cacada") and r and r[1] and v.pos and t - r[1].t > 4 and mvector3.distance(r[1].p, v.pos) > 1400
	if not correu and not self:sumiu() then return end
	self.cacada_t = t
	self:conta(correu and "cacada" or "sufoco")
	return v.area, self:para_eu()
end
