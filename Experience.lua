-- Experience math for the three views.
local _, ns = ...

-- XP needed to go from each level to the next, from the game's LevelExperience table (patch 1.60.1).
-- Checked against the published totals: 27,600 for levels 1-10, 139,600 for 10-20, 331,800 for 20-30,
-- 655,400 for 30-40, 1,151,700 for 40-50, 1,778,600 for 50-60, and 4,084,700 in all.
-- The game's own figure for your current level (UnitXPMax) always wins, and is remembered, so the table
-- corrects itself if Blizzard ever changes it.
local XP_TO_NEXT = {
	400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, -- 1-10
	8800, 10100, 11400, 12900, 14400, 16000, 17700, 19400, 21300, 23200, -- 11-20
	25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400, -- 21-30
	50800, 54500, 58600, 62800, 67100, 71600, 76100, 80800, 85700, 90700, -- 31-40
	95800, 101000, 106300, 111800, 117500, 123200, 129100, 135100, 141200, 147500, -- 41-50
	153900, 160400, 167100, 173900, 180800, 187900, 195000, 202300, 209800, -- 51-59
}

local function MaxLevel()
	local level = GetMaxPlayerLevel and GetMaxPlayerLevel()
	if type(level) ~= "number" or level < 2 then
		level = 60
	end
	return level
end

-- XP to go from this level to the next.
local function XPToNext(level)
	return ns.db.learned[level] or XP_TO_NEXT[level] or XP_TO_NEXT[#XP_TO_NEXT]
end

-- Total XP earned by the moment you reach this level.
local function XPAtLevel(level)
	local total = 0
	for each = 1, level - 1 do
		total = total + XPToNext(each)
	end
	return total
end

-- The level range a view covers at this level, as { from, to }.
local function Range(view, level, maxLevel)
	if view == "tens" then
		local from = math.floor(level / 10) * 10
		if from < 1 then
			from = 1
		end
		local to = math.min(math.floor(level / 10) * 10 + 10, maxLevel)
		return from, to
	elseif view == "journey" then
		return 1, maxLevel
	end
	return level, level + 1
end

-- Everything the bar and tooltip need for one view:
-- { view, level, maxLevel, isMax, from, to, value, max, rested, quest, questCount, current, currentMax }
-- value and max are XP within the view's range; rested is the rested XP (0 if none); quest is the XP from
-- quests ready to turn in (questCount of them).
function ns:GetProgress(view, levelOverride)
	local level = levelOverride or UnitLevel("player")
	local maxLevel = MaxLevel()
	local current, currentMax = UnitXP("player") or 0, UnitXPMax("player") or 0
	if levelOverride and levelOverride ~= UnitLevel("player") then
		current = 0
	end
	-- Remember the game's figure for this level, so other views use the real one.
	if currentMax > 0 and not levelOverride then
		self.db.learned[level] = currentMax
	end
	local rested = GetXPExhaustion and GetXPExhaustion() or 0

	local info = {
		view = view, level = level, maxLevel = maxLevel, rested = rested or 0,
		quest = self.questXP or 0, questCount = self.questCount or 0,
		current = current, currentMax = currentMax > 0 and currentMax or XPToNext(level),
	}
	if level >= maxLevel then
		info.isMax = true
		info.from, info.to = maxLevel, maxLevel
		info.value, info.max = 1, 1
		info.rested = 0
		info.quest = 0
		return info
	end

	local from, to = Range(view, level, maxLevel)
	info.from, info.to = from, to
	if view == "level" then
		info.max = info.currentMax
		info.value = current
	else
		local start = XPAtLevel(from)
		info.max = XPAtLevel(to) - start
		info.value = XPAtLevel(level) - start + current
	end
	info.value = math.max(0, math.min(info.value, info.max))
	return info
end

-- Completed quests ------------------------------------------------------------------------------------

-- The XP a quest in the log gives. GetQuestLogRewardXP isn't in Blizzard's API documentation, so it is
-- used only if the client has it: by quest ID, or for the selected quest as older clients do.
local function QuestRewardXP(questID, logIndex)
	if type(GetQuestLogRewardXP) ~= "function" then
		return 0
	end
	local ok, xp = pcall(GetQuestLogRewardXP, questID)
	if ok and type(xp) == "number" and xp > 0 then
		return xp
	end
	if logIndex and SelectQuestLogEntry and GetQuestLogSelection then
		local selected = GetQuestLogSelection()
		SelectQuestLogEntry(logIndex)
		ok, xp = pcall(GetQuestLogRewardXP)
		SelectQuestLogEntry(selected or 0)
		if ok and type(xp) == "number" and xp > 0 then
			return xp
		end
	end
	return 0
end

local function IsReadyToTurnIn(questID)
	local ready = C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(questID)
	if ready == nil and C_QuestLog.IsComplete then
		ready = C_QuestLog.IsComplete(questID)
	end
	return ready and true or false
end

-- Adds up the XP from every quest in the log that is ready to turn in. Kept in ns.questXP / ns.questCount.
function ns:UpdateQuestXP()
	local total, count = 0, 0
	if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
		for index = 1, C_QuestLog.GetNumQuestLogEntries() do
			local info = C_QuestLog.GetInfo(index)
			if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0
				and IsReadyToTurnIn(info.questID) then
				local xp = QuestRewardXP(info.questID, index)
				if xp > 0 then
					total, count = total + xp, count + 1
				end
			end
		end
	end
	self.questXP, self.questCount = total, count
end

-- Where levels 10, 20, 30 and so on fall along the whole journey, as fractions of the XP from 1 to the cap.
function ns:GetJourneyMarks()
	local maxLevel = MaxLevel()
	local total = XPAtLevel(maxLevel)
	local marks = {}
	if total <= 0 then
		return marks
	end
	for level = 10, maxLevel - 1, 10 do
		marks[#marks + 1] = XPAtLevel(level) / total
	end
	return marks
end

function ns.FormatNumber(number)
	number = math.floor(number + 0.5)
	if BreakUpLargeNumbers then
		return BreakUpLargeNumbers(number)
	end
	return tostring(number)
end

function ns.FormatPercent(value, max)
	if max <= 0 then
		return "0%"
	end
	return string.format("%.1f%%", value / max * 100)
end

-- 19.9K, 1.15M: three significant figures at most.
function ns.FormatShortNumber(number)
	number = math.floor(number + 0.5)
	local value, suffix
	if number >= 1000000 then
		value, suffix = number / 1000000, "M"
	elseif number >= 1000 then
		value, suffix = number / 1000, "K"
	else
		return tostring(number)
	end
	local text
	if value >= 100 then
		text = string.format("%d", math.floor(value))
	elseif value >= 10 then
		text = string.format("%.1f", math.floor(value * 10) / 10)
	else
		text = string.format("%.2f", math.floor(value * 100) / 100)
	end
	text = text:gsub("(%..-)0+$", "%1"):gsub("%.$", "")
	return text .. suffix
end
