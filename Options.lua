-- The options: one page with two tabs (Look and Feel, Information), built twice. One copy sits in the game's Options > AddOns, the other is a window
-- that /jtf (or shift-right-clicking the bar) opens. Changing either updates both.
local _, ns = ...
local L = ns.L

local COLUMN_WIDTH = 290
local COLUMN_GAP = 30
local PAGE_PADDING = 16
local ROW_GAP = 6
local INPUT_WIDTH = 52
local DROPDOWN_WIDTH = 180
local TAB_HEIGHT = 30

local panels = {}

function ns:RefreshOptions()
	for _, panel in ipairs(panels) do
		panel:Sync()
	end
end

local function Changed()
	ns:ApplyLayout()
	ns:RefreshOptions()
end

local function ShowTooltip(owner, title, text)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	GameTooltip:SetText(title, 1, 1, 1)
	if text then
		GameTooltip:AddLine(text, nil, nil, nil, true)
	end
	GameTooltip:Show()
end

local function HideTooltip()
	GameTooltip:Hide()
end

-- Controls -----------------------------------------------------------------------------------------

local function CreateLabel(parent, fontObject, text)
	local label = parent:CreateFontString(nil, "ARTWORK", fontObject)
	label:SetJustifyH("LEFT")
	label:SetText(text)
	return label
end

local function CreateSection(parent, text)
	local section = CreateFrame("Frame", nil, parent)
	section:SetSize(COLUMN_WIDTH, 26)
	local label = CreateLabel(section, "GameFontNormal", text)
	label:SetPoint("TOPLEFT", 0, -2)
	local divider = section:CreateTexture(nil, "ARTWORK")
	divider:SetColorTexture(1, 1, 1, 0.15)
	divider:SetHeight(1)
	divider:SetPoint("BOTTOMLEFT", 0, 4)
	divider:SetPoint("BOTTOMRIGHT", 0, 4)
	return section
end

-- A check box with its label. Clicking the label works too.
local function CreateCheckRow(parent, text, tip, get, set)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(COLUMN_WIDTH, 28)
	local check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
	check:SetSize(26, 26)
	check:SetPoint("LEFT", -3, 0)
	local label = CreateLabel(row, "GameFontHighlight", text)
	label:SetPoint("LEFT", check, "RIGHT", 4, 0)
	row.check = check

	check:SetScript("OnClick", function(self)
		PlaySound(self:GetChecked() and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
		set(self:GetChecked() and true or false)
		Changed()
	end)
	row:SetScript("OnClick", function()
		check:Click()
	end)
	if tip then
		for _, frame in ipairs({ row, check }) do
			frame:SetScript("OnEnter", function() ShowTooltip(row, text, tip) end)
			frame:SetScript("OnLeave", HideTooltip)
		end
	end

	function row:Sync()
		check:SetChecked(get())
	end
	return row
end

-- A label, Blizzard's slider with step arrows, and a box for typing an exact value.
local function CreateSliderRow(parent, text, low, high, step, get, set)
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(COLUMN_WIDTH, 46)

	local label = CreateLabel(row, "GameFontHighlight", text)
	label:SetPoint("TOPLEFT", 0, -2)

	local input = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
	input:SetSize(INPUT_WIDTH, 20)
	input:SetPoint("BOTTOMRIGHT", 0, 2)
	input:SetAutoFocus(false)
	input:SetMaxLetters(5)
	input:SetJustifyH("CENTER")
	input:SetNumeric(true)

	local slider = CreateFrame("Frame", nil, row, "MinimalSliderWithSteppersTemplate")
	slider:SetPoint("BOTTOMLEFT", 0, 2)
	slider:SetPoint("RIGHT", input, "LEFT", -12, 0)
	slider:SetHeight(20)
	slider:Init(get(), low, high, math.floor((high - low) / step + 0.5))

	local isSyncing = false

	local function Apply(value)
		value = math.max(low, math.min(high, math.floor(value + 0.5)))
		set(value)
		Changed()
	end

	function row:Sync()
		isSyncing = true
		slider:SetValue(get())
		isSyncing = false
		if not input:HasFocus() then
			input:SetText(tostring(get()))
			input:SetCursorPosition(0)
		end
	end

	slider:RegisterCallback(MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(_, value)
		if not isSyncing then
			Apply(value)
		end
	end, row)

	input:SetScript("OnEnterPressed", function(self)
		local value = tonumber(self:GetText())
		self:ClearFocus()
		if value then
			Apply(value)
		else
			row:Sync()
		end
	end)
	input:SetScript("OnEditFocusLost", function(self)
		self:HighlightText(0, 0)
		row:Sync()
	end)
	input:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)
	return row
