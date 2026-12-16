local AddonName, MapPins = ...
_G[AddonName] = MapPins

local HBD = LibStub("HereBeDragons-2.0")
local HBDPins = LibStub("HereBeDragons-Pins-2.0")

local addon = CreateFrame("Frame")
MapPins.addon = addon

local PIN_SIZE = 18
local CONTEXT_MENU_WIDTH = 140
local CONTEXT_MENU_INSET = 6
local CONTEXT_MENU_ROW_HEIGHT = 18
local CONTEXT_MENU_ICON_SIZE = 14
local CONTEXT_MENU_NOTE_HEIGHT = 40
local CONTEXT_MENU_SEPARATOR_HEIGHT = 8
local CONTEXT_MENU_CURSOR_OFFSET_X = 8
local CONTEXT_MENU_CURSOR_OFFSET_Y = -8
local PIN_TOOLTIP_CURSOR_OFFSET_Y = 10
local PIN_CLICK_REMOVE_THRESHOLD = 0.02
local CONTEXT_SUBMENU_INSET = 6
local CONTEXT_SUBMENU_ICON_SIZE = 18
local CONTEXT_SUBMENU_ICON_SPACING = 4
local CONTEXT_SUBMENU_COLUMNS = 6
local MINIMAP_SHOW_IN_PARENT_ZONE = true
local MINIMAP_FLOAT_ON_EDGE = true
local DEFAULT_PIN_ICON = "green"
local COLOR_ICON_ATLAS = "PlayerPartyBlip"
local COLOR_ICON_ATLAS_RAID = "PlayerRaidBlip"
local MAP_PIN_SHARE_HINT = "<Shift click to share pin in chat>"
local MAP_PIN_REMOVE_HINT = "<Ctrl click to remove pin>"
local MAP_PIN_CUSTOMIZE_HINT = "<Right click to customize>"
local ICON_DEFINITIONS = {
	{ key = "green", text = "Green", basic = true, atlas = COLOR_ICON_ATLAS, color = { 0.1, 1, 0.2 } },
	{ key = "yellow", text = "Yellow", basic = true, atlas = COLOR_ICON_ATLAS, color = { 1, 0.85, 0.1 } },
	{ key = "red", text = "Red", basic = true, atlas = COLOR_ICON_ATLAS, color = { 1, 0.15, 0.15 } },
	{ key = "blue", text = "Blue", basic = true, atlas = COLOR_ICON_ATLAS, color = { 0.25, 0.55, 1 } },
	{ key = "pink", text = "Pink", basic = true, atlas = COLOR_ICON_ATLAS, color = { 1, 0.35, 0.7 } },
	{ key = "green_raid", text = "Green2", atlas = COLOR_ICON_ATLAS_RAID, color = { 0.1, 1, 0.2 } },
	{ key = "yellow_raid", text = "Yellow2", atlas = COLOR_ICON_ATLAS_RAID, color = { 1, 0.85, 0.1 } },
	{ key = "red_raid", text = "Red2", atlas = COLOR_ICON_ATLAS_RAID, color = { 1, 0.15, 0.15 } },
	{ key = "blue_raid", text = "Blue2", atlas = COLOR_ICON_ATLAS_RAID, color = { 0.25, 0.55, 1 } },
	{ key = "pink_raid", text = "Pink2", atlas = COLOR_ICON_ATLAS_RAID, color = { 1, 0.35, 0.7 } },
	{ key = "available", text = "Available", atlas = "QuestNormal" },
	{ key = "complete", text = "Complete", atlas = "QuestTurnin" },
	{ key = "repeatable", text = "Repeatable", atlas = "QuestDaily" },
	{ key = "repeatable_complete", text = "Repeatable Complete", atlas = "QuestRepeatableTurnin" },
	--{ key = "tooltip_available", text = "Tooltip Available", atlas = "SmallQuestBang" },
	--{ key = "tooltip_complete", text = "Tooltip Complete", atlas = "QuestObjective" },
	{ key = "grave", text = "Grave", atlas = "poi-graveyard-neutral" },
	{ key = "loot", text = "Loot", atlas = "ParagonReputation_Bag" },
	{ key = "moonwell", text = "Moonwell", texture = "Interface\\AddOns\\MapPins\\icons\\moonwell.png" },
	{ key = "gear", text = "Gear", atlas = "mechagon-projects" },
	{ key = "object", text = "Object", atlas = "Crosshair_MapPinCursor_48" },
	{ key = "reagents", text = "Reagents", atlas = "Reagents" },
	{ key = "slay", text = "Slay", atlas = "Crosshair_Attack_32" },
	{ key = "pearl", text = "Pearl", atlas = "echoes-icon" },
	{ key = "leyline", text = "Leyline", atlas = "MagePortalAlliance" },
	{ key = "fish", text = "Fish", atlas = "Fishing-Hole" },
	{ key = "halo", text = "Halo", atlas = "worldquest-questmarker-abilityhighlight" },
	{ key = "pool", text = "Pool", atlas = "ChallengeMode-Runes-BackgroundBurst" },
	{ key = "weaponmaster", text = "Weaponmaster", atlas = "ui-eventpoi-pvp-banner-2x" },
	{ key = "skull", text = "Skull", atlas = "DungeonSkull" },
	{ key = "x", text = "X", atlas = "Islands-MarkedArea" },
}
local ICON_BY_KEY = {}
local ApplyIconTexture
local MENU_FRAME_NAME = "MapPinsContextMenu"
local AZEROTH_MAP_ID = 947

