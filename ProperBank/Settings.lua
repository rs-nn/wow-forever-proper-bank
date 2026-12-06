local _, ns = ...

local INSET_BACKDROP = {
	bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true,
	tileSize = 16,
	edgeSize = 12,
	insets = { left = 3, right = 3, top = 3, bottom = 3 },
}

local PAGES = {
	{ id = "window", text = "Window" },
	{ id = "background", text = "Background" },
	{ id = "tabs", text = "Bag tabs" },
	{ id = "profiles", text = "Profiles" },
}

local function Paint(texture, r, g, b, a)
	if texture.SetColorTexture then
		texture:SetColorTexture(r, g, b, a or 1)
	else
		texture:SetTexture("Interface\\Buttons\\WHITE8X8")
		texture:SetVertexColor(r, g, b, a or 1)
	end
end

local function MakeTextButton(parent, text, width, height)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, height)
	button:SetText(text)
	return button
end

local function ChooseMedia(key, id)
	return function()
		if ns.settingsLock then
			return
		end
		local settings = ns:Settings()
		settings[key] = id
		if key == "background" then
			settings.tileSize = ns:MediaByID(ns.BACKGROUNDS, id).tile
		end
		ns:NormalizeSettings(settings)
		if ns.ApplyAppearance then
			ns:ApplyAppearance()
		end
		ns:RefreshSettings()
	end
end

function ns:OpenColorPicker(key)
	local current = self:Settings()[key]
	if type(current) ~= "table" or not ColorPickerFrame then
		return
	end
	local previous = { current[1], current[2], current[3], current[4] }
	local function Apply(r, g, b, a)
		if ns.IsSecret(r) or ns.IsSecret(g) or ns.IsSecret(b) then
			return
		end
		if ns.IsSecret(a) or type(a) ~= "number" then
			a = previous[4]
		end
		ns:SetOption(key, { r, g, b, a })
	end
	local function Read()
		if not ColorPickerFrame.GetColorRGB then
			return
		end
		local r, g, b = ColorPickerFrame:GetColorRGB()
		local a = previous[4]
		if ColorPickerFrame.GetColorAlpha then
			a = ColorPickerFrame:GetColorAlpha()
		elseif OpacitySliderFrame and OpacitySliderFrame.GetValue then
			a = 1 - OpacitySliderFrame:GetValue()
		end
		Apply(r, g, b, a)
	end
	local function Cancel()
		ns:SetOption(key, { previous[1], previous[2], previous[3], previous[4] })
	end
	if ColorPickerFrame.SetupColorPickerAndShow then
		ColorPickerFrame:SetupColorPickerAndShow({
			r = previous[1],
			g = previous[2],
			b = previous[3],
			opacity = previous[4],
			hasOpacity = true,
			swatchFunc = Read,
			opacityFunc = Read,
			cancelFunc = Cancel,
		})
		return
	end
	ColorPickerFrame.hasOpacity = true
	ColorPickerFrame.opacity = 1 - previous[4]
	ColorPickerFrame.func = Read
	ColorPickerFrame.opacityFunc = Read
	ColorPickerFrame.cancelFunc = Cancel
	ColorPickerFrame.previousValues = previous
	ColorPickerFrame:SetColorRGB(previous[1], previous[2], previous[3])
	ColorPickerFrame:Hide()
	ColorPickerFrame:Show()
end

function ns:ShowSettingsPage(id)
	self.settingsPage = id
	local pages = self.settingPages or {}
	for pageID, page in pairs(pages) do
		page:SetShown(pageID == id)
	end
	local buttons = self.pageButtons or {}
	for i = 1, #buttons do
		if buttons[i].id == id then
			buttons[i]:LockHighlight()
		else
			buttons[i]:UnlockHighlight()
		end
	end
end

function ns:RefreshSettings()
	local panel = self.settingsFrame
	if not panel or not panel:IsShown() then
		return
	end
	local settings = self:Settings()
	self.settingsLock = true
	local sliders = self.settingSliders or {}
	for key, slider in pairs(sliders) do
		local shown = settings[key]
		if slider.scale then
			shown = math.floor((settings.scale or 1) * 100 + 0.5)
			slider:SetValue(shown)
			slider.valueText:SetText(tostring(shown) .. "%")
		else
			slider:SetValue(shown)
			slider.valueText:SetText(tostring(shown))
		end
	end
	local checks = self.settingChecks or {}
	for key, check in pairs(checks) do
		check:SetChecked(settings[key] and true or false)
	end
	local groups = self.settingChoices or {}
	for key, buttons in pairs(groups) do
		for i = 1, #buttons do
			if buttons[i].id == settings[key] then
				buttons[i]:LockHighlight()
			else
				buttons[i]:UnlockHighlight()
			end
		end
	end
	local colors = self.settingColors or {}
	for key, swatch in pairs(colors) do
		local color = settings[key]
		Paint(swatch.color, color[1], color[2], color[3], color[4])
	end
	self.settingsLock = false
	self:RefreshProfileList()
	if self.settingsPage then
		self:ShowSettingsPage(self.settingsPage)
	end
