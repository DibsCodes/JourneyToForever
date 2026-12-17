-- Time played on each level.
--
-- The game only tells us two things (TIME_PLAYED_MSG): the character's total time played and the time on the
-- current level. So the level you're on when the addon is installed gets its full time, every level finished
-- after that is recorded as you finish it, and the levels before the addon can only be shown added up
-- together: the total minus the current level, minus every recorded level.
local _, ns = ...
local L = ns.L

-- The last answer from the game, carried forward over level-ups until the next answer:
-- before = time on every level below `level`; atLevel = time on `level` when `at` (GetTime) was taken.
local sync

local pending = false
local muted = {}

-- The game posts "Total time played" in chat when it answers. Stay quiet when the addon is the one asking.
local function MuteChat()
	for index = 1, NUM_CHAT_WINDOWS or 10 do
		local frame = _G["ChatFrame" .. index]
		if frame and frame:IsEventRegistered("TIME_PLAYED_MSG") then
			frame:UnregisterEvent("TIME_PLAYED_MSG")
			muted[#muted + 1] = frame
		end
	end
end

local function UnmuteChat()
	for _, frame in ipairs(muted) do
		frame:RegisterEvent("TIME_PLAYED_MSG")
	end
	wipe(muted)
end

function ns:RequestPlayed()
	if pending or not RequestTimePlayed then
		return
	end
	pending = true
	MuteChat()
	RequestTimePlayed()
	-- Never leave chat muted if no answer comes.
	C_Timer.After(10, function()
		if pending then
			pending = false
			UnmuteChat()
		end
	end)
end

-- Seconds on the current level so far, or nil before the game has answered.
function ns:GetLevelTime()
	if not sync then
		return nil
	end
	return sync.atLevel + (GetTime() - sync.at)
end

-- Everything the tooltip needs, or nil before the game has answered:
-- { level, now, total, lines = { { label, seconds } ... }, before = { label, seconds } or nil }
function ns:GetTimeSummary()
	if not sync then
		return nil
	end
	local level = sync.level
	local times = self.charDB.levelTimes
	local now = self:GetLevelTime()
	local summary = { level = level, now = now, total = sync.before + now, lines = {} }

	-- Levels below this one with no record (before the addon, or while it was off), added up.
	local missing, recorded = {}, 0
	for each = 1, level - 1 do
		if times[each] then
			recorded = recorded + times[each]
		else
			missing[#missing + 1] = each
		end
	end
	local unrecorded = math.max(0, sync.before - recorded)
	if #missing > 0 then
		local label
		if missing[#missing] == #missing then
			label = #missing == 1 and string.format(L.TIP_TIME_BEFORE_ONE, 1)
				or string.format(L.TIP_TIME_BEFORE, 1, #missing)
		else
			label = L.TIP_TIME_NOT_RECORDED
		end
		summary.before = { label, unrecorded }
	end

	-- Each recorded level in this group of ten, newest first; earlier groups as one line each.
	local groupStart = math.max(1, math.floor(level / 10) * 10)
	for each = level - 1, groupStart, -1 do
		if times[each] then
			summary.lines[#summary.lines + 1] = { string.format(L.TIP_TIME_LEVEL, each), times[each] }
		end
	end
	local top = groupStart - 1
	while top >= 1 do
		local bottom = math.max(1, math.floor(top / 10) * 10)
		local sum, low, high, count = 0, nil, nil, 0
		for each = bottom, top do
			if times[each] then
				sum, count = sum + times[each], count + 1
				low, high = low or each, each
			end
		end
		if count > 0 then
			local label
			if low == high then
				label = string.format(L.TIP_TIME_LEVEL, low)
			elseif count == high - low + 1 then
				label = string.format(L.TIP_TIME_RANGE, low, high)
			else
				label = string.format(L.TIP_TIME_RANGE_SOME, low, high)
			end
			summary.lines[#summary.lines + 1] = { label, sum }
		end
		top = bottom - 1
	end
	return summary
end

-- 2d 4h, 3h 12m, 45m, 30s.
function ns.FormatDuration(seconds)
	seconds = math.floor(seconds + 0.5)
	local days = math.floor(seconds / 86400)
	local hours = math.floor(seconds % 86400 / 3600)
	local minutes = math.floor(seconds % 3600 / 60)
	if days > 0 then
		return string.format(L.DURATION_DAYS, days, hours)
	elseif hours > 0 then
		return string.format(L.DURATION_HOURS, hours, minutes)
	elseif minutes > 0 then
		return string.format(L.DURATION_MINUTES, minutes)
	end
	return string.format(L.DURATION_SECONDS, seconds)
end

-- /jtf times: every recorded level in chat.
function ns:PrintTimes()
	local times = self.charDB.levelTimes
	local any = false
	for level = 1, 100 do
		if times[level] then
			if not any then
				self:Print(L.TIMES_HEADER)
				any = true
			end
			print(string.format("  " .. L.TIP_TIME_LEVEL .. ": %s", level, ns.FormatDuration(times[level])))
		end
	end
	if not any then
		self:Print(L.TIMES_NONE)
	end
	local summary = self:GetTimeSummary()
	if summary then
		if summary.before then
			print(string.format("  %s: %s", summary.before[1], ns.FormatDuration(summary.before[2])))
		end
		print(string.format("  " .. L.TIP_TIME_NOW .. ": %s", summary.level, ns.FormatDuration(summary.now)))
		print(string.format("  %s: %s", L.TIP_TIME_TOTAL, ns.FormatDuration(summary.total)))
	end
end

-- Events -------------------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("TIME_PLAYED_MSG")
events:SetScript("OnEvent", function(_, event, arg1, arg2)
	if not ns.charDB then
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		if arg1 or arg2 or not sync then
			-- Let the login rush settle first.
			C_Timer.After(3, function() ns:RequestPlayed() end)
		end
	elseif event == "TIME_PLAYED_MSG" then
		-- Any answer counts, even one another addon or /played asked for.
		local total, atLevel = arg1, arg2
		if type(total) == "number" and type(atLevel) == "number" then
			sync = { level = UnitLevel("player"), before = total - atLevel, atLevel = atLevel, at = GetTime() }
		end
		if pending then
			pending = false
			-- After this event has finished reaching every frame.
			C_Timer.After(0, UnmuteChat)
		end
	elseif event == "PLAYER_LEVEL_UP" then
		local newLevel = arg1
		if sync and type(newLevel) == "number" and newLevel == sync.level + 1 then
			local spent = ns:GetLevelTime()
			ns.charDB.levelTimes[sync.level] = math.floor(spent + 0.5)
			sync = { level = newLevel, before = sync.before + spent, atLevel = 0, at = GetTime() }
		end
		-- Check with the game once the new level has settled.
		C_Timer.After(5, function() ns:RequestPlayed() end)
	end
end)
