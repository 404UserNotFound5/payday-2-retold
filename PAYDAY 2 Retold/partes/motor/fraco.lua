-- Modo PC fraco (1.1): troca as opcoes de video que mais pesam na placa e guarda as suas. Desligar devolve cada uma ao que era.
-- So usa opcoes que ja existem no menu do jogo. Resolucao fica de fora: e escolha sua.
local M = MotorLeve
if M.fraco_liga then return end
M.FRACO = { video_ao = "off", parallax_mapping = false, dof_setting = "none", light_adaption = false, video_animation_lod = 1, effect_quality = 0, corpse_limit = 4, video_streaks = false }
M.FRACO_TELA = { shadow_quality_default = "low", texture_quality_default = "medium", max_anisotropy = 2 }
local NADA = "__nada__" -- opcao que nunca tinha sido escolhida
local function aplica_tela()
	pcall(function() Application:apply_render_settings() Application:save_render_settings() end)
	pcall(function() managers.environment_controller:refresh_render_settings() end)
end
function M:fraco_liga()
	if self.cfg.fraco_antes ~= "" then return false end
	local a = {}
	for k, v in pairs(self.FRACO) do local x = managers.user:get_setting(k) a["u_" .. k] = x == nil and NADA or x managers.user:set_setting(k, v) end
	for k, v in pairs(self.FRACO_TELA) do a["r_" .. k] = RenderSettings[k] RenderSettings[k] = v end
	self.cfg.fraco_antes = json.encode(a)
	self:salva()
	aplica_tela()
	return true
end
function M:fraco_desliga()
	if self.cfg.fraco_antes == "" then return false end
	local ok, a = pcall(json.decode, self.cfg.fraco_antes)
	if ok and type(a) == "table" then
		for k in pairs(self.FRACO) do local x = a["u_" .. k] if x ~= nil and x ~= NADA then managers.user:set_setting(k, x) end end
		for k in pairs(self.FRACO_TELA) do local x = a["r_" .. k] if x ~= nil then RenderSettings[k] = x end end
	end
	self.cfg.fraco_antes = ""
	self:salva()
	aplica_tela()
	return true
end