end

function ns:RefreshProfileList()
	local names = self:ProfileNames()
	local current = self:ProfileID()
	local buttons = self.profileButtons or {}
	self.profileButtons = buttons
	local y = 0
	for i = 1, #names do
		local info = names[i]
		local button = buttons[i]
		if not button then
			button = CreateFrame("Button", nil, self.profileContent)
			button:SetHeight(22)
			button.label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			button.label:SetPoint("LEFT", 8, 0)
			button.label:SetPoint("RIGHT", -8, 0)
			button.label:SetJustifyH("LEFT")
			button.highlight = button:CreateTexture(nil, "HIGHLIGHT")
			button.highlight:SetAllPoints()
			Paint(button.highlight, 1, 0.82, 0.4, 0.2)
			button.selected = button:CreateTexture(nil, "BACKGROUND")
			button.selected:SetAllPoints()
			Paint(button.selected, 1, 0.82, 0.4, 0.16)
			button:SetScript("OnClick", function(self)
				ns:UseProfile(self.profileID)
			end)
			buttons[i] = button
		end
		button.profileID = info.id
		button.label:SetText(info.name)
		if info.id == current then
			button.label:SetTextColor(1, 0.84, 0.4)
		else
			button.label:SetTextColor(0.95, 0.9, 0.8)
		end
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", self.profileContent, "TOPLEFT", 0, -y)
		button:SetPoint("TOPRIGHT", self.profileContent, "TOPRIGHT", 0, -y)
		button.selected:SetShown(info.id == current)
		button:Show()
		y = y + 22
	end
	for i = #names + 1, #buttons do
		buttons[i]:Hide()
	end
	if self.profileContent then
		self.profileContent:SetHeight(math.max(y, 1))
	end
	if self.deleteProfile then
		self.deleteProfile:SetEnabled(current ~= "Default")
	end
end

