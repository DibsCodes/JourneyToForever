-- The bar itself: background, rested XP, completed quest XP, XP fill, the nine XP bar lines, text and border.
local _, ns = ...
local L = ns.L

-- XP bar lines: nine (ten equal parts) in the level and ten-level views. In the whole journey they mark
-- levels 10, 20, 30, 40 and 50 where those fall by XP.
local TICK_COUNT = 9
local FLASH_TIME = 2.5
-- Seconds for a full fade between faded and solid.
local FADE_TIME = 0.25

local bar

local function Fetch(mediaType, name)
	local path = ns.LSM:Fetch(mediaType, name, true)
	if path == nil then
		path = ns.LSM:Fetch(mediaType, ns.DEFAULTS[mediaType == "statusbar" and "texture" or "border"])
	end
	return path
end

local function SetOnePixel(texture, vertical)
	local method = vertical and "SetHeight" or "SetWidth"
	if PixelUtil and PixelUtil[method] then
		PixelUtil[method](texture, 1, 1)
	else
		texture[method](texture, 1)
	end
end

local function IsVertical()
	return ns.db.orientation == "vertical"
end

-- Which side of a vertical bar has more room: "RIGHT" when the bar is on the left half of the screen.
local function OpenSide()
	local x = bar:GetCenter()
	local middle = UIParent:GetWidth() / 2 / bar:GetEffectiveScale() * UIParent:GetEffectiveScale()
	if x and x > middle then
		return "LEFT"
	end
	return "RIGHT"
end

-- Text ---------------------------------------------------------------------------------------------

-- The text for one view in one of the formats the Information tab offers.
function ns:FormatBarText(info, format, levels, short)
	if info.isMax then
		return L.TEXT_MAX
	end
	local number = short and ns.FormatShortNumber or ns.FormatNumber
	local value, max = number(info.value), number(info.max)
	local percent = ns.FormatPercent(info.value, info.max)
	local toGo = string.format(L.TEXT_TO_GO, number(info.max - info.value))
	local body
	if format == "values" then
		body = value .. " / " .. max
	elseif format == "percent" then
		body = percent
	elseif format == "remaining" then
		body = toGo
	elseif format == "percentRemaining" then
		body = percent .. ", " .. toGo
	elseif format == "current" then
		body = string.format(L.TEXT_CURRENT, value)
	else
		body = value .. " / " .. max .. " (" .. percent .. ")"
	end
	if not levels then
		return body
	end
	local prefix
	if info.view == "level" then
		prefix = string.format(L.TEXT_LEVEL_PREFIX, info.level)
	else
		prefix = string.format(L.TEXT_RANGE_PREFIX, info.from, info.to)
	end
	return prefix .. "  " .. body
end

local function BarText(info)
	local db = ns.db
	return ns:FormatBarText(info, db.textFormat, db.textLevels, db.shortNumbers)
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

local function AddRateLines(level)
	local rates = ns:GetXPRates()
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_RATE_TITLE)
	local function Rate(label, rate)
		GameTooltip:AddDoubleLine("   " .. label, rate and string.format(L.TIP_RATE, ns.FormatNumber(rate)) or L.TIP_RATE_NONE,
			1, 1, 1, 1, 1, 1)
	end
	Rate(L.TIP_RATE_SESSION, rates.sessionRate)
	if rates.sessionXP and rates.sessionXP > 0 then
		GameTooltip:AddLine("     " .. string.format(L.TIP_RATE_SESSION_DETAIL, ns.FormatNumber(rates.sessionXP),
			ns.FormatDuration(rates.sessionTime)), 0.7, 0.7, 0.7)
	end
	Rate(L.TIP_RATE_LEVEL, rates.levelRate)
	if rates.sessionRate and rates.sessionRate > 0 then
		local left = level.max - level.value
		GameTooltip:AddDoubleLine("   " .. string.format(L.TIP_RATE_ETA, level.to),
			ns.FormatDuration(left / rates.sessionRate * 3600), NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g,
			NORMAL_FONT_COLOR.b, 1, 1, 1)
	end
