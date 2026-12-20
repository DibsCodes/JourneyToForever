-- Saved settings, events and slash commands.
local addonName, ns = ...
local L = ns.L

ns.version = C_AddOns and C_AddOns.GetAddOnMetadata(addonName, "Version") or "?"
ns.LSM = LibStub("LibSharedMedia-3.0")

-- A thin solid edge, which LibSharedMedia doesn't ship.
ns.LSM:Register("border", "Solid", [[Interface\Buttons\WHITE8X8]])

-- The three views, in the order a click cycles through them.
ns.VIEWS = { "level", "tens", "journey" }

-- Account-wide settings. The view is kept per character.
ns.DEFAULTS = {
	locked = true,
	point = { "BOTTOM", "BOTTOM", 0, 130 },
	orientation = "horizontal",
	-- width is the bar's length and height its thickness, whichever way it runs.
	width = 512,
	height = 14,
	texture = "Blizzard",
	border = "Blizzard Tooltip",
	borderSize = 12,
	showTicks = true,
	showRested = true,
	showQuestXP = true,
	-- Fade the bar until the mouse is over it; fadeAlpha is the faded opacity in percent.
	fadeOut = false,
	fadeAlpha = 30,
	text = "hover",
	textFormat = "full",
	textLevels = true,
	shortNumbers = false,
	fontSize = 10,
	showHint = true,
	showTimes = true,
	showRates = true,
	colors = {
		bar = { 0.58, 0.0, 0.55, 1 },
		rested = { 0.0, 0.39, 0.88, 0.6 },
		quest = { 0.1, 0.8, 0.2, 0.7 },
		border = { 1, 1, 1, 1 },
		background = { 0, 0, 0, 0.6 },
		ticks = { 1, 1, 1, 0.3 },
	},
}

ns.CHAR_DEFAULTS = {
	view = "level",
	-- Seconds spent on each finished level, recorded as you finish it: { [level] = seconds }.
	levelTimes = {},
}

local function Fill(target, defaults)
	for key, value in pairs(defaults) do
		if type(value) == "table" then
			if type(target[key]) ~= "table" then
				target[key] = {}
			end
			-- Arrays (points, colors) are copied whole when missing, but kept as saved otherwise.
			if #value > 0 then
				if #target[key] ~= #value then
					target[key] = CopyTable(value)
				end
			else
				Fill(target[key], value)
			end
		elseif target[key] == nil then
			target[key] = value
		end
	end
end

function ns:Print(message)
	print("|cffd4a017Journey to Forever:|r " .. message)
end

function ns:SetLocked(locked)
	self.db.locked = locked
	self:ApplyLayout()
	self:RefreshOptions()
end

function ns:ResetPosition()
	self.db.point = CopyTable(self.DEFAULTS.point)
	self:ApplyLayout()
end

function ns:ResetAll()
	local learned = self.db.learned
	wipe(self.db)
	Fill(self.db, self.DEFAULTS)
	self.db.learned = learned
	self:ApplyLayout()
	self:RefreshOptions()
end

function ns:SetView(view)
	self.charDB.view = view
	self:UpdateBar(true)
	self:RefreshOptions()
end

function ns:NextView()
	local current = 1
	for index, view in ipairs(self.VIEWS) do
		if view == self.charDB.view then
			current = index
		end
	end
	self:SetView(self.VIEWS[current % #self.VIEWS + 1])
end

-- Events -------------------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" then
		if arg1 ~= addonName then
			return
		end
		self:UnregisterEvent("ADDON_LOADED")
		JourneyToForeverDB = JourneyToForeverDB or {}
		JourneyToForeverCharDB = JourneyToForeverCharDB or {}
		ns.db, ns.charDB = JourneyToForeverDB, JourneyToForeverCharDB
		Fill(ns.db, ns.DEFAULTS)
		Fill(ns.charDB, ns.CHAR_DEFAULTS)
		ns.db.learned = ns.db.learned or {}

		ns:CreateBar()
		ns:CreateOptions()

		self:RegisterEvent("PLAYER_ENTERING_WORLD")
		self:RegisterEvent("PLAYER_XP_UPDATE")
		self:RegisterEvent("PLAYER_LEVEL_UP")
		self:RegisterEvent("UPDATE_EXHAUSTION")
		self:RegisterEvent("QUEST_LOG_UPDATE")
		self:RegisterEvent("QUEST_TURNED_IN")
		ns:UpdateQuestXP()
		-- Media other addons register after us: a saved texture may only exist now.
		ns.LSM.RegisterCallback(ns, "LibSharedMedia_Registered", function(_, mediaType)
			if mediaType == "statusbar" or mediaType == "border" then
				ns:ApplyLayout()
			end
		end)
	elseif event == "QUEST_LOG_UPDATE" or event == "QUEST_TURNED_IN" then
		-- The quest log fires in bursts: add the quests up once, a moment after the last one.
		if not ns.questUpdatePending then
			ns.questUpdatePending = true
			C_Timer.After(0.3, function()
				ns.questUpdatePending = false
				ns:UpdateQuestXP()
				ns:UpdateBar()
			end)
		end
	elseif event == "PLAYER_LEVEL_UP" then
		-- UnitLevel can still give the old level during this event.
		ns:UpdateBar(false, arg1)
	else
		ns:UpdateBar()
	end
end)

-- Slash commands -----------------------------------------------------------------------------------

SLASH_JOURNEYTOFOREVER1 = "/jtf"
SLASH_JOURNEYTOFOREVER2 = "/journeytoforever"
SlashCmdList.JOURNEYTOFOREVER = function(message)
	local command = strtrim(message or ""):lower()
	if command == "lock" then
		ns:SetLocked(true)
		ns:Print(L.LOCKED)
	elseif command == "unlock" then
		ns:SetLocked(false)
		ns:Print(L.UNLOCKED_CHAT)
	elseif command == "reset" then
		ns:ResetPosition()
		ns:Print(L.POSITION_RESET)
	elseif command == "times" then
		ns:PrintTimes()
	elseif command == "help" then
		ns:Print(L.SLASH_HELP)
	else
		ns:ToggleOptionsWindow()
	end
end
