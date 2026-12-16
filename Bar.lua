-- The bar itself: background, rested XP, XP fill, the nine XP bar lines, text and border.
local _, ns = ...
local L = ns.L

local TICK_COUNT = 9
local FLASH_TIME = 2.5

local bar

local function Fetch(mediaType, name)
	local path = ns.LSM:Fetch(mediaType, name, true)
	if path == nil then
		path = ns.LSM:Fetch(mediaType, ns.DEFAULTS[mediaType == "statusbar" and "texture" or "border"])
	end
	return path
end

local function SetOnePixelWidth(texture)
	if PixelUtil and PixelUtil.SetWidth then
		PixelUtil.SetWidth(texture, 1, 1)
	else
		texture:SetWidth(1)
	end
end

-- Text ---------------------------------------------------------------------------------------------

local function BarText(info)
	if info.isMax then
		return L.TEXT_MAX
	end
	if info.view == "level" then
		return string.format(L.TEXT_LEVEL, info.level, ns.FormatNumber(info.value), ns.FormatNumber(info.max),
			ns.FormatPercent(info.value, info.max))
	end
	return string.format(L.TEXT_RANGE, info.from, info.to, ns.FormatPercent(info.value, info.max))
end

local function UpdateTextShown()
	local mode = ns.db.text
	local shown = mode == "always" or (mode == "hover" and bar:IsMouseOver()) or bar.flashUntil > GetTime()
	bar.text:SetShown(shown)
end

-- Tooltip ------------------------------------------------------------------------------------------

local function AddViewLine(info, label, isCurrent)
	local color = isCurrent and HIGHLIGHT_FONT_COLOR or NORMAL_FONT_COLOR
	local marker = isCurrent and "> " or "   "
	GameTooltip:AddDoubleLine(marker .. label, ns.FormatPercent(info.value, info.max),
		color.r, color.g, color.b, 1, 1, 1)
	if isCurrent and not info.isMax then
		GameTooltip:AddLine("     " .. string.format(L.TIP_XP_LEFT, ns.FormatNumber(info.max - info.value)),
			0.7, 0.7, 0.7)
	end
end

local function ShowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.TIP_TITLE)
	local current = ns.charDB.view
	local level = ns:GetProgress("level", self.levelOverride)
	GameTooltip:AddLine(string.format(L.TIP_LEVEL, level.level), 1, 1, 1)
	if level.isMax then
		GameTooltip:AddLine(L.TEXT_MAX, 1, 1, 1)
	else
		AddViewLine(level, string.format(L.TIP_TO_NEXT, level.to), current == "level")
		local tens = ns:GetProgress("tens", self.levelOverride)
		AddViewLine(tens, string.format(L.TIP_TENS, tens.from, tens.to), current == "tens")
		local journey = ns:GetProgress("journey", self.levelOverride)
		AddViewLine(journey, string.format(L.TIP_JOURNEY, journey.to), current == "journey")
		if level.rested > 0 then
			GameTooltip:AddLine(string.format(L.TIP_RESTED, ns.FormatNumber(level.rested)), 0.4, 0.6, 1)
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_CLICK, 0, 1, 0)
	GameTooltip:AddLine(L.TIP_RIGHT_CLICK, 0, 1, 0)
	if not ns.db.locked then
		GameTooltip:AddLine(L.TIP_DRAG, 0, 1, 0)
	end
	GameTooltip:Show()
end

-- Building -----------------------------------------------------------------------------------------