end

local function AddTimeLines()
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_TIME_TITLE)
	local summary = ns:GetTimeSummary()
	if not summary then
		GameTooltip:AddLine(L.TIP_TIME_WAITING, 0.7, 0.7, 0.7)
		ns:RequestPlayed()
		return
	end
	local function Line(label, seconds, r, g, b)
		GameTooltip:AddDoubleLine("   " .. label, ns.FormatDuration(seconds), r, g, b, 1, 1, 1)
	end
	Line(string.format(L.TIP_TIME_NOW, summary.level), summary.now, 1, 1, 1)
	for _, line in ipairs(summary.lines) do
		Line(line[1], line[2], NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b)
	end
	if summary.before then
		Line(summary.before[1], summary.before[2], 0.7, 0.7, 0.7)
	end
	Line(L.TIP_TIME_TOTAL, summary.total, 1, 1, 1)
end

local function TooltipShown()
	return GameTooltip:IsShown() and GameTooltip:GetOwner() == bar
end

-- Fading ----------------------------------------------------------------------------------------

-- Solid while the mouse is over the bar, its tooltip is open, or it is unlocked or being dragged.
-- Otherwise the faded opacity, when fading is on.
local function TargetAlpha()
	local db = ns.db
	if not db.fadeOut or not db.locked or bar.isDragging or bar:IsMouseOver() or TooltipShown() then
		return 1
	end
	return math.max(0, math.min(100, db.fadeAlpha)) / 100
end

local function FadeStep(self, elapsed)
	local alpha, target = self:GetAlpha(), self.fadeTarget
	local step = elapsed / FADE_TIME
	if math.abs(target - alpha) <= step then
		self:SetAlpha(target)
		self:SetScript("OnUpdate", nil)
	elseif target > alpha then
		self:SetAlpha(alpha + step)
	else
		self:SetAlpha(alpha - step)
	end
end

local function UpdateAlpha()
	bar.fadeTarget = TargetAlpha()
	if math.abs(bar:GetAlpha() - bar.fadeTarget) < 0.005 then
		bar:SetAlpha(bar.fadeTarget)
		bar:SetScript("OnUpdate", nil)
	else
		bar:SetScript("OnUpdate", FadeStep)
	end
end

local function ShowTooltip(self)
	if IsVertical() then
		GameTooltip:SetOwner(self, OpenSide() == "LEFT" and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
	else
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
	end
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
		if level.quest > 0 then
			GameTooltip:AddLine(string.format(L.TIP_QUEST, ns.FormatNumber(level.quest), level.questCount), 0.2, 0.9, 0.3)
		end
	end
	if ns.db.showRates and not level.isMax then
		AddRateLines(level)
	end
	if ns.db.showTimes then
		AddTimeLines()
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L.TIP_CLICK, 0, 1, 0)
	GameTooltip:AddLine(L.TIP_SHIFT_RIGHT_CLICK, 0, 1, 0)
	if not ns.db.locked then
		GameTooltip:AddLine(L.TIP_DRAG, 0, 1, 0)
	end
	GameTooltip:Show()
end

-- Hint ---------------------------------------------------------------------------------------------

-- "Right-click for more info" while the mouse is over the bar and the tooltip isn't open. It sits
-- above the bar (above "Drag me" when unlocked), or below the bar when there's no room above.
local function UpdateHint()
	local hint = bar.hint
	local shown = ns.db.showHint and bar:IsMouseOver() and not bar.isDragging and not TooltipShown()
	if shown then
		hint:ClearAllPoints()
		local top = bar:GetTop()
		local roomAbove = not top or (top + 40) * bar:GetEffectiveScale() < UIParent:GetTop() * UIParent:GetEffectiveScale()
		if not roomAbove then
			hint:SetPoint("TOP", bar, "BOTTOM", 0, -4)
		elseif bar.unlockedText:IsShown() then
			hint:SetPoint("BOTTOM", bar.unlockedText, "TOP", 0, 2)
		else
			hint:SetPoint("BOTTOM", bar, "TOP", 0, 4)
		end
	end
	hint:SetShown(shown)