local worldPinFramesByID = {}
local minimapPinFramesByID = {}
local menuOwnerPinID
local suppressNativeWaypointConversion
local clearNativeWaypointToken = 0
local BASIC_PIN_CONTEXT_MENU_ITEMS = {}
local ADDITIONAL_PIN_CONTEXT_MENU_ITEMS = {}
local PIN_CONTEXT_MENU_ITEMS = {
	{
		text = "Change icon",
		isTitle = true,
	},
	{
		text = "More",
		hasSubmenu = true,
	},
	{
		isSeparator = true,
	},
	{
		label = "Note",
		isNoteInput = true,
	},
	{
		isSeparator = true,
	},
	{
		text = "Share pin",
		func = function(pinID)
			addon:SharePin(pinID)
		end,
	},
	{
		text = "Remove pin",
		func = function(pinID)
			addon:RemovePin(pinID)
		end,
	},
}

local function CreateIconMenuItem(iconDefinition)
	local iconKey = iconDefinition.key
	return {
		text = iconDefinition.text,
		icon = iconKey,
		func = function(pinID)
			addon:SetPinIcon(pinID, iconKey)
		end,
	}
end

for _, iconDefinition in ipairs(ICON_DEFINITIONS) do
	ICON_BY_KEY[iconDefinition.key] = iconDefinition

	local menuItem = CreateIconMenuItem(iconDefinition)
	if iconDefinition.basic then
		table.insert(BASIC_PIN_CONTEXT_MENU_ITEMS, menuItem)
	else
		table.insert(ADDITIONAL_PIN_CONTEXT_MENU_ITEMS, menuItem)
	end
end

for index = #PIN_CONTEXT_MENU_ITEMS, 1, -1 do
	if PIN_CONTEXT_MENU_ITEMS[index].hasSubmenu then
		for basicIndex = #BASIC_PIN_CONTEXT_MENU_ITEMS, 1, -1 do
			table.insert(PIN_CONTEXT_MENU_ITEMS, index, BASIC_PIN_CONTEXT_MENU_ITEMS[basicIndex])
		end
		break
	end
end

local LEGACY_PIN_ICON_KEYS = {
	default = DEFAULT_PIN_ICON,
	sod_rune = "rune",
}

local function Clamp(value, minValue, maxValue)
	if value < minValue then
		return minValue
	end
	if value > maxValue then
		return maxValue
	end
	return value
end

local function RoundCoord(value)
	return tonumber(string.format("%.4f", value))
end

local function NormalizePinIconKey(iconKey)
	if LEGACY_PIN_ICON_KEYS[iconKey] then
		iconKey = LEGACY_PIN_ICON_KEYS[iconKey]
	end

	local icon = ICON_BY_KEY[iconKey]
	if not icon or not (icon.atlas or icon.texture) then
		iconKey = DEFAULT_PIN_ICON
	end

	return iconKey
end

local function NormalizePinNote(note)
	if type(note) ~= "string" then
		return nil
	end

	note = note:gsub("^%s+", ""):gsub("%s+$", "")
	if note == "" then
		return nil
	end

	return note
end

local function EnsureSavedVariables()
	if not MapPinsDB and WMPTAB then
		MapPinsDB = WMPTAB
	end

	MapPinsDB = MapPinsDB or {}
	MapPinsDB.pins = MapPinsDB.pins or {}
	MapPinsDB.nextPinID = MapPinsDB.nextPinID or 1
end

local function GetStoredPins(mapID)
	EnsureSavedVariables()
	if not MapPinsDB.pins[mapID] then
		MapPinsDB.pins[mapID] = {}
	end
	return MapPinsDB.pins[mapID]
end

local function AllocatePinID()
	local pinID = MapPinsDB.nextPinID
	MapPinsDB.nextPinID = pinID + 1
	return pinID
end

local function GetDisplayedMapID()
	if WorldMapFrame and WorldMapFrame.GetMapID then
		return WorldMapFrame:GetMapID()
	end
	return nil
end

local function GetNormalizedMapCursorPosition()
	if not WorldMapFrame then
		return nil, nil
	end

	if WorldMapFrame.GetNormalizedCursorPosition then
		return WorldMapFrame:GetNormalizedCursorPosition()
	end

	if WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.GetNormalizedCursorPosition then
		return WorldMapFrame.ScrollContainer:GetNormalizedCursorPosition()
	end

	return nil, nil
end

local function GetMapInfo(mapID)
	if not mapID then
		return nil
	end
	return C_Map.GetMapInfo(mapID)
end

local function IsZoneMapType(mapType)
	return mapType == Enum.UIMapType.Zone or mapType == Enum.UIMapType.Dungeon or mapType == Enum.UIMapType.Micro
end

local function IterateCandidateMaps(mapID, results)
	results = results or {}
	local children = C_Map.GetMapChildrenInfo(mapID)
	if not children then
		return results
	end

	for _, childInfo in ipairs(children) do
		local childMapID = childInfo.mapID
		if childMapID then
			table.insert(results, childMapID)
			IterateCandidateMaps(childMapID, results)
		end
	end

	return results
end

local function GetMapWorldArea(mapID)
	if C_Map.GetMapWorldSize then
		local width, height = C_Map.GetMapWorldSize(mapID)
		if width and height then
			return width * height
		end
	end

	local mapData = HBD.mapData[mapID]
	if mapData and mapData[1] and mapData[2] then
		return mapData[1] * mapData[2]
	end

	return math.huge
end

