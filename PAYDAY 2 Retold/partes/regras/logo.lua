-- "RETOLD" na tela inicial, embaixo do logo do jogo e com a mesma tinta. E uma segunda placa no cenario: aparece e some junto com a original.
local A = ModPath .. "arte/"
local U, ESC = "units/retold/logo", 0.415
local LISTA = { { "texture", U .. "_df", "logo_df.dds" }, { "material_config", U, "logo.material_config" }, { "model", U, "logo.model" }, { "object", U, "logo.object" }, { "unit", U, "logo.unit" } }
if not MenuSceneManager then return end

local function junto(self)
	if alive(self.ret_logo) and alive(self._menu_logo) then self.ret_logo:set_visible(self._menu_logo:visible()) end
end
Hooks:PostHook(MenuSceneManager, "_setup_bg", "Retold_logo", function(self)
	local ok, e = pcall(function()
		for _, x in ipairs(LISTA) do if not io.file_is_readable(A .. x[3]) then error("falta " .. x[3]) end end
		for _, x in ipairs(LISTA) do
			local t, n = Idstring(x[1]), Idstring(x[2])
			if not DB:has(t, n) then
				if blt and blt.ignoretweak then blt.ignoretweak(n, t) end
				BLT.AssetManager:CreateEntry(n, t, A .. x[3])
			end
		end
		local d, pac, falta = managers.dyn_resource, DynamicResourceManager.DYN_RESOURCES_PACKAGE, 2
		local function chegou(certo)
			falta = falta - 1
			if falta > 0 or certo == false or not alive(self._menu_logo) or alive(self.ret_logo) then return end
			-- a engine nunca termina uma unidade de mod em segundo plano (e o jogo nao fecharia): vai na hora, com textura e material ja na memoria
			if not d:has_resource(Idstring("unit"), Idstring(U), pac) then d:load(Idstring("unit"), Idstring(U), pac, false) end
			-- encostado a direita do "2" e logo abaixo dele
			self.ret_logo = World:spawn_unit(Idstring(U), self._menu_logo:position() + Vector3(134.3 * (1 - ESC), 0, -27.8), self._menu_logo:rotation())
			junto(self)
		end
		d:load(Idstring("texture"), Idstring(U .. "_df"), pac, chegou)
		d:load(Idstring("material_config"), Idstring(U), pac, chegou)
	end)
	if not ok then log("[Retold] logo: " .. tostring(e)) end
end)
Hooks:PostHook(MenuSceneManager, "set_scene_template", "Retold_logo_junto", junto)