function ns:CreateSettings()
	if self.settingsFrame then
		return
	end
	local panel = CreateFrame("Frame", "ProperBankSettings", UIParent, "BackdropTemplate")
	panel:SetSize(640, 520)
	panel:SetFrameStrata("DIALOG")
	panel:SetToplevel(true)
	panel:SetClampedToScreen(true)
	panel:SetMovable(true)
	panel:EnableMouse(true)
	panel:SetPoint("CENTER")
	panel:Hide()
	self.settingsFrame = panel

	local listed = false
	for i = 1, #UISpecialFrames do
		if UISpecialFrames[i] == "ProperBankSettings" then
			listed = true
			break
		end
	end
	if not listed then
		table.insert(UISpecialFrames, "ProperBankSettings")
	end

	local drag = CreateFrame("Button", nil, panel)
	drag:SetPoint("TOPLEFT", 12, -8)
	drag:SetPoint("TOPRIGHT", -32, -8)
	drag:SetHeight(28)
	drag:RegisterForDrag("LeftButton")
	drag:SetScript("OnDragStart", function()
		panel:StartMoving()
	end)
	drag:SetScript("OnDragStop", function()
		panel:StopMovingOrSizing()
	end)
	local title = drag:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("LEFT", 8, 0)
	title:SetText("Proper Bank")

	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	local nav = CreateFrame("Frame", nil, panel)
	nav:SetPoint("TOPLEFT", 14, -42)
	nav:SetPoint("BOTTOMLEFT", 14, 14)
	nav:SetWidth(140)

	local host = CreateFrame("Frame", nil, panel)
	host:SetPoint("TOPLEFT", 164, -42)
	host:SetPoint("BOTTOMRIGHT", -16, 14)

	local sliders = {}
	local checks = {}
	local choices = {}
	local colors = {}
	self.settingSliders = sliders
	self.settingChecks = checks
	self.settingChoices = choices
	self.settingColors = colors
	self.settingPages = {}

	local function Section(parent, y, text)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		label:SetPoint("TOPLEFT", 0, y)
		label:SetText(text)
		return y - 20
	end

	local function Note(parent, y, text)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
		label:SetPoint("TOPLEFT", 0, y)
		label:SetWidth(440)
		label:SetJustifyH("LEFT")
		label:SetWordWrap(true)
		label:SetText(text)
		return y - 32
	end

	local function AddSlider(parent, y, text, key, minValue, maxValue, step, scale)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		label:SetPoint("TOPLEFT", 0, y)
		label:SetText(text)
		local valueText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		valueText:SetPoint("TOPRIGHT", 0, y)
		local slider = CreateFrame("Slider", nil, parent, "BackdropTemplate")
		slider:SetOrientation("HORIZONTAL")
		slider:SetSize(440, 16)
		slider:SetPoint("TOPLEFT", 0, y - 16)
		slider:SetMinMaxValues(minValue, maxValue)
		slider:SetValueStep(step)
		if slider.SetObeyStepOnDrag then
			slider:SetObeyStepOnDrag(true)
		end
		slider:SetBackdrop({
			bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
			edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
			tile = true,
			tileSize = 8,
			edgeSize = 8,
			insets = { left = 3, right = 3, top = 3, bottom = 3 },
		})
		local thumb = slider:CreateTexture(nil, "ARTWORK")
		thumb:SetTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
		thumb:SetSize(24, 24)
		slider:SetThumbTexture(thumb)
		slider.scale = scale
		slider.valueText = valueText
		slider:SetScript("OnValueChanged", function(self, value)
			if ns.settingsLock or ns.IsSecret(value) then
				return
			end
			if scale then
				ns:SetScale(value / 100, true)
				self.valueText:SetText(tostring(math.floor(value + 0.5)) .. "%")
				return
			end
			ns:SetOption(key, value)
		end)
		sliders[key] = slider
		if scale then
			self.scaleLabel = valueText
		end
		return y - 44
	end

	local function AddCheck(parent, y, text, key)
		local check = CreateFrame("CheckButton", nil, parent)
		check:SetPoint("TOPLEFT", -4, y + 4)
		check:SetSize(26, 26)
		check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
		check:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
		check:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight")
		check:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
		local checkText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		checkText:SetPoint("LEFT", check, "RIGHT", 2, 0)
		checkText:SetText(text)
		check:SetScript("OnClick", function(self)
			if ns.settingsLock then
				return
			end
			local want = self:GetChecked() and true or false
			ns:SetOption(key, want)
			if key ~= "replaceBank" then
				return
			end
			if want then
				ns:Print("The default bank window stays hidden while Proper Bank is open.")
				if ns.bankOpen then
					ns:ParkBlizzardBank()
				end
			else
				ns:Print("The default bank window is shown again.")
				ns:RestoreBlizzardBank()
			end
		end)
		checks[key] = check
		return y - 28
	end

	local function AddChoices(parent, y, options, key, buttonWidth)
		local buttons = {}
		local x = 0
		local row = y
		for i = 1, #options do
			local info = options[i]
			if x > 0 and x + buttonWidth > 440 then
				x = 0
				row = row - 26
			end
			local button = MakeTextButton(parent, info.name, buttonWidth, 22)
			button.id = info.id
			button:SetPoint("TOPLEFT", x, row)
			button:SetScript("OnClick", ChooseMedia(key, info.id))
			buttons[#buttons + 1] = button
			x = x + buttonWidth + 4
		end
		choices[key] = buttons
		return row - 30
	end

	local function AddColor(parent, y, text, key)
		local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		label:SetPoint("TOPLEFT", 0, y)
		label:SetText(text)
		local swatch = CreateFrame("Button", nil, parent)
		swatch:SetSize(26, 26)
		swatch:SetPoint("LEFT", label, "RIGHT", 10, 0)
		local edge = swatch:CreateTexture(nil, "BACKGROUND")
		edge:SetAllPoints()
		Paint(edge, 0, 0, 0, 1)
		swatch.color = swatch:CreateTexture(nil, "ARTWORK")
		swatch.color:SetPoint("TOPLEFT", 2, -2)
		swatch.color:SetPoint("BOTTOMRIGHT", -2, 2)
		swatch:SetScript("OnClick", function()
			ns:OpenColorPicker(key)
		end)
		colors[key] = swatch
		return y - 32
	end

	local function Page()
		local page = CreateFrame("Frame", nil, host)
		page:SetAllPoints(host)
		page:Hide()
		return page
	end

	local window = Page()
	local y = -4
	y = Section(window, y, "Window")
	y = AddSlider(window, y, "Scale", "scale", 70, 150, 5, true)
	y = AddSlider(window, y, "Columns", "itemColumns", 6, 16, 1, false)
	y = AddSlider(window, y, "Rows", "itemRows", 4, 12, 1, false)
	y = AddSlider(window, y, "Item icon size", "iconSize", 24, 64, 1, false)
	y = AddCheck(window, y, "Show the portrait", "showPortrait")
	y = AddCheck(window, y, "Show the header", "showHeader")
	y = AddCheck(window, y, "Show the search box", "showSearch")
	AddCheck(window, y, "Hide the default bank window", "replaceBank")
	self.settingPages.window = window

	local background = Page()
	y = -4
	y = Section(background, y, "Background")
	y = Note(background, y, "Bank is the standard texture. The others are the game's frame textures. Solid is a flat color. The color tints every other texture. Tile size 0 turns tiling off.")
	y = AddChoices(background, y, ns.BACKGROUNDS, "background", 140)
	y = AddSlider(background, y, "Tile size", "tileSize", 0, 256, 8, false)
	AddColor(background, y, "Background color", "backdropColor")
	self.settingPages.background = background

	local tabs = Page()
	y = -4
	y = Section(tabs, y, "Bag tabs")
	y = Note(tabs, y, "These are the bag buttons on the right of the bank. The name sits beside the icon.")
	y = AddSlider(tabs, y, "Bag icon size", "tabSize", 24, 52, 1, false)
	y = AddSlider(tabs, y, "Spacing", "tabSpacing", 0, 24, 1, false)
	y = AddCheck(tabs, y, "Show item counts", "showCounts")
	y = AddCheck(tabs, y, "Show all items in one bag", "showAllItems")
	y = AddCheck(tabs, y, "Unsorted on top", "unsortedFirst")
	AddColor(tabs, y, "Bag name color", "textColor")
	self.settingPages.tabs = tabs

	local profiles = Page()
	y = -4
	y = Section(profiles, y, "Profiles")
	y = Note(profiles, y, "Characters that pick the same profile share these settings. Bags stay on this character.")
	local list = CreateFrame("ScrollFrame", nil, profiles, "BackdropTemplate")
	list:SetPoint("TOPLEFT", 0, y)
	list:SetPoint("TOPRIGHT", 0, y)
	list:SetHeight(180)
	list:SetBackdrop(INSET_BACKDROP)
	list:SetBackdropColor(0, 0, 0, 0.45)
	list:SetBackdropBorderColor(0.62, 0.50, 0.28, 0.9)
	local content = CreateFrame("Frame", nil, list)
	content:SetSize(400, 180)
	list:SetScrollChild(content)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(self, delta)
		local range = content:GetHeight() - self:GetHeight()
		if range < 0 then
			range = 0
		end
		local offset = self:GetVerticalScroll() - delta * 22
		if ns.IsSecret(offset) then
			return
		end
		if offset < 0 then
			offset = 0
		end
		if offset > range then
			offset = range
		end
		self:SetVerticalScroll(offset)
	end)
	self.profileContent = content
	self.profileButtons = {}

	local newProfile = MakeTextButton(profiles, "New", 72, 22)
	newProfile:SetPoint("TOPLEFT", 0, y - 188)
	newProfile:SetScript("OnClick", function()
		ns:Prompt("profile-new")
	end)
	local copyProfile = MakeTextButton(profiles, "Copy", 72, 22)
	copyProfile:SetPoint("LEFT", newProfile, "RIGHT", 4, 0)
	copyProfile:SetScript("OnClick", function()
		ns:Prompt("profile-copy")
	end)
	local renameProfile = MakeTextButton(profiles, "Rename", 80, 22)
	renameProfile:SetPoint("LEFT", copyProfile, "RIGHT", 4, 0)
	renameProfile:SetScript("OnClick", function()
		ns:Prompt("profile-rename")
	end)
	local deleteProfile = MakeTextButton(profiles, "Delete", 72, 22)
	deleteProfile:SetPoint("LEFT", renameProfile, "RIGHT", 4, 0)
	deleteProfile:SetScript("OnClick", function()
		local id = ns:ProfileID()
		local profile = ns.db.profiles[id]
		StaticPopup_Show("PROPERBANK_PROFILE_DELETE", profile and profile.name or id, nil, id)
	end)
	self.deleteProfile = deleteProfile
	local resetProfile = MakeTextButton(profiles, "Reset", 72, 22)
	resetProfile:SetPoint("LEFT", deleteProfile, "RIGHT", 4, 0)
	resetProfile:SetScript("OnClick", function()
		ns:ResetProfile()
	end)
	self.settingPages.profiles = profiles

	local function BindPage(id)
		return function()
			ns:ShowSettingsPage(id)
		end
	end
	self.pageButtons = {}
	for i = 1, #PAGES do
		local info = PAGES[i]
		local button = MakeTextButton(nav, info.text, 132, 24)
		button.id = info.id
		button:SetPoint("TOPLEFT", 0, -(i - 1) * 28)
		button:SetScript("OnClick", BindPage(info.id))
		self.pageButtons[i] = button
	end

	self.settingsPage = "window"
	self:ShowSettingsPage("window")
	if self.ApplySkin then
		self:ApplySkin()
	end
end

function ns:ToggleSettings(forceShow)
	local ok, err = pcall(function()
		ns:CreateUI()
		ns:CreateSettings()
	end)
	if not ok then
		self:Print("Could not open settings: " .. tostring(err))
		return
	end
	if self.settingsFrame:IsShown() and not forceShow then
		self.settingsFrame:Hide()
		return
	end
	self.settingsFrame:Show()
	self.settingsFrame:Raise()
	self:RefreshSettings()
end