local function ResolveClickTargetMap(displayedMapID, x, y)
	local mapInfo = GetMapInfo(displayedMapID)
	if not mapInfo then
		return nil, nil, nil
	end

	if IsZoneMapType(mapInfo.mapType) then
		return displayedMapID, x, y
	end

	local worldX, worldY, instanceID
	if displayedMapID == AZEROTH_MAP_ID then
		local bestMapID
		local bestX
		local bestY
		local bestArea

		for candidateMapID, mapData in pairs(HBD.mapData) do
			if mapData then
				local candidateInfo = GetMapInfo(candidateMapID)
				if candidateInfo and IsZoneMapType(candidateInfo.mapType) then
					local candidateX, candidateY = HBD:TranslateZoneCoordinates(x, y, AZEROTH_MAP_ID, candidateMapID)
					if candidateX and candidateY then
						local area = GetMapWorldArea(candidateMapID)
						if not bestArea or area < bestArea then
							bestMapID = candidateMapID
							bestX = candidateX
							bestY = candidateY
							bestArea = area
						end
					end
				end
			end
		end

		return bestMapID, bestX, bestY
	else
		worldX, worldY, instanceID = HBD:GetWorldCoordinatesFromZone(x, y, displayedMapID)
	end

	if not worldX or not worldY or not instanceID then
		return nil, nil, nil
	end

	local candidates = IterateCandidateMaps(displayedMapID, {})
	local bestMapID
	local bestX
	local bestY
	local bestArea

	for _, candidateMapID in ipairs(candidates) do
		local candidateInfo = GetMapInfo(candidateMapID)
		if candidateInfo and IsZoneMapType(candidateInfo.mapType) then
			local candidateX, candidateY = HBD:GetZoneCoordinatesFromWorldInstance(worldX, worldY, instanceID, candidateMapID)
			if candidateX and candidateY then
				local area = GetMapWorldArea(candidateMapID)
				if not bestArea or area < bestArea then
					bestMapID = candidateMapID
					bestX = candidateX
					bestY = candidateY
					bestArea = area
				end
			end
		end
	end

	if bestMapID then
		return bestMapID, bestX, bestY
	end

	return displayedMapID, x, y
end

