-- PARTE 31, foco em voce (0.9.1). No Diamond Heist, bots e jokers seguravam boa parte da policia e voce ficava sem nada para fazer.
-- Bot, joker e torreta continuam sendo alvo, mas pesam menos: quem ve um jogador de verdade prefere ele. Um em cada quatro policiais e grupos continua se distraindo.
local M = IATatica
if M.pesa_alvos then return end
local PESO, PESO_AZUL, DISTRAIDOS = 0.3, 0.1, 0.25
local ESPECIAL = { tank = true, tank_mini = true, tank_medic = true, taser = true, spooc = true, shield = true, sniper = true }

-- Troca por um instante a ficha de atencao de quem nao e jogador; devolve o que precisa voltar.
function M:pesa_alvos(data, lista)
	if data.is_converted or not data.group then return end
	local humano = false
	for _, a in pairs(lista) do if a.is_human_player and a.identified and a.verified and not (a.criminal_record and a.criminal_record.status) then humano = true break end end
	if not humano then return end -- so ve bot: luta com o bot
	if data.iat_distrai == nil then data.iat_distrai = not ESPECIAL[data.unit:base()._tweak_table or ""] and math.random() < DISTRAIDOS end
	local alvo, leve = self:peso_humano(data, lista)
	if data.iat_distrai and not alvo then return end
	local peso = self:azul(data.unit) and PESO_AZUL or PESO
	self.leve = self.leve or setmetatable({}, { __mode = "k" })
	local volta
	for ch, a in pairs(lista) do
		local peso = not a.is_human_player and not data.iat_distrai and peso or alvo and a.is_human_player and ch ~= alvo and leve
		if peso and a.settings then
			local f = self.leve[a.settings]
			if not f or f[peso] == nil then
				f = f or {}
				local s = {}
				for k, v in pairs(a.settings) do s[k] = v end
				s.weight_mul = (s.weight_mul or 1) * peso
				f[peso] = s
				self.leve[a.settings] = f
			end
			volta = volta or {}
			volta[a] = a.settings
			a.settings = f[peso]
		end
	end
	return volta
end

-- Grupo com foco nao "ve" area que so tem bot ou torreta: segue ate onde ha jogador. Devolve o que tirou.
function M:esconde_bots(gs, g)
	if g.iat_foco == nil then g.iat_foco = math.random() >= DISTRAIDOS end
	if not g.iat_foco then return end
	local tem = false
	for _, c in pairs(gs._player_criminals or {}) do if not c.status and c.area then tem = true break end end
	if not tem then return end -- todos os jogadores no chao: vale qualquer um
	local fora
	for k, c in pairs(gs._criminals) do
		if (c.ai or c.is_deployable) and c.area and c.area.criminal.units[k] then
			fora = fora or {}
			fora[#fora + 1] = { c.area, k, c.area.criminal.units[k] }
			c.area.criminal.units[k] = nil
		end
	end
	return fora
end
function M:mostra_bots(fora) self.escondidas = nil for _, x in ipairs(fora or {}) do if x[1].criminal.units[x[2]] == nil then x[1].criminal.units[x[2]] = x[3] end end end

-- PARTE 32, bots mais fracos: metade do dano de tiro contra a policia; joker, 80%. Ligada a pedido na 0.9.1.
function M:enfraquece(a)
	local u = a and a.attacker_unit
	if not u or not alive(u) or type(a.damage) ~= "number" then return end
	local gs = managers.groupai:state()
	local c = gs._criminals and gs._criminals[u:key()]
	if c and c.ai then a.damage = a.damage * 0.5 self:conta("bot_fraco") elseif gs._converted_police and gs._converted_police[u:key()] then a.damage = a.damage * self.DANO_JOKER self:conta("joker_atirou") end
end
