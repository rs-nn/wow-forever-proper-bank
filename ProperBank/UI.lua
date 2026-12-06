local _, ns = ...

local function Paint(texture, r, g, b, a)
	if texture.SetColorTexture then
		texture:SetColorTexture(r, g, b, a or 1)
	else
		texture:SetTexture("Interface\\Buttons\\WHITE8X8")
		texture:SetVertexColor(r, g, b, a or 1)
	end
end

local function AtlasExists(name)
	if not name or not C_Texture or not C_Texture.GetAtlasInfo then
		return false
	end
	local ok, info = pcall(C_Texture.GetAtlasInfo, name)
	return ok and type(info) == "table"
end

local function SetAtlasOrTexture(texture, atlas, file)
	if AtlasExists(atlas) and texture.SetAtlas then
		texture:SetAtlas(atlas)
		return
	end
	texture:SetTexture(file)
	if texture.SetTexCoord then
		texture:SetTexCoord(0, 1, 0, 1)
	end
end

local INSET_BACKDROP = {
	bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local function PanelBackdrop(frame, r, g, b, a)
	frame:SetBackdrop(INSET_BACKDROP)
	frame:SetBackdropColor(r, g, b, a)
	frame:SetBackdropBorderColor(0.62, 0.50, 0.28, 0.9)
end

local ITEM_PAD = 6
local BAG_LABEL_W = 96

function ns:ItemMetrics()
	return self:Settings().iconSize, ITEM_PAD
end

function ns:GridSize()
	local settings = self:Settings()
	local size, pad = self:ItemMetrics()
	local cols = settings.itemColumns
	local rows = settings.itemRows
	return cols * size + (cols - 1) * pad, rows * size + (rows - 1) * pad, cols
end

function ns:BagTabWidth()
	return self:Settings().tabSize + 8 + BAG_LABEL_W
end

function ns:ChromeTop()
	if self:Settings().showHeader then
		return 68
	end
	return 46
end

function ns:BuildTabBackdrop()
	local settings = self:Settings()
	local background = self:MediaByID(self.BACKGROUNDS, settings.background)
	local tileSize = settings.tileSize
	if tileSize < 1 then
		tileSize = 1
	end
	return {
		bgFile = background.file,
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = settings.tileSize > 0,
		tileSize = tileSize,
		edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 },
	}
end

function ns:BuildBackdrop()
	local settings = self:Settings()
	local background = self:MediaByID(self.BACKGROUNDS, settings.background)
	local tileSize = settings.tileSize
	if tileSize < 1 then
		tileSize = 1
	end
	return {
		bgFile = background.file,
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = settings.tileSize > 0,
		tileSize = tileSize,
		edgeSize = 32,
		insets = { left = 11, right = 11, top = 11, bottom = 11 },
	}
end

function ns:BuildMenuBackdrop()
	local settings = self:Settings()
	local background = self:MediaByID(self.BACKGROUNDS, settings.background)
	local tileSize = settings.tileSize
	if tileSize < 1 then
		tileSize = 1
	end
	return {
		bgFile = background.file,
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = settings.tileSize > 0,
		tileSize = tileSize,
		edgeSize = 12,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	}
end

function ns:ApplySlotTexture(texture)
	if not texture then
		return
	end
	texture:Show()
	texture:ClearAllPoints()
	texture:SetAllPoints()
	SetAtlasOrTexture(texture, "bags-item-slot64", "Interface\\Buttons\\UI-Quickslot2")
	texture:SetVertexColor(1, 1, 1, 1)
end

function ns:QualityColor(quality)
	quality = ns.SafeNumber(quality) or 1
	if C_Item and C_Item.GetItemQualityColor then
		local ok, r, g, b = pcall(C_Item.GetItemQualityColor, quality)
		if ok and type(r) == "number" and not ns.IsSecret(r) and not ns.IsSecret(g) and not ns.IsSecret(b) then
			return r, g, b
		end
	end
	if quality == 0 then
		return 0.62, 0.62, 0.62
	elseif quality == 2 then
		return 0.12, 0.85, 0.12
	elseif quality == 3 then
		return 0.20, 0.45, 0.95
	elseif quality == 4 then
		return 0.64, 0.21, 0.93
	elseif quality == 5 then
		return 1, 0.50, 0
	elseif quality >= 6 then
		return 0.90, 0.80, 0.50
	end
	return 1, 1, 1
end

function ns:BagIcon(bag)
	if bag then
		local icon = bag.icon
		if type(icon) == "number" and icon > 0 and icon ~= 134400 then
			return icon
		end
		if type(icon) == "string" and icon ~= "" and not ns.IsSecret(icon) then
			return icon
		end
	end
	if bag and bag.id == "unsorted" then
		return "Interface\\Icons\\INV_Crate_02"
	end
	if bag and bag.id == "all" then
		return "Interface\\Icons\\INV_Misc_Bag_10"
	end
	return ns.DEFAULT_BAG_ICON
end

local function Modified(kind)
	if IsModifiedClick then
		local ok, value = pcall(IsModifiedClick, kind)
		if ok and not ns.IsSecret(value) then
			return value and true or false
		end
	end
	if kind == "DRESSUP" then
		return IsControlKeyDown()
	end
	if kind == "CHATLINK" then
		return IsShiftKeyDown() and ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
	end
	if kind == "SPLITSTACK" then
		return IsShiftKeyDown()
	end
	return false
end

function ns:CreateScrollArea(parent)
	local holder = CreateFrame("Frame", nil, parent)
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	scroll:SetPoint("TOPLEFT")
	scroll:SetPoint("BOTTOMRIGHT", -14, 0)

	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(20, 20)
	scroll:SetScrollChild(content)

	local slider = CreateFrame("Slider", nil, holder)
	slider:SetMinMaxValues(0, 0)
	slider:SetValueStep(1)
	slider:SetValue(0)
	if slider.SetObeyStepOnDrag then
		slider:SetObeyStepOnDrag(true)
	end
	local track = slider:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	local thumb = slider:CreateTexture(nil, "ARTWORK")
	thumb:SetSize(18, 24)
	slider:SetThumbTexture(thumb)
	slider.track = track
	slider.thumb = thumb
	holder.slider = slider
	holder.axis = "VERTICAL"

	local guard = false
	local function ApplyScroll(value)
		if holder.axis == "HORIZONTAL" then
			scroll:SetHorizontalScroll(value)
			scroll:SetVerticalScroll(0)
		else
			scroll:SetVerticalScroll(value)
			scroll:SetHorizontalScroll(0)
		end
	end
	slider:SetScript("OnValueChanged", function(_, value)
		if guard or ns.IsSecret(value) then
			return
		end
		guard = true
		ApplyScroll(value)
		guard = false
		if scroll.onVisible then
			scroll.onVisible()
		end
	end)

	local function Wheel(delta)
		local minValue, maxValue = slider:GetMinMaxValues()
		local step = 46
		if holder.axis == "HORIZONTAL" then
			step = 120
		else
			local size, pad = ns:ItemMetrics()
			step = size + pad
		end
		local value = slider:GetValue() - delta * step
		if value < minValue then
			value = minValue
		end
		if value > maxValue then
			value = maxValue
		end
		slider:SetValue(value)
	end

	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(_, delta)
		Wheel(delta)
	end)
	content:EnableMouseWheel(true)
	content:SetScript("OnMouseWheel", function(_, delta)
		Wheel(delta)
	end)

	local function UpdateRange(contentSize)
		local visible = holder.axis == "HORIZONTAL" and scroll:GetWidth() or scroll:GetHeight()
		if not visible or visible < 1 then
			visible = 1
		end
		local range = contentSize - visible
		if range < 0 then
			range = 0
		end
		guard = true
		slider:SetMinMaxValues(0, range)
		local value = slider:GetValue()
		if value > range then
			value = range
		end
		if value < 0 then
			value = 0
		end
		slider:SetValue(value)
		ApplyScroll(value)
		guard = false
		slider:SetShown(range > 1)
	end

	function holder:SetAxis(axis)
		self.axis = axis == "HORIZONTAL" and "HORIZONTAL" or "VERTICAL"
		slider:ClearAllPoints()
		scroll:ClearAllPoints()
		if self.axis == "HORIZONTAL" then
			slider:SetOrientation("HORIZONTAL")
			slider:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 4, 0)
			slider:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -4, 0)
			slider:SetHeight(12)
			thumb:SetSize(24, 12)
			scroll:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
			scroll:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 14)
		else
			slider:SetOrientation("VERTICAL")
			slider:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -4)
			slider:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 4)
			slider:SetWidth(12)
			thumb:SetSize(12, 24)
			scroll:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
			scroll:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -14, 0)
		end
		guard = true
		slider:SetValue(0)
		ApplyScroll(0)
		guard = false
		if ns.StyleSlider then
			ns:StyleSlider(slider)
		end
	end

	holder:SetAxis("VERTICAL")
	return holder, scroll, content, UpdateRange, Wheel
end

function ns:AnchorTooltip(owner)
	-- Scroll children report a layout position that is not where the icon is drawn.
	-- The cursor is already on the icon, in real screen pixels. SetPoint only:
	-- SetOwner would wipe the lines just added.
	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	if ns.IsSecret(scale) or type(scale) ~= "number" or scale == 0 then
		scale = 1
	end
	x = x / scale
	y = y / scale
	GameTooltip:ClearAllPoints()
	GameTooltip:SetClampedToScreen(true)
	if x + 320 > UIParent:GetWidth() then
		GameTooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", x - 18, y + 8)
	else
		GameTooltip:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x + 18, y + 8)
	end
end

function ns:CreateMenu()
	if self.menu then
		return
	end
	local catcher = CreateFrame("Button", nil, UIParent)
	catcher:SetAllPoints(UIParent)
	catcher:SetFrameStrata("FULLSCREEN_DIALOG")
	catcher:SetToplevel(true)
	catcher:EnableMouse(true)
	catcher:RegisterForClicks("AnyUp")
	catcher:SetScript("OnClick", function()
		if ns.menuGuard then
			return
		end
		ns:HideMenu()
	end)
	catcher:Hide()

	local menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	menu:SetFrameStrata("TOOLTIP")
	menu:SetToplevel(true)
	menu:SetClampedToScreen(true)
	menu:SetSize(220, 40)
	menu:EnableMouse(true)
	menu:Hide()
	menu.buttons = {}

	self.menu = menu
	self.menuCatcher = catcher
	self:ApplySkin()
end

function ns:HideMenu()
	if self.menu then
		self.menu:Hide()
	end
	if self.menuCatcher then
		self.menuCatcher:Hide()
	end
end