local function CreateContextMenuSubmenu(parent, frameTemplate)
	if #ADDITIONAL_PIN_CONTEXT_MENU_ITEMS == 0 then
		return nil
	end

	local submenu = CreateFrame("Frame", nil, UIParent, frameTemplate)
	--submenu:SetFrameStrata("TOOLTIP")
	submenu:SetClampedToScreen(true)
	submenu:EnableMouse(true)
	submenu:SetToplevel(true)
	submenu:Hide()
	submenu:SetBackdrop({
		bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true,
		tileSize = 16,
		edgeSize = 16,
		insets = {
			left = 4,
			right = 4,
			top = 4,
			bottom = 4,
		},
	})
	submenu:SetBackdropColor(0.06, 0.06, 0.06, 0.95)
	submenu:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)

	local columns = math.min(CONTEXT_SUBMENU_COLUMNS, #ADDITIONAL_PIN_CONTEXT_MENU_ITEMS)
	local rows = math.ceil(#ADDITIONAL_PIN_CONTEXT_MENU_ITEMS / columns)
	local width = (CONTEXT_SUBMENU_INSET * 2) + (columns * CONTEXT_SUBMENU_ICON_SIZE) + ((columns - 1) * CONTEXT_SUBMENU_ICON_SPACING)
	local height = (CONTEXT_SUBMENU_INSET * 2) + (rows * CONTEXT_SUBMENU_ICON_SIZE) + ((rows - 1) * CONTEXT_SUBMENU_ICON_SPACING)
	submenu:SetSize(width, height)

	for index, item in ipairs(ADDITIONAL_PIN_CONTEXT_MENU_ITEMS) do
		local column = (index - 1) % columns
		local row = math.floor((index - 1) / columns)
		local button = CreateFrame("Button", nil, submenu)
		button:SetSize(CONTEXT_SUBMENU_ICON_SIZE, CONTEXT_SUBMENU_ICON_SIZE)
		button:SetPoint(
			"TOPLEFT",
			submenu,
			"TOPLEFT",
			CONTEXT_SUBMENU_INSET + (column * (CONTEXT_SUBMENU_ICON_SIZE + CONTEXT_SUBMENU_ICON_SPACING)),
			-CONTEXT_SUBMENU_INSET - (row * (CONTEXT_SUBMENU_ICON_SIZE + CONTEXT_SUBMENU_ICON_SPACING))
		)
		button:RegisterForClicks("LeftButtonUp")

		button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
		button.highlight:SetAllPoints()
		button.highlight:SetColorTexture(1, 1, 1, 0.12)

		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetAllPoints()
		ApplyIconTexture(button.icon, item.icon)

		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(item.text)
			GameTooltip:Show()
		end)

		button:SetScript("OnLeave", function()
			GameTooltip:Hide()
			C_Timer.After(0, function()
				if parent.moreRow and parent.moreIconsSubmenu and parent.moreIconsSubmenu:IsShown() and not parent.moreRow:IsMouseOver() and not parent.moreIconsSubmenu:IsMouseOver() then
					parent.moreIconsSubmenu:Hide()
				end
			end)
		end)

		button:SetScript("OnClick", function()
			local selectedPinID = menuOwnerPinID
			if parent.SaveNote then
				parent:SaveNote()
			end
			if item.func then
				item.func(selectedPinID)
			end
			parent:Hide()
		end)
	end

	submenu:SetScript("OnHide", function()
		GameTooltip:Hide()
	end)

	return submenu
end

local function CreatePinContextMenu()
	if _G[MENU_FRAME_NAME] then
		return _G[MENU_FRAME_NAME]
	end

	local frameTemplate
	if BackdropTemplateMixin then
		frameTemplate = "BackdropTemplate"
	end

	local menuFrame = CreateFrame("Frame", MENU_FRAME_NAME, UIParent, frameTemplate)
	menuFrame:SetFrameStrata("TOOLTIP")
	menuFrame:SetClampedToScreen(true)
	menuFrame:EnableMouse(true)
	menuFrame:SetToplevel(true)
	menuFrame:Hide()
	menuFrame:SetBackdrop({
		bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true,
		tileSize = 16,
		edgeSize = 16,
		insets = {
			left = 4,
			right = 4,
			top = 4,
			bottom = 4,
		},
	})
	menuFrame:SetBackdropColor(0.06, 0.06, 0.06, 0.95)
	menuFrame:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
	menuFrame.rows = {}
	menuFrame.noteInput = nil
	menuFrame.noteLabel = nil
	menuFrame.moreRow = nil
	menuFrame.moreIconsSubmenu = CreateContextMenuSubmenu(menuFrame, frameTemplate)

	menuFrame.HideMoreIconsSubmenu = function(self)
		if self.moreIconsSubmenu and self.moreIconsSubmenu:IsShown() then
			self.moreIconsSubmenu:Hide()
		end
	end

	menuFrame.ShowMoreIconsSubmenu = function(self)
		if not self.moreIconsSubmenu or not self.moreRow then
			return
		end

		self.moreIconsSubmenu:ClearAllPoints()
		self.moreIconsSubmenu:SetPoint("TOPLEFT", self.moreRow, "TOPRIGHT", 2, 0)
		self.moreIconsSubmenu:Show()
		self.moreIconsSubmenu:Raise()
	end

	local currentY = -CONTEXT_MENU_INSET
	for _, item in ipairs(PIN_CONTEXT_MENU_ITEMS) do
		if item.isSeparator then
			local separator = menuFrame:CreateTexture(nil, "ARTWORK")
			separator:SetColorTexture(0.35, 0.35, 0.35, 1)
			separator:SetHeight(1)
			separator:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", CONTEXT_MENU_INSET, currentY - (CONTEXT_MENU_SEPARATOR_HEIGHT / 2))
			separator:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -CONTEXT_MENU_INSET, currentY - (CONTEXT_MENU_SEPARATOR_HEIGHT / 2))
			currentY = currentY - CONTEXT_MENU_SEPARATOR_HEIGHT
		elseif item.isNoteInput then
			local noteLabel = menuFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			noteLabel:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", CONTEXT_MENU_INSET + 2, currentY)
			noteLabel:SetPoint("TOPRIGHT", menuFrame, "TOPRIGHT", -CONTEXT_MENU_INSET - 2, currentY)
			noteLabel:SetJustifyH("LEFT")
			noteLabel:SetText(item.label)

			currentY = currentY - CONTEXT_MENU_ROW_HEIGHT

			local noteInputTemplate
			if BackdropTemplateMixin then
				noteInputTemplate = "BackdropTemplate"
			end

			local noteInput = CreateFrame("EditBox", nil, menuFrame, noteInputTemplate)
			noteInput:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", CONTEXT_MENU_INSET, currentY)
			noteInput:SetSize(CONTEXT_MENU_WIDTH - (CONTEXT_MENU_INSET * 2), CONTEXT_MENU_NOTE_HEIGHT)
			noteInput:SetAutoFocus(false)
			noteInput:SetMultiLine(true)
			noteInput:SetFontObject(GameFontHighlightSmall)
			noteInput:SetJustifyH("LEFT")
			noteInput:SetJustifyV("TOP")
			noteInput:SetTextInsets(4, 4, 4, 4)
			noteInput:SetMaxLetters(200)
			noteInput:SetBackdrop({
				bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
				edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
				tile = true,
				tileSize = 16,
				edgeSize = 12,
				insets = {
					left = 3,
					right = 3,
					top = 3,
					bottom = 3,
				},
			})
			noteInput:SetBackdropColor(0.02, 0.02, 0.02, 0.95)
			noteInput:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
			noteInput:SetScript("OnEscapePressed", function(self)
				self:ClearFocus()
			end)
			-- Multi-line: Enter inserts a newline; click away / menu action saves.

			menuFrame.noteLabel = noteLabel
			menuFrame.noteInput = noteInput
			currentY = currentY - CONTEXT_MENU_NOTE_HEIGHT - 2
		else
			local row = CreateFrame("Button", nil, menuFrame)
			row:SetPoint("TOPLEFT", menuFrame, "TOPLEFT", CONTEXT_MENU_INSET, currentY)
			row:SetSize(CONTEXT_MENU_WIDTH - (CONTEXT_MENU_INSET * 2), CONTEXT_MENU_ROW_HEIGHT)
			row:RegisterForClicks("LeftButtonUp")

			row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
			row.highlight:SetAllPoints()
			row.highlight:SetColorTexture(1, 1, 1, 0.08)

			if item.icon then
				row.icon = row:CreateTexture(nil, "ARTWORK")
				row.icon:SetSize(CONTEXT_MENU_ICON_SIZE, CONTEXT_MENU_ICON_SIZE)
				row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
				ApplyIconTexture(row.icon, item.icon)
			end

			row.text = row:CreateFontString(nil, "ARTWORK", item.isTitle and "GameFontNormalSmall" or "GameFontHighlightSmall")
			row.text:SetJustifyH("LEFT")
			row.text:SetJustifyV("MIDDLE")
			if item.hasSubmenu then
				row.text:SetPoint("LEFT", row, "LEFT", 2, 0)
				row.text:SetPoint("RIGHT", row, "RIGHT", -14, 0)
			elseif row.icon then
				row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
				row.text:SetPoint("RIGHT", row, "RIGHT", -2, 0)
			else
				row.text:SetPoint("LEFT", row, "LEFT", 2, 0)
				row.text:SetPoint("RIGHT", row, "RIGHT", -2, 0)
			end
			row.text:SetText(item.text)

			if item.hasSubmenu then
				row.arrow = row:CreateTexture(nil, "ARTWORK")
				row.arrow:SetSize(12, 12)
				row.arrow:SetPoint("RIGHT", row, "RIGHT", -2, 0)
				row.arrow:SetTexture("Interface\\MONEYFRAME\\Arrow-Right-Up")
			end

			if item.isTitle then
				row.text:SetTextColor(1, 0.82, 0, 1)
				row:Disable()
				row.highlight:Hide()
			elseif item.hasSubmenu then
				menuFrame.moreRow = row
				row:SetScript("OnEnter", function()
					menuFrame:ShowMoreIconsSubmenu()
				end)
				row:SetScript("OnLeave", function()
					C_Timer.After(0, function()
						if menuFrame.moreRow and menuFrame.moreIconsSubmenu and menuFrame.moreIconsSubmenu:IsShown() and not menuFrame.moreRow:IsMouseOver() and not menuFrame.moreIconsSubmenu:IsMouseOver() then
							menuFrame.moreIconsSubmenu:Hide()
						end
					end)
				end)
				row:SetScript("OnClick", function()
					if menuFrame.moreIconsSubmenu and menuFrame.moreIconsSubmenu:IsShown() then
						menuFrame.moreIconsSubmenu:Hide()
					else
						menuFrame:ShowMoreIconsSubmenu()
					end
				end)
			else
				row:SetScript("OnEnter", function()
					menuFrame:HideMoreIconsSubmenu()
				end)
				row:SetScript("OnClick", function()
					local selectedPinID = menuOwnerPinID
					if menuFrame.SaveNote then
						menuFrame:SaveNote()
					end
					if item.func then
						item.func(selectedPinID)
					end
					menuFrame:Hide()
				end)
			end

			table.insert(menuFrame.rows, row)
			currentY = currentY - CONTEXT_MENU_ROW_HEIGHT
		end
	end

	menuFrame.SaveNote = function(self)
		if not self.noteInput or not menuOwnerPinID then
			return
		end

		addon:SetPinNote(menuOwnerPinID, self.noteInput:GetText())
	end

	if menuFrame.noteInput then
		menuFrame.noteInput:SetScript("OnEditFocusLost", function()
			menuFrame:SaveNote()
		end)
	end

	menuFrame:SetSize(CONTEXT_MENU_WIDTH, -currentY + CONTEXT_MENU_INSET)
	menuFrame:SetScript("OnShow", function(self)
		local frameName = self:GetName()
		if frameName and UISpecialFrames then
			for _, specialFrameName in ipairs(UISpecialFrames) do
				if specialFrameName == frameName then
					return
				end
			end
			table.insert(UISpecialFrames, frameName)
		end
	end)
	menuFrame:SetScript("OnHide", function()
		menuFrame:HideMoreIconsSubmenu()
		if menuFrame.noteInput then
			menuFrame.noteInput:ClearFocus()
		end
		menuOwnerPinID = nil
	end)

	return menuFrame