function ns:CreateBar()
	bar = CreateFrame("Button", "JourneyToForeverBar", UIParent)
	bar:SetMovable(true)
	bar:SetClampedToScreen(true)
	bar:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	bar:RegisterForDrag("LeftButton")
	bar:SetFrameStrata("MEDIUM")
	bar.flashUntil = 0
	self.bar = bar

	bar.background = bar:CreateTexture(nil, "BACKGROUND")
	bar.background:SetAllPoints()

	bar.rested = CreateFrame("StatusBar", nil, bar)
	bar.rested:SetAllPoints()
	bar.rested:SetFrameLevel(bar:GetFrameLevel() + 1)

	bar.fill = CreateFrame("StatusBar", nil, bar)
	bar.fill:SetAllPoints()
	bar.fill:SetFrameLevel(bar:GetFrameLevel() + 2)

	bar.overlay = CreateFrame("Frame", nil, bar)
	bar.overlay:SetAllPoints()
	bar.overlay:SetFrameLevel(bar:GetFrameLevel() + 3)

	bar.ticks = {}
	for index = 1, TICK_COUNT do
		local tick = bar.overlay:CreateTexture(nil, "ARTWORK")
		tick:SetColorTexture(1, 1, 1, 1)
		tick:SetPoint("TOP")
		tick:SetPoint("BOTTOM")
		SetOnePixelWidth(tick)
		bar.ticks[index] = tick
	end

	bar.unlocked = bar.overlay:CreateTexture(nil, "OVERLAY")
	bar.unlocked:SetAllPoints()
	bar.unlocked:SetColorTexture(0.2, 0.8, 0.2, 0.3)
	bar.unlockedText = bar.overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.unlockedText:SetPoint("BOTTOM", bar, "TOP", 0, 4)
	bar.unlockedText:SetText(L.UNLOCKED_HINT)

	bar.text = bar.overlay:CreateFontString(nil, "OVERLAY", TextStatusBarText and "TextStatusBarText" or "GameFontHighlightSmall")
	bar.text:SetPoint("CENTER")
	bar.text:SetWordWrap(false)

	bar.border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
	bar.border:SetFrameLevel(bar:GetFrameLevel() + 4)

	bar:SetScript("OnEnter", function(self)
		ShowTooltip(self)
		UpdateTextShown()
	end)
	bar:SetScript("OnLeave", function()
		GameTooltip:Hide()
		UpdateTextShown()
	end)
	bar:SetScript("OnDragStart", function(self)
		if not ns.db.locked then
			self.isDragging = true
			GameTooltip:Hide()
			self:StartMoving()
		end
	end)
	bar:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self.isDragging = false
		self.dragStoppedAt = GetTime()
		local point, _, relativePoint, x, y = self:GetPoint(1)
		ns.db.point = { point, relativePoint, math.floor(x + 0.5), math.floor(y + 0.5) }
		ns:ApplyLayout()
	end)
	bar:SetScript("OnClick", function(self, button)
		-- A drag ends with a click too; that one doesn't count.
		if self.isDragging or (self.dragStoppedAt and GetTime() - self.dragStoppedAt < 0.2) then
			return
		end
		if button == "RightButton" then
			ns:ToggleOptionsWindow()
			return
		end
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		ns:NextView()
		if self:IsMouseOver() then
			ShowTooltip(self)
		end
	end)

	self:ApplyLayout()
end

-- Size, position, textures, colors and lines. Called whenever a setting changes.
function ns:ApplyLayout()
	if not bar then
		return
	end
	local db = self.db
	local colors = db.colors

	bar:SetSize(db.width, db.height)
	bar:ClearAllPoints()
	local point = db.point
	bar:SetPoint(point[1], UIParent, point[2], point[3], point[4])

	local texture = Fetch("statusbar", db.texture)
	bar.background:SetTexture(texture)
	bar.background:SetVertexColor(unpack(colors.background))
	bar.rested:SetStatusBarTexture(texture)
	bar.rested:SetStatusBarColor(unpack(colors.rested))
	bar.fill:SetStatusBarTexture(texture)
	bar.fill:SetStatusBarColor(unpack(colors.bar))

	for index, tick in ipairs(bar.ticks) do
		tick:SetVertexColor(unpack(colors.ticks))
		tick:ClearAllPoints()
		tick:SetPoint("TOP", bar, "TOPLEFT", db.width * index / (TICK_COUNT + 1), 0)
		tick:SetPoint("BOTTOM", bar, "BOTTOMLEFT", db.width * index / (TICK_COUNT + 1), 0)
		tick:SetShown(db.showTicks)
	end

	local edge = db.border ~= "None" and Fetch("border", db.border)
	if edge and edge ~= "" then
		local size = db.borderSize
		-- A solid edge sits wholly outside the bar. Art borders have soft outer padding, so they overlap.
		local outset = db.border == "Solid" and size or math.floor(size * 0.3 + 0.5)
		bar.border:ClearAllPoints()
		bar.border:SetPoint("TOPLEFT", -outset, outset)
		bar.border:SetPoint("BOTTOMRIGHT", outset, -outset)
		bar.border:SetBackdrop({ edgeFile = edge, edgeSize = size })
		bar.border:SetBackdropBorderColor(unpack(colors.border))
		bar.border:Show()
	else
		bar.border:SetBackdrop(nil)
		bar.border:Hide()
	end

	bar.unlocked:SetShown(not db.locked)
	bar.unlockedText:SetShown(not db.locked)

	self:UpdateBar()
end

-- Fill the bar for the current view. flash shows the text briefly (after switching view).
function ns:UpdateBar(flash, levelOverride)
	if not bar then
		return
	end
	bar.levelOverride = levelOverride
	local info = self:GetProgress(self.charDB.view, levelOverride)

	bar.fill:SetMinMaxValues(0, info.max)
	bar.fill:SetValue(info.value)

	local showRested = self.db.showRested and info.rested > 0
	bar.rested:SetShown(showRested)
	if showRested then
		bar.rested:SetMinMaxValues(0, info.max)
		bar.rested:SetValue(math.min(info.value + info.rested, info.max))
	end

	bar.text:SetText(BarText(info))

	if flash then
		bar.flashUntil = GetTime() + FLASH_TIME
		C_Timer.After(FLASH_TIME + 0.05, UpdateTextShown)
	end
	UpdateTextShown()
end