function ns:ShowMenu(entries)
	self:CreateMenu()
	local menu = self.menu
	local buttons = menu.buttons
	local y = 6
	local width = 168
	for i = 1, #entries do
		local entry = entries[i]
		local button = buttons[i]
		if not button then
			button = CreateFrame("Button", nil, menu)
			button:SetHeight(22)
			button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			button.label:SetPoint("LEFT", 10, 0)
			button.label:SetPoint("RIGHT", -10, 0)
			button.label:SetJustifyH("LEFT")
			button.label:SetWordWrap(false)
			button.headerBg = button:CreateTexture(nil, "BACKGROUND")
			button.headerBg:SetAllPoints()
			Paint(button.headerBg, 0.04, 0.03, 0.02, 0.72)
			button.headerBg:Hide()
			button.hover = button:CreateTexture(nil, "ARTWORK")
			button.hover:SetPoint("TOPLEFT", 1, -1)
			button.hover:SetPoint("BOTTOMRIGHT", -1, 1)
			Paint(button.hover, 1, 0.82, 0.35, 0.28)
			button.hover:Hide()
			button.rule = button:CreateTexture(nil, "ARTWORK")
			button.rule:SetHeight(1)
			button.rule:SetPoint("BOTTOMLEFT", 6, 0)
			button.rule:SetPoint("BOTTOMRIGHT", -6, 0)
			Paint(button.rule, 0.78, 0.62, 0.28, 0.95)
			button.rule:Hide()
			button:SetScript("OnEnter", function(self)
				if self.func then
					self.hover:Show()
				end
			end)
			button:SetScript("OnLeave", function(self)
				self.hover:Hide()
			end)
			button:SetScript("OnClick", function(self)
				local func = self.func
				if not func then
					return
				end
				ns:HideMenu()
				func()
			end)
			buttons[i] = button
		end
		button.func = entry.func
		button.hover:Hide()
		button:ClearAllPoints()
		button:Enable()
		if entry.spacer then
			button:SetHeight(7)
			button.label:SetText("")
			button:EnableMouse(false)
			button.headerBg:Hide()
			button.rule:Hide()
		elseif entry.title then
			button:SetHeight(26)
			button:EnableMouse(false)
			button.label:SetFontObject("GameFontNormal")
			button.label:SetJustifyH("CENTER")
			button.label:SetText(entry.text or "")
			button.label:SetTextColor(1, 0.82, 0)
			button.headerBg:Show()
			button.rule:Show()
		else
			button:SetHeight(22)
			button:EnableMouse(true)
			button.label:SetFontObject("GameFontHighlightSmall")
			button.label:SetJustifyH("LEFT")
			button.label:SetText(entry.text or "")
			button.label:SetTextColor(0.95, 0.93, 0.86)
			button.headerBg:Hide()
			button.rule:Hide()
		end
		if not entry.spacer then
			local textWidth = button.label:GetStringWidth()
			if not ns.IsSecret(textWidth) and type(textWidth) == "number" and textWidth + 32 > width and textWidth + 32 < 340 then
				width = textWidth + 32
			end
		end
		button:SetPoint("TOPLEFT", menu, "TOPLEFT", 4, -y)
		button:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -4, -y)
		button:Show()
		y = y + button:GetHeight()
	end
	for i = #entries + 1, #buttons do
		buttons[i]:Hide()
	end
	menu:SetSize(width, y + 6)
	local x, cursorY = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale()
	if ns.IsSecret(scale) or type(scale) ~= "number" or scale == 0 then
		scale = 1
	end
	menu:ClearAllPoints()
	menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, cursorY / scale)
	self.menuGuard = true
	if C_Timer and C_Timer.After then
		C_Timer.After(0, function()
			ns.menuGuard = false
		end)
	else
		self.menuGuard = false
	end
	self.menuCatcher:Show()
	menu:Show()
	menu:Raise()
end

