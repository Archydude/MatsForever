-- Mats Forever: materials & recipes browser window.
-- Lists every crafting material on the left and the recipes that use it on the right
-- (or all recipes when no material is selected), with live difficulty or item rarity colors.

local _, ns = ...

local Browser = {}
ns.Browser = Browser

local format = string.format

local WIDTH, HEIGHT = 920, 580
local SIDE = 12
local FILTERS_TOP = 30
local INSET_TOP = 62
local INSET_PAD = 8
local MATS_WIDTH = 260
local PANE_GAP = 14
local BANNER_HEIGHT = 50
local BANNER_GAP = 8
local SCROLLBAR_ROOM = 20
local HEADER_HEIGHT = 22
local ROW_HEIGHT = 24
local ICON_SIZE = 18
local SORT_ARROW_ATLAS = "auctionhouse-ui-sortarrow"
local SORT_ARROW_FILE = "Interface\\Buttons\\UI-SortArrow"
local SORT_ARROW_SIZE = 10
local ADDON_ICON = "Interface\\Icons\\INV_Fabric_Linen_01"
local FALLBACK_ICON = 134400
local COUNT_COLOR = "|cff66ccffx%d|r"
local MINE_COLOR = "|cff40ff40%s|r"
local OTHER_COLOR = "|cffffffff%s|r"
local PROF_ICON_FMT = "|T%d:14|t %s"
local KNOWN_TEX = "Interface\\RAIDFRAME\\ReadyCheck-Ready"