end

-- A label on the left and Blizzard's dropdown on the right.
local function CreateDropdownRow(parent, text)
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(COLUMN_WIDTH, 32)
	local label = CreateLabel(row, "GameFontHighlight", text)
	label:SetPoint("LEFT")
	local dropdown = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
	dropdown:SetWidth(DROPDOWN_WIDTH)
	dropdown:SetPoint("RIGHT")
	row.dropdown = dropdown
	function row:Sync()
		dropdown:GenerateMenu()
	end
	return row
end

-- A dropdown of { key, label } choices.
local function CreateChoiceRow(parent, text, choices, get, set)
	local row = CreateDropdownRow(parent, text)
	row.dropdown:SetupMenu(function(_, root)
		for _, choice in ipairs(choices) do
			local radio = root:CreateRadio(choice.label, function() return get() == choice.key end, function()
				set(choice.key)
				Changed()
			end, choice)
			if choice.tip then
				radio:SetTooltip(function(tooltip)
					GameTooltip_SetTitle(tooltip, choice.label)
					GameTooltip_AddNormalLine(tooltip, choice.tip)
				end)
			end
		end
	end)
	return row
end

-- A dropdown of LibSharedMedia's textures or borders (the game's own come first), each shown on its row.
local function CreateMediaRow(parent, text, mediaType, get, set)
	local row = CreateDropdownRow(parent, text)
	row.dropdown:SetupMenu(function(_, root)
		root:SetScrollMode(400)
		local names = ns.LSM:List(mediaType)
		for _, name in ipairs(names) do
			local radio = root:CreateRadio(name, function() return get() == name end, function()
				set(name)
				Changed()
			end, name)
			if mediaType == "statusbar" then
				radio:AddInitializer(function(button)
					if not button.AttachTexture then
						return
					end
					local preview = button:AttachTexture()
					preview:SetPoint("TOPLEFT", 20, -2)
					preview:SetPoint("BOTTOMRIGHT", -2, 2)
					preview:SetTexture(ns.LSM:Fetch("statusbar", name))
					preview:SetVertexColor(unpack(ns.db.colors.bar))
					preview:SetAlpha(0.6)
					preview:SetDrawLayer("BACKGROUND")
				end)
			end
		end
	end)
	return row
end

-- A color swatch with its label. Opens the game's color picker, with opacity.
local function CreateColorRow(parent, text, key)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(COLUMN_WIDTH, 26)
	local swatch = CreateFrame("Button", nil, row, "ColorSwatchTemplate")
	swatch:SetPropagateMouseClicks(false)
	swatch:SetSize(22, 22)
	if swatch.SwatchBg then
		swatch.SwatchBg:SetSize(20, 20)
		swatch.InnerBorder:SetSize(18, 18)
		swatch.Color:SetSize(16, 16)
	end
	swatch:SetPoint("LEFT")
	local label = CreateLabel(row, "GameFontHighlight", text)
	label:SetPoint("LEFT", swatch, "RIGHT", 8, 0)

	local function Pick()
		local color = ns.db.colors[key]
		local before = CopyTable(color)
		local function Update()
			local r, g, b = ColorPickerFrame:GetColorRGB()
			local a = ColorPickerFrame.GetColorAlpha and ColorPickerFrame:GetColorAlpha() or color[4]
			ns.db.colors[key] = { r, g, b, a }
			Changed()
		end
		ColorPickerFrame:SetupColorPickerAndShow({
			r = color[1], g = color[2], b = color[3], opacity = color[4], hasOpacity = true,
			swatchFunc = Update,
			opacityFunc = Update,
			cancelFunc = function()
				ns.db.colors[key] = before
				Changed()
			end,
		})
	end
	swatch:SetScript("OnClick", Pick)
	row:SetScript("OnClick", Pick)

	function row:Sync()
		local color = ns.db.colors[key]
		swatch:SetColorRGB(color[1], color[2], color[3])
	end
	return row
end

local function CreateButton(parent, text, width, onClick)
	local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 24)
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	return button
end

