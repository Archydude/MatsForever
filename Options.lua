-- Mats Forever: options
-- Esc > Options > AddOns > Mats Forever.

local _, ns = ...

local category

-- The game doesn't let addons open its settings during combat, so a request then waits for the fight to end.
local openAfterCombat = false
local combatWatch = CreateFrame("Frame")
combatWatch:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	openAfterCombat = false
	ns.OpenOptions()
end)

function ns.OpenOptions()
	if not category then return end
	if InCombatLockdown() then
		if not openAfterCombat then
			openAfterCombat = true
			combatWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
			print("|cffffd100Mats Forever:|r the options open when you leave combat.")
		end
		return
	end
	Settings.OpenToCategory(category:GetID())
end

function ns.CreateOptions()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory("Mats Forever")
	local VarType = Settings.VarType or { Boolean = "boolean", String = "string" }

	-- Like Settings.CreateCheckbox / CreateDropdown, but on our own row templates (see Options.xml).
	-- On Blizzard's templates, a row that drew one of our settings is later reused for Blizzard's
	-- own, which then can't call protected functions (ADDON_ACTION_FORBIDDEN on IsUserOAuthed).
	local function setting(key, varType, name)
		return Settings.RegisterAddOnSetting(category, "MATSFOREVER_" .. key:upper(), key, ns.db,
			varType, name, ns.DEFAULTS[key])
	end

	local function checkbox(key, name, tooltip, onChanged)
		local s = setting(key, VarType.Boolean, name)
		if onChanged then s:SetValueChangedCallback(onChanged) end
		layout:AddInitializer(Settings.CreateControlInitializer("MatsForeverSettingsCheckboxTemplate",
			s, nil, tooltip))
	end

	local function dropdown(key, name, choices, tooltip, onChanged)
		local function getOptions()
			local container = Settings.CreateControlTextContainer()
			for _, choice in ipairs(choices) do container:Add(choice[1], choice[2]) end
			return container:GetData()
		end
		local s = setting(key, VarType.String, name)
		if onChanged then s:SetValueChangedCallback(onChanged) end
		layout:AddInitializer(Settings.CreateControlInitializer("MatsForeverSettingsDropdownTemplate",
			s, getOptions, tooltip))
	end

	checkbox("tooltip", "Show on tooltips",
		"Show which professions use a crafting material, and in how many recipes, on its tooltip.")
	checkbox("recipeList", "Hold Shift for recipes",
		"While you hold Shift, the tooltip lists each profession's recipes and how many of the material they take.")
	checkbox("onlyMine", "Only my professions",
		"Leave out professions this character doesn't have. Materials no profession of yours uses get no line.")
	checkbox("minimap", "Show minimap button",
		"Show the Mats Forever button on your minimap. You can also toggle it with /mf minimap.",
		function()
			if ns.MinimapButton and ns.MinimapButton.Refresh then ns.MinimapButton.Refresh() end
		end)
	dropdown("recipeColor", "Recipe name color", {
		{ "difficulty", "Skill-up difficulty" },
		{ "rarity", "Item rarity" },
	}, "How to color recipe names in the Shift list. Skill-up difficulty colors your own professions' recipes orange, yellow, green or grey by your current skill. Item rarity colors each recipe by the quality of the item it makes.",
		function()
			if ns.Browser and ns.Browser.Refresh then ns.Browser.Refresh() end
		end)

	Settings.RegisterAddOnCategory(category)
end
