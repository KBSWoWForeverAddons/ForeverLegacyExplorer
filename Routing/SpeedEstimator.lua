-- Forever Legacy Explorer: Ground speed detection and zone ETA estimator.
local _, FLE = ...

local Speed = {}
FLE.Speed = Speed

local BASE_RUN_SPEED = 7.0 -- yards/s unmounted base run speed in Classic
local seenMountSpeed = 0

local function IsSpellKnownFast(spellID)
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID)
		if ok and known then return true end
	end
	if IsPlayerSpell then
		local ok, known = pcall(IsPlayerSpell, spellID)
		if ok and known then return true end
	end
	if IsSpellKnown then
		local ok, known = pcall(IsSpellKnown, spellID)
		if ok and known then return true end
	end
	return false
end

local function GetRidingSkillRank()
	if not (GetNumSkillLines and GetSkillLineInfo) then return 0 end
	local okN, num = pcall(GetNumSkillLines)
	if not okN or type(num) ~= "number" then return 0 end
	for i = 1, num do
		local ok, name, isHeader, _, rank = pcall(GetSkillLineInfo, i)
		if ok and not isHeader and type(name) == "string" and name:lower():find("riding", 1, true) then
			return tonumber(rank) or 0
		end
	end
	return 0
end

local function GetTalentRankByName(pattern)
	if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return 0 end
	local okT, numTabs = pcall(GetNumTalentTabs)
	if not okT or type(numTabs) ~= "number" then return 0 end
	local pat = pattern:lower()
	for tab = 1, numTabs do
		local okN, numTalents = pcall(GetNumTalents, tab)
		if okN and type(numTalents) == "number" then
			for i = 1, numTalents do
				local ok, name, _, _, _, rank = pcall(GetTalentInfo, tab, i)
				if ok and type(name) == "string" and name:lower():find(pat, 1, true) then
					return tonumber(rank) or 0
				end
			end
		end
	end
	return 0
end

local function SafeNumber(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return 0 end
	return tonumber(v) or 0
end

local function SampleMountedSpeed()
	if FLE.SafeCall(UnitOnTaxi, "player") then return end
	if IsMounted and GetUnitSpeed then
		local okM, mounted = pcall(IsMounted)
		if okM and mounted and not (issecretvalue and issecretvalue(mounted)) then
			local okS, cur, run = pcall(GetUnitSpeed, "player")
			if okS then
				local r = SafeNumber(run)
				local spd = (r > 0) and r or SafeNumber(cur)
				if spd > seenMountSpeed and spd <= 16.5 then
					seenMountSpeed = spd
				end
			end
		end
	end
end

-- Returns best available outdoor ground speed (yards/s) and a human-readable label.
function Speed.PlayerGroundSpeed()
	SampleMountedSpeed()
	local ridingRank = GetRidingSkillRank()

	-- 1. 100% Epic Mount (14.0 yd/s)
	if seenMountSpeed >= 13.5
		or ridingRank >= 150
		or IsSpellKnownFast(33391) -- Journeyman Riding (100%)
		or IsSpellKnownFast(34090) -- Expert Riding
		or IsSpellKnownFast(34091) -- Artisan Riding
		or IsSpellKnownFast(90265) -- Master Riding
		or IsSpellKnownFast(23214) -- Paladin: Charger
		or IsSpellKnownFast(23161) -- Warlock: Dreadsteed
	then
		return BASE_RUN_SPEED * 2.0, "100% Mount"
	end

	-- 2. 60% Mount (11.2 yd/s)
	if seenMountSpeed >= 10.5
		or ridingRank >= 75
		or IsSpellKnownFast(33388) -- Apprentice Riding (60%)
		or IsSpellKnownFast(13819) -- Paladin: Warhorse
		or IsSpellKnownFast(5784)  -- Warlock: Felsteed
	then
		return BASE_RUN_SPEED * 1.6, "60% Mount"
	end

	-- 3. Druid Travel Form / Shaman Ghost Wolf (+40% = 9.8 yd/s)
	if IsSpellKnownFast(783) then
		return BASE_RUN_SPEED * 1.4, "Travel Form"
	end
	if IsSpellKnownFast(2645) then
		return BASE_RUN_SPEED * 1.4, "Ghost Wolf"
	end

	-- 4. Hunter Aspect of the Cheetah / Pack (+30%..+36%)
	local hasPack = IsSpellKnownFast(13159)
	local hasCheetah = hasPack or IsSpellKnownFast(5118)
	if hasCheetah then
		local pfRank = 0
		if IsSpellKnownFast(19560) then
			pfRank = 2
		elseif IsSpellKnownFast(19559) then
			pfRank = 1
		else
			pfRank = math.max(GetTalentRankByName("pathfinding"), GetTalentRankByName("improved aspect of the cheetah"))
		end
		local bonus = 0.30 + math.min(2, pfRank) * 0.03
		return BASE_RUN_SPEED * (1 + bonus), hasPack and "Aspect of the Pack" or "Aspect of the Cheetah"
	end

	-- 5. Druid Cat Form (768) + Feral Swiftness (+15%/+30%)
	if IsSpellKnownFast(768) then
		local fsRank = 0
		if IsSpellKnownFast(24866) then
			fsRank = 2
		elseif IsSpellKnownFast(17002) then
			fsRank = 1
		else
			fsRank = GetTalentRankByName("feral swiftness")
		end
		if fsRank >= 2 then
			return BASE_RUN_SPEED * 1.30, "Cat Form (30%)"
		elseif fsRank == 1 then
			return BASE_RUN_SPEED * 1.15, "Cat Form (15%)"
		end
	end

	-- 6. Paladin Pursuit of Justice (+4%/+8%)
	local pojRank = GetTalentRankByName("pursuit of justice")
	if pojRank >= 2 then
		return BASE_RUN_SPEED * 1.08, "On foot (+8%)"
	elseif pojRank == 1 then
		return BASE_RUN_SPEED * 1.04, "On foot (+4%)"
	end

	return BASE_RUN_SPEED, "On foot"
end

function Speed.EstimateSeconds(totalYards, speedYds)
	local spd = speedYds
	if not spd or spd <= 0 then
		spd = Speed.PlayerGroundSpeed()
	end
	if not totalYards or totalYards <= 0 then return 0 end
	-- 1.15 terrain factor for gentle curves and road turns
	return math.floor((totalYards * 1.15) / spd + 0.5)
end

function Speed.FormatTime(seconds)
	seconds = math.max(0, math.floor((seconds or 0) + 0.5))
	if seconds < 60 then
		return string.format("%ds", seconds)
	end
	local mins = math.floor(seconds / 60)
	local secs = seconds % 60
	if mins >= 60 then
		local hrs = math.floor(mins / 60)
		mins = mins % 60
		return string.format("%dh %dm", hrs, mins)
	end
	if secs == 0 then
		return string.format("%dm", mins)
	end
	return string.format("%dm %ds", mins, secs)
end
