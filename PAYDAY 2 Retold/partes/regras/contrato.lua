-- CONTRATO A VISTA (1.13, pedido do usuario em 31/12/2026: "nao vi em nenhum lugar a diferenca quando eu escolho um heist"). O contrato dos heists comuns existia, mas so aparecia num aviso depois que o heist comecava.
-- Aqui ele aparece ao escolher o heist na Crime.net e na descricao da preparacao. E o mesmo que vai valer: ja fica sorteado, e so troca depois de uma vitoria
local S = Retold and Retold.seq
if not S or not S.CONTRATO then return end
local function L(p, e) return S.t and S:t({ p, e }) or p end
function S:job_comum(j) return type(j) == "string" and j ~= "" and j ~= "chill" and j ~= "chill_combat" and j ~= "crime_spree" and not j:find("safehouse") and not j:find("^short") and not j:find("^skm_") end
function S:comum_ve(j) -- qual contrato vem neste heist? nil: nenhum
	if Retold.tela.contrato == false or not self:job_comum(j) then return end
	if managers.crime_spree and managers.crime_spree:is_active() then return end
	self:le_arquivo()
	if not self.M.comum then self.M.comum = self.COMUM[math.random(#self.COMUM)] self:guarda_arquivo() end
	return self:contrato(self.M.comum)
end
function S:comum_txt(c) return L("CONTRATO: ", "CONTRACT: ") .. utf8.to_upper(self:t(c.t)), self:t(c.d) .. L(" Cumprir paga 20% a mais; não cumprir não custa nada.", " Meeting it pays 20% more; missing it costs nothing.") end
local AMAR = Color(1, 1, 0.82, 0.3)
local R = RequiredScript and RequiredScript:lower() or ""
if R == "lib/managers/menu/crimenetcontractgui" and CrimeNetContractGui then
	Hooks:PostHook(CrimeNetContractGui, "init", "Retold_contrato_escolha", function(self)
		local ok, e = pcall(function()
			local d = self._node and self._node:parameters().menu_component_data
			local c = d and S:comum_ve(d.job_id)
			local p = c and self._contract_panel
			if not p or not alive(p) then return end
			local a, b = S:comum_txt(c)
			local f, m = tweak_data.menu.pd2_small_font, tweak_data.menu.pd2_small_font_size
			-- no espaco livre da coluna da direita, embaixo do contato e do custo
			local x = math.round(p:w() * 0.578)
			local y = math.round(p:h() * 0.5)
			local w = p:w() - x - 12
			p:text({ name = "ret_contrato_t", text = a, font = f, font_size = m, color = AMAR, x = x, y = y, w = w, h = m + 2, layer = 5 })
			p:text({ name = "ret_contrato_d", text = b, font = f, font_size = m * 0.9, color = tweak_data.screen_colors.text, wrap = true, word_wrap = true, x = x, y = y + m + 2, w = w, h = m * 4, layer = 5 })
		end)
		if not ok then log("[Retold] contrato na escolha: " .. tostring(e)) end
	end)
elseif R == "lib/managers/menu/missionbriefinggui" and DescriptionItem then
	Hooks:PostHook(DescriptionItem, "init", "Retold_contrato_descricao", function(self)
		local ok, e = pcall(function()
			local c = managers.job:has_active_job() and not (managers.skirmish and managers.skirmish:is_skirmish()) and S:comum_ve(managers.job:current_job_id())
			local t = c and self._scroll_panel and self._scroll_panel:child("description_text")
			if not t then return end
			local a, b = S:comum_txt(c)
			local antes = t:text()
			t:set_text(a .. "\n" .. b .. "\n\n" .. antes) -- em cima, para nao depender de rolar
			t:set_range_color(0, utf8.len(a), AMAR)
			if self._chk_add_scrolling then self:_chk_add_scrolling() end
		end)
		if not ok then log("[Retold] contrato na descricao: " .. tostring(e)) end
	end)
end
