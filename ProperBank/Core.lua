local addonName, ns = ...

ns.search = ""
ns.bankOpen = false
ns.cursorHasItem = false

BINDING_HEADER_PROPERBANK = "Proper Bank"
BINDING_NAME_PROPERBANK_TOGGLE = "Toggle Proper Bank"

-- BAG_UPDATE fires once per bag during a bank open. BAG_UPDATE_DELAYED fires once
-- after that burst, which is the only inventory signal the window needs.
local REFRESH_EVENTS = {
	"BAG_UPDATE_DELAYED",
	"PLAYERBANKSLOTS_CHANGED",
	"PLAYERBANKBAGSLOTS_CHANGED",
	"EQUIPMENT_SETS_CHANGED",
}

function ns.IsSecret(value)
	return type(issecretvalue) == "function" and issecretvalue(value) or false
end

function ns.IsSecretTable(value)
	return type(issecrettable) == "function" and issecrettable(value) or false
end

function ns.SafeString(value)
	if ns.IsSecret(value) or type(value) ~= "string" then
		return ""
	end
	return value
end

function ns.SafeNumber(value)
	if ns.IsSecret(value) or type(value) ~= "number" then
		return nil
	end
	return value
end

function ns.Trim(value)
	return (ns.SafeString(value):gsub("^%s+", ""):gsub("%s+$", ""))
end

function ns.GUIDKey(guid)
	if guid == nil or ns.IsSecret(guid) then
		return nil
	end
	if type(guid) == "string" then
		if guid == "" then
			return nil
		end
		return guid
	end
	local ok, text = pcall(tostring, guid)
	if ok and type(text) == "string" and text ~= "" and not ns.IsSecret(text) then
		return text
	end
	return nil
end

function ns:Print(message)
	print("|cffd4a85aProper Bank|r " .. tostring(message))
end

