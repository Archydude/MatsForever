-- Mats Forever: minimap button (LibDBIcon, so minimap button collectors pick
-- it up) and addon compartment entry. Left-click opens the materials & recipes
-- browser; right-click opens options.

local _, ns = ...

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local NAME = "MatsForever"
local ICON = "Interface\\Icons\\INV_Fabric_Linen_01"
local START_POSITION = 325 -- unique start angle away from other addons' buttons

local LDBIcon = LibStub("LibDBIcon-1.0")
local registered = false

local function fillTooltip(tooltip)
	tooltip:SetText("Mats Forever")
	tooltip:AddLine("Browse all crafting materials and recipes", 1, 1, 1)
	tooltip:AddLine(" ")
	tooltip:AddLine("Left-click to browse recipes, right-click for options", 0.6, 0.6, 0.6)
end

local function onClick(mouseButton)
	if mouseButton == "RightButton" then
		ns.OpenOptions()
	elseif ns.Browser and ns.Browser.Toggle then
		ns.Browser.Toggle()
	else
		ns.OpenOptions()
	end
end

function MinimapButton.Create()
	if registered then return end
	registered = true
	ns.db.minimapIcon = ns.db.minimapIcon or { minimapPos = START_POSITION }
	ns.db.minimapIcon.hide = not ns.db.minimap
	local launcher = LibStub("LibDataBroker-1.1"):NewDataObject(NAME, {
		type = "launcher",
		label = "Mats Forever",
		icon = ICON,
		OnClick = function(_, mouseButton) onClick(mouseButton) end,
		OnTooltipShow = fillTooltip,
	})
	LDBIcon:Register(NAME, launcher, ns.db.minimapIcon)
end

function MinimapButton.Refresh()
	if not registered then return end
	if ns.db.minimap then LDBIcon:Show(NAME) else LDBIcon:Hide(NAME) end
end

-- /mf minimap: hides or shows the button.
function MinimapButton.Toggle()
	ns.db.minimap = not ns.db.minimap
	MinimapButton.Refresh()
	print("|cffffd100Mats Forever:|r minimap button " ..
		(ns.db.minimap and "shown" or "hidden. Type |cffffff00/mf minimap|r to bring it back") .. ".")
end

-- Addon compartment (the addon menu on the minimap), named in the .toc.
function MatsForever_OnAddonCompartmentClick(_, mouseButton)
	onClick(mouseButton)
end

function MatsForever_OnAddonCompartmentEnter(_, menuButton)
	GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
	fillTooltip(GameTooltip)
	GameTooltip:Show()
end

function MatsForever_OnAddonCompartmentLeave()
	GameTooltip:Hide()
end