function ns:ShowItemMenu(item, keepExact)
	self:EnsureGUID(item)
	if not keepExact then
		self.menuExact = false
	end
	self.menuItem = item
	local entries = {
		{ title = true, text = item.name or "Item" },
	}
	if self.bankOpen and item.where == "bank" then
		entries[#entries + 1] = {
			text = "Withdraw to bags",
			func = function()
				pcall(C_Container.UseContainerItem, item.bag, item.slot)
			end,
		}
	end
	if item.guid then
		local exact = self.menuExact and true or false
		entries[#entries + 1] = {
			text = exact and "This item only: on" or "This item only: off",
			func = function()
				ns.menuExact = not exact
				ns:ShowItemMenu(item, true)
			end,
		}
	end
	entries[#entries + 1] = { spacer = true }
	local bags = self.char.bags
	if #bags == 0 then
		entries[#entries + 1] = { title = true, text = "Create a bag with the + tab first" }
	end
	local function FileBag(bagID)
		return function()
			ns:FileItem(item, bagID, ns.menuExact and item.guid and true or false)
		end
	end
	for i = 1, #bags do
		entries[#entries + 1] = {
			text = bags[i].name,
			func = FileBag(bags[i].id),
		}
	end
	entries[#entries + 1] = {
		text = "Unsorted",
		func = function()
			ns:FileItem(item, "unsorted", ns.menuExact and item.guid and true or false)
		end,
	}
	self:ShowMenu(entries)
end

function ns:ShowBagMenu(bag)
	if not bag or bag.system or bag.id == "all" then
		return
	end
	local id = bag.id
	local entries = {
		{ title = true, text = bag.name },
		{
			text = "Rename",
			func = function()
				ns:Prompt("rename", id)
			end,
		},
		{
			text = "Change icon",
			func = function()
				ns:ShowIconPicker(id)
			end,
		},
	}
	if self:CursorItemIcon() then
		entries[#entries + 1] = {
			text = "Use cursor item as icon",
			func = function()
				ns:SetBagIcon(id, ns:CursorItemIcon())
			end,
		}
	end
	entries[#entries + 1] = { spacer = true }
	entries[#entries + 1] = {
		text = "Delete",
		func = function()
			ns.popup = { mode = "delete", bagID = id }
			StaticPopup_Show("PROPERBANK_DELETE", bag.name, nil, id)
		end,
	}
	self:ShowMenu(entries)
end

local ICON_ITEMS = {
	4496, 5571, 805, 828, 4238, 4240, 4241, 4245, 5763, 5764, 10050, 14046, 14156, 1725, 3914, 4500, 6446, 21841,
	6948, 25, 35, 2362, 38, 48, 1369, 2110,
	118, 858, 2455, 117, 4540, 159,
	2447, 765, 2770, 774, 818,
	2589, 2318, 10938, 3371, 2320, 1251,
	6256, 2901, 5956, 7005, 6219,
}

local ICON_COLS = 8
local ICON_SIZE = 32
local ICON_GAP = 4
local ICON_STRIDE = ICON_SIZE + ICON_GAP

function ns:EnsureIconCatalog()
	if self.macroIcons then
		return self.macroIcons
	end
	local icons, seen, names = {}, {}, {}
	local function add(texture, name)
		texture = ns.SafeNumber(texture)
		if not texture or texture <= 0 or texture == 134400 then
			return
		end
		name = ns.SafeString(name)
		if seen[texture] then
			if name ~= "" and not names[texture] then
				names[texture] = name
				ns.iconNamesDirty = true
			end
			return
		end
		seen[texture] = true
		icons[#icons + 1] = texture
		if name ~= "" then
			names[texture] = name
		end
	end
	self.macroIcons = icons
	self.iconNames = names
	self.iconCatalogAdd = add
	self.iconScanItem = 1
	self.iconScanSpell = 1
	self.iconCatalogDone = false
	self.iconCatalogSorted = false
	local function read(countFn, infoFn)
		if not countFn or not infoFn then
			return
		end
		local ok, count = pcall(countFn)
		count = ok and ns.SafeNumber(count) or 0
		for index = 1, count do
			local okT, texture = pcall(infoFn, index)
			if okT then
				add(texture)
			end
		end
	end
	read(GetNumMacroItemIcons, GetMacroItemIconInfo)
	read(GetNumMacroIcons, GetMacroIconInfo)
	for index = 1, #ICON_ITEMS do
		local itemID = ICON_ITEMS[index]
		add(self:BagFileID(itemID), self:ItemIconName(itemID))
	end
	return icons
end

function ns:ItemIconName(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID or not C_Item or not C_Item.GetItemNameByID then
		return nil
	end
	local ok, name = pcall(C_Item.GetItemNameByID, itemID)
	if ok then
		name = ns.SafeString(name)
		if name ~= "" then
			return name
		end
	end
	return nil
end

function ns:SpellIconName(spellID)
	spellID = ns.SafeNumber(spellID)
	local reader = C_Spell and C_Spell.GetSpellName
	if not spellID or not reader then
		return nil
	end
	local ok, name = pcall(reader, spellID)
	if ok then
		name = ns.SafeString(name)
		if name ~= "" then
			return name
		end
	end
	return nil
end

function ns:SpellFileID(spellID)
	spellID = ns.SafeNumber(spellID)
	if not spellID then
		return nil
	end
	if C_Spell and C_Spell.GetSpellTexture then
		local ok, file = pcall(C_Spell.GetSpellTexture, spellID)
		file = ok and ns.SafeNumber(file) or nil
		if file and file > 0 and file ~= 134400 then
			return file
		end
	end
	if GetSpellTexture then
		local ok, file = pcall(GetSpellTexture, spellID)
		file = ok and ns.SafeNumber(file) or nil
		if file and file > 0 and file ~= 134400 then
			return file
		end
	end
	return nil
end

function ns:ItemFileID(itemID)
	itemID = ns.SafeNumber(itemID)
	if not itemID or not C_Item or not C_Item.GetItemIconByID then
		return nil
	end
	local ok, file = pcall(C_Item.GetItemIconByID, itemID)
	file = ok and ns.SafeNumber(file) or nil
	if file and file > 0 and file ~= 134400 then
		return file
	end
	return nil
end

function ns:PumpIconCatalog()
	if self.iconCatalogDone then
		return false
	end
	local add = self.iconCatalogAdd
	if not add then
		self:EnsureIconCatalog()
		add = self.iconCatalogAdd
	end
	local itemMax = 80000
	local spellMax = 40000
	local budget = 500
	local before = #self.macroIcons
	while budget > 0 and self.iconScanItem <= itemMax do
		local itemID = self.iconScanItem
		local file = self:ItemFileID(itemID)
		if file then
			add(file, self:ItemIconName(itemID))
		end
		self.iconScanItem = self.iconScanItem + 1
		budget = budget - 1
	end
	while budget > 0 and self.iconScanSpell <= spellMax do
		local spellID = self.iconScanSpell
		local file = self:SpellFileID(spellID)
		if file then
			add(file, self:SpellIconName(spellID))
		end
		self.iconScanSpell = self.iconScanSpell + 1
		budget = budget - 1
	end
	if self.iconScanItem > itemMax and self.iconScanSpell > spellMax then
		self.iconCatalogDone = true
	end
	local grew = #self.macroIcons ~= before
	local named = self.iconNamesDirty
	self.iconCatalogGrew = grew
	self.iconNamesDirty = false
	return grew or named or self.iconCatalogDone
end

function ns:IconNameLess(a, b)
	local names = self.iconNames
	local na = names and names[a] or ""
	local nb = names and names[b] or ""
	if na ~= "" then
		na = string.lower(na)
	end
	if nb ~= "" then
		nb = string.lower(nb)
	end
	if na == nb then
		return a < b
	end
	if na == "" then
		return false
	end
	if nb == "" then
		return true
	end
	return na < nb
end

function ns:SortIconCatalog()
	if not self.macroIcons or self.iconCatalogSorted then
		return
	end
	table.sort(self.macroIcons, function(a, b)
		return ns:IconNameLess(a, b)
	end)
	self.iconCatalogSorted = true
end

function ns:IconQuery()
	local picker = self.iconPicker
	local search = picker and picker.search
	if not search then
		return ""
	end
	local text = search:GetText()
	if ns.IsSecret(text) or type(text) ~= "string" then
		return ""
	end
	return string.lower(text)
end

function ns:ApplyIconFilter(resetScroll)
	local picker = self.iconPicker
	if not picker then
		return
	end
	local query = self:IconQuery()
	local source = self.macroIcons or {}
	if query == "" then
		picker.icons = source
	else
		local names = self.iconNames or {}
		local list = {}
		for index = 1, #source do
			local file = source[index]
			local name = names[file]
			local hay = name and string.lower(name) or ""
			if string.find(hay, query, 1, true) or string.find(tostring(file), query, 1, true) then
				list[#list + 1] = file
			end
		end
		if not self.iconCatalogSorted then
			table.sort(list, function(a, b)
				return ns:IconNameLess(a, b)
			end)
		end
		picker.icons = list
	end
	picker.laidHeight = nil
	if picker.hint then
		picker.hint:SetText(self:IconPickerHint())
	end
	self:LayoutIconPicker()
	if resetScroll and picker.holder and picker.holder.slider then
		picker.holder.slider:SetValue(0)
	end
	self:RefreshIconPicker()
end

function ns:IconPickerHint()
	local total = #(self.macroIcons or {})
	local query = self:IconQuery()
	if query ~= "" then
		local shown = self.iconPicker and self.iconPicker.icons
		local count = shown and #shown or 0
		if self.iconCatalogDone then
			return count .. " matches"
		end
		return "Loading… " .. count .. " matches"
	end
	if self.iconCatalogDone then
		return total .. " icons, A to Z. Click one, or click an item in the bank."
	end
	return "Loading icons… " .. total
end

function ns:HideIconPicker()
	self.iconPick = nil
	if self.iconPicker then
		self.iconPicker:Hide()
	end
end

function ns:ShowIconPicker(bagID)
	local bag = self:GetBag(bagID)
	if not bag or bag.system then
		return
	end
	self.iconPick = bagID
	local picker = self.iconPicker
	if not picker then
		picker = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
		picker:SetFrameStrata("DIALOG")
		picker:SetToplevel(true)
		picker:SetClampedToScreen(true)
		picker:EnableMouse(true)
		picker:SetSize(300, 120)
		picker.title = picker:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		picker.title:SetPoint("TOP", 0, -12)
		picker.hint = picker:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		picker.hint:SetPoint("TOP", picker.title, "BOTTOM", 0, -4)
		picker.hint:SetText("Scroll the list, or click an item in the bank.")
		picker.hint:SetTextColor(0.8, 0.8, 0.8)
		local close = CreateFrame("Button", nil, picker, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", 2, 2)
		close:SetScript("OnClick", function()
			ns:HideIconPicker()
		end)
		local searchOK, search = pcall(CreateFrame, "EditBox", nil, picker, "SearchBoxTemplate")
		if not searchOK or not search then
			search = CreateFrame("EditBox", nil, picker, "BackdropTemplate")
			search:SetFontObject(ChatFontNormal)
			search:SetTextInsets(22, 8, 0, 0)
			search:SetAutoFocus(false)
			local searchIcon = search:CreateTexture(nil, "OVERLAY")
			searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
			searchIcon:SetPoint("LEFT", 6, 0)
			searchIcon:SetSize(12, 12)
			search.placeholder = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
			search.placeholder:SetPoint("LEFT", 22, 0)
			search.placeholder:SetText("Search icons")
		elseif search.Instructions then
			search.Instructions:SetText("Search icons")
			search:SetAutoFocus(false)
		else
			search:SetAutoFocus(false)
		end
		search:SetPoint("TOPLEFT", 14, -46)
		search:SetPoint("TOPRIGHT", -14, -46)
		search:SetHeight(20)
		local function OnIconSearchChanged(box)
			local text = box:GetText()
			if box.placeholder then
				box.placeholder:SetShown(ns.IsSecret(text) or text == "")
			end
			if ns.iconPicker and ns.iconPicker:IsShown() then
				ns:ApplyIconFilter(true)
			end
		end
		if search.HookScript then
			search:HookScript("OnTextChanged", OnIconSearchChanged)
		else
			search:SetScript("OnTextChanged", OnIconSearchChanged)
		end
		search:SetScript("OnEscapePressed", function(box)
			local text = box:GetText()
			if not ns.IsSecret(text) and text ~= "" then
				box:SetText("")
			end
			box:ClearFocus()
		end)
		search:SetScript("OnEnterPressed", function(box)
			box:ClearFocus()
		end)
		picker.search = search
		local holder, scroll, content, updateRange = self:CreateScrollArea(picker)
		holder:SetPoint("TOPLEFT", 12, -74)
		holder:SetPoint("BOTTOMRIGHT", -8, 12)
		scroll.onVisible = function()
			ns:RefreshIconPicker()
		end
		picker.holder = holder
		picker.scroll = scroll
		picker.content = content
		picker.updateRange = updateRange
		picker.buttons = {}
		picker:SetScript("OnHide", function()
			ns.iconPick = nil
		end)
		picker:SetScript("OnUpdate", function()
			local changed = false
			if not ns.iconCatalogDone then
				changed = ns:PumpIconCatalog()
			end
			if ns.iconCatalogDone and not ns.iconCatalogSorted then
				ns:SortIconCatalog()
				picker:SetScript("OnUpdate", nil)
				ns:ApplyIconFilter(true)
				return
			end
			if not changed then
				return
			end
			if ns:IconQuery() ~= "" then
				ns:ApplyIconFilter(false)
			elseif ns.iconCatalogGrew then
				picker.icons = ns.macroIcons
				picker.hint:SetText(ns:IconPickerHint())
				ns:LayoutIconPicker()
				ns:RefreshIconPicker()
			end
		end)
		self.iconPicker = picker
	end
	local backdrop = self:BuildBackdrop()
	local color = self:Settings().backdropColor
	picker.backdropInfo = backdrop
	if picker.ApplyBackdrop then
		pcall(picker.ApplyBackdrop, picker)
	elseif picker.SetBackdrop then
		pcall(picker.SetBackdrop, picker, backdrop)
	end
	if picker.SetBackdropColor and color then
		pcall(picker.SetBackdropColor, picker, color[1], color[2], color[3], color[4])
	end
	if picker.SetBackdropBorderColor then
		pcall(picker.SetBackdropBorderColor, picker, 1, 1, 1, 1)
	end
	picker.title:SetText(bag.name)
	self:EnsureIconCatalog()
	if self.iconCatalogDone and not self.iconCatalogSorted then
		self:SortIconCatalog()
	end
	picker:SetSize(12 + ICON_COLS * ICON_STRIDE + 22, 460)
	picker:ClearAllPoints()
	if self.frame then
		picker:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", -8, 0)
	else
		picker:SetPoint("CENTER")
	end
	picker:Show()
	self:ApplyIconFilter(true)
end

function ns:LayoutIconPicker()
	local picker = self.iconPicker
	if not picker then
		return
	end
	local count = #(picker.icons or {})
	local rows = math.ceil(count / ICON_COLS)
	if rows < 1 then
		rows = 1
	end
	local height = rows * ICON_STRIDE
	if picker.laidHeight == height then
		return
	end
	picker.laidHeight = height
	picker.content:SetSize(ICON_COLS * ICON_STRIDE, height)
	picker.updateRange(height)
end

function ns:RefreshIconPicker()
	local picker = self.iconPicker
	if not picker or not picker:IsShown() then
		return
	end
	local icons = picker.icons or {}
	local scroll = picker.scroll
	local content = picker.content
	local offset = scroll:GetVerticalScroll()
	if ns.IsSecret(offset) or type(offset) ~= "number" then
		offset = 0
	end
	local viewH = scroll:GetHeight()
	if ns.IsSecret(viewH) or type(viewH) ~= "number" or viewH < 1 then
		viewH = 360
	end
	local firstRow = math.floor(offset / ICON_STRIDE)
	if firstRow < 0 then
		firstRow = 0
	end
	local visibleRows = math.ceil(viewH / ICON_STRIDE) + 2
	local totalRows = math.ceil(#icons / ICON_COLS)
	local buttons = picker.buttons
	local shown = 0
	for rowOffset = 0, visibleRows - 1 do
		local row = firstRow + rowOffset
		if row < totalRows then
			for col = 0, ICON_COLS - 1 do
				local index = row * ICON_COLS + col + 1
				if index <= #icons then
					shown = shown + 1
					local button = buttons[shown]
					if not button then
						button = CreateFrame("Button", nil, content)
						button:SetSize(ICON_SIZE, ICON_SIZE)
						button:EnableMouseWheel(true)
						button.slot = button:CreateTexture(nil, "BACKGROUND")
						button.slot:SetAllPoints()
						button.icon = button:CreateTexture(nil, "ARTWORK")
						button.icon:SetPoint("TOPLEFT", 2, -2)
						button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
						button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
						button:SetScript("OnClick", function(self)
							if ns.iconPick and self.file then
								ns:SetBagIcon(ns.iconPick, self.file)
							end
							ns:HideIconPicker()
						end)
						button:SetScript("OnMouseWheel", function(_, delta)
							local slider = picker.holder.slider
							local minValue, maxValue = slider:GetMinMaxValues()
							local value = slider:GetValue() - delta * ICON_STRIDE * 3
							if ns.IsSecret(value) or type(value) ~= "number" then
								return
							end
							if value < minValue then
								value = minValue
							end
							if value > maxValue then
								value = maxValue
							end
							slider:SetValue(value)
						end)
						button:SetScript("OnEnter", function(self)
							if not GameTooltip then
								return
							end
							GameTooltip:SetOwner(self, "ANCHOR_NONE")
							local name = ns.iconNames and ns.iconNames[self.file]
							name = ns.SafeString(name)
							if name ~= "" then
								GameTooltip:SetText(name, 1, 0.82, 0)
								GameTooltip:AddLine("Use this icon", 0.8, 0.8, 0.8)
							else
								GameTooltip:SetText("Use this icon", 1, 0.82, 0)
							end
							ns:AnchorTooltip(self)
							GameTooltip:Show()
						end)
						button:SetScript("OnLeave", function()
							if GameTooltip then
								GameTooltip:Hide()
							end
						end)
						buttons[shown] = button
					end
					self:ApplySlotTexture(button.slot)
					button.file = icons[index]
					button.icon:SetTexture(icons[index])
					button:ClearAllPoints()
					button:SetPoint("TOPLEFT", content, "TOPLEFT", col * ICON_STRIDE, -(row * ICON_STRIDE))
					button:Show()
				end
			end
		end
	end
	for index = shown + 1, #buttons do
		buttons[index]:Hide()
	end
end

function ns:Acquire(pool, factory)
	local index = pool.used + 1
	pool.used = index
	local widget = pool[index]
	if not widget then
		widget = factory()
		pool[index] = widget
	end
	widget:Show()
	return widget
end

function ns:Release(pool)
	if not pool then
		return
	end
	for i = 1, #pool do
		pool[i]:Hide()
	end
	pool.used = 0
end

function ns:CreateItemButton(parent)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(40, 40)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:EnableMouseWheel(true)

	button.quality = button:CreateTexture(nil, "BACKGROUND")
	button.quality:SetPoint("TOPLEFT", -1, 1)
	button.quality:SetPoint("BOTTOMRIGHT", 1, -1)

	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetPoint("TOPLEFT", 1, -1)
	button.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	button.hover = button:CreateTexture(nil, "HIGHLIGHT")
	button.hover:SetAllPoints(button.icon)
	Paint(button.hover, 1, 1, 1, 0.28)

	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	button.count:SetPoint("BOTTOMRIGHT", -1, 2)

	button:SetScript("OnMouseDown", function(self)
		self.didDrag = false
		self.receivedDrag = false
	end)
	button:SetScript("OnDragStart", function(self)
		self.didDrag = true
		ns.dropBag = nil
		if self.item and not GetCursorInfo() then
			ns:BeginItemDrag(self.item)
		end
	end)
	button:SetScript("OnDragStop", function()
		local bagID = ns:BagUnderCursor() or ns.dropBag
		ns.dropBag = nil
		if bagID and bagID ~= "all" then
			ns:AssignCursorToBag(bagID)
		end
	end)
	button:SetScript("OnReceiveDrag", function(self)
		self.receivedDrag = true
		if self.item and GetCursorInfo() then
			ns:PlaceOnItem(self.item)
		end
	end)
	button:SetScript("OnMouseWheel", function(_, delta)
		if ns.itemWheel then
			ns.itemWheel(delta)
		end
	end)
	button:SetScript("OnEnter", function(self)
		if ns.pending or GetCursorInfo() == "item" then
			ns.dropBag = nil
		end
		local item = self.item
		if not item then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		local shown = false
		if item.where == "equipped" then
			shown = pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", item.slot)
		elseif item.bag ~= nil then
			shown = pcall(GameTooltip.SetBagItem, GameTooltip, item.bag, item.slot)
		end
		if not shown then
			GameTooltip:Hide()
			return
		end
		local filed = ns:GetBag(ns:BagForItem(item))
		if filed then
			GameTooltip:AddLine("Filed in: " .. filed.name, 0.85, 0.72, 0.35)
		end
		GameTooltip:AddLine("Drag onto a bag tab to file every copy.", 0.7, 0.7, 0.7)
		if ns.iconPick then
			GameTooltip:AddLine("Click to use this icon on the bag.", 0.4, 1, 0.4)
		end
		GameTooltip:AddLine("Right-click to pick a bag. This item only files one piece.", 0.7, 0.7, 0.7)
		GameTooltip:AddLine("Alt-click withdraws it to your bags.", 0.7, 0.7, 0.7)
		ns:AnchorTooltip(self)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	button:SetScript("OnClick", function(self, mouseButton)
		local item = self.item
		if not item then
			return
		end
		if self.receivedDrag then
			self.receivedDrag = false
			return
		end
		if GetCursorInfo() then
			ns:PlaceOnItem(item)
			return
		end
		if self.didDrag then
			self.didDrag = false
			return
		end
		if mouseButton == "RightButton" then
			ns:ShowItemMenu(item)
			return
		end
		if ns.iconPick then
			local icon = ns.SafeNumber(item.icon) or ns:BagFileID(item.itemID)
			if icon then
				ns:SetBagIcon(ns.iconPick, icon)
				ns:HideIconPicker()
			end
			return
		end
		if item.link ~= "" and Modified("CHATLINK") and ChatEdit_InsertLink then
			ChatEdit_InsertLink(item.link)
			return
		end
		if item.link ~= "" and Modified("DRESSUP") and DressUpItemLink then
			DressUpItemLink(item.link)
			return
		end
		if IsAltKeyDown() then
			if item.where == "equipped" then
				ns:Print("Unequip it before moving it into the bank.")
			elseif not ns.bankOpen then
				ns:Print("Open the bank before depositing.")
			elseif item.bag ~= nil then
				pcall(C_Container.UseContainerItem, item.bag, item.slot)
			end
			return
		end
		if item.where ~= "equipped" and item.bag ~= nil and (item.stackCount or 1) > 1 and Modified("SPLITSTACK") then
			if StackSplitFrame and StackSplitFrame.OpenStackSplitFrame then
				local opened = pcall(StackSplitFrame.OpenStackSplitFrame, StackSplitFrame, item.stackCount, self)
				if opened then
					return
				end
			end
		end
		ns:BeginItemDrag(item)
	end)
	function button:SplitStack(split)
		local item = self.item
		split = tonumber(split)
		if item and item.bag ~= nil and split and split > 0 then
			pcall(C_Container.SplitContainerItem, item.bag, item.slot, split)
		end
	end
	return button
end

function ns:BagUnderCursor()
	local foci
	if GetMouseFoci then
		foci = GetMouseFoci()
	elseif GetMouseFocus then
		foci = { GetMouseFocus() }
	end
	if type(foci) ~= "table" then
		return nil
	end
	for i = 1, #foci do
		local frame = foci[i]
		local guard = 0
		while frame and guard < 8 do
			if frame.bagID and frame.bagID ~= "all" then
				return frame.bagID
			end
			frame = frame.GetParent and frame:GetParent() or nil
			guard = guard + 1
		end
	end
	return nil
end

function ns:CreateHeader(parent)
	local header = CreateFrame("Button", nil, parent)
	header:SetHeight(24)
	header:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	header.bar = header:CreateTexture(nil, "ARTWORK")
	header.bar:SetPoint("LEFT")
	header.bar:SetSize(4, 16)
	header.bar:Hide()
	header.mark = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header.mark:SetPoint("LEFT", 2, 0)
	header.mark:SetText("-")
	header.name = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header.name:SetPoint("LEFT", header.mark, "RIGHT", 6, 0)
	header.name:SetJustifyH("LEFT")
	header.count = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	header.count:SetPoint("RIGHT", -4, 0)
	header.count:SetTextColor(0.75, 0.7, 0.6)
	header.glow = header:CreateTexture(nil, "BACKGROUND")
	header.glow:SetAllPoints()
	Paint(header.glow, 1, 0.82, 0.4, 0.16)
	header.glow:Hide()
	header:SetScript("OnEnter", function(self)
		if self.bagID and (ns.pending or GetCursorInfo() == "item") then
			ns.dropBag = self.bagID
			return
		end
		if self.bagID and GameTooltip then
			GameTooltip:SetOwner(self, "ANCHOR_NONE")
			GameTooltip:SetText(self.name:GetText() or "Bag", 1, 0.82, 0)
			GameTooltip:AddLine("Click to collapse or open this bag.", 1, 1, 1)
			GameTooltip:AddLine("Drag an item here to file every copy.", 0.7, 0.7, 0.7)
			ns:AnchorTooltip(self)
			GameTooltip:Show()
		end
	end)
	header:SetScript("OnLeave", function(self)
		if GameTooltip then
			GameTooltip:Hide()
		end
		if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
			return
		end
		if ns.dropBag == self.bagID then
			ns.dropBag = nil
		end
	end)
	header:SetScript("OnReceiveDrag", function(self)
		if self.bagID then
			ns:AssignCursorToBag(self.bagID)
		end
	end)
	header:SetScript("OnMouseUp", function(self, button)
		if self.bagID and (GetCursorInfo() or ns.pending) then
			ns:AssignCursorToBag(self.bagID)
			return
		end
		if button == "LeftButton" and self.bagID then
			ns:ToggleBagCollapsed(self.bagID)
		end
	end)
	header:SetScript("OnMouseWheel", function(_, delta)
		if ns.itemWheel then
			ns.itemWheel(delta)
		end
	end)
	return header
end

function ns:CreateBagTab(parent)
	local tab = CreateFrame("Button", nil, parent)
	local tabSize = ns:Settings().tabSize
	tab:SetSize(tabSize, tabSize)
	tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	tab.slot = tab:CreateTexture(nil, "BACKGROUND")
	tab.slot:SetPoint("TOPLEFT")
	SetAtlasOrTexture(tab.slot, "bags-item-slot64", "Interface\\Buttons\\UI-Quickslot2")
	tab.icon = tab:CreateTexture(nil, "ARTWORK")
	tab.icon:SetPoint("TOPLEFT", tab.slot, "TOPLEFT", 3, -3)
	tab.icon:SetPoint("BOTTOMRIGHT", tab.slot, "BOTTOMRIGHT", -3, 3)
	tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	tab.checked = tab:CreateTexture(nil, "OVERLAY")
	tab.checked:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
	tab.checked:SetBlendMode("ADD")
	tab.checked:SetPoint("CENTER", tab.slot, "CENTER")
	tab.checked:SetSize(tabSize + 18, tabSize + 18)
	tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	tab.label:SetPoint("LEFT", tab.slot, "RIGHT", 6, 0)
	tab.label:SetWidth(BAG_LABEL_W)
	tab.label:SetJustifyH("LEFT")
	tab.label:SetWordWrap(false)
	tab.checked:Hide()
	tab.hover = tab:CreateTexture(nil, "HIGHLIGHT")
	SetAtlasOrTexture(tab.hover, "bags-item-slot64-hover", "Interface\\Buttons\\ButtonHilight-Square")
	tab.hover:SetAllPoints(tab.icon)
	tab.hover:SetBlendMode("ADD")
	tab.count = tab:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	tab.count:SetPoint("BOTTOMRIGHT", tab.slot, "BOTTOMRIGHT", -3, 4)
	tab.count:SetJustifyH("RIGHT")
	local function MakeCaret(texture, pushed, disabled, delta, tip)
		local button = CreateFrame("Button", nil, tab)
		button:SetSize(14, 14)
		button.delta = delta
		button:SetNormalTexture(texture)
		button:SetPushedTexture(pushed)
		button:SetDisabledTexture(disabled)
		button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
		local highlight = button:GetHighlightTexture()
		if highlight then
			highlight:SetBlendMode("ADD")
		end
		button:SetScript("OnClick", function(self)
			if self.bagID then
				ns:MoveBag(self.bagID, self.delta)
			end
		end)
		button:SetScript("OnEnter", function(self)
			if not GameTooltip then
				return
			end
			GameTooltip:SetOwner(self, "ANCHOR_NONE")
			GameTooltip:SetText(tip, 1, 0.82, 0)
			ns:AnchorTooltip(self)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function()
			if GameTooltip then
				GameTooltip:Hide()
			end
		end)
		return button
	end
	tab.up = MakeCaret(
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Up",
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Down",
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-Disabled",
		-1,
		"Move up"
	)
	tab.down = MakeCaret(
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up",
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down",
		"Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled",
		1,
		"Move down"
	)
	tab.down:SetPoint("BOTTOMRIGHT", -1, 1)
	tab.up:SetPoint("BOTTOM", tab.down, "TOP", 0, 0)
	tab.glow = tab:CreateTexture(nil, "OVERLAY")
	tab.glow:SetAllPoints(tab.icon)
	Paint(tab.glow, 1, 0.82, 0.25, 0.45)
	tab.glow:Hide()
	tab:SetScript("OnEnter", function(self)
		if self.bagID and self.bagID ~= "all" and (ns.pending or GetCursorInfo() == "item") then
			ns.dropBag = self.bagID
		end
		local bag = self.bag
		if not bag or not GameTooltip then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		GameTooltip:SetText(bag.name or "Bag", 1, 0.82, 0)
		if self.bagID ~= "all" then
			GameTooltip:AddLine("Drag an item here to file every copy.", 1, 1, 1)
		end
		if not bag.system then
			GameTooltip:AddLine("Right-click to rename, change the icon, or delete.", 0.7, 0.7, 0.7)
		end
		ns:AnchorTooltip(self)
		GameTooltip:Show()
	end)
	tab:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
		if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
			return
		end
		if ns.dropBag == self.bagID then
			ns.dropBag = nil
		end
	end)
	tab:SetScript("OnReceiveDrag", function(self)
		if self.bagID and self.bagID ~= "all" then
			ns:AssignCursorToBag(self.bagID)
		end
	end)
	tab:SetScript("OnMouseUp", function(self, mouseButton)
		if self.bagID and self.bagID ~= "all" and (GetCursorInfo() or ns.pending) then
			ns:AssignCursorToBag(self.bagID)
			return
		end
		if (self.up and self.up:IsShown() and self.up:IsMouseOver()) or (self.down and self.down:IsShown() and self.down:IsMouseOver()) then
			return
		end
		if mouseButton == "RightButton" then
			if self.bag and not self.bag.system then
				ns:ShowBagMenu(self.bag)
			end
			return
		end
		if self.bagID then
			ns.char.view = self.bagID
			ns:RequestRefresh()
		end
	end)
	tab:SetScript("OnMouseWheel", function(_, delta)
		if ns.bagWheel then
			ns.bagWheel(delta)
		end
	end)
	return tab
end

function ns:ApplyBagTab(tab, bag, selected, count)
	local settings = self:Settings()
	local size = settings.tabSize
	tab:SetSize(self:BagTabWidth(), size)
	tab.checked:SetSize(size + 18, size + 18)
	self:ApplySlotTexture(tab.slot)
	tab.slot:ClearAllPoints()
	tab.slot:SetPoint("TOPLEFT")
	tab.slot:SetSize(size, size)
	tab.bag = bag
	tab.bagID = bag.id
	tab.icon:SetTexture(self:BagIcon(bag))
	tab.label:SetText(bag.name or "")
	local text = settings.textColor
	if selected then
		tab.label:SetTextColor(1, 0.82, 0)
	else
		tab.label:SetTextColor(text[1], text[2], text[3])
	end
	tab.checked:SetShown(selected)
	local caret = math.floor((size - 2) / 2)
	if caret < 8 then
		caret = 8
	elseif caret > 16 then
		caret = 16
	end
	tab.up:SetSize(caret, caret)
	tab.down:SetSize(caret, caret)
	if bag.system then
		tab.up:Hide()
		tab.down:Hide()
		tab.label:SetWidth(BAG_LABEL_W)
	else
		local index = self:BagIndex(bag.id)
		local total = self.char and self.char.bags and #self.char.bags or 0
		tab.up.bagID = bag.id
		tab.down.bagID = bag.id
		if index ~= nil and index > 1 then
			tab.up:Enable()
		else
			tab.up:Disable()
		end
		if index ~= nil and index < total then
			tab.down:Enable()
		else
			tab.down:Disable()
		end
		tab.up:Show()
		tab.down:Show()
		tab.label:SetWidth(BAG_LABEL_W - caret - 4)
	end
	if settings.showCounts and count and count > 0 then
		tab.count:SetText(count)
		tab.count:Show()
	else
		tab.count:Hide()
	end
end

function ns:UpdateDropHighlights()
	local hot = self.cursorHasItem
	local tabs = self.activeBagTabs or {}
	for i = 1, #tabs do
		local tab = tabs[i]
		tab.glow:SetShown(hot and tab.bagID ~= "all")
	end
	local headers = self.activeHeaders or {}
	for i = 1, #headers do
		headers[i].glow:SetShown(hot)
	end
end

function ns:StyleSlider(slider)
	if not slider or not slider.thumb then
		return
	end
	slider.track:SetTexture("Interface\\Buttons\\UI-SliderBar-Background")
	slider.track:SetVertexColor(1, 1, 1, 0.8)
	slider.thumb:SetTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
	slider.thumb:SetVertexColor(1, 1, 1, 1)
end

function ns:StyleItemButton(button)
	local size = self:ItemMetrics()
	button:SetSize(size, size)
	if not button.slot then
		button.slot = button:CreateTexture(nil, "BACKGROUND")
	end
	self:ApplySlotTexture(button.slot)
	button.icon:ClearAllPoints()
	button.icon:SetPoint("TOPLEFT", 3, -3)
	button.icon:SetPoint("BOTTOMRIGHT", -3, 3)
	button.quality:ClearAllPoints()
	button.quality:SetAllPoints(button.icon)
	button.quality:SetTexture("Interface\\Common\\WhiteIconFrame")
	button.quality:SetBlendMode("BLEND")
	button.hover:ClearAllPoints()
	SetAtlasOrTexture(button.hover, "bags-item-slot64-hover", "Interface\\Buttons\\ButtonHilight-Square")
	button.hover:SetAllPoints(button.icon)
	button.hover:SetBlendMode("ADD")
	button.hover:SetVertexColor(1, 1, 1, 0.6)
end

function ns:ApplyItemButton(button, item)
	self:StyleItemButton(button)
	button.item = item
	button.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	if button.icon.SetDesaturated then
		button.icon:SetDesaturated(item.isLocked and true or false)
	end
	if item.stackCount and item.stackCount > 1 then
		button.count:SetText(item.stackCount)
		button.count:Show()
	else
		button.count:SetText("")
		button.count:Hide()
	end
	local r, g, b = self:QualityColor(item.quality)
	button.quality:SetTexture("Interface\\Common\\WhiteIconFrame")
	button.quality:ClearAllPoints()
	button.quality:SetAllPoints(button.icon)
	button.quality:SetVertexColor(r, g, b, 1)
	button.quality:SetBlendMode("BLEND")
	button.quality:Show()
end

function ns:DropOnEmptySlot(bagID)
	if not bagID or bagID == "all" or bagID == "allitems" or bagID == "unsorted" then
		return
	end
	self:AssignCursorToBag(bagID)
end

function ns:CreateEmptySlot(parent)
	local slot = CreateFrame("Button", nil, parent)
	slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	slot:RegisterForDrag("LeftButton")
	slot.texture = slot:CreateTexture(nil, "BACKGROUND")
	self:ApplySlotTexture(slot.texture)
	slot:SetScript("OnReceiveDrag", function(self)
		ns:DropOnEmptySlot(self.bagID)
	end)
	slot:SetScript("OnMouseUp", function(self)
		if GetCursorInfo() or ns.pending then
			ns:DropOnEmptySlot(self.bagID)
		end
	end)
	slot:SetScript("OnEnter", function(self)
		local custom = self.bagID and self.bagID ~= "unsorted" and self.bagID ~= "all"
		if custom and (ns.pending or GetCursorInfo() == "item") then
			ns.dropBag = self.bagID
		end
		if not GameTooltip then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		if custom then
			local bag = ns:GetBag(self.bagID)
			GameTooltip:SetText(bag and bag.name or "Bag", 1, 0.82, 0)
			GameTooltip:AddLine("Drop an item here to file every copy into this bag.", 1, 1, 1)
		else
			GameTooltip:SetText("Empty bank slot", 1, 0.82, 0)
		end
		ns:AnchorTooltip(self)
		GameTooltip:Show()
	end)
	slot:SetScript("OnLeave", function(self)
		if GameTooltip then
			GameTooltip:Hide()
		end
		if IsMouseButtonDown and IsMouseButtonDown("LeftButton") then
			return
		end
		if ns.dropBag == self.bagID then
			ns.dropBag = nil
		end
	end)
	slot:SetScript("OnMouseWheel", function(_, delta)
		if ns.itemWheel then
			ns.itemWheel(delta)
		end
	end)
	return slot
end

function ns:SortItems(items)
	table.sort(items, function(a, b)
		local aq = a.quality or 0
		local bq = b.quality or 0
		if aq ~= bq then
			return aq > bq
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		return (a.slot or 0) < (b.slot or 0)
	end)
end

function ns:MatchesSearch(item)
	local query = self.search
	if query == nil or query == "" then
		return true
	end
	return item.name:lower():find(query, 1, true) ~= nil
end

function ns:EmptyText()
	local view = self.char.view
	if self.search ~= "" then
		return "Nothing matches that search."
	end
	if not self.bankOpen then
		return "Open a banker to see the items stored there."
	end
	if view ~= "all" and view ~= "unsorted" then
		return "This bag is empty.\nDrag bank items onto its tab."
	end
	if #self.char.bags == 0 then
		return "The bank is one pile until you make a bag.\nUse the + tab, then drag items onto it."
	end
	return "The bank is empty."
end

function ns:UpdateVisibleItems()
	local entries = self.viewEntries
	local scroll = self.itemScroll
	if not entries or not scroll then
		return
	end
	local scrollY = scroll:GetVerticalScroll() or 0
	local viewH = scroll:GetHeight()
	if not viewH or viewH < 1 then
		viewH = 400
	end
	local y0 = scrollY - 24
	local y1 = scrollY + viewH + 24
	local first, last
	for i = 1, #entries do
		local entry = entries[i]
		if entry.y + entry.h >= y0 and entry.y <= y1 then
			if not first then
				first = i
			end
			last = i
		end
	end
	if not self.forceVisible and first == self.visibleFirst and last == self.visibleLast then
		return
	end
	self.forceVisible = false
	self.visibleFirst = first
	self.visibleLast = last
	if GameTooltip and GameTooltip.GetOwner then
		local owner = GameTooltip:GetOwner()
		if owner and owner.item then
			GameTooltip:Hide()
		end
	end

	self:Release(self.itemButtons)
	self:Release(self.emptySlots)
	self:Release(self.headers)
	self.activeHeaders = {}
	if not first then
		self:UpdateDropHighlights()
		return
	end

	local width = self.itemWidth or 660
	local size, pad = self:ItemMetrics()
	local stride = size + pad
	for i = first, last do
		local entry = entries[i]
		if entry.kind == "header" then
			local header = self:Acquire(self.headers, function()
				return self:CreateHeader(self.itemContent)
			end)
			header.bagID = entry.bagID
			header:ClearAllPoints()
			header:SetPoint("TOPLEFT", self.itemContent, "TOPLEFT", 0, -entry.y)
			header:SetSize(width, entry.h)
			header.bar:Hide()
			header.mark:SetText(entry.collapsed and "+" or "-")
			header.name:SetText(entry.name)
			header.count:SetText(entry.count)
			header.glow:Hide()
			self.activeHeaders[#self.activeHeaders + 1] = header
		else
			local items = entry.items
			local col = 1
			for i = 1, #items do
				local button = self:Acquire(self.itemButtons, function()
					return self:CreateItemButton(self.itemContent)
				end)
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", self.itemContent, "TOPLEFT", (col - 1) * stride, -entry.y)
				self:ApplyItemButton(button, items[i])
				col = col + 1
			end
			local empties = entry.empties or 0
			for _ = 1, empties do
				local slot = self:Acquire(self.emptySlots, function()
					return self:CreateEmptySlot(self.itemContent)
				end)
				slot.bagID = entry.bagID
				slot:SetSize(size, size)
				slot:ClearAllPoints()
				slot:SetPoint("TOPLEFT", self.itemContent, "TOPLEFT", (col - 1) * stride, -entry.y)
				self:ApplySlotTexture(slot.texture)
				col = col + 1
			end
		end
	end
	self:UpdateDropHighlights()
end

function ns:Refresh()
	if not self.frame or not self.char then
		return
	end
	self.char.tab = "bank"

	local items = {}
	local bankClosed = not self.bankOpen
	if not bankClosed then
		items = self:Scan("bank")
	end

	local visible = {}
	local counts = { all = 0 }
	for i = 1, #items do
		local item = items[i]
		if self:MatchesSearch(item) then
			visible[#visible + 1] = item
			local bagID = self:BagForItem(item)
			counts[bagID] = (counts[bagID] or 0) + 1
			counts.all = counts.all + 1
		end
	end

	local view = self.char.view
	if view ~= "all" and not self:GetBag(view) then
		view = "all"
		self.char.view = view
	end

	self:Release(self.bagTabs)
	self.activeBagTabs = {}
	local sidebar = self:OrderedBags(true)

	local tabSize = self:Settings().tabSize
	local tabGap = self:Settings().tabSpacing
	local tabY = 0
	for i = 1, #sidebar do
		local bag = sidebar[i]
		local tab = self:Acquire(self.bagTabs, function()
			return self:CreateBagTab(self.bagContent)
		end)
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", self.bagContent, "TOPLEFT", 0, -tabY)
		self:ApplyBagTab(tab, bag, view == bag.id, counts[bag.id] or 0)
		tab.glow:Hide()
		self.activeBagTabs[#self.activeBagTabs + 1] = tab
		tabY = tabY + tabSize + tabGap
	end
	self.bagContent:SetWidth(self:BagTabWidth())
	self.bagContent:SetHeight(math.max(tabY, 1))
	self.updateBagScroll(tabY)

	local titleBag = view == "all" and { name = "All" } or self:GetBag(view)
	if self.bagTitle then
		self.bagTitle:SetText(titleBag and titleBag.name or "Bank")
	end

	local groups = {}
	local order = {}
	if view == "all" then
		local bags = self:OrderedBags(false)
		for i = 1, #bags do
			order[#order + 1] = bags[i].id
		end
	else
		order[1] = view
	end
	if bankClosed then
		order = {}
	end
	for i = 1, #visible do
		local item = visible[i]
		local bagID = self:BagForItem(item)
		local group = groups[bagID]
		if not group then
			group = {}
			groups[bagID] = group
		end
		group[#group + 1] = item
	end
	local flatAll = view == "all" and self:Settings().showAllItems and not bankClosed
	if flatAll then
		order = { "allitems" }
		groups = { allitems = visible }
	end

	local width, _, cols = self:GridSize()
	local size, pad = self:ItemMetrics()
	local stride = size + pad

	local entries = {}
	local y = 0
	local itemsShown = 0
	local headersShown = 0
	local slotsDrawn = false
	local freeSlots = self.search == "" and self:BankFreeSlots() or 0
	for i = 1, #order do
		local bagID = order[i]
		local group = groups[bagID] or {}
		local openSlots = bagID == "unsorted" and freeSlots or 0
		local showGroup = #group > 0 or openSlots > 0 or view ~= "all" or (self.search == "" and bagID ~= "unsorted")
		if showGroup then
			self:SortItems(group)
			local bag = self:GetBag(bagID)
			local stacks = bagID == "allitems" and #group or (counts[bagID] or 0)
			local collapsed = view == "all" and self:IsBagCollapsed(bagID)
			local countText = stacks == 1 and "1 item" or (tostring(stacks) .. " items")
			if bagID == "unsorted" and self.search == "" then
				countText = countText .. ", " .. tostring(openSlots) .. " open"
			end
			if view == "all" then
				local headerName = bag and bag.name or bagID
				if bagID == "allitems" then
					headerName = "All"
				end
				entries[#entries + 1] = {
					kind = "header",
					y = y,
					h = 22,
					bagID = bagID,
					name = headerName,
					count = countText,
					collapsed = collapsed,
				}
				headersShown = headersShown + 1
				y = y + 24
			end
			if not collapsed then
				local emptyCount = 0
				if bagID == "unsorted" then
					emptyCount = openSlots
				elseif bagID == "allitems" then
					emptyCount = 0
				elseif #group == 0 then
					if self.search == "" then
						emptyCount = cols
					end
				else
					local remainder = #group % cols
					if remainder ~= 0 then
						emptyCount = cols - remainder
					end
				end
				local rowEntry = nil
				local rowItems = nil
				local drew = false
				local function NewRow()
					rowItems = {}
					rowEntry = {
						kind = "row",
						y = y,
						h = stride,
						items = rowItems,
						empties = 0,
						bagID = bagID,
					}
					entries[#entries + 1] = rowEntry
					y = y + stride
					drew = true
					slotsDrawn = true
				end
				for index = 1, #group do
					if (index - 1) % cols == 0 then
						NewRow()
					end
					rowItems[#rowItems + 1] = group[index]
					itemsShown = itemsShown + 1
				end
				local left = emptyCount
				if rowEntry and #rowItems < cols and left > 0 then
					local fit = cols - #rowItems
					if fit > left then
						fit = left
					end
					rowEntry.empties = fit
					left = left - fit
				end
				while left > 0 do
					NewRow()
					local fit = cols
					if fit > left then
						fit = left
					end
					rowEntry.empties = fit
					left = left - fit
				end
				if drew then
					y = y + 8
				end
			end
		end
	end

	self.viewEntries = entries
	self.itemWidth = width
	self.visibleFirst = nil
	self.visibleLast = nil
	self.forceVisible = true
	self.itemContent:SetWidth(width)
	self.itemContent:SetHeight(math.max(y, 1))
	self.updateItemScroll(y)
	self:UpdateVisibleItems()

	if itemsShown == 0 and not slotsDrawn and (headersShown == 0 or self.search ~= "") then
		self.emptyText:SetText(self:EmptyText())
		self.emptyText:Show()
	else
		self.emptyText:Hide()
	end

	local selected = view ~= "all" and view ~= "unsorted" and self:GetBag(view)
	if selected and self.bankOpen then
		self.transferButton:Show()
	else
		self.transferButton:Hide()
	end
	if self.collapseAll then
		local showBar = view == "all" and self.bankOpen and not self:Settings().showAllItems
		self.collapseAll:SetShown(showBar)
		self.openAll:SetShown(showBar)
	end
	self:LayoutPaneButtons()
	self:UpdateDropHighlights()
	self:RefreshBankBags()
end

local COIN_ICONS = {
	{ icon = "Interface\\MoneyFrame\\UI-GoldIcon", size = 10000 },
	{ icon = "Interface\\MoneyFrame\\UI-SilverIcon", size = 100 },
	{ icon = "Interface\\MoneyFrame\\UI-CopperIcon", size = 1 },
}

local function CoinParts(amount)
	amount = ns.SafeNumber(amount)
	if not amount or amount < 0 then
		return nil
	end
	amount = math.floor(amount)
	local gold = math.floor(amount / 10000)
	local silver = math.floor((amount - gold * 10000) / 100)
	local copper = amount - gold * 10000 - silver * 100
	return { gold, silver, copper }
end

local function CoinText(amount)
	local parts = CoinParts(amount)
	if not parts then
		return nil
	end
	local names = { "g", "s", "c" }
	local text = ""
	for i = 1, 3 do
		if parts[i] > 0 then
			if text ~= "" then
				text = text .. " "
			end
			text = text .. tostring(parts[i]) .. names[i]
		end
	end
	if text == "" then
		return "0c"
	end
	return text
end

function ns:CreateCoinRow(parent)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(16)
	row.parts = {}
	for i = 1, 3 do
		local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		local icon = row:CreateTexture(nil, "ARTWORK")
		icon:SetSize(13, 13)
		icon:SetTexture(COIN_ICONS[i].icon)
		row.parts[i] = { text = text, icon = icon }
	end
	return row
end

function ns:SetCoinRow(row, amount, showAll)
	if not row then
		return
	end
	local parts = CoinParts(amount) or { 0, 0, 0 }
	local x = 0
	local shown = false
	for i = 1, 3 do
		local part = row.parts[i]
		local value = parts[i]
		local show = showAll or value > 0 or (i == 3 and not shown)
		part.text:SetShown(show)
		part.icon:SetShown(show)
		if show then
			shown = true
			part.text:ClearAllPoints()
			part.text:SetPoint("LEFT", row, "LEFT", x, 0)
			part.text:SetText(tostring(value))
			local width = part.text:GetStringWidth()
			if ns.IsSecret(width) or type(width) ~= "number" or width < 1 then
				width = 8 + #tostring(value) * 7
			end
			x = x + width + 1
			part.icon:ClearAllPoints()
			part.icon:SetPoint("LEFT", row, "LEFT", x, 0)
			x = x + 13 + 6
		end
	end
	row:SetWidth(math.max(16, x - 6))
end

function ns:ConfirmBuyBankSlot(cost)
	local price = CoinText(cost)
	local text = "Buy another bank slot?"
	if price then
		text = "Buy another bank slot for " .. price .. "?"
	end
	StaticPopupDialogs.PROPERBANK_BUY_SLOT.text = text
	StaticPopup_Show("PROPERBANK_BUY_SLOT")
end

function ns:CreateBankBagButton(parent)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(36, 36)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button.slot = button:CreateTexture(nil, "BACKGROUND")
	button.slot:SetAllPoints()
	self:ApplySlotTexture(button.slot)
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetPoint("TOPLEFT", 4, -4)
	button.icon:SetPoint("BOTTOMRIGHT", -4, 4)
	button.icon:Hide()
	button:SetScript("OnClick", function(self)
		if self.locked then
			ns:ConfirmBuyBankSlot(self.cost)
			return
		end
		if GetCursorInfo() == "item" then
			ns:ReplaceBankBag(self.bagID, self.inv)
			return
		end
		if self.hasBag then
			ns:PickupBankBag(self.bagID, self.inv)
		end
	end)
	button:SetScript("OnDragStart", function(self)
		if self.hasBag and not self.locked then
			ns:PickupBankBag(self.bagID, self.inv)
		end
	end)
	button:SetScript("OnReceiveDrag", function(self)
		if not self.locked then
			ns:ReplaceBankBag(self.bagID, self.inv)
		end
	end)
	button:SetScript("OnEnter", function(self)
		if not GameTooltip then
			return
		end
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		if self.locked then
			GameTooltip:SetText("Locked bank slot", 1, 0.82, 0)
			local price = CoinText(self.cost)
			if price then
				GameTooltip:AddLine("Purchase for " .. price, 1, 1, 1)
			else
				GameTooltip:AddLine("Purchase this slot to add a bank bag.", 1, 1, 1)
			end
		elseif self.hasBag and self.inv and GameTooltip.SetInventoryItem then
			pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", self.inv)
			GameTooltip:AddLine("Drag a bag here to replace it.", 0.7, 0.7, 0.7)
		else
			GameTooltip:SetText("Empty bank slot", 1, 0.82, 0)
			GameTooltip:AddLine("Drag a bag here.", 1, 1, 1)
		end
		ns:AnchorTooltip(self)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function()
		if GameTooltip then
			GameTooltip:Hide()
		end
	end)
	return button
end

function ns:RefreshBankBags()
	local pane = self.bankSlotPane
	if not pane then
		return
	end
	self:Release(self.bankBagButtons)
	if not self.bankOpen then
		pane:Hide()
		return
	end
	pane:Show()
	local slots, purchase = self:BankBagSlots()
	local cost = purchase and purchase.cost or nil
	for i = 1, #slots do
		local info = slots[i]
		local button = self:Acquire(self.bankBagButtons, function()
			return self:CreateBankBagButton(pane.slots)
		end)
		button:ClearAllPoints()
		button:SetPoint("LEFT", pane.slots, "LEFT", (i - 1) * 38, 0)
		button.locked = info.locked and true or false
		button.hasBag = info.hasBag and true or false
		button.bagID = info.bagID
		button.inv = info.inv
		button.cost = cost
		button.tipName = info.name
		button.slot:SetVertexColor(1, 1, 1)
		button.icon:Hide()
		local icon = info.icon
		if info.locked then
			button.slot:SetVertexColor(1, 0.72, 0.2)
		elseif icon and (ns.IsSecret(icon) or (type(icon) == "number" and icon ~= 134400)) then
			button.icon:SetTexture(icon)
			button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			button.icon:Show()
		end
	end
	pane.slots:SetSize(math.max(36, #slots * 36), 36)
	if purchase then
		pane.costLabel:Show()
		pane.costValue:Show()
		pane.purchaseButton:Show()
		pane.purchaseButton:Enable()
		self:SetCoinRow(pane.costValue, cost, false)
	else
		pane.costLabel:Hide()
		pane.costValue:Hide()
		pane.purchaseButton:Hide()
	end
	if pane.money and pane.money.coins and GetMoney then
		local ok, money = pcall(GetMoney)
		self:SetCoinRow(pane.money.coins, ok and money or 0, true)
		pane.money:SetWidth(pane.money.coins:GetWidth() + 18)
	end
end

function ns:Prompt(mode, bagID)
	self.popup = { mode = mode, bagID = bagID }
	StaticPopup_Show("PROPERBANK_NAME")
end

function ns:CommitPopup(text)
	local popup = self.popup
	if not popup then
		return
	end
	if popup.mode == "rename" then
		self:RenameBag(popup.bagID, text)
	elseif popup.mode == "equipped" then
		self:CreateBagFromEquipped(text)
	elseif popup.mode == "profile-new" then
		self:CreateProfile(text, false)
	elseif popup.mode == "profile-copy" then
		self:CreateProfile(text, true)
	elseif popup.mode == "profile-rename" then
		self:RenameProfile(text)
	else
		self:CreateBag(text)
	end
end

local function PopupEditBox(dialog)
	if not dialog then
		return nil
	end
	if dialog.editBox then
		return dialog.editBox
	end
	if dialog.EditBox then
		return dialog.EditBox
	end
	if dialog.GetEditBox then
		return dialog:GetEditBox()
	end
	return nil
end

local function FindPopup(widget)
	local current = widget
	for _ = 1, 5 do
		if not current then
			return nil
		end
		if current.which == "PROPERBANK_NAME" or current.which == "PROPERBANK_DELETE" then
			return current
		end
		current = current:GetParent()
	end
	return nil
end

StaticPopupDialogs.PROPERBANK_NAME = {
	text = "Name this bag",
	button1 = ACCEPT or "Okay",
	button2 = CANCEL or "Cancel",
	hasEditBox = true,
	maxLetters = 32,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
	OnShow = function(self)
		local edit = PopupEditBox(self)
		if not edit then
			return
		end
		local popup = ns.popup
		local name = ""
		local prompt = "Name this bag"
		if popup and popup.mode == "rename" and popup.bagID then
			local bag = ns:GetBag(popup.bagID)
			name = bag and bag.name or ""
		elseif popup and popup.mode == "profile-rename" then
			prompt = "Rename this profile"
			name = ns:Settings().name or ""
		elseif popup and popup.mode == "profile-new" then
			prompt = "Name the new profile"
		elseif popup and popup.mode == "profile-copy" then
			prompt = "Name the copied profile"
		end
		if self.text and self.text.SetText then
			self.text:SetText(prompt)
		end
		if self.Text and self.Text.SetText then
			self.Text:SetText(prompt)
		end
		edit:SetText(name)
		edit:HighlightText()
		edit:SetFocus()
	end,
	OnAccept = function(self)
		local edit = PopupEditBox(self)
		local text = edit and edit:GetText() or ""
		if ns.IsSecret(text) then
			text = ""
		end
		ns:CommitPopup(text)
	end,
	EditBoxOnEnterPressed = function(editBox)
		local dialog = FindPopup(editBox)
		if dialog and dialog.button1 and dialog.button1:IsEnabled() then
			StaticPopup_OnClick(dialog, 1)
		end
	end,
}

StaticPopupDialogs.PROPERBANK_BUY_SLOT = {
	text = "Buy another bank slot?",
	button1 = ACCEPT or "Okay",
	button2 = CANCEL or "Cancel",
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
	OnAccept = function()
		ns:PurchaseBankSlot()
	end,
}

StaticPopupDialogs.PROPERBANK_DELETE = {
	text = "Delete the bag \"%s\"? Items in it return to Unsorted.",
	button1 = DELETE or "Delete",
	button2 = CANCEL or "Cancel",
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
	OnAccept = function(self, data)
		local bagID = data
		if bagID == nil and self then
			bagID = self.data
		end
		if bagID then
			ns:DeleteBag(bagID)
		end
	end,
}

StaticPopupDialogs.PROPERBANK_PROFILE_DELETE = {
	text = "Delete the profile \"%s\"? Characters using it switch back to Default.",
	button1 = DELETE or "Delete",
	button2 = CANCEL or "Cancel",
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
	OnAccept = function(self, data)
		local profileID = data
		if profileID == nil and self then
			profileID = self.data
		end
		if profileID then
			ns:DeleteProfile(profileID)
		end
	end,
}

local function MakeTextButton(parent, text, width, height)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, height)
	button:SetText(text)
	return button
end

function ns:ApplyPosition()
	local frame = self.frame
	if not frame then
		return
	end
	local position = self:Settings().position
	frame:ClearAllPoints()
	if type(position) == "table" and type(position[1]) == "string" and type(position[2]) == "string" then
		frame:SetPoint(position[1], UIParent, position[2], position[3] or 0, position[4] or 0)
	else
		frame:SetPoint("CENTER")
	end
end

local function PaintBackdrop(frame, backdrop, background, border)
	if not frame then
		return
	end
	frame.backdropInfo = backdrop
	local applied = false
	local err
	if frame.ApplyBackdrop then
		local ok, why = pcall(frame.ApplyBackdrop, frame)
		applied = ok
		err = not ok and why or nil
	end
	if not applied and frame.SetBackdrop then
		local ok, why = pcall(frame.SetBackdrop, frame, backdrop)
		applied = ok
		err = not ok and why or nil
	end
	if not applied and err and err ~= ns.lastBackdropError then
		ns.lastBackdropError = err
		ns:Print("Backdrop failed: " .. tostring(err))
	end
	if frame.SetBackdropColor then
		pcall(frame.SetBackdropColor, frame, background[1], background[2], background[3], background[4])
	end
	if frame.SetBackdropBorderColor then
		pcall(frame.SetBackdropBorderColor, frame, border[1], border[2], border[3], border[4])
	end
end

function ns:ApplySkin()
	local settings = self:Settings()
	local backdrop = self:BuildBackdrop()
	local borderColor = { 1, 1, 1, 1 }
	PaintBackdrop(self.frame, backdrop, settings.backdropColor, borderColor)
	if self.tabPanel then
		PaintBackdrop(self.tabPanel, self:BuildTabBackdrop(), settings.backdropColor, borderColor)
	end
	if self.bankSlotPane then
		PaintBackdrop(self.bankSlotPane, self:BuildTabBackdrop(), settings.backdropColor, borderColor)
	end
	PaintBackdrop(self.settingsFrame, backdrop, settings.backdropColor, borderColor)
	if self.menu then
		PaintBackdrop(self.menu, self:BuildMenuBackdrop(), settings.backdropColor, borderColor)
	end
	if self.newBag then
		local size = settings.tabSize
		self.newBag:SetSize(self:BagTabWidth(), size)
		self:ApplySlotTexture(self.newBag.slot)
		self.newBag.slot:ClearAllPoints()
		self.newBag.slot:SetPoint("TOPLEFT")
		self.newBag.slot:SetSize(size, size)
		if self.newBag.label then
			local text = settings.textColor
			self.newBag.label:SetTextColor(text[1], text[2], text[3])
		end
	end
	local text = settings.textColor
	if self.bagTitle then
		self.bagTitle:SetTextColor(text[1], text[2], text[3], text[4])
	end
	if self.emptyText then
		self.emptyText:SetTextColor(text[1], text[2], text[3], text[4])
	end
	if self.bagHolder then
		self:StyleSlider(self.bagHolder.slider)
	end
	if self.itemHolder then
		self:StyleSlider(self.itemHolder.slider)
	end
end

function ns:UpdatePortrait()
	local portrait = self.portrait
	if not portrait then
		return
	end
	if SetPortraitTexture and UnitExists and UnitExists("npc") then
		local ok = pcall(SetPortraitTexture, portrait, "npc")
		if ok then
			return
		end
	end
	if BankPortraitTexture and BankPortraitTexture.GetTexture then
		local ok, tex = pcall(BankPortraitTexture.GetTexture, BankPortraitTexture)
		if ok and tex ~= nil and tex ~= "" then
			portrait:SetTexture(tex)
			return
		end
	end
	if SetPortraitToTexture then
		pcall(SetPortraitToTexture, portrait, "Interface\\Icons\\INV_Misc_Bag_10")
	end
end

function ns:ApplyLayout()
	local frame = self.frame
	if not frame then
		return
	end
	local settings = self:Settings()
	local gridW, gridH = self:GridSize()
	local top = self:ChromeTop()
	local pad = 17
	local bottomInset = 16
	frame:SetSize(gridW + pad * 2 + 16, top + gridH + bottomInset)
	if self.portrait then
		self.portrait:SetShown(settings.showPortrait)
	end
	if self.portraitRing then
		self.portraitRing:SetShown(settings.showPortrait)
	end
	if self.header then
		self.header:SetShown(settings.showHeader)
	end
	if self.title then
		self.title:SetShown(settings.showHeader)
	end
	if self.search then
		self.search:SetShown(settings.showSearch)
		self.search:ClearAllPoints()
		self.search:SetPoint("TOPRIGHT", -16, -(top - 30))
	end
	if self.bagTitle then
		local titleY = -(top - 28)
		self.bagTitle:ClearAllPoints()
		self.bagTitle:SetPoint("TOPLEFT", frame, "TOPLEFT", settings.showPortrait and 72 or 18, titleY)
		self.bagTitle:SetPoint("TOPRIGHT", frame, "TOPRIGHT", settings.showSearch and -176 or -18, titleY)
	end
	if self.itemHolder then
		self.itemHolder:ClearAllPoints()
		self.itemHolder:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -top)
		self.itemHolder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -pad, bottomInset)
		if self.itemScroll then
			self.itemScroll:ClearAllPoints()
			self.itemScroll:SetPoint("TOPLEFT", self.itemHolder, "TOPLEFT", 0, 0)
			self.itemScroll:SetPoint("BOTTOMRIGHT", self.itemHolder, "BOTTOMRIGHT", -14, 0)
			if self.itemScroll.UpdateScrollChildRect then
				self.itemScroll:UpdateScrollChildRect()
			end
		end
	end
	local tabInset = 10
	local tabListW = self:BagTabWidth() + 16
	if self.tabPanel then
		self.tabPanel:ClearAllPoints()
		self.tabPanel:SetPoint("TOPLEFT", frame, "TOPRIGHT", -4, -top)
		self.tabPanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -4, 4)
		self.tabPanel:SetWidth(tabListW + tabInset * 2)
	end
	if self.tabColumn and self.tabPanel then
		local footer = tabInset + settings.tabSize + 6
		self.tabColumn:ClearAllPoints()
		self.tabColumn:SetPoint("TOPLEFT", self.tabPanel, "TOPLEFT", tabInset, -tabInset)
		self.tabColumn:SetPoint("BOTTOMRIGHT", self.tabPanel, "BOTTOMRIGHT", -tabInset, footer)
	end
	if self.bankSlotPane then
		self.bankSlotPane:ClearAllPoints()
		self.bankSlotPane:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, -5)
		self.bankSlotPane:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -12, -5)
		self.bankSlotPane:SetHeight(128)
	end
	if self.newBag then
		self.newBag:ClearAllPoints()
		self.newBag:SetPoint("BOTTOMLEFT", self.tabPanel, "BOTTOMLEFT", tabInset, tabInset)
		self.newBag:SetSize(self:BagTabWidth(), settings.tabSize)
	end
end

function ns:ApplyAppearance()
	if not self.frame then
		return
	end
	local settings = self:Settings()
	self.frame:SetScale(settings.scale or 1)
	if self.scaleLabel then
		self.scaleLabel:SetText(tostring(math.floor((settings.scale or 1) * 100 + 0.5)) .. "%")
	end
	self:ApplyPosition()
	self:ApplySkin()
	self:ApplyLayout()
	if self.frame:IsShown() or self.bankOpen then
		self.forceVisible = true
		self:Refresh()
	end
end


local function BindSearch(search)
	search:SetAutoFocus(false)
	if search.SetMaxLetters then
		search:SetMaxLetters(40)
	end
	local function ApplyText(self)
		local text = self:GetText() or ""
		if ns.IsSecret(text) then
			return
		end
		if self.placeholder then
			self.placeholder:SetShown(text == "")
		end
		ns.search = text:lower()
		ns:RequestRefresh()
	end
	if search.HookScript then
		search:HookScript("OnTextChanged", ApplyText)
	else
		search:SetScript("OnTextChanged", ApplyText)
	end
	search:SetScript("OnEscapePressed", function(self)
		local text = self:GetText()
		if not ns.IsSecret(text) and text ~= "" then
			self:SetText("")
		end
		self:ClearFocus()
	end)
	search:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	search:SetScript("OnEditFocusLost", function(self)
		local text = self:GetText()
		if self.placeholder then
			self.placeholder:SetShown(ns.IsSecret(text) or text == "")
		end
	end)
end

function ns:LayoutPaneButtons()
	local pane = self.bankSlotPane
	if not pane then
		return
	end
	local buttons = { self.openAll, self.collapseAll, self.settingsButton, self.transferButton }
	local previous = nil
	for i = 1, #buttons do
		local button = buttons[i]
		if button and button:IsShown() then
			button:ClearAllPoints()
			if previous then
				button:SetPoint("LEFT", previous, "RIGHT", 6, 0)
			else
				button:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 12, 12)
			end
			previous = button
		end
	end
end

function ns:CreateUI()
	if self.frame then
		return
	end

	local frame = CreateFrame("Frame", "ProperBankFrame", UIParent, "BackdropTemplate")
	frame:Hide()
	frame:SetSize(400, 300)
	frame:SetFrameStrata("HIGH")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:SetScale(self:Settings().scale or 1)

	local position = self:Settings().position
	frame:ClearAllPoints()
	if type(position) == "table" and type(position[1]) == "string" and type(position[2]) == "string" then
		frame:SetPoint(position[1], UIParent, position[2], position[3] or 0, position[4] or 0)
	else
		frame:SetPoint("CENTER")
	end

	local listed = false
	for i = 1, #UISpecialFrames do
		if UISpecialFrames[i] == "ProperBankFrame" then
			listed = true
			break
		end
	end
	if not listed then
		table.insert(UISpecialFrames, "ProperBankFrame")
	end

	local function SavePosition()
		local point, _, relativePoint, x, y = frame:GetPoint(1)
		if type(point) ~= "string" or type(relativePoint) ~= "string" then
			return
		end
		if ns.IsSecret(point) or ns.IsSecret(x) or ns.IsSecret(y) or type(x) ~= "number" or type(y) ~= "number" then
			return
		end
		ns:Settings().position = { point, relativePoint, x, y }
	end
	local function AttachDrag(target)
		target:RegisterForDrag("LeftButton")
		target:SetScript("OnDragStart", function()
			frame:StartMoving()
		end)
		target:SetScript("OnDragStop", function()
			frame:StopMovingOrSizing()
			SavePosition()
		end)
	end

	local portrait = frame:CreateTexture(nil, "OVERLAY")
	portrait:SetSize(61, 61)
	portrait:SetPoint("TOPLEFT", -6, 8)
	self.portrait = portrait
	local portraitRing = frame:CreateTexture(nil, "OVERLAY")
	portraitRing:SetSize(78, 78)
	portraitRing:SetPoint("TOPLEFT", -14, 11)
	if portrait.SetDrawLayer then
		portrait:SetDrawLayer("OVERLAY", 1)
	end
	if portraitRing.SetDrawLayer then
		portraitRing:SetDrawLayer("OVERLAY", 2)
	end
	portraitRing:SetTexture("Interface\\FrameGeneral\\UI-Frame-Portrait")
	portraitRing:SetTexCoord(0, 1, 0, 1)
	if GetFileIDFromPath then
		local classicOK, classicID = pcall(GetFileIDFromPath, "Interface\\FrameGeneral\\UI-Frame-Portrait")
		classicID = classicOK and ns.SafeNumber(classicID) or nil
		if not classicID then
			local sheetOK, sheetID = pcall(GetFileIDFromPath, "Interface\\FrameGeneral\\UI-Frame")
			sheetID = sheetOK and ns.SafeNumber(sheetID) or nil
			if sheetID then
				portraitRing:SetTexture(sheetID)
				portraitRing:SetTexCoord(0.00781250, 0.61718750, 0.00781250, 0.61718750)
			end
		end
	end
	self.portraitRing = portraitRing
	self:UpdatePortrait()

	local header = frame:CreateTexture(nil, "ARTWORK")
	header:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
	header:SetSize(250, 64)
	header:SetPoint("TOP", 0, 12)
	self.header = header
	local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOP", header, "TOP", 0, -14)
	title:SetText("Bank")
	self.title = title
	local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	local search
	local searchOK, boxed = pcall(CreateFrame, "EditBox", nil, frame, "SearchBoxTemplate")
	if searchOK and boxed then
		search = boxed
	else
		search = CreateFrame("EditBox", nil, frame, "BackdropTemplate")
		search:SetFontObject(ChatFontNormal)
		search:SetTextInsets(22, 8, 0, 0)
		PanelBackdrop(search, 0, 0, 0, 0.65)
		local searchIcon = search:CreateTexture(nil, "OVERLAY")
		searchIcon:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
		searchIcon:SetPoint("LEFT", 6, 0)
		searchIcon:SetSize(12, 12)
		search.placeholder = search:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		search.placeholder:SetPoint("LEFT", 22, 0)
		search.placeholder:SetText("Search")
	end
	search:SetSize(150, 20)
	search:SetPoint("TOPRIGHT", -16, -36)
	BindSearch(search)
	self.search = search

	local bagTitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	bagTitle:SetPoint("TOPLEFT", 72, -38)
	bagTitle:SetJustifyH("LEFT")
	bagTitle:SetText("All")
	self.bagTitle = bagTitle

	local itemHolder, itemScroll, itemContent, updateItemScroll, itemWheel = self:CreateScrollArea(frame)
	itemHolder:SetPoint("TOPLEFT", frame, "TOPLEFT", 17, -68)
	itemHolder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -17, 16)
	self.itemHolder = itemHolder
	self.itemScroll = itemScroll
	self.itemContent = itemContent
	self.updateItemScroll = updateItemScroll
	self.itemWheel = itemWheel
	itemScroll.onVisible = function()
		ns:UpdateVisibleItems()
	end

	local empty = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	empty:SetPoint("TOPLEFT", itemHolder, "TOPLEFT", 24, -36)
	empty:SetPoint("TOPRIGHT", itemHolder, "TOPRIGHT", -24, -36)
	empty:SetJustifyH("CENTER")
	empty:SetJustifyV("TOP")
	empty:SetWordWrap(true)
	empty:SetTextColor(1, 0.82, 0)
	empty:Hide()
	self.emptyText = empty

	local tabPanel = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	tabPanel:SetPoint("TOPLEFT", frame, "TOPRIGHT", -4, -68)
	tabPanel:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", -4, 4)
	tabPanel:SetWidth(180)
	tabPanel:EnableMouse(true)
	self.tabPanel = tabPanel
	AttachDrag(tabPanel)

	local tabColumn = CreateFrame("Frame", nil, tabPanel)
	tabColumn:SetPoint("TOPLEFT", tabPanel, "TOPLEFT", 10, -10)
	tabColumn:SetPoint("BOTTOMRIGHT", tabPanel, "BOTTOMRIGHT", -10, 53)
	self.tabColumn = tabColumn
	local bagHolder, bagScroll, bagContent, updateBagScroll, bagWheel = self:CreateScrollArea(tabColumn)
	bagHolder:SetAllPoints(tabColumn)
	self.bagHolder = bagHolder
	self.bagScroll = bagScroll
	self.bagContent = bagContent
	self.updateBagScroll = updateBagScroll
	self.bagWheel = bagWheel

	local newBag = CreateFrame("Button", nil, tabPanel)
	newBag:SetSize(37, 37)
	newBag:SetPoint("BOTTOMLEFT", tabPanel, "BOTTOMLEFT", 10, 10)
	newBag.slot = newBag:CreateTexture(nil, "BACKGROUND")
	newBag.slot:SetPoint("TOPLEFT")
	SetAtlasOrTexture(newBag.slot, "bags-item-slot64", "Interface\\Buttons\\UI-Quickslot2")
	local plus = newBag:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	plus:SetPoint("CENTER", newBag.slot, "CENTER", 0, 1)
	plus:SetText("+")
	newBag.label = newBag:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	newBag.label:SetPoint("LEFT", newBag.slot, "RIGHT", 6, 0)
	newBag.label:SetWidth(BAG_LABEL_W)
	newBag.label:SetJustifyH("LEFT")
	newBag.label:SetWordWrap(false)
	newBag.label:SetText("New bag")
	newBag:SetScript("OnClick", function()
		ns:Prompt("create")
	end)
	newBag:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_NONE")
		GameTooltip:SetText("New bag", 1, 0.82, 0)
		GameTooltip:AddLine("Make a bag, then drag bank items onto it.", 1, 1, 1)
		ns:AnchorTooltip(self)
		GameTooltip:Show()
	end)
	newBag:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	self.newBag = newBag

	local bankSlotPane = CreateFrame("Frame", nil, frame, "BackdropTemplate")
	bankSlotPane:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 12, -5)
	bankSlotPane:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -12, -5)
	bankSlotPane:SetHeight(128)
	bankSlotPane:SetFrameLevel(frame:GetFrameLevel() + 20)
	bankSlotPane:EnableMouse(true)
	AttachDrag(bankSlotPane)
	local slotLabel = bankSlotPane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	slotLabel:SetPoint("TOPLEFT", 14, -22)
	slotLabel:SetText("Bag Slots:")
	local slotRow = CreateFrame("Frame", nil, bankSlotPane)
	slotRow:SetPoint("TOPLEFT", slotLabel, "TOPRIGHT", 8, 0)
	slotRow:SetSize(280, 36)
	bankSlotPane.slots = slotRow
	local costLabel = bankSlotPane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	costLabel:SetPoint("TOPLEFT", slotLabel, "TOPLEFT", 0, -42)
	costLabel:SetText("Cost:")
	local costValue = self:CreateCoinRow(bankSlotPane)
	costValue:SetPoint("LEFT", costLabel, "RIGHT", 6, 0)
	local purchaseButton = CreateFrame("Button", nil, bankSlotPane, "UIPanelButtonTemplate")
	purchaseButton:SetSize(110, 22)
	purchaseButton:SetPoint("LEFT", costValue, "RIGHT", 14, 0)
	purchaseButton:SetText("Purchase")
	purchaseButton:SetScript("OnClick", function()
		local _, offer = ns:BankBagSlots()
		ns:ConfirmBuyBankSlot(offer and offer.cost or nil)
	end)
	local money = CreateFrame("Frame", nil, bankSlotPane, "BackdropTemplate")
	money:SetHeight(24)
	money:SetPoint("BOTTOMRIGHT", -12, 11)
	PaintBackdrop(money, {
		bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true,
		tileSize = 16,
		edgeSize = 12,
		insets = { left = 4, right = 4, top = 3, bottom = 3 },
	}, { 0.04, 0.03, 0.02, 0.92 }, { 0.72, 0.58, 0.28, 1 })
	money.coins = self:CreateCoinRow(money)
	money.coins:SetPoint("LEFT", 9, 0)
	bankSlotPane.costLabel = costLabel
	bankSlotPane.costValue = costValue
	bankSlotPane.purchaseButton = purchaseButton
	bankSlotPane.money = money
	self.bankSlotPane = bankSlotPane

	local transfer = MakeTextButton(bankSlotPane, "Withdraw", 96, 22)
	transfer:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
	transfer:SetScript("OnClick", function()
		ns:WithdrawBag(ns.char.view)
	end)
	transfer:Hide()
	self.transferButton = transfer

	local settingsButton = MakeTextButton(bankSlotPane, "Settings", 80, 22)
	settingsButton:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
	settingsButton:SetScript("OnClick", function()
		ns:ToggleSettings()
	end)
	self.settingsButton = settingsButton

	local collapseAll = MakeTextButton(bankSlotPane, "Collapse", 84, 22)
	collapseAll:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
	collapseAll:SetScript("OnClick", function()
		ns:SetAllBagsCollapsed(true)
	end)
	collapseAll:Hide()
	self.collapseAll = collapseAll

	local openAll = MakeTextButton(bankSlotPane, "Open", 64, 22)
	openAll:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
	openAll:SetScript("OnClick", function()
		ns:SetAllBagsCollapsed(false)
	end)
	openAll:Hide()
	self.openAll = openAll
	self:LayoutPaneButtons()

	self.bagTabs = { used = 0 }
	self.bankBagButtons = { used = 0 }
	self.itemButtons = { used = 0 }
	self.emptySlots = { used = 0 }
	self.headers = { used = 0 }

	local function OnShow(self)
		self:Raise()
		settingsButton:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
		transfer:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
		collapseAll:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
		openAll:SetFrameLevel(bankSlotPane:GetFrameLevel() + 5)
		ns:UpdatePortrait()
		ns:ApplyLayout()
		ns:RequestRefresh()
	end
	if frame.HookScript then
		frame:HookScript("OnShow", OnShow)
		frame:HookScript("OnHide", function()
			ns:OnFrameHide()
		end)
	else
		frame:SetScript("OnShow", OnShow)
		frame:SetScript("OnHide", function()
			ns:OnFrameHide()
		end)
	end
	AttachDrag(frame)
	AttachDrag(itemScroll)
	AttachDrag(itemContent)
	AttachDrag(bagScroll)
	AttachDrag(bagContent)

	self.frame = frame
	self:ApplyAppearance()
end