ns.BACKGROUNDS = {
	{ id = "bank", name = "Bank", file = "Interface\\AddOns\\ProperBank\\media\\Bank-Background.PNG", tile = 256 },
	{ id = "rock", name = "Rock", file = "Interface\\FrameGeneral\\UI-Background-Rock", tile = 256 },
	{ id = "marble", name = "Marble", file = "Interface\\FrameGeneral\\UI-Background-Marble", tile = 256 },
	{ id = "dialog", name = "Dialog", file = "Interface\\DialogFrame\\UI-DialogBox-Background", tile = 32 },
	{ id = "dark", name = "Dark", file = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark", tile = 32 },
	{ id = "gold", name = "Gold", file = "Interface\\DialogFrame\\UI-DialogBox-Gold-Background", tile = 32 },
	{ id = "parchment", name = "Parchment", file = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal", tile = 256 },
	{ id = "tooltip", name = "Tooltip", file = "Interface\\Tooltips\\UI-Tooltip-Background", tile = 16 },
	{ id = "chat", name = "Chat", file = "Interface\\ChatFrame\\ChatFrameBackground", tile = 16 },
	{ id = "solid", name = "Solid", file = "Interface\\Buttons\\WHITE8X8", tile = 16 },
}


function ns:MediaByID(list, id)
	for i = 1, #list do
		if list[i].id == id then
			return list[i]
		end
	end
	return list[1]
end

local function ClampNumber(value, fallback, minValue, maxValue, whole)
	if ns.IsSecret(value) then
		return fallback
	end
	value = tonumber(value)
	if value == nil then
		return fallback
	end
	if whole then
		value = math.floor(value + 0.5)
	end
	if value < minValue then
		return minValue
	end
	if value > maxValue then
		return maxValue
	end
	return value
end

local function ClampColor(value, fallback)
	local color = { fallback[1], fallback[2], fallback[3], fallback[4] }
	if type(value) ~= "table" then
		return color
	end
	for i = 1, 4 do
		local channel = tonumber(value[i])
		if channel and not ns.IsSecret(channel) then
			if channel < 0 then
				channel = 0
			elseif channel > 1 then
				channel = 1
			end
			color[i] = channel
		end
	end
	return color
end

local function OneOf(list, value, fallback)
	for i = 1, #list do
		if list[i].id == value then
			return value
		end
	end
	return fallback
end

function ns:NormalizeSettings(profile)
	if type(profile) ~= "table" then
		return
	end
	if type(profile.name) ~= "string" or profile.name == "" then
		profile.name = "Default"
	end
	profile.replaceBank = profile.replaceBank ~= false
	profile.showPortrait = profile.showPortrait ~= false
	profile.showHeader = profile.showHeader ~= false
	profile.showSearch = profile.showSearch ~= false
	profile.showCounts = profile.showCounts ~= false
	profile.showAllItems = profile.showAllItems and true or false
	profile.unsortedFirst = profile.unsortedFirst and true or false
	profile.scale = ClampNumber(profile.scale, 1, 0.7, 1.5, false)
	profile.itemColumns = ClampNumber(profile.itemColumns, 14, 6, 16, true)
	profile.itemRows = ClampNumber(profile.itemRows, 7, 4, 12, true)
	if profile.iconSize == nil then
		profile.iconSize = profile.itemSize
	end
	profile.iconSize = ClampNumber(profile.iconSize, 37, 24, 64, true)
	profile.tabSize = ClampNumber(profile.tabSize, 37, 24, 52, true)
	profile.tabSpacing = ClampNumber(profile.tabSpacing, 10, 0, 24, true)
	profile.tileSize = ClampNumber(profile.tileSize, 256, 0, 256, true)
	profile.background = OneOf(ns.BACKGROUNDS, profile.background, "bank")
	profile.backdropColor = ClampColor(profile.backdropColor, { 1, 1, 1, 1 })
	profile.textColor = ClampColor(profile.textColor, { 1, 0.82, 0, 1 })
end

function ns:InitDB()
	ProperBankDB = ProperBankDB or {}
	local db = ProperBankDB
	if type(db.profiles) ~= "table" then
		db.profiles = {}
	end
	if type(db.settings) == "table" and type(db.profiles.Default) ~= "table" then
		db.profiles.Default = db.settings
	end
	db.settings = nil
	if type(db.profiles.Default) ~= "table" then
		db.profiles.Default = {}
	end
	if type(db.profiles.Default.name) ~= "string" or db.profiles.Default.name == "" then
		db.profiles.Default.name = "Default"
	end
	if type(db.nextProfile) ~= "number" then
		db.nextProfile = 1
	end
	if not db.bankBackground then
		for _, profile in pairs(db.profiles) do
			if type(profile) == "table" and (profile.background == nil or profile.background == "rock") then
				profile.background = "bank"
			end
		end
		db.bankBackground = true
	end
	for _, profile in pairs(db.profiles) do
		self:NormalizeSettings(profile)
	end
	self.db = db
end

function ns:ProfileID()
	local id = self.char and self.char.profile
	if type(id) ~= "string" or type(self.db.profiles[id]) ~= "table" then
		id = "Default"
		if self.char then
			self.char.profile = id
		end
	end
	return id
end

function ns:Settings()
	local id = self:ProfileID()
	local profile = self.db.profiles[id]
	self:NormalizeSettings(profile)
	return profile
end

function ns:ProfileNames()
	local names = {}
	for id, profile in pairs(self.db.profiles) do
		if type(profile) == "table" then
			names[#names + 1] = { id = id, name = profile.name or id }
		end
	end
	table.sort(names, function(a, b)
		return a.name < b.name
	end)
	return names
end

function ns:FindProfileByName(name, ignoreID)
	for id, profile in pairs(self.db.profiles) do
		if id ~= ignoreID and type(profile) == "table" and profile.name == name then
			return id
		end
	end
	return nil
end

function ns:CleanProfileName(name, ignoreID)
	name = ns.Trim(name)
	if name == "" then
		self:Print("Enter a profile name.")
		return nil
	end
	if #name > 24 then
		name = name:sub(1, 24)
	end
	if self:FindProfileByName(name, ignoreID) then
		self:Print("A profile named " .. name .. " already exists.")
		return nil
	end
	return name
end

function ns:CopySettings(source)
	local profile = {}
	for key, value in pairs(source) do
		if key == "position" and type(value) == "table" then
			profile.position = { value[1], value[2], value[3], value[4] }
		elseif type(value) == "table" then
			profile[key] = { value[1], value[2], value[3], value[4] }
		elseif key ~= "name" then
			profile[key] = value
		end
	end
	return profile
end

function ns:UseProfile(id)
	if type(self.db.profiles[id]) ~= "table" then
		return
	end
	self.char.profile = id
	if self.ApplyAppearance then
		self:ApplyAppearance()
	end
	if self.RefreshSettings then
		self:RefreshSettings()
	end
end

function ns:CreateProfile(name, copyCurrent)
	name = self:CleanProfileName(name)
	if not name then
		return
	end
	local profile
	if copyCurrent then
		profile = self:CopySettings(self:Settings())
	else
		profile = {}
	end
	profile.name = name
	self:NormalizeSettings(profile)
	local id = "profile" .. tostring(self.db.nextProfile or 1)
	self.db.nextProfile = (self.db.nextProfile or 1) + 1
	self.db.profiles[id] = profile
	self:UseProfile(id)
	self:Print("Using profile " .. name .. ".")
end

function ns:RenameProfile(name)
	local id = self:ProfileID()
	name = self:CleanProfileName(name, id)
	if not name then
		return
	end
	self.db.profiles[id].name = name
	if self.RefreshSettings then
		self:RefreshSettings()
	end
end

function ns:DeleteProfile(id)
	if id == "Default" then
		self:Print("Default stays on the list. Reset it to restore the original settings.")
		return
	end
	local profile = self.db.profiles[id]
	if type(profile) ~= "table" then
		return
	end
	local name = profile.name or id
	self.db.profiles[id] = nil
	if self.char.profile == id then
		self:UseProfile("Default")
	elseif self.RefreshSettings then
		self:RefreshSettings()
	end
	self:Print("Deleted profile " .. name .. ".")
end

function ns:ResetProfile()
	local id = self:ProfileID()
	local current = self.db.profiles[id]
	local position = current and current.position or nil
	local name = current and current.name or "Default"
	local fresh = { name = name }
	if type(position) == "table" then
		fresh.position = { position[1], position[2], position[3], position[4] }
	end
	self:NormalizeSettings(fresh)
	fresh.name = name
	self.db.profiles[id] = fresh
	if self.ApplyAppearance then
		self:ApplyAppearance()
	end
	if self.RefreshSettings then
		self:RefreshSettings()
	end
	self:Print("Reset profile " .. name .. ".")
end

local function NormalizeItemIDs(map)
	local fixes = {}
	for key, value in pairs(map) do
		if type(key) == "string" then
			local numberKey = tonumber(key)
			if numberKey then
				fixes[#fixes + 1] = { numberKey, value, key }
			end
		end
	end
	for i = 1, #fixes do
		local numberKey, value, oldKey = fixes[i][1], fixes[i][2], fixes[i][3]
		if map[numberKey] == nil then
			map[numberKey] = value
		end
		map[oldKey] = nil
	end
end

function ns:InitChar()
	ProperBankCharDB = ProperBankCharDB or {}
	local char = ProperBankCharDB
	if type(char.bags) ~= "table" then
		char.bags = {}
	end
	if type(char.byItemID) ~= "table" then
		char.byItemID = {}
	end
	if type(char.byGUID) ~= "table" then
		char.byGUID = {}
	end
	if type(char.guidItemIDs) ~= "table" then
		char.guidItemIDs = {}
	end
	if type(char.nextID) ~= "number" then
		char.nextID = 0
	end
	if type(char.view) ~= "string" then
		char.view = "all"
	end
	if type(char.tab) ~= "string" then
		char.tab = "bank"
	end
	if type(char.profile) ~= "string" then
		char.profile = "Default"
	end
	if type(char.collapsed) ~= "table" then
		char.collapsed = {}
	end
	NormalizeItemIDs(char.byItemID)
	self.char = char
	self:ValidateRules()
end

function ns:EnsureChar()
	if self.char then
		return true
	end
	if not self.loaded then
		return false
	end
	self:InitChar()
	return true
end

function ns:ReplaceEnabled()
	return self.db and self:Settings().replaceBank and true or false
end

function ns:CharacterBankType()
	if Enum and Enum.BankType and Enum.BankType.Character ~= nil then
		return Enum.BankType.Character
	end
	return 0
end

function ns:ParkBlizzardBank()
	local frame = _G.BankFrame
	if not frame or not self:ReplaceEnabled() then
		return
	end
	if not self.parked then
		local points = {}
		for i = 1, frame:GetNumPoints() do
			points[#points + 1] = { frame:GetPoint(i) }
		end
		self.parked = {
			points = points,
			alpha = frame:GetAlpha(),
			clamped = false,
		}
		if frame.IsClampedToScreen then
			local ok, value = pcall(frame.IsClampedToScreen, frame)
			if ok and not ns.IsSecret(value) then
				self.parked.clamped = value and true or false
			end
		end
	end
	if frame.SetClampedToScreen then
		frame:SetClampedToScreen(false)
	end
	frame:SetAlpha(0)
	frame:EnableMouse(false)
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 4000, 4000)
end

function ns:RestoreBlizzardBank()
	local frame = _G.BankFrame
	local parked = self.parked
	if not frame or not parked then
		return
	end
	self.parked = nil
	frame:SetAlpha(parked.alpha or 1)
	frame:EnableMouse(true)
	if frame.SetClampedToScreen then
		frame:SetClampedToScreen(parked.clamped and true or false)
	end
	frame:ClearAllPoints()
	for i = 1, #parked.points do
		local point, relativeTo, relativePoint, x, y = parked.points[i][1], parked.points[i][2], parked.points[i][3], parked.points[i][4], parked.points[i][5]
		if type(point) == "string" then
			frame:SetPoint(point, relativeTo or UIParent, relativePoint or point, x or 0, y or 0)
		end
	end
	if frame:GetNumPoints() == 0 then
		frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	end
end

function ns:RequestCloseBank()
	self:RestoreBlizzardBank()
	if C_Bank and C_Bank.CloseBankFrame then
		pcall(C_Bank.CloseBankFrame)
	elseif _G.BankFrame then
		_G.BankFrame:Hide()
	end
end

function ns:OnFrameHide()
	if self.HideMenu then
		self:HideMenu()
	end
	if self.HideIconPicker then
		self:HideIconPicker()
	end
	if self.settingsFrame then
		self.settingsFrame:Hide()
	end
	if self.suppressHide then
		return
	end
	if self.bankOpen and self:ReplaceEnabled() then
		self:RequestCloseBank()
	end
end

function ns:RequestRefresh()
	local now = GetTime and GetTime() or 0
	if not self.refreshQueued then
		self.refreshQueued = true
		self.refreshNotBefore = now + 0.05
		self.refreshDeadline = now + 0.2
		return
	end
	local pushed = now + 0.05
	if self.refreshDeadline and pushed > self.refreshDeadline then
		pushed = self.refreshDeadline
	end
	self.refreshNotBefore = pushed
end

function ns:FlushRefresh()
	if not self.refreshQueued or self.refreshing then
		return
	end
	if not self.frame or not self.frame:IsShown() or not self.Refresh then
		return
	end
	self.refreshQueued = false
	self.refreshing = true
	local ok, err = pcall(self.Refresh, self)
	self.refreshing = false
	if ok then
		self.lastRefreshError = nil
	else
		local text = tostring(err)
		if text ~= self.lastRefreshError then
			self.lastRefreshError = text
			self:Print("Could not redraw: " .. text)
		end
	end
end

function ns:Show()
	if not self:EnsureChar() or not self.CreateUI then
		return
	end
	local ok, err = pcall(self.CreateUI, self)
	if not ok then
		self:Print("Could not build the window: " .. tostring(err))
		return
	end
	if self.frame then
		self.frame:Show()
	end
end

function ns:Toggle()
	if not self:EnsureChar() or not self.CreateUI then
		return
	end
	self:CreateUI()
	if self.frame:IsShown() then
		self.frame:Hide()
		return
	end
	if not self.bankOpen then
		self:Print("Open a banker to use Proper Bank.")
		return
	end
	self:Show()
end

function ProperBank_Toggle()
	ns:Toggle()
end

function ProperBank_CompartmentClick()
	ns:Toggle()
end

function ns:SetScale(value, silent)
	local scale = tonumber(value)
	if not scale or scale < 0.7 or scale > 1.5 then
		if not silent then
			self:Print("Scale should be between 0.7 and 1.5.")
		end
		return
	end
	scale = math.floor(scale * 20 + 0.5) / 20
	self:Settings().scale = scale
	if self.frame then
		self.frame:SetScale(scale)
	end
	if self.scaleLabel then
		self.scaleLabel:SetText(tostring(math.floor(scale * 100 + 0.5)) .. "%")
	end
	if not silent then
		self:Print("Scale set to " .. scale .. ".")
	end
end

function ns:QueueAppearance()
	if self.appearanceQueued then
		return
	end
	self.appearanceQueued = true
	local function Run()
		ns.appearanceQueued = nil
		if ns.ApplyAppearance then
			ns:ApplyAppearance()
		end
	end
	if C_Timer and C_Timer.After then
		C_Timer.After(0, Run)
	else
		Run()
	end
end

function ns:SetOption(key, value)
	local settings = self:Settings()
	settings[key] = value
	self:NormalizeSettings(settings)
	if self.RefreshSettings then
		self:RefreshSettings()
	end
	self:QueueAppearance()
end

function ns:ToggleReplace()
	local settings = self:Settings()
	settings.replaceBank = not settings.replaceBank
	if settings.replaceBank then
		self:Print("The default bank window stays hidden while Proper Bank is open.")
		if self.bankOpen then
			self:ParkBlizzardBank()
		end
	else
		self:Print("The default bank window is shown again.")
		self:RestoreBlizzardBank()
	end
	if self.RefreshSettings then
		self:RefreshSettings()
	end
end

function ns:Help()
	self:Print("Open a banker. Proper Bank replaces the bank window.")
	self:Print("Drag an item onto a bag tab to file every copy. Alt-click withdraws it.")
	self:Print("/pb sets — make a bag for each equipment set.")
	self:Print("/pb equipped — file what you are wearing into a new bag.")
	self:Print("/pb default — show or hide the normal bank window.")
	self:Print("/pb scale 1 — window size from 0.7 to 1.5.")
	self:Print("/pb settings — window, background, bag tabs, and profiles.")
end

function ns:Debug()
	if not self:EnsureChar() then
		self:Print("Not ready yet.")
		return
	end
	self:Print("Bank open: " .. tostring(self.bankOpen))
	local ids = self:BankContainerIDs()
	local parts = {}
	for i = 1, #ids do
		local ok, slots = pcall(C_Container.GetContainerNumSlots, ids[i])
		parts[#parts + 1] = tostring(ids[i]) .. ":" .. tostring(ok and slots or "error")
	end
	if #parts == 0 then
		self:Print("No character bank tabs were found.")
	else
		self:Print("Bank tabs " .. table.concat(parts, ", "))
	end
	self:Print("Custom bags: " .. tostring(#self.char.bags))
end

function ns:Slash(message)
	if not self:EnsureChar() then
		self:Print("Still loading. Try again in a moment.")
		return
	end
	local text = ns.Trim(message):lower()
	if text == "" or text == "toggle" or text == "show" then
		self:Toggle()
	elseif text == "help" then
		self:Help()
	elseif text == "sets" then
		self:ImportEquipmentSets()
	elseif text == "equipped" then
		if self.Prompt then
			self:Prompt("equipped")
		end
	elseif text == "default" or text == "blizz" then
		self:ToggleReplace()
	elseif text == "settings" or text == "config" or text == "options" then
		if self.ToggleSettings then
			self:ToggleSettings(true)
		end
	elseif text == "debug" then
		self:Debug()
	elseif text:match("^scale%s+") then
		self:SetScale(text:match("([%d%.]+)"))
	else
		self:Help()
	end
end

function ns:SchedulePark()
	if not self:ReplaceEnabled() then
		return
	end
	self:ParkBlizzardBank()
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			if ns.bankOpen then
				ns:ParkBlizzardBank()
			end
		end)
		C_Timer.After(0.1, function()
			if ns.bankOpen and ns:ReplaceEnabled() then
				ns:ParkBlizzardBank()
			end
		end)
	end
end

function ns:BANKFRAME_OPENED()
	if not self:EnsureChar() then
		return
	end
	self.bankOpen = true
	self.char.tab = "bank"
	self:SchedulePark()
	if self.frame and self.frame:IsShown() then
		self:RequestRefresh()
	else
		self:Show()
	end
end

function ns:BANKFRAME_CLOSED()
	if not self.bankOpen then
		return
	end
	self.bankOpen = false
	self.transferToken = (self.transferToken or 0) + 1
	self:RestoreBlizzardBank()
	if self.frame and self.frame:IsShown() then
		self.suppressHide = true
		self.frame:Hide()
		self.suppressHide = false
	end
end

function ns:IsBankerInteraction(interactionType)
	if ns.IsSecret(interactionType) then
		return false
	end
	local types = Enum and Enum.PlayerInteractionType
	if not types then
		return false
	end
	return interactionType == types.Banker or interactionType == types.CharacterBanker
end

function ns:PLAYER_INTERACTION_MANAGER_FRAME_SHOW(interactionType)
	if self:IsBankerInteraction(interactionType) then
		self:BANKFRAME_OPENED()
	end
end

function ns:PLAYER_INTERACTION_MANAGER_FRAME_HIDE(interactionType)
	if self:IsBankerInteraction(interactionType) then
		self:BANKFRAME_CLOSED()
	end
end

function ns:CURSOR_CHANGED()
	local kind = GetCursorInfo()
	local carrying = kind == "item"
	if not carrying then
		-- Mouse-up on a bag can run after the cursor clears. Keep the dragged
		-- item until those handlers have had this frame to file it.
		local pending = self.pending
		if pending and C_Timer and C_Timer.After then
			C_Timer.After(0, function()
				if ns.pending == pending and GetCursorInfo() ~= "item" then
					ns.pending = nil
				end
			end)
		elseif not pending then
			self.pending = nil
		end
	end
	if carrying == self.cursorHasItem then
		return
	end
	self.cursorHasItem = carrying
	if self.UpdateDropHighlights and self.frame and self.frame:IsShown() then
		self:UpdateDropHighlights()
	end
end

function ns:ADDON_LOADED(name)
	if ns.IsSecret(name) or name ~= addonName then
		return
	end
	self:InitDB()
	self.loaded = true
	self:InitChar()
end

function ns:PLAYER_LOGIN()
	if not self.loaded then
		self:InitDB()
		self.loaded = true
	end
	self:InitChar()
end

local eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", function(_, event, ...)
	local handler = ns[event]
	if not handler then
		return
	end
	local ok, err = pcall(handler, ns, ...)
	if not ok and err ~= ns.lastEventError then
		ns.lastEventError = err
		ns:Print(event .. " failed: " .. tostring(err))
	end
end)
eventFrame:SetScript("OnUpdate", function()
	if not ns.refreshQueued or ns.refreshing then
		return
	end
	if GetTime and GetTime() < (ns.refreshNotBefore or 0) then
		return
	end
	ns:FlushRefresh()
end)

local function Register(event)
	pcall(eventFrame.RegisterEvent, eventFrame, event)
end

Register("ADDON_LOADED")
Register("PLAYER_LOGIN")
Register("BANKFRAME_OPENED")
Register("BANKFRAME_CLOSED")
Register("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
Register("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
Register("CURSOR_CHANGED")

for i = 1, #REFRESH_EVENTS do
	local event = REFRESH_EVENTS[i]
	ns[event] = function(self)
		self:RequestRefresh()
	end
	Register(event)
end

SLASH_PROPERBANK1 = "/properbank"
SLASH_PROPERBANK2 = "/pb"
SlashCmdList.PROPERBANK = function(message)
	ns:Slash(message)
end