end

local function ShowPinContextMenu(pinID)
	local menuFrame = CreatePinContextMenu()
	if not menuFrame then
		return
	end

	menuOwnerPinID = pinID

	local pin = addon:FindPin(pinID)
	if menuFrame.noteInput then
		-- FavorWrit (and others) may store multi-line notes; load them as-is.
		menuFrame.noteInput:SetText((pin and pin.note) or "")
		menuFrame.noteInput:SetCursorPosition(0)
		menuFrame.noteInput:HighlightText(0, 0)
	end

	local scale = UIParent:GetEffectiveScale()
	local cursorX, cursorY = GetCursorPosition()
	cursorX = cursorX / scale
	cursorY = cursorY / scale

	local x = Clamp(cursorX + CONTEXT_MENU_CURSOR_OFFSET_X, 0, UIParent:GetWidth() - menuFrame:GetWidth())
	local y = Clamp(cursorY + CONTEXT_MENU_CURSOR_OFFSET_Y, menuFrame:GetHeight(), UIParent:GetHeight())

	menuFrame:ClearAllPoints()
	menuFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
	menuFrame:Show()
	menuFrame:Raise()

	if GameTooltip and GameTooltip:IsOwned(menuFrame) then
		GameTooltip:Hide()
	end
end

local function HidePinContextMenu()
	local menuFrame = _G[MENU_FRAME_NAME]
	if menuFrame and menuFrame:IsShown() then
		if menuFrame.SaveNote then
			menuFrame:SaveNote()
		end
		menuFrame:Hide()
	end
end