end

local function ToggleTooltip(self)
	if TooltipShown() then
		GameTooltip:Hide()
	else
		ShowTooltip(self)
	end
	UpdateHint()
	UpdateAlpha()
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

	-- XP from quests ready to turn in, just past the fill (and over the rested XP).
	bar.quest = CreateFrame("StatusBar", nil, bar)
	bar.quest:SetAllPoints()
	bar.quest:SetFrameLevel(bar:GetFrameLevel() + 2)

	bar.fill = CreateFrame("StatusBar", nil, bar)
	bar.fill:SetAllPoints()
	bar.fill:SetFrameLevel(bar:GetFrameLevel() + 3)

	bar.overlay = CreateFrame("Frame", nil, bar)
	bar.overlay:SetAllPoints()
	bar.overlay:SetFrameLevel(bar:GetFrameLevel() + 4)

	bar.ticks = {}
	for index = 1, TICK_COUNT do
		local tick = bar.overlay:CreateTexture(nil, "ARTWORK")
		tick:SetColorTexture(1, 1, 1, 1)
		bar.ticks[index] = tick
	end

	bar.unlocked = bar.overlay:CreateTexture(nil, "OVERLAY")
	bar.unlocked:SetAllPoints()
	bar.unlocked:SetColorTexture(0.2, 0.8, 0.2, 0.3)
	bar.unlockedText = bar.overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.unlockedText:SetPoint("BOTTOM", bar, "TOP", 0, 4)
	bar.unlockedText:SetText(L.UNLOCKED_HINT)

	bar.hint = bar.overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	bar.hint:SetText(L.HINT_MORE_INFO)
	bar.hint:Hide()

	bar.text = bar.overlay:CreateFontString(nil, "OVERLAY", TextStatusBarText and "TextStatusBarText" or "GameFontHighlightSmall")
	bar.text:SetWordWrap(false)
	bar.baseFont = { bar.text:GetFont() }

	bar.border = CreateFrame("Frame", nil, bar, "BackdropTemplate")
	bar.border:SetFrameLevel(bar:GetFrameLevel() + 5)

	bar:SetScript("OnEnter", function()
		UpdateHint()
		UpdateTextShown()
		UpdateAlpha()
	end)
	bar:SetScript("OnLeave", function()
		if TooltipShown() then
			GameTooltip:Hide()
		end
		UpdateHint()
		UpdateTextShown()
		UpdateAlpha()
	end)
	bar:SetScript("OnDragStart", function(self)
		if not ns.db.locked then
			self.isDragging = true
			if TooltipShown() then
				GameTooltip:Hide()
			end
			UpdateHint()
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
		UpdateHint()
		UpdateAlpha()
	end)
	bar:SetScript("OnClick", function(self, button)
		-- A drag ends with a click too; that one doesn't count.
		if self.isDragging or (self.dragStoppedAt and GetTime() - self.dragStoppedAt < 0.2) then
			return
		end
		if button == "RightButton" then
			if IsShiftKeyDown() then
				ns:ToggleOptionsWindow()
			else
				ToggleTooltip(self)
			end
			return
		end
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
		ns:NextView()
		-- An open tooltip follows the new view.
		if TooltipShown() then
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

	local vertical = IsVertical()
	local length = db.width
	if vertical then
		bar:SetSize(db.height, length)
	else
		bar:SetSize(length, db.height)
	end
	bar:ClearAllPoints()
	local point = db.point
	bar:SetPoint(point[1], UIParent, point[2], point[3], point[4])

	local texture = Fetch("statusbar", db.texture)
	bar.background:SetTexture(texture)
	bar.background:SetVertexColor(unpack(colors.background))
	if vertical then
		-- Turn the background a quarter turn, as the fill's SetRotatesTexture does.
		bar.background:SetTexCoord(1, 0, 0, 0, 1, 1, 0, 1)
	else
		bar.background:SetTexCoord(0, 1, 0, 1)
	end
	for _, statusBar in ipairs({ bar.rested, bar.quest, bar.fill }) do
		statusBar:SetOrientation(vertical and "VERTICAL" or "HORIZONTAL")
		statusBar:SetRotatesTexture(vertical)
		statusBar:SetStatusBarTexture(texture)
	end
	bar.rested:SetStatusBarColor(unpack(colors.rested))
	bar.quest:SetStatusBarColor(unpack(colors.quest))
	bar.fill:SetStatusBarColor(unpack(colors.bar))

	for _, tick in ipairs(bar.ticks) do
		tick:SetVertexColor(unpack(colors.ticks))
		SetOnePixel(tick, vertical)
	end
	self:LayoutTicks()

	local font = bar.baseFont
	if font[1] then
		bar.text:SetFont(font[1], db.fontSize, font[3])
	end
	bar.text:ClearAllPoints()
	if vertical then
		local side = OpenSide()
		local away = side == "RIGHT" and "LEFT" or "RIGHT"
		local gap = (db.border ~= "None" and math.max(db.borderSize * 0.5, 2) or 0) + 4
		bar.text:SetPoint(away, bar, side, side == "RIGHT" and gap or -gap, 0)
		bar.text:SetJustifyH(away)
	else
		bar.text:SetPoint("CENTER")
		bar.text:SetJustifyH("CENTER")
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
	UpdateAlpha()

	self:UpdateBar()
end

-- Place the XP bar lines for the current view: evenly, or at every tenth level in the whole journey.
function ns:LayoutTicks()
	if not bar then
		return
	end
	local db = self.db
	local vertical = IsVertical()
	local marks
	if self.charDB.view == "journey" then
		marks = self:GetJourneyMarks()
	else
		marks = {}
		for index = 1, TICK_COUNT do
			marks[index] = index / (TICK_COUNT + 1)
		end
	end
	local count = #marks
	for index, tick in ipairs(bar.ticks) do
		local offset = db.width * (marks[index] or 0)
		tick:ClearAllPoints()
		if vertical then
			tick:SetPoint("LEFT", bar, "BOTTOMLEFT", 0, offset)
			tick:SetPoint("RIGHT", bar, "BOTTOMRIGHT", 0, offset)
		else
			tick:SetPoint("TOP", bar, "TOPLEFT", offset, 0)
			tick:SetPoint("BOTTOM", bar, "BOTTOMLEFT", offset, 0)
		end
		tick:SetShown(db.showTicks and index <= count)
	end
end

-- Fill the bar for the current view. flash shows the text briefly (after switching view).
function ns:UpdateBar(flash, levelOverride)
	if not bar then
		return
	end
	bar.levelOverride = levelOverride
	self:LayoutTicks()
	local info = self:GetProgress(self.charDB.view, levelOverride)

	bar.fill:SetMinMaxValues(0, info.max)
	bar.fill:SetValue(info.value)

	local showRested = self.db.showRested and info.rested > 0
	bar.rested:SetShown(showRested)
	if showRested then
		bar.rested:SetMinMaxValues(0, info.max)
		bar.rested:SetValue(math.min(info.value + info.rested, info.max))
	end

	local showQuest = self.db.showQuestXP and info.quest > 0
	bar.quest:SetShown(showQuest)
	if showQuest then
		bar.quest:SetMinMaxValues(0, info.max)
		bar.quest:SetValue(math.min(info.value + info.quest, info.max))
	end

	bar.text:SetText(BarText(info))

	if flash then
		bar.flashUntil = GetTime() + FLASH_TIME
		C_Timer.After(FLASH_TIME + 0.05, UpdateTextShown)
	end
	UpdateTextShown()
end