-- Warm crafted artisan palette
local GOLD_R, GOLD_G, GOLD_B = 0.66, 0.55, 0.32
local BRONZE_R, BRONZE_G, BRONZE_B, BRONZE_A = 0.16, 0.13, 0.08, 0.72
local BANNER_R, BANNER_G, BANNER_B, BANNER_A = 0.14, 0.11, 0.07, 0.85
local PANEL_R, PANEL_G, PANEL_B, PANEL_A = 0.04, 0.035, 0.03, 0.55
local QUALITY_RGB = {
	[0] = { 0.62, 0.62, 0.62 }, -- Poor
	[1] = { 0.85, 0.85, 0.85 }, -- Common (softened so white rims don't glare)
	[2] = { 0.12, 1.00, 0.00 }, -- Uncommon
	[3] = { 0.00, 0.44, 0.87 }, -- Rare
	[4] = { 0.64, 0.21, 0.93 }, -- Epic
	[5] = { 1.00, 0.50, 0.00 }, -- Legendary
	[6] = { 0.90, 0.80, 0.50 }, -- Artifact
	[7] = { 0.00, 0.80, 1.00 }, -- Heirloom
}

---------------------------------------------------------------------------
-- Data helpers (pure logic, also used by unit tests)
---------------------------------------------------------------------------

local cachedAllRecipes
local cachedRecipeMaterials

local function allRecipeList()
	if cachedAllRecipes then return cachedAllRecipes end
	local list = {}
	local seen = {}
	for itemID in pairs(ns.REAGENTS or {}) do
		local uses = ns.UsesOf(itemID)
		if uses then
			for _, use in ipairs(uses) do
				local prof = use.prof
				local bySpell = seen[prof]
				if not bySpell then
					bySpell = {}
					seen[prof] = bySpell
				end
				for _, recipe in ipairs(use.recipes) do
					local spell = recipe[1]
					if not bySpell[spell] then
						bySpell[spell] = true
						list[#list + 1] = { prof = prof, recipe = recipe }
					end
				end
			end
		end
	end
	cachedAllRecipes = list
	return list
end

local function recipeMaterialsIndex()
	if cachedRecipeMaterials then return cachedRecipeMaterials end
	local index = {}
	for itemID in pairs(ns.REAGENTS or {}) do
		local uses = ns.UsesOf(itemID)
		if uses then
			for _, use in ipairs(uses) do
				for _, recipe in ipairs(use.recipes) do
					local spell, count = recipe[1], recipe[2]
					local mats = index[spell]
					if not mats then
						mats = {}
						index[spell] = mats
					end
					if not mats[itemID] then
						mats[itemID] = count
					end
				end
			end
		end
	end
	cachedRecipeMaterials = index
	return index
end

-- Returns sorted materials { id, count, name, quality } required by `spellID`.
function Browser.MaterialsForRecipe(spellID)
	local byMat = recipeMaterialsIndex()[spellID]
	local list = {}
	if not byMat then return list end
	for matID, count in pairs(byMat) do
		local info = ns.MaterialInfo(matID)
		list[#list + 1] = {
			id = matID,
			count = count,
			name = info and info.name or ("Item " .. tostring(matID)),
			quality = info and info.quality or 0,
		}
	end
	table.sort(list, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		local na, nb = a.name:lower(), b.name:lower()
		if na ~= nb then return na < nb end
		return a.id < b.id
	end)
	return list
end

local function bagCounts()
	local counts = {}
	if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then
		return counts
	end
	local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
	for bag = 0, lastBag do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, slots do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID and info.stackCount then
				counts[info.itemID] = (counts[info.itemID] or 0) + info.stackCount
			end
		end
	end
	return counts
end

local function recipeCountForMaterial(itemID)
	local uses = ns.UsesOf(itemID)
	if not uses then return 0 end
	local total = 0
	for _, use in ipairs(uses) do
		total = total + #use.recipes
	end
	return total
end

-- Returns sorted materials matching `query` (substring or item ID) and optional `inBagsOnly`.
function Browser.FilterMaterials(query, inBagsOnly)
	local q = (query or ""):lower():match("^%s*(.-)%s*$")
	local bags = bagCounts()
	local results = {}
	for id in pairs(ns.REAGENTS or {}) do
		local bagCount = bags[id] or 0
		if not inBagsOnly or bagCount > 0 then
			local info = ns.MaterialInfo(id)
			local name = info and info.name or ("Item " .. tostring(id))
			if q == "" or name:lower():find(q, 1, true) or tostring(id) == q then
				results[#results + 1] = {
					id = id,
					name = name,
					quality = info and info.quality or 0,
					recipeCount = recipeCountForMaterial(id),
					bagCount = bagCount,
				}
			end
		end
	end
	table.sort(results, function(a, b)
		if a.recipeCount ~= b.recipeCount then return a.recipeCount > b.recipeCount end
		local na, nb = a.name:lower(), b.name:lower()
		if na ~= nb then return na < nb end
		return a.id < b.id
	end)
	return results
end

local function skillSortValue(recipe)
	local req = ns.RequiredSkill and ns.RequiredSkill(recipe) or recipe[3]
	if req > 0 then return req end
	if recipe[4] > 0 then return recipe[4] end
	if recipe[5] > 0 then return recipe[5] end
	return 0
end

local function buildRecipeRow(prof, recipe, count, skill, name, mine)
	return {
		spell = recipe[1],
		prof = prof,
		profName = ns.ProfessionName(prof) or "",
		recipe = recipe,
		name = name,
		count = count,
		skill = skill,
		skillSort = skillSortValue(recipe),
		mine = mine,
	}
end

-- Returns sorted recipe entries matching `opts`:
-- { matID, profID, query, onlyMine, hideGrey, sortKey, sortAsc }.
function Browser.FilterRecipes(opts)
	opts = opts or {}
	local matID = opts.matID
	local profID = opts.profID
	local q = (opts.query or ""):lower():match("^%s*(.-)%s*$")
	local onlyMine = opts.onlyMine
	local hideGrey = opts.hideGrey
	local sortKey = opts.sortKey or (matID and "skill" or "name")
	local sortAsc = opts.sortAsc
	if sortAsc == nil then sortAsc = true end

	local results = {}
	local function addCandidate(prof, recipe, count)
		if profID and prof ~= profID then return end
		local mine = ns.IsMyProfession(prof)
		if onlyMine and not mine then return end
		local skill = ns.MySkill(prof)
		if hideGrey and skill and skill > 0 and recipe[5] > 0 and skill >= recipe[5] then return end
		local name = ns.SpellName(recipe[1])
		if not name then return end
		if q ~= "" and not name:lower():find(q, 1, true) then return end
		results[#results + 1] = buildRecipeRow(prof, recipe, count, skill, name, mine)
	end

	if matID then
		local uses = ns.UsesOf(matID)
		if uses then
			for _, use in ipairs(uses) do
				for _, recipe in ipairs(use.recipes) do
					addCandidate(use.prof, recipe, recipe[2])
				end
			end
		end
	else
		for _, entry in ipairs(allRecipeList()) do
			addCandidate(entry.prof, entry.recipe, nil)
		end
	end

	table.sort(results, function(a, b)
		if sortKey == "prof" then
			local pa, pb = a.profName:lower(), b.profName:lower()
			if pa ~= pb then
				if sortAsc then return pa < pb else return pa > pb end
			end
		elseif sortKey == "count" then
			local ca, cb = a.count or 0, b.count or 0
			if ca ~= cb then
				if sortAsc then return ca < cb else return ca > cb end
			end
		elseif sortKey == "skill" then
			if a.skillSort ~= b.skillSort then
				if sortAsc then return a.skillSort < b.skillSort else return a.skillSort > b.skillSort end
			end
		elseif sortKey == "name" then
			local na, nb = a.name:lower(), b.name:lower()
			if na ~= nb then
				if sortAsc then return na < nb else return na > nb end
			end
		end
		if a.skillSort ~= b.skillSort then return a.skillSort < b.skillSort end
		local na, nb = a.name:lower(), b.name:lower()
		if na ~= nb then return na < nb end
		return a.spell < b.spell
	end)
	return results
end

---------------------------------------------------------------------------
-- Window state and helpers
---------------------------------------------------------------------------

local frame
local matSearchBox, recipeSearchBox, profDropdown
local inBagsCheck, mineCheck, hideGreyCheck
local matsHeader, clearMatBtn, matScrollBox, matEmpty
local banner, recScrollBox, recEmpty, footer
local headers = {}

local selectedMatID = nil
local selectedProfID = nil
local filterInBags = false
local filterMine = false
local filterHideGrey = false
local sortKey = "name"
local sortAsc = true

local function qualityRGB(quality)
	if quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] then
		local c = ITEM_QUALITY_COLORS[quality]
		if quality == 1 then return 0.85, 0.85, 0.85 end
		return c.r, c.g, c.b
	end
	local rgb = quality and QUALITY_RGB[quality]
	if rgb then return rgb[1], rgb[2], rgb[3] end
	return 0.42, 0.36, 0.26
end

local function createIconRim(parent, icon, pad)
	local rim = parent:CreateTexture(nil, "ARTWORK", nil, -1)
	rim:SetPoint("TOPLEFT", icon, "TOPLEFT", -pad, pad)
	rim:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", pad, -pad)
	rim:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.8)
	return rim
end

local function addBoxBorder(box, r, g, b, a)
	local edges = {
		{ "TOPLEFT", "TOPRIGHT", "height" },
		{ "BOTTOMLEFT", "BOTTOMRIGHT", "height" },
		{ "TOPLEFT", "BOTTOMLEFT", "width" },
		{ "TOPRIGHT", "BOTTOMRIGHT", "width" },
	}
	for _, e in ipairs(edges) do
		local line = box:CreateTexture(nil, "BORDER")
		line:SetPoint(e[1], box, e[1])
		line:SetPoint(e[2], box, e[2])
		if e[3] == "height" then line:SetHeight(1) else line:SetWidth(1) end
		line:SetColorTexture(r, g, b, a)
	end
end

local function totalMaterialCount()
	local n = 0
	for _ in pairs(ns.REAGENTS or {}) do n = n + 1 end
	return n
end

local function itemIcon(itemID)
	if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(itemID) end
	if GetItemIcon then return GetItemIcon(itemID) end
end

local function insertChatLink(link)
	if not link then return end
	if ChatFrameUtil and ChatFrameUtil.InsertLink then
		ChatFrameUtil.InsertLink(link)
	elseif ChatEdit_InsertLink then
		ChatEdit_InsertLink(link)
	end
end

local function recipeLink(row)
	local made = row.recipe[6]
	if made and made > 0 then
		local link = (C_Item and C_Item.GetItemLinkByID and C_Item.GetItemLinkByID(made))
			or (GetItemInfo and select(2, GetItemInfo(made)))
		if link then return link end
	end
	if C_Spell and C_Spell.GetSpellLink then return C_Spell.GetSpellLink(row.spell) end
	if _G.GetSpellLink then return _G.GetSpellLink(row.spell) end
end

---------------------------------------------------------------------------
-- Rendering
---------------------------------------------------------------------------

local function activeColumns()
	local cols = {
		{ key = "name", label = "Recipe", left = true },
		{ key = "prof", label = "Profession", width = 128, left = true },
	}
	if selectedMatID then
		cols[#cols + 1] = { key = "count", label = "Uses", width = 52, left = false }
	end
	cols[#cols + 1] = { key = "skill", label = "Skill", width = 108, left = false }
	return cols
end

local function columnPlaces(totalWidth, cols)
	local fixed = 0
	for i = 2, #cols do fixed = fixed + cols[i].width + 8 end
	local nameWidth = math.max(120, totalWidth - fixed)
	local places = {}
	local x = 0
	for i, col in ipairs(cols) do
		local w = i == 1 and nameWidth or col.width
		places[i] = { x = x, width = w }
		x = x + w + 8
	end
	return places
end

local function renderHeaders()
	local cols = activeColumns()
	local places = columnPlaces(recScrollBox:GetWidth(), cols)
	for _, h in ipairs(headers) do h:Hide() end
	for i, col in ipairs(cols) do
		local h = headers[i]
		if not h then
			h = CreateFrame("Button", nil, frame)
			h.text = h:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			h.text:SetAllPoints()
			h.arrow = h:CreateTexture(nil, "OVERLAY")
			h.arrow:SetSize(SORT_ARROW_SIZE, SORT_ARROW_SIZE)
			if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(SORT_ARROW_ATLAS) then
				h.arrow:SetAtlas(SORT_ARROW_ATLAS)
			else
				h.arrow:SetTexture(SORT_ARROW_FILE)
			end
			h:SetScript("OnClick", function(self)
				if not self.colKey then return end
				if sortKey == self.colKey then
					sortAsc = not sortAsc
				else
					sortKey = self.colKey
					sortAsc = self.colKey ~= "count"
				end
				Browser.Refresh()
			end)
			headers[i] = h
		end
		h.colKey = col.key
		h:ClearAllPoints()
		h:SetPoint("BOTTOMLEFT", recScrollBox, "TOPLEFT", places[i].x, 0)
		h:SetSize(places[i].width, HEADER_HEIGHT)
		h.text:SetJustifyH(col.left and "LEFT" or "RIGHT")
		local isSorted = sortKey == col.key
		h.text:SetText(isSorted and ("|cffffd100" .. col.label .. "|r") or col.label)
		h.arrow:SetShown(isSorted)
		if isSorted then
			if sortAsc then h.arrow:SetTexCoord(0, 1, 1, 0) else h.arrow:SetTexCoord(0, 1, 0, 1) end
			h.arrow:ClearAllPoints()
			local textWidth = h.text:GetStringWidth()
			if col.left then
				h.arrow:SetPoint("LEFT", h, "LEFT", textWidth + 3, 0)
			else
				h.arrow:SetPoint("RIGHT", h, "RIGHT", -textWidth - 3, 0)
			end
		end
		h:Show()
	end
end

local function renderMaterials()
	local mats = Browser.FilterMaterials(matSearchBox:GetText(), filterInBags)
	matsHeader:SetText(format("Materials (%d)", #mats))
	clearMatBtn:SetEnabled(selectedMatID ~= nil)
	matEmpty:SetShown(#mats == 0)
	matScrollBox:SetDataProvider(CreateDataProvider(mats), ScrollBoxConstants.RetainScrollPosition)
end

local function renderBanner(shownCount)
	if selectedMatID then
		local info = ns.MaterialInfo(selectedMatID)
		banner.icon:SetTexture(itemIcon(selectedMatID) or FALLBACK_ICON)
		local r, g, b = qualityRGB(info.quality)
		banner.rim:SetColorTexture(r, g, b, 1)
		local qColor = ns.QualityColor(info.quality)
		banner.title:SetText(qColor and qColor:format(info.name) or info.name)

		local uses = ns.UsesOf(selectedMatID) or {}
		local totalRecipes = recipeCountForMaterial(selectedMatID)
		local parts = {
			format("%d %s", #uses, #uses == 1 and "profession" or "professions"),
			shownCount == totalRecipes
				and format("%d %s", totalRecipes, totalRecipes == 1 and "recipe" or "recipes")
				or format("%d of %d recipes", shownCount, totalRecipes),
		}
		local carried = bagCounts()[selectedMatID] or 0
		if carried > 0 then
			parts[#parts + 1] = format("|cff40ff40%d in bags|r", carried)
		end
		banner.sub:SetText(table.concat(parts, "  •  "))
		banner.showAllBtn:Show()
	else
		banner.icon:SetTexture(ADDON_ICON)
		banner.rim:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.9)
		banner.title:SetText("|cffffd100All Recipes|r")
		banner.sub:SetText(format("|cffc8bfb0%d materials  •  Pick one on the left to see every recipe that uses it|r",
			totalMaterialCount()))
		banner.showAllBtn:Hide()
	end
end

local function renderRecipes()
	if not selectedMatID and sortKey == "count" then
		sortKey = "name"
		sortAsc = true
	end
	renderHeaders()
	local recipes = Browser.FilterRecipes({
		matID = selectedMatID,
		profID = selectedProfID,
		query = recipeSearchBox:GetText(),
		onlyMine = filterMine,
		hideGrey = filterHideGrey,
		sortKey = sortKey,
		sortAsc = sortAsc,
	})
	for i, row in ipairs(recipes) do row.stripe = (i % 2 == 0) end
	renderBanner(#recipes)
	recEmpty:SetShown(#recipes == 0)
	recScrollBox:SetDataProvider(CreateDataProvider(recipes))
	if selectedMatID then
		local info = ns.MaterialInfo(selectedMatID)
		footer:SetText(format("Showing %d %s for %s", #recipes, #recipes == 1 and "recipe" or "recipes", info.name))
	else
		footer:SetText(format("Showing %d %s across all materials", #recipes, #recipes == 1 and "recipe" or "recipes"))
	end
end

function Browser.Refresh()
	if not (frame and frame:IsShown()) then return end
	renderMaterials()
	renderRecipes()
end

---------------------------------------------------------------------------
-- Row initializers and tooltips
---------------------------------------------------------------------------

local function showMaterialTooltip(button)
	if not button.row then return end
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip:SetItemByID(button.row.id)
	GameTooltip:Show()
end

local function drawMaterialRow(button, row)
	if not button.initialized then
		button.initialized = true
		local highlight = button:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints()
		highlight:SetColorTexture(1, 0.85, 0.35, 0.10)

		button.selected = button:CreateTexture(nil, "BACKGROUND")
		button.selected:SetAllPoints()
		button.selected:SetColorTexture(0.85, 0.65, 0.18, 0.22)

		button.selectedBar = button:CreateTexture(nil, "OVERLAY")
		button.selectedBar:SetWidth(3)
		button.selectedBar:SetPoint("TOPLEFT", 0, -1)
		button.selectedBar:SetPoint("BOTTOMLEFT", 0, 1)
		button.selectedBar:SetColorTexture(1, 0.82, 0, 0.9)

		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetSize(ICON_SIZE, ICON_SIZE)
		button.icon:SetPoint("LEFT", 6, 0)
		button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		button.rim = createIconRim(button, button.icon, 1)

		button.count = button:CreateFontString(nil, "OVERLAY", "GameFontDisable")
		button.count:SetPoint("RIGHT", -4, 0)
		button.count:SetJustifyH("RIGHT")

		button.name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		button.name:SetPoint("LEFT", button.icon, "RIGHT", 7, 0)
		button.name:SetPoint("RIGHT", button.count, "LEFT", -6, 0)
		button.name:SetJustifyH("LEFT")
		button.name:SetWordWrap(false)

		button:SetScript("OnEnter", showMaterialTooltip)
		button:SetScript("OnLeave", GameTooltip_Hide)
		button:SetScript("OnClick", function(self)
			if not self.row then return end
			if IsShiftKeyDown() then
				local link = (C_Item and C_Item.GetItemLinkByID and C_Item.GetItemLinkByID(self.row.id))
					or (GetItemInfo and select(2, GetItemInfo(self.row.id)))
				if link then
					insertChatLink(link)
					return
				end
			end
			if selectedMatID == self.row.id then
				selectedMatID = nil
				if sortKey == "count" then sortKey = "name"; sortAsc = true end
			else
				selectedMatID = self.row.id
				sortKey = "skill"
				sortAsc = true
			end
			Browser.Refresh()
		end)
	end
	button.row = row
	local isSelected = selectedMatID == row.id
	button.selected:SetShown(isSelected)
	button.selectedBar:SetShown(isSelected)
	button.icon:SetTexture(itemIcon(row.id) or FALLBACK_ICON)
	local r, g, b = qualityRGB(row.quality)
	button.rim:SetColorTexture(r, g, b, 0.9)
	local qColor = ns.QualityColor(row.quality)
	button.name:SetText(qColor and qColor:format(row.name) or row.name)
	if row.bagCount > 0 then
		button.count:SetText(format("|cff40ff40[%d]|r %d", row.bagCount, row.recipeCount))
	else
		button.count:SetText(tostring(row.recipeCount))
	end
end

local function showRecipeTooltip(button)
	if not button.row then return end
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	local made = button.row.recipe[6]
	if made and made > 0 then
		GameTooltip:SetItemByID(made)
	else
		GameTooltip:SetSpellByID(button.row.spell)
	end
	local mats = Browser.MaterialsForRecipe(button.row.spell)
	if #mats > 0 then
		local bags = bagCounts()
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Materials:", 1, 0.82, 0)
		for _, mat in ipairs(mats) do
			local icon = itemIcon(mat.id) or FALLBACK_ICON
			local qColor = ns.QualityColor(mat.quality)
			local name = qColor and qColor:format(mat.name) or mat.name
			local left = format("|T%d:14|t %s", icon, name)
			local right = COUNT_COLOR:format(mat.count)
			local carried = bags[mat.id] or 0
			if carried > 0 then
				local bagColor = carried >= mat.count and "|cff40ff40(%d)|r" or "|cffaaaaaa(%d)|r"
				right = right .. " " .. format(bagColor, carried)
			end
			GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
		end
	end
	GameTooltip:Show()
end

local function drawRecipeRow(button, row)
	if not button.initialized then
		button.initialized = true
		button.cells = {}
		local highlight = button:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints()
		highlight:SetColorTexture(1, 0.85, 0.35, 0.10)

		button.stripe = button:CreateTexture(nil, "BACKGROUND")
		button.stripe:SetAllPoints()
		button.stripe:SetColorTexture(1, 0.96, 0.86, 0.03)

		button.known = button:CreateTexture(nil, "ARTWORK")
		button.known:SetSize(14, 14)
		button.known:SetPoint("LEFT", 2, 0)
		button.known:SetTexture(KNOWN_TEX)

		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetSize(ICON_SIZE, ICON_SIZE)
		button.icon:SetPoint("LEFT", 18, 0)
		button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		button.rim = createIconRim(button, button.icon, 1)

		button:SetScript("OnEnter", showRecipeTooltip)
		button:SetScript("OnLeave", GameTooltip_Hide)
		button:SetScript("OnClick", function(self)
			if self.row and IsShiftKeyDown() then
				insertChatLink(recipeLink(self.row))
			end
		end)
	end
	button.row = row
	button.stripe:SetShown(row.stripe == true)
	button.known:SetShown(row.mine and ns.IsKnown(row.spell))
	button.icon:SetTexture(ns.RecipeIcon(row.recipe) or FALLBACK_ICON)
	local made = row.recipe[6]
	if made and made > 0 then
		local q = row.recipe[7]
		if q == nil and C_Item and C_Item.GetItemQualityByID then q = C_Item.GetItemQualityByID(made) end
		local r, g, b = qualityRGB(q)
		button.rim:SetColorTexture(r, g, b, 0.9)
	else
		button.rim:SetColorTexture(0.35, 0.30, 0.22, 0.7)
	end

	local cols = activeColumns()
	local places = columnPlaces(recScrollBox:GetWidth(), cols)
	for i, cell in ipairs(button.cells) do cell:SetShown(i <= #cols) end

	local nameColor = ns.RecipeNameColor(row.recipe, row.skill)
	local profIcon = ns.PROFESSION_ICONS and ns.PROFESSION_ICONS[row.prof]
	local profText = (row.mine and MINE_COLOR or OTHER_COLOR):format(row.profName)
	if profIcon then profText = format(PROF_ICON_FMT, profIcon, profText) end

	local values = {
		name = nameColor and nameColor:format(row.name) or row.name,
		prof = profText,
		count = row.count and COUNT_COLOR:format(row.count) or "",
		skill = ns.SkillLevels(row.recipe),
	}

	for i, col in ipairs(cols) do
		local cell = button.cells[i]
		if not cell then
			cell = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			cell:SetWordWrap(false)
			button.cells[i] = cell
		end
		cell:Show()
		cell:ClearAllPoints()
		local leftPad = i == 1 and 40 or 0
		cell:SetPoint("LEFT", button, "LEFT", places[i].x + leftPad, 0)
		cell:SetWidth(math.max(20, places[i].width - leftPad))
		cell:SetJustifyH(col.left and "LEFT" or "RIGHT")
		cell:SetText(values[col.key] or "")
	end
end

---------------------------------------------------------------------------
-- Window construction
---------------------------------------------------------------------------

local function createSearchBox(width, placeholder, onChanged)
	local box = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
	box:SetSize(width, 20)
	box:SetAutoFocus(false)
	box:SetFontObject("GameFontHighlight")
	if box.Instructions then
		box.Instructions:SetFontObject("GameFontDisable")
		box.Instructions:SetText(placeholder)
	end
	box:HookScript("OnTextChanged", onChanged)
	return box
end

local function createCheck(labelText, tooltipTitle, tooltipBody, onClick)
	local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	check.label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	check.label:SetPoint("LEFT", check, "RIGHT", 2, 0)
	check.label:SetText(labelText)
	check:SetHitRectInsets(0, -(check.label:GetStringWidth() + 6), 0, 0)
	check:SetScript("OnClick", onClick)
	check:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(tooltipTitle)
		GameTooltip:AddLine(tooltipBody, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	check:SetScript("OnLeave", GameTooltip_Hide)
	return check
end

local function professionMenu(_, root)
	root:CreateRadio("All professions", function() return selectedProfID == nil end, function()
		selectedProfID = nil
		Browser.Refresh()
	end)
	local list = {}
	for id in pairs(ns.PROFESSIONS or {}) do
		list[#list + 1] = { id = id, name = ns.ProfessionName(id) or tostring(id), mine = ns.IsMyProfession(id) }
	end
	table.sort(list, function(a, b)
		if a.mine ~= b.mine then return a.mine end
		return a.name < b.name
	end)
	for _, entry in ipairs(list) do
		local label = entry.mine and MINE_COLOR:format(entry.name) or entry.name
		root:CreateRadio(label, function() return selectedProfID == entry.id end, function()
			selectedProfID = entry.id
			Browser.Refresh()
		end)
	end
end

local function onInsertLink(link)
	if not (matSearchBox and matSearchBox:HasFocus() and link) then return end
	local name = link:match("|h%[(.-)%]|h") or link
	matSearchBox:SetText(name)
end

local function clearSelectedMaterial()
	selectedMatID = nil
	if sortKey == "count" then
		sortKey = "name"
		sortAsc = true
	end
	Browser.Refresh()
end

local function createFilterBar()
	matSearchBox = createSearchBox(190, "Search materials...", renderMaterials)
	matSearchBox:SetPoint("TOPLEFT", SIDE + 54, -(FILTERS_TOP + 2))

	inBagsCheck = createCheck("In bags", "In bags",
		"Show only crafting materials currently in your bags.",
		function(self)
			filterInBags = self:GetChecked()
			renderMaterials()
		end)
	inBagsCheck:SetPoint("LEFT", matSearchBox, "RIGHT", 6, 0)

	recipeSearchBox = createSearchBox(165, "Filter recipes...", renderRecipes)
	recipeSearchBox:SetPoint("LEFT", inBagsCheck.label, "RIGHT", 14, 0)

	profDropdown = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
	profDropdown:SetWidth(145)
	profDropdown:SetPoint("LEFT", recipeSearchBox, "RIGHT", 8, 0)
	profDropdown:SetupMenu(professionMenu)

	mineCheck = createCheck("Mine", "Only my professions",
		"Show only recipes for this character's professions.",
		function(self)
			filterMine = self:GetChecked()
			renderRecipes()
		end)
	mineCheck:SetPoint("LEFT", profDropdown, "RIGHT", 8, 0)

	hideGreyCheck = createCheck("Hide grey", "Hide grey recipes",
		"Leave out recipes that no longer give you skill-ups.",
		function(self)
			filterHideGrey = self:GetChecked()
			renderRecipes()
		end)
	hideGreyCheck:SetPoint("LEFT", mineCheck.label, "RIGHT", 10, 0)
end

local function createMaterialsPane()
	local leftPanelBg = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	leftPanelBg:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", INSET_PAD, -INSET_PAD)
	leftPanelBg:SetPoint("BOTTOMLEFT", frame.Inset, "BOTTOMLEFT", INSET_PAD, INSET_PAD)
	leftPanelBg:SetWidth(MATS_WIDTH)
	leftPanelBg:SetColorTexture(PANEL_R, PANEL_G, PANEL_B, PANEL_A)

	local matsHeaderBar = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
	matsHeaderBar:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", INSET_PAD, -INSET_PAD)
	matsHeaderBar:SetSize(MATS_WIDTH, HEADER_HEIGHT)
	matsHeaderBar:SetColorTexture(BRONZE_R, BRONZE_G, BRONZE_B, BRONZE_A)

	local matsHeaderRule = frame:CreateTexture(nil, "ARTWORK")
	matsHeaderRule:SetPoint("TOPLEFT", matsHeaderBar, "BOTTOMLEFT", 0, 0)
	matsHeaderRule:SetPoint("TOPRIGHT", matsHeaderBar, "BOTTOMRIGHT", 0, 0)
	matsHeaderRule:SetHeight(1)
	matsHeaderRule:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.45)

	matsHeader = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	matsHeader:SetPoint("LEFT", matsHeaderBar, "LEFT", 6, 0)

	clearMatBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	clearMatBtn:SetSize(44, 18)
	clearMatBtn:SetPoint("RIGHT", matsHeaderBar, "RIGHT", -4, 0)
	clearMatBtn:SetText("All")
	clearMatBtn:SetScript("OnClick", clearSelectedMaterial)

	matScrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
	matScrollBox:SetPoint("TOPLEFT", matsHeaderBar, "BOTTOMLEFT", 0, -2)
	matScrollBox:SetPoint("BOTTOMLEFT", frame.Inset, "BOTTOMLEFT", INSET_PAD, INSET_PAD)
	matScrollBox:SetWidth(MATS_WIDTH - SCROLLBAR_ROOM)

	local matScrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
	matScrollBar:SetPoint("TOPLEFT", matScrollBox, "TOPRIGHT", 6, 0)
	matScrollBar:SetPoint("BOTTOMLEFT", matScrollBox, "BOTTOMRIGHT", 6, 0)

	local matView = CreateScrollBoxListLinearView()
	matView:SetElementExtent(ROW_HEIGHT)
	matView:SetElementInitializer("Button", drawMaterialRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(matScrollBox, matScrollBar, matView)

	matEmpty = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	matEmpty:SetPoint("CENTER", matScrollBox, "CENTER")
	matEmpty:SetWidth(MATS_WIDTH - 40)
	matEmpty:SetText("No matching materials.")

	local divider = frame:CreateTexture(nil, "ARTWORK")
	divider:SetWidth(1)
	divider:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", INSET_PAD + MATS_WIDTH + PANE_GAP / 2, -INSET_PAD)
	divider:SetPoint("BOTTOMLEFT", frame.Inset, "BOTTOMLEFT", INSET_PAD + MATS_WIDTH + PANE_GAP / 2, INSET_PAD)
	divider:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.40)
end

local function createRecipesPane()
	banner = CreateFrame("Frame", nil, frame)
	banner:SetHeight(BANNER_HEIGHT)
	banner:SetPoint("TOPLEFT", frame.Inset, "TOPLEFT", INSET_PAD + MATS_WIDTH + PANE_GAP, -INSET_PAD)
	banner:SetPoint("TOPRIGHT", frame.Inset, "TOPRIGHT", -INSET_PAD, -INSET_PAD)

	local bannerBg = banner:CreateTexture(nil, "BACKGROUND")
	bannerBg:SetAllPoints()
	bannerBg:SetColorTexture(BANNER_R, BANNER_G, BANNER_B, BANNER_A)
	addBoxBorder(banner, GOLD_R, GOLD_G, GOLD_B, 0.50)

	banner.icon = banner:CreateTexture(nil, "ARTWORK")
	banner.icon:SetSize(34, 34)
	banner.icon:SetPoint("LEFT", 10, 0)
	banner.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	banner.rim = createIconRim(banner, banner.icon, 2)

	banner.showAllBtn = CreateFrame("Button", nil, banner, "UIPanelButtonTemplate")
	banner.showAllBtn:SetSize(76, 22)
	banner.showAllBtn:SetPoint("RIGHT", -10, 0)
	banner.showAllBtn:SetText("Show all")
	banner.showAllBtn:SetScript("OnClick", clearSelectedMaterial)

	banner.title = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	banner.title:SetPoint("TOPLEFT", banner.icon, "TOPRIGHT", 10, -1)
	banner.title:SetPoint("RIGHT", banner.showAllBtn, "LEFT", -8, 0)
	banner.title:SetJustifyH("LEFT")
	banner.title:SetWordWrap(false)

	banner.sub = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	banner.sub:SetPoint("TOPLEFT", banner.title, "BOTTOMLEFT", 0, -3)
	banner.sub:SetPoint("RIGHT", banner.showAllBtn, "LEFT", -8, 0)
	banner.sub:SetJustifyH("LEFT")
	banner.sub:SetWordWrap(false)

	recScrollBox = CreateFrame("Frame", nil, frame, "WowScrollBoxList")
	recScrollBox:SetPoint("TOPLEFT", banner, "BOTTOMLEFT", 0, -(BANNER_GAP + HEADER_HEIGHT))
	recScrollBox:SetPoint("BOTTOMRIGHT", frame.Inset, "BOTTOMRIGHT", -SCROLLBAR_ROOM, INSET_PAD)

	local recScrollBar = CreateFrame("EventFrame", nil, frame, "MinimalScrollBar")
	recScrollBar:SetPoint("TOPLEFT", recScrollBox, "TOPRIGHT", 6, 0)
	recScrollBar:SetPoint("BOTTOMLEFT", recScrollBox, "BOTTOMRIGHT", 6, 0)

	local recView = CreateScrollBoxListLinearView()
	recView:SetElementExtent(ROW_HEIGHT)
	recView:SetElementInitializer("Button", drawRecipeRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(recScrollBox, recScrollBar, recView)

	local headerBar = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	headerBar:SetPoint("BOTTOMLEFT", recScrollBox, "TOPLEFT", 0, 0)
	headerBar:SetPoint("BOTTOMRIGHT", recScrollBox, "TOPRIGHT", 0, 0)
	headerBar:SetHeight(HEADER_HEIGHT)
	headerBar:SetColorTexture(BRONZE_R, BRONZE_G, BRONZE_B, BRONZE_A)

	local headerRule = frame:CreateTexture(nil, "ARTWORK")
	headerRule:SetPoint("TOPLEFT", headerBar, "BOTTOMLEFT", 0, 0)
	headerRule:SetPoint("TOPRIGHT", headerBar, "BOTTOMRIGHT", 0, 0)
	headerRule:SetHeight(1)
	headerRule:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.45)

	recEmpty = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	recEmpty:SetPoint("CENTER", recScrollBox, "CENTER")
	recEmpty:SetWidth(360)
	recEmpty:SetText("No recipes match your filters.")
end

local function createFooter()
	local footerRule = frame:CreateTexture(nil, "ARTWORK")
	footerRule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", SIDE - 4, 30)
	footerRule:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(SIDE - 4), 30)
	footerRule:SetHeight(1)
	footerRule:SetColorTexture(GOLD_R, GOLD_G, GOLD_B, 0.35)

	footer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	footer:SetPoint("BOTTOMLEFT", SIDE + 4, 10)
end

local function create()
	frame = CreateFrame("Frame", "MatsForeverBrowser", UIParent, "ButtonFrameTemplate")
	if frame.SetPortraitToAsset then
		frame:SetPortraitToAsset(ADDON_ICON)
	elseif _G.SetPortraitToTexture and frame.PortraitContainer and frame.PortraitContainer.portrait then
		_G.SetPortraitToTexture(frame.PortraitContainer.portrait, ADDON_ICON)
	end
	frame:SetTitle("Mats Forever")
	frame:SetSize(WIDTH, HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
	frame:Hide()
	tinsert(UISpecialFrames, "MatsForeverBrowser")

	frame.Inset:ClearAllPoints()
	frame.Inset:SetPoint("TOPLEFT", SIDE - 4, -INSET_TOP)
	frame.Inset:SetPoint("BOTTOMRIGHT", -(SIDE - 4), 32)

	createFilterBar()
	createMaterialsPane()
	createRecipesPane()
	createFooter()

	local optionsBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
	optionsBtn:SetSize(80, 22)
	optionsBtn:SetPoint("BOTTOMRIGHT", -SIDE, 5)
	optionsBtn:SetText("Options")
	optionsBtn:SetScript("OnClick", ns.OpenOptions)

	local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisable")
	hint:SetPoint("RIGHT", optionsBtn, "LEFT", -12, 0)
	hint:SetText("Click a material to filter  •  Shift-click to link")

	if ChatFrameUtil and ChatFrameUtil.InsertLink then
		hooksecurefunc(ChatFrameUtil, "InsertLink", onInsertLink)
	elseif ChatEdit_InsertLink then
		hooksecurefunc("ChatEdit_InsertLink", onInsertLink)
	end

	frame:RegisterEvent("BAG_UPDATE_DELAYED")
	frame:RegisterEvent("SKILL_LINES_CHANGED")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	frame:SetScript("OnEvent", function()
		if frame:IsShown() then Browser.Refresh() end
	end)
end

function Browser.Open()
	if not frame then create() end
	frame:Show()
	Browser.Refresh()
end

function Browser.Toggle()
	if frame and frame:IsShown() then
		frame:Hide()
	else
		Browser.Open()
	end
end

function Browser.Search(text)
	Browser.Open()
	matSearchBox:SetText(text or "")
	local mats = Browser.FilterMaterials(text, filterInBags)
	if #mats == 1 then
		selectedMatID = mats[1].id
		sortKey = "skill"
		sortAsc = true
	else
		selectedMatID = nil
		if sortKey == "count" then sortKey = "name"; sortAsc = true end
	end
	Browser.Refresh()
end