function ApplyIconTexture(texture, iconKey)
	iconKey = NormalizePinIconKey(iconKey)
	local icon = ICON_BY_KEY[iconKey]
	if icon.texture then
		texture:SetTexture(icon.texture)
		texture:SetTexCoord(0, 1, 0, 1)
	else
		texture:SetAtlas(icon.atlas)
	end
	if icon.color then
		-- The glow atlas is blue. Desaturate first so the tint can shift it.
		texture:SetDesaturated(true)
		texture:SetVertexColor(icon.color[1], icon.color[2], icon.color[3])
	else
		texture:SetDesaturated(false)
		texture:SetVertexColor(1, 1, 1)
	end
end

local function HasNativeUserWaypoints()
	return C_Map and C_Map.SetUserWaypoint and C_Map.GetUserWaypoint and C_Map.ClearUserWaypoint and true or false
end

local function GetNativeWaypointCoords(point)
	if not point then
		return nil, nil, nil
	end

	local mapID = point.uiMapID
	local position = point.position
	if not mapID or not position then
		return nil, nil, nil
	end

	local x, y
	if position.GetXY then
		x, y = position:GetXY()
	else
		x, y = position.x, position.y
	end

	if not x or not y then
		return nil, nil, nil
	end

	return mapID, x, y
end

local function ClearNativeUserWaypoint()
	if not HasNativeUserWaypoints() then
		return
	end

	local wasSuppressed = suppressNativeWaypointConversion
	suppressNativeWaypointConversion = true
	if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
		C_SuperTrack.SetSuperTrackedUserWaypoint(false)
	end
	C_Map.ClearUserWaypoint()
	suppressNativeWaypointConversion = wasSuppressed
end

local function ScheduleClearNativeUserWaypoint(delay)
	clearNativeWaypointToken = clearNativeWaypointToken + 1
	local token = clearNativeWaypointToken
	C_Timer.After(delay or 0, function()
		if token == clearNativeWaypointToken then
			ClearNativeUserWaypoint()
		end
	end)
end

local function ShowMapAtPin(mapID, shouldPing)
	if not mapID then
		return
	end

	if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() and OpenMapToUserWaypoint then
		OpenMapToUserWaypoint()
		return
	end

	if OpenWorldMap then
		OpenWorldMap(mapID)
	elseif WorldMapFrame then
		if ShowUIPanel then
			ShowUIPanel(WorldMapFrame)
		else
			WorldMapFrame:Show()
		end
		if WorldMapFrame.SetMapID then
			WorldMapFrame:SetMapID(mapID)
		end
	end

	if shouldPing and EventRegistry and EventRegistry.TriggerEvent then
		EventRegistry:TriggerEvent("MapCanvas.PingWaypointLocation")
	end
end

local function CreateNativeMapPoint(mapID, x, y)
	if UiMapPoint and UiMapPoint.CreateFromCoordinates then
		return UiMapPoint.CreateFromCoordinates(mapID, x, y)
	end

	return {
		uiMapID = mapID,
		position = CreateVector2D and CreateVector2D(x, y) or { x = x, y = y },
	}
end

local function InsertChatLink(link)
	if not link then
		return false
	end

	if ChatEdit_InsertLink and ChatEdit_InsertLink(link) then
		return true
	end

	local editBox = ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend() or (ChatFrame1EditBox)
	if editBox then
		if not editBox:IsShown() then
			ChatFrame_OpenChat(link)
		else
			editBox:Insert(link)
		end
		return true
	end

	return false
end

local function ReleasePinFrame(frameStore, pinID, isMinimap)
	local frame = frameStore[pinID]
	if not frame then
		return
	end

	if isMinimap then
		HBDPins:RemoveMinimapIcon(AddonName, frame)
	else
		HBDPins:RemoveWorldMapIcon(AddonName, frame)
	end

	frameStore[pinID] = nil
	frame.pinID = nil
	frame:Hide()
end

local function ShowPinTooltip(frame)
	local pin = addon:FindPin(frame.pinID)
	local note = pin and NormalizePinNote(pin.note)

	local scale = UIParent:GetEffectiveScale()
	local cursorX, cursorY = GetCursorPosition()
	cursorX = cursorX / scale
	cursorY = cursorY / scale
	GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
	GameTooltip:ClearAllPoints()
	GameTooltip:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", cursorX, cursorY + PIN_TOOLTIP_CURSOR_OFFSET_Y)
	GameTooltip:ClearLines()

	if note then
		for line in (note .. "\n"):gmatch("(.-)\n") do
			if line ~= "" then
				GameTooltip:AddLine(line, 1, 0.82, 0, true)
			end
		end
		GameTooltip:AddLine(" ")
	end

	GameTooltip:AddLine(MAP_PIN_SHARING or "Map Pin Sharing", 1, 1, 1)

	-- Forever's MAP_PIN_SHARING_TOOLTIP may already include green hint lines; keep
	-- only the description before the first "<...>" action hint.
	local sharingBody = MAP_PIN_SHARING_TOOLTIP
		or "You can share this location with other players by inserting a link into chat."
	sharingBody = sharingBody
		:gsub("|c%x%x%x%x%x%x%x%x", "")
		:gsub("|r", "")
		:gsub("|n", "\n")
	sharingBody = (sharingBody:match("^(.-)%s*<") or sharingBody):gsub("%s+$", "")
	GameTooltip:AddLine(sharingBody, 1, 0.82, 0, true)
	GameTooltip:AddLine(" ")

	if MAP_PIN_REMOVE and tostring(MAP_PIN_REMOVE):find("Shift", 1, true) then
		GameTooltip:AddLine(MAP_PIN_REMOVE, 0.12, 1, 0, true)
	else
		GameTooltip:AddLine(MAP_PIN_SHARE_HINT, 0.12, 1, 0)
		GameTooltip:AddLine(MAP_PIN_REMOVE or MAP_PIN_REMOVE_HINT, 0.12, 1, 0)
	end
	GameTooltip:AddLine(MAP_PIN_CUSTOMIZE_HINT, 0.12, 1, 0)
	GameTooltip:Show()