-- The page ------------------------------------------------------------------------------------------

local VIEW_CHOICES = {
	{ key = "level", label = L.VIEW_LEVEL, tip = L.VIEW_LEVEL_DESC },
	{ key = "tens", label = L.VIEW_TENS, tip = L.VIEW_TENS_DESC },
	{ key = "journey", label = L.VIEW_JOURNEY, tip = L.VIEW_JOURNEY_DESC },
}

local TEXT_CHOICES = {
	{ key = "always", label = L.TEXT_ALWAYS },
	{ key = "hover", label = L.TEXT_HOVER },
	{ key = "never", label = L.TEXT_NEVER },
}

local ORIENTATION_CHOICES = {
	{ key = "horizontal", label = L.HORIZONTAL, tip = L.HORIZONTAL_DESC },
	{ key = "vertical", label = L.VERTICAL, tip = L.VERTICAL_DESC },
}

-- Each format's tip shows it on a sample: level 22 with 9,000 of 19,900 XP.
local FORMAT_SAMPLE = { view = "level", level = 22, from = 22, to = 23, value = 9000, max = 19900 }
local FORMAT_CHOICES = {}
for _, entry in ipairs({
	{ "full", L.FORMAT_FULL },
	{ "values", L.FORMAT_VALUES },
	{ "percent", L.FORMAT_PERCENT },
	{ "remaining", L.FORMAT_REMAINING },
	{ "percentRemaining", L.FORMAT_PERCENT_REMAINING },
	{ "current", L.FORMAT_CURRENT },
}) do
	FORMAT_CHOICES[#FORMAT_CHOICES + 1] = {
		key = entry[1], label = entry[2],
		tip = string.format(L.FORMAT_EXAMPLE, ns:FormatBarText(FORMAT_SAMPLE, entry[1], false, false)),
	}
end

local function Stack(parent, x, y, items)
	local previous
	for _, item in ipairs(items) do
		if previous then
			item:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -ROW_GAP)
		else
			item:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
		end
		previous = item
	end
	return previous
end

