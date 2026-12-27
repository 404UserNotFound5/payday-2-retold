-- PARTE 33, jokers (0.9.2). No jogo base viram a melhor forma de jogar: em 25/12 dois duraram 7 e 6 minutos. Na 0.9.1 derretiam em segundos,
-- porque o jogador so sofre um golpe a cada 0,35 s e o joker sofria todos: uma dupla automatica acerta 12 por segundo.
-- Aqui o joker tambem tem intervalo entre golpes. Nada de vida extra: as pericias continuam valendo, e ele ainda morre se ficar exposto.
local M = IATatica
if M.protege_joker then return end
local INTERVALO, DANO = 0.8, 0.8

function M:protege_joker(dmg, a)
	if not dmg._converted or type(a) ~= "table" or type(a.damage) ~= "number" or a.damage <= 0 then return end
	local t = self:agora()
	local u = dmg.iat_golpe
	if not u or t < u.t or t - u.t >= INTERVALO then dmg.iat_golpe = { t = t, d = a.damage } return end
	-- dentro do intervalo so passa o que for mais forte que o golpe anterior, e so a diferenca
	local d = a.damage
	a.damage = math.max(0, d - u.d)
	if d > u.d then u.d = d end
	self:conta("joker_protegido")
end
-- Dano do joker contra a policia: 80%. Bots, 50%.
M.DANO_JOKER = DANO