end

local function CreatePinFrame()
	local frame = CreateFrame("Button", nil, UIParent)
	frame:SetSize(PIN_SIZE, PIN_SIZE)
	frame:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	frame.texture = frame:CreateTexture(nil, "OVERLAY")
	frame.texture:SetAllPoints()

	frame:SetScript("OnEnter", function(self)
		ShowPinTooltip(self)
	end)

	frame:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)

	frame:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and IsControlKeyDown() then
			suppressNativeWaypointConversion = true
			clearNativeWaypointToken = clearNativeWaypointToken + 1
			addon:RemovePin(self.pinID)
			ClearNativeUserWaypoint()
			suppressNativeWaypointConversion = false
			GameTooltip:Hide()
			return
		end

		if button == "LeftButton" and IsShiftKeyDown() then
			addon:SharePin(self.pinID)
			return
		end

		if button ~= "RightButton" then
			return
		end

		ShowPinContextMenu(self.pinID)
	end)

	return frame
end

local function AcquirePinFrame(frameStore, pin)
	local frame = frameStore[pin.id]
	if frame then
		return frame
	end

	frame = CreatePinFrame()
	frameStore[pin.id] = frame
	frame.pinID = pin.id

	return frame
end

function addon:RefreshPinFrame(pin)
	local worldFrame = AcquirePinFrame(worldPinFramesByID, pin)
	worldFrame.pinID = pin.id
	ApplyIconTexture(worldFrame.texture, pin.icon)
	worldFrame:Show()
	HBDPins:RemoveWorldMapIcon(AddonName, worldFrame)
	HBDPins:AddWorldMapIconMap(AddonName, worldFrame, pin.mapID, pin.x, pin.y, HBD_PINS_WORLDMAP_SHOW_CONTINENT)

	local minimapFrame = AcquirePinFrame(minimapPinFramesByID, pin)
	minimapFrame.pinID = pin.id
	ApplyIconTexture(minimapFrame.texture, pin.icon)
	minimapFrame:Show()
	HBDPins:RemoveMinimapIcon(AddonName, minimapFrame)
	HBDPins:AddMinimapIconMap(AddonName, minimapFrame, pin.mapID, pin.x, pin.y, MINIMAP_SHOW_IN_PARENT_ZONE, MINIMAP_FLOAT_ON_EDGE)
end

function addon:RefreshAllPins()
	HBDPins:RemoveAllMinimapIcons(AddonName)
	HBDPins:RemoveAllWorldMapIcons(AddonName)

	local activePinIDs = {}
	for mapID, pins in pairs(MapPinsDB.pins) do
		for _, pin in ipairs(pins) do
			pin.mapID = mapID
			activePinIDs[pin.id] = true
			self:RefreshPinFrame(pin)
		end
	end

	for pinID in pairs(worldPinFramesByID) do
		if not activePinIDs[pinID] then
			ReleasePinFrame(worldPinFramesByID, pinID, false)
		end
	end

	for pinID in pairs(minimapPinFramesByID) do
		if not activePinIDs[pinID] then
			ReleasePinFrame(minimapPinFramesByID, pinID, true)
		end
	end
end

function addon:FindPin(pinID)
	for mapID, pins in pairs(MapPinsDB.pins) do
		for index, pin in ipairs(pins) do
			if pin.id == pinID then
				pin.mapID = mapID
				return pin, pins, index
			end
		end
	end

	return nil, nil, nil
end

function addon:FindPinNear(mapID, x, y, threshold)
	threshold = threshold or PIN_CLICK_REMOVE_THRESHOLD
	local pins = MapPinsDB.pins and MapPinsDB.pins[mapID]
	if not pins then
		return nil
	end

	local bestPin
	local bestDistance

	for _, pin in ipairs(pins) do
		local dx = pin.x - x
		local dy = pin.y - y
		local distance = math.sqrt(dx * dx + dy * dy)
		if distance <= threshold and (not bestDistance or distance < bestDistance) then
			bestPin = pin
			bestDistance = distance
			bestPin.mapID = mapID
		end
	end

	return bestPin
end

function addon:RemovePin(pinID)
	if not pinID then
		return
	end

	local _, pins, index = self:FindPin(pinID)
	if not pins or not index then
		return
	end

	table.remove(pins, index)
	self:RefreshAllPins()
end

function addon:SetPinIcon(pinID, iconKey)
	local pin = self:FindPin(pinID)
	if not pin then
		return
	end

	pin.icon = NormalizePinIconKey(iconKey)
	self:RefreshAllPins()
end

function addon:SetPinNote(pinID, note)
	local pin = self:FindPin(pinID)
	if not pin then
		return
	end

	pin.note = NormalizePinNote(note)
end

-- Public API for other addons:
--   MapPins.addon:PlacePin(mapID, x, y, { note = "...", icon = "blue" })
-- x/y are 0-1. Returns the pin table, or nil.
function addon:PlacePin(mapID, x, y, options)
	if type(mapID) ~= "number" or type(x) ~= "number" or type(y) ~= "number" then
		return nil
	end
	options = type(options) == "table" and options or nil
	return self:AddPin(mapID, x, y, options)
end