-- A row of tabs, the game's own top tabs, each showing one content frame.
local function CreateTabs(page, top, entries)
	local tabs, contents = {}, {}
	local line = page:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 0.15)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", PAGE_PADDING, top - TAB_HEIGHT)
	line:SetPoint("TOPRIGHT", -PAGE_PADDING, top - TAB_HEIGHT)

	local function Select(index)
		for each, content in ipairs(contents) do
			content:SetShown(each == index)
		end
		if tabs[1].isTopTab and PanelTemplates_SetTab then
			PanelTemplates_SetTab(page, index)
		else
			for each, tab in ipairs(tabs) do
				tab:SetEnabled(each ~= index)
			end
		end
		page.selectedTab = index
	end

	for index, entry in ipairs(entries) do
		local ok, tab = pcall(CreateFrame, "Button", nil, page, "PanelTopTabButtonTemplate")
		if ok and tab then
			tab.isTopTab = true
		else
			tab = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
			tab:SetSize(140, 24)
		end
		tab:SetID(index)
		tab:SetText(entry.label)
		if tab.isTopTab and PanelTemplates_TabResize then
			PanelTemplates_TabResize(tab, 15)
		end
		if index == 1 then
			tab:SetPoint("BOTTOMLEFT", page, "TOPLEFT", PAGE_PADDING + 6, top - TAB_HEIGHT)
		else
			tab:SetPoint("BOTTOMLEFT", tabs[index - 1], "BOTTOMRIGHT", 4, 0)
		end
		tab:SetScript("OnClick", function()
			PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
			Select(index)
		end)
		tabs[index] = tab

		local content = CreateFrame("Frame", nil, page)
		content:SetPoint("TOPLEFT", 0, top - TAB_HEIGHT - 12)
		content:SetPoint("BOTTOMRIGHT")
		contents[index] = content
	end
	page.Tabs = tabs
	if tabs[1].isTopTab and PanelTemplates_SetNumTabs then
		PanelTemplates_SetNumTabs(page, #tabs)
	end
	Select(1)
	return contents
end

local function BuildPage(page, withHeader)
	local rows = {}
	local function Track(row)
		rows[#rows + 1] = row
		return row
	end

	local top = -PAGE_PADDING
	if withHeader then
		local icon = page:CreateTexture(nil, "ARTWORK")
		icon:SetSize(40, 40)
		icon:SetPoint("TOPLEFT", PAGE_PADDING, -PAGE_PADDING)
		icon:SetTexture([[Interface\Icons\INV_Misc_Map_01]])
		local title = CreateLabel(page, "GameFontNormalHuge", L.OPTIONS_TITLE)
		title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 10, -2)
		local subtitle = CreateLabel(page, "GameFontDisableSmall", string.format(L.OPTIONS_SUBTITLE, ns.version))
		subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
		top = top - 56
	end

	local look, info = unpack(CreateTabs(page, top, {
		{ label = L.TAB_LOOK },
		{ label = L.TAB_INFO },
	}))

	local left = PAGE_PADDING
	local right = PAGE_PADDING + COLUMN_WIDTH + COLUMN_GAP

	-- Look and Feel
	Stack(look, left, 0, {
		CreateSection(look, L.SECTION_BAR),
		Track(CreateCheckRow(look, L.LOCK, L.LOCK_TIP,
			function() return ns.db.locked end, function(value) ns.db.locked = value end)),
		Track(CreateChoiceRow(look, L.ORIENTATION, ORIENTATION_CHOICES,
			function() return ns.db.orientation end, function(value) ns.db.orientation = value end)),
		Track(CreateSliderRow(look, L.LENGTH, 100, 1600, 1,
			function() return ns.db.width end, function(value) ns.db.width = value end)),
		Track(CreateSliderRow(look, L.THICKNESS, 4, 60, 1,
			function() return ns.db.height end, function(value) ns.db.height = value end)),
		Track(CreateCheckRow(look, L.SHOW_TICKS, L.SHOW_TICKS_TIP,
			function() return ns.db.showTicks end, function(value) ns.db.showTicks = value end)),
		Track(CreateCheckRow(look, L.SHOW_RESTED, nil,
			function() return ns.db.showRested end, function(value) ns.db.showRested = value end)),
		Track(CreateCheckRow(look, L.SHOW_QUEST_XP, L.SHOW_QUEST_XP_TIP,
			function() return ns.db.showQuestXP end, function(value) ns.db.showQuestXP = value end)),
		CreateSection(look, L.SECTION_FADE),
		Track(CreateCheckRow(look, L.FADE, L.FADE_TIP,
			function() return ns.db.fadeOut end, function(value) ns.db.fadeOut = value end)),
		Track(CreateSliderRow(look, L.FADE_ALPHA, 0, 100, 5,
			function() return ns.db.fadeAlpha end, function(value) ns.db.fadeAlpha = value end)),
	})

	local lastRight = Stack(look, right, 0, {
		CreateSection(look, L.SECTION_LOOK),
		Track(CreateMediaRow(look, L.BAR_TEXTURE, "statusbar",
			function() return ns.db.texture end, function(value) ns.db.texture = value end)),
		Track(CreateMediaRow(look, L.BORDER, "border",
			function() return ns.db.border end, function(value) ns.db.border = value end)),
		Track(CreateSliderRow(look, L.BORDER_SIZE, 1, 32, 1,
			function() return ns.db.borderSize end, function(value) ns.db.borderSize = value end)),
		CreateSection(look, L.SECTION_COLORS),
		Track(CreateColorRow(look, L.COLOR_BAR, "bar")),
		Track(CreateColorRow(look, L.COLOR_RESTED, "rested")),
		Track(CreateColorRow(look, L.COLOR_QUEST, "quest")),
		Track(CreateColorRow(look, L.COLOR_BORDER, "border")),
		Track(CreateColorRow(look, L.COLOR_BACKGROUND, "background")),
		Track(CreateColorRow(look, L.COLOR_TICKS, "ticks")),
	})

	local resetPosition = CreateButton(look, L.RESET_POSITION, 140, function() ns:ResetPosition() end)
	resetPosition:SetPoint("TOPLEFT", lastRight, "BOTTOMLEFT", 0, -14)
	local resetAll = CreateButton(look, L.RESET_ALL, 140, function() StaticPopup_Show("JOURNEYTOFOREVER_RESET") end)
	resetAll:SetPoint("LEFT", resetPosition, "RIGHT", 10, 0)

	-- Information
	Stack(info, left, 0, {
		CreateSection(info, L.SECTION_TEXT),
		Track(CreateChoiceRow(info, L.TEXT, TEXT_CHOICES,
			function() return ns.db.text end, function(value) ns.db.text = value end)),
		Track(CreateChoiceRow(info, L.TEXT_FORMAT, FORMAT_CHOICES,
			function() return ns.db.textFormat end, function(value) ns.db.textFormat = value end)),
		Track(CreateCheckRow(info, L.TEXT_LEVELS, L.TEXT_LEVELS_TIP,
			function() return ns.db.textLevels end, function(value) ns.db.textLevels = value end)),
		Track(CreateCheckRow(info, L.SHORT_NUMBERS, L.SHORT_NUMBERS_TIP,
			function() return ns.db.shortNumbers end, function(value) ns.db.shortNumbers = value end)),
		Track(CreateSliderRow(info, L.FONT_SIZE, 6, 24, 1,
			function() return ns.db.fontSize end, function(value) ns.db.fontSize = value end)),
	})

	Stack(info, right, 0, {
		CreateSection(info, L.SECTION_VIEW),
		Track(CreateChoiceRow(info, L.VIEW, VIEW_CHOICES,
			function() return ns.charDB.view end, function(value) ns.charDB.view = value end)),
		CreateSection(info, L.SECTION_MOUSEOVER),
		Track(CreateCheckRow(info, L.SHOW_HINT, L.SHOW_HINT_TIP,
			function() return ns.db.showHint end, function(value) ns.db.showHint = value end)),
		CreateSection(info, L.SECTION_TOOLTIP),
		Track(CreateCheckRow(info, L.SHOW_RATES, L.SHOW_RATES_TIP,
			function() return ns.db.showRates end, function(value) ns.db.showRates = value end)),
		Track(CreateCheckRow(info, L.SHOW_TIMES, L.SHOW_TIMES_TIP,
			function() return ns.db.showTimes end, function(value) ns.db.showTimes = value end)),
	})

	function page:Sync()
		for _, row in ipairs(rows) do
			row:Sync()
		end
	end
	page:HookScript("OnShow", page.Sync)
	panels[#panels + 1] = page
	return page
end

-- Options > AddOns -----------------------------------------------------------------------------------

local function RegisterSettingsPage()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then
		return
	end
	local page = CreateFrame("Frame")
	page:Hide()
	BuildPage(page, true)
	local category = Settings.RegisterCanvasLayoutCategory(page, L.OPTIONS_TITLE)
	Settings.RegisterAddOnCategory(category)
	ns.settingsCategory = category
end

-- The /jtf window ---------------------------------------------------------------------------------

local window

local function CreateWindow()
	window = CreateFrame("Frame", "JourneyToForeverOptions", UIParent, "DefaultPanelFlatTemplate")
	window:SetSize(PAGE_PADDING * 2 + COLUMN_WIDTH * 2 + COLUMN_GAP, 590)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window:SetTitle(L.OPTIONS_TITLE)
	window:Hide()
	tinsert(UISpecialFrames, window:GetName())

	-- The flat background is built from atlas pieces; a plain fill underneath keeps the window from being
	-- see-through if a client lacks some of them (DibsUI-Options does the same).
	if window.Bg then
		local fill = window.Bg:CreateTexture(nil, "BACKGROUND", nil, -8)
		fill:SetAllPoints()
		local color = PANEL_BACKGROUND_COLOR
		if color then
			fill:SetColorTexture(color.r, color.g, color.b, 1)
		else
			fill:SetColorTexture(0.07, 0.07, 0.08, 1)
		end
	end
	if not window.CloseButton then
		CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
	end

	local page = CreateFrame("Frame", nil, window)
	page:SetPoint("TOPLEFT", 0, -22)
	page:SetPoint("BOTTOMRIGHT")
	BuildPage(page, true)
	window:HookScript("OnShow", page.Sync)
end

function ns:ToggleOptionsWindow()
	if not window then
		CreateWindow()
	end
	if SettingsPanel and SettingsPanel:IsShown() then
		HideUIPanel(SettingsPanel)
	end
	window:SetShown(not window:IsShown())
end

function ns:CreateOptions()
	StaticPopupDialogs.JOURNEYTOFOREVER_RESET = {
		text = L.RESET_ALL_CONFIRM,
		button1 = YES,
		button2 = NO,
		OnAccept = function() ns:ResetAll() end,
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
	}
	RegisterSettingsPage()
end
