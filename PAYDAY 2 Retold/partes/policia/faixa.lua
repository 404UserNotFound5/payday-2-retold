-- FAIXA DO ESQUADRAO (1.7.0): quantos ainda estao de pe. Fica embaixo do objetivo, na esquerda, na mesma caixa de cantos que o jogo usa. So aparece com um esquadrao em campo.
-- Conta, nunca diz onde estao. O cliente recebe a conta do dono da sala.
local M = IATatica
if M.faixa then return end
local ALT, FOLGA, MARGEM = 38, 6, 8
local function objetivo() local o = managers.hud and managers.hud._hud_objectives return o and o._hud_panel and alive(o._hud_panel) and o or nil end
local function lista(d) -- a lista da esquerda do HUD (furadeiras, bolsas) desce para dar lugar, e volta depois
	local ok = pcall(function()
		local l = managers.hudlist and managers.hudlist:list("left_side_list")
		if l then l:move(l:panel():x(), (HUDListManager.ListOptions.left_list_height_offset or 60) + d, false) end
	end)
	return ok
end
function M:faixa_tira()
	if self.fx and alive(self.fx.p) then self.fx.p:parent():remove(self.fx.p) lista(0) end
	self.fx = nil
end
function M:faixa(esq, vivos, tot)
	local Q = esq and self.ESQ[esq]
	if not Q or not vivos or vivos <= 0 or not HUDBGBox_create then return self:faixa_tira() end
	local o = objetivo()
	local hud = managers.hud and managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2)
	if not o or not hud or not alive(hud.panel) then return self:faixa_tira() end
	local x = self.fx
	if x and (x.esq ~= esq or not alive(x.p)) then self:faixa_tira() x = nil end
	if not x then
		local p = HUDBGBox_create(hud.panel, { name = "iat_faixa", w = 100, h = ALT, layer = 1 }, { color = Q.cor })
		local f, t = tweak_data.hud.medium_font_noshadow, tweak_data.hud.active_objective_title_font_size
		x = { esq = esq, p = p, a = p:text({ text = utf8.to_upper(self:tr(Q.nome)), font = f, font_size = t, color = Color.white, x = MARGEM, layer = 2, vertical = "center", h = ALT }), b = p:text({ text = "", font = f, font_size = t, color = Q.cor, layer = 2, vertical = "center", h = ALT }) }
		self.fx = x
		lista(ALT + FOLGA)
	end
	local txt = vivos .. "/" .. tot
	if x.txt ~= txt then
		x.txt = txt
		x.b:set_text(txt)
		local _, _, wa = x.a:text_rect()
		local _, _, wb = x.b:text_rect()
		x.a:set_w(wa) x.b:set_w(wb) x.b:set_x(MARGEM * 2 + wa) x.p:set_w(MARGEM * 3 + wa + wb)
	end
	-- o objetivo muda de altura quando o texto quebra em duas linhas
	local caixa = o._bg_box
	local visivel = o._hud_panel:visible() and caixa and alive(caixa)
	x.p:set_x(visivel and caixa:world_x() - hud.panel:world_x() or 80)
	x.p:set_y(visivel and o._hud_panel:world_y() - hud.panel:world_y() + caixa:h() + FOLGA or 0)
end
-- Dono: conta e avisa os outros PCs so quando muda
function M:faixa_passo(t)
	if self.fx_t and t < self.fx_t and self.fx_t - t < 1 then return end
	self.fx_t = t + 0.25
	if not managers.player:player_unit() then return self:faixa_tira() end
	if Network:is_server() then
		local A = self.E and self.E.at
		local esq = A and A.anunciou and not A.caiu and A.esq or nil
		local v = esq and math.max(0, A.tot - A.mortos) or 0
		self.fx_d = esq and { esq, v, A.tot } or nil
		local s = esq and "N;" .. v .. ";" .. A.tot or nil
		if s and s ~= self.fx_s then self:esq_manda(s) end
		self.fx_s = s
	elseif not self.esq_barra then self.fx_d = nil end
	if self.fx_d then self:faixa(unpack(self.fx_d)) else self:faixa_tira() end
end
function M:faixa_recebe(v, tot) if self.esq_barra then self.fx_d = { self.esq_barra, tonumber(v), tonumber(tot) } end end