function addon:AddPin(mapID, x, y, options)
	options = type(options) == "table" and options or nil
	x = RoundCoord(Clamp(x, 0, 1))
	y = RoundCoord(Clamp(y, 0, 1))

	local existing = self:FindPinNear(mapID, x, y)
	if existing then
		return existing
	end

	local pins = GetStoredPins(mapID)
	local pin = {
		id = AllocatePinID(),
		x = x,
		y = y,
		icon = NormalizePinIconKey(options and options.icon) or DEFAULT_PIN_ICON,
		note = NormalizePinNote(options and options.note),
		mapID = mapID,
	}

	table.insert(pins, pin)
	self:RefreshAllPins()
	return pin
end

function addon:SharePin(pinID)
	local pin = self:FindPin(pinID)
	if not pin then
		return
	end

	if not HasNativeUserWaypoints() or not C_Map.GetUserWaypointHyperlink then
		return
	end

	local mapPoint = CreateNativeMapPoint(pin.mapID, pin.x, pin.y)
	if not mapPoint then
		return
	end

	suppressNativeWaypointConversion = true
	C_Map.SetUserWaypoint(mapPoint)
	local link = C_Map.GetUserWaypointHyperlink()
	ClearNativeUserWaypoint()
	suppressNativeWaypointConversion = false

	InsertChatLink(link)
end

function addon:ConvertNativeUserWaypoint()
	if suppressNativeWaypointConversion or not HasNativeUserWaypoints() then
		return
	end

	local point = C_Map.GetUserWaypoint()
	local mapID, x, y = GetNativeWaypointCoords(point)
	if not mapID or not x or not y then
		return
	end

	-- Ctrl-clicking an existing pin removes it instead of stacking another.
	if IsControlKeyDown() then
		local existingPin = self:FindPinNear(mapID, x, y)
		if existingPin then
			self:RemovePin(existingPin.id)
			ScheduleClearNativeUserWaypoint(0)
			return
		end
	end

	self:AddPin(mapID, x, y)
	-- Keep the native waypoint until the next frame so Blizzard link/slash
	-- handling can open the map and ping before we take ownership.
	ScheduleClearNativeUserWaypoint(0)
end

function addon:HandleModifiedMapClick()
	HidePinContextMenu()

	-- Forever/retail: Blizzard sets the native waypoint first; USER_WAYPOINT_UPDATED
	-- converts it into a MapPins pin. Skip our duplicate AddPin path.
	if HasNativeUserWaypoints() then
		return
	end

	if not WorldMapFrame or not WorldMapFrame:IsShown() then
		return
	end

	local displayedMapID = GetDisplayedMapID()
	if not displayedMapID then
		return
	end

	local cursorX, cursorY = GetNormalizedMapCursorPosition()
	if not cursorX or not cursorY or cursorX < 0 or cursorX > 1 or cursorY < 0 or cursorY > 1 then
		return
	end

	local targetMapID, targetX, targetY = ResolveClickTargetMap(displayedMapID, cursorX, cursorY)
	if not targetMapID or not targetX or not targetY then
		return
	end

	local existingPin = self:FindPinNear(targetMapID, targetX, targetY)
	if existingPin then
		self:RemovePin(existingPin.id)
		return
	end

	self:AddPin(targetMapID, targetX, targetY)
end

function addon:InstallClickHandler()
	if self.clickHandlerInstalled then
		return
	end

	local scrollContainer = WorldMapFrame and WorldMapFrame.ScrollContainer
	if not scrollContainer then
		return
	end

	scrollContainer:HookScript("OnMouseUp", function(_, button)
		if button ~= "RightButton" then
			HidePinContextMenu()
		end

		if button == "LeftButton" and IsControlKeyDown() then
			addon:HandleModifiedMapClick()
		end
	end)

	self.clickHandlerInstalled = true
end

function addon:InstallNativeWaypointOverride()
	if self.nativeWaypointOverrideInstalled or not HasNativeUserWaypoints() then
		return
	end

	self:RegisterEvent("USER_WAYPOINT_UPDATED")
	self:ConvertNativeUserWaypoint()

	if type(SetItemRef) == "function" then
		hooksecurefunc("SetItemRef", function(link)
			if type(link) ~= "string" or link:sub(1, 8) ~= "worldmap" then
				return
			end

			local waypoint = C_Map.GetUserWaypointFromHyperlink and C_Map.GetUserWaypointFromHyperlink(link)
			local mapID = waypoint and waypoint.uiMapID
			if not mapID then
				mapID = select(1, GetNativeWaypointCoords(C_Map.GetUserWaypoint()))
			end
			if not mapID then
				return
			end

			-- Leave the native pin long enough for the bounce ping, then clear it.
			ScheduleClearNativeUserWaypoint(1.5)
			ShowMapAtPin(mapID, true)
		end)
	end

	if type(OpenMapToUserWaypoint) == "function" then
		hooksecurefunc("OpenMapToUserWaypoint", function()
			ScheduleClearNativeUserWaypoint(1.5)
		end)
	end

	self.nativeWaypointOverrideInstalled = true
end

function addon:Initialize()
	EnsureSavedVariables()
	self:InstallClickHandler()
	self:InstallNativeWaypointOverride()
	if WorldMapFrame then
		WorldMapFrame:HookScript("OnHide", HidePinContextMenu)
	end
	self:RefreshAllPins()
end

addon:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		addon:Initialize()
	elseif event == "USER_WAYPOINT_UPDATED" then
		addon:ConvertNativeUserWaypoint()
	end
end)

addon:RegisterEvent("PLAYER_LOGIN")
