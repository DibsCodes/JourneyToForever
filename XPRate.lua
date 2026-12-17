-- XP per hour, for this session and for this level.
--
-- Session: every XP gain since logging in (kept over a /reload; a new login starts a new session), over the
-- time since then. Level: your XP on this level over your time on this level, from the game's time played
-- (TimePlayed.lua), so it covers the whole level, even from before today.
local _, ns = ...

-- The last XP reading, to work out each gain.
local lastXP, lastMax, lastLevel

local function Snapshot()
	lastXP, lastMax, lastLevel = UnitXP("player") or 0, UnitXPMax("player") or 0, UnitLevel("player")
end

local function StartSession()
	ns.charDB.session = { start = GetTime(), xp = 0 }
end

-- Adds the XP gained since the last reading to the session.
local function CountGain()
	local session = ns.charDB.session
	if not (session and lastXP) then
		Snapshot()
		return
	end
	local xp, level = UnitXP("player") or 0, UnitLevel("player")
	local gained
	if level > lastLevel or xp < lastXP then
		-- A level-up: the rest of the old level plus the XP on the new one. UnitLevel can lag behind the XP
		-- reset, so count the level now and don't count it again when UnitLevel catches up.
		gained = math.max(0, lastMax - lastXP) + xp
		lastLevel = math.max(level, lastLevel + 1)
	else
		gained = xp - lastXP
		lastLevel = level
	end
	session.xp = session.xp + gained
	lastXP, lastMax = xp, UnitXPMax("player") or 0
end

-- { sessionXP, sessionTime, sessionRate, levelRate } (rates in XP an hour, nil when there's nothing to go on).
function ns:GetXPRates()
	local rates = {}
	local session = self.charDB.session
	if session then
		rates.sessionXP = session.xp
		rates.sessionTime = math.max(0, GetTime() - session.start)
		if session.xp > 0 and rates.sessionTime >= 60 then
			rates.sessionRate = session.xp / rates.sessionTime * 3600
		end
	end
	local levelTime = self:GetLevelTime()
	local xp = UnitXP("player") or 0
	if levelTime and levelTime >= 60 and xp > 0 then
		rates.levelRate = xp / levelTime * 3600
	end
	return rates
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_XP_UPDATE")
events:SetScript("OnEvent", function(_, event, isInitialLogin)
	if not ns.charDB then
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		-- GetTime keeps running over a /reload, so a saved session carries on; a fresh login starts again.
		if isInitialLogin or not ns.charDB.session or GetTime() < ns.charDB.session.start then
			StartSession()
			Snapshot()
		elseif not lastXP then
			Snapshot()
		end
	else
		CountGain()
	end
end)
