-- Forever Legacy Explorer: Live Legacy Challenge / Achievement & map exploration sync.
local _, FLE = ...

local Sync = {}
FLE.Sync = Sync

local zoneAchID = {}
local achIndexBuilt = false

local function NormalizeName(s)
	if type(s) ~= "string" then return "" end
	s = s:lower():gsub("[^%w%s]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$") or ""
	s = s:gsub("^the%s+", "")
	return s
end

local function BuildAchievementIndex()
	if achIndexBuilt then return end
	if not (GetCategoryList and GetCategoryNumAchievements and GetAchievementInfo and FLE.Data) then
		return
	end
	local okCat, cats = pcall(GetCategoryList)
	if not okCat or type(cats) ~= "table" or #cats == 0 then
		return
	end

	-- Map normalized "explore <zone>" names to zone mapIDs
	local byExploreName = {}
	for mapID, zone in pairs(FLE.Data.ZonesByMap or {}) do
		local norm = NormalizeName(zone.name)
		if norm ~= "" then
			byExploreName["explore " .. norm] = mapID
			byExploreName[norm] = mapID
		end
	end

	local scannedAny = false
	for _, catID in ipairs(cats) do
		local okNum, num = pcall(GetCategoryNumAchievements, catID)
		if okNum and type(num) == "number" and num > 0 then
			scannedAny = true
			for i = 1, num do
				local okInfo, achID, name = pcall(GetAchievementInfo, catID, i)
				if okInfo and achID and type(name) == "string" then
					local normAch = NormalizeName(name)
					local matchedMap = byExploreName[normAch]
					if not matchedMap and normAch:sub(1, 8) == "explore " then
						matchedMap = byExploreName[normAch:sub(9)]
					end
					if matchedMap and not zoneAchID[matchedMap] then
						zoneAchID[matchedMap] = achID
					end
				end
			end
		end
	end

	if scannedAny then
		achIndexBuilt = true
	end
end

local function MatchAreaByName(zone, critName)
	local target = NormalizeName(critName)
	if target == "" then return nil end
	for _, area in ipairs(zone.areas or {}) do
		local ids = area.areaIDs or { area.areaID }
		for _, aid in ipairs(ids) do
			local aname = FLE.Data.GetAreaName(aid)
			if NormalizeName(aname) == target then
				return area
			end
		end
	end
	return nil
end

local function ReadExploredKeysFromAPI(mapID)
	if not (C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then
		return nil
	end
	local ok, textures = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
	if not ok then return nil end
	if issecretvalue and issecretvalue(textures) then return nil end
	if textures == nil then
		if C_Map and C_Map.GetMapArtID then
			local artOK, artID = pcall(C_Map.GetMapArtID, mapID)
			if not artOK or not artID or artID == 0 then
				return nil
			end
		end
		return {}
	end
	if type(textures) ~= "table" then return nil end

	local keys = {}
	for i = 1, #textures do
		local t = textures[i]
		if type(t) == "table" and t.textureWidth and t.textureHeight and t.offsetX and t.offsetY then
			local key = string.format("%d:%d:%d:%d", t.textureWidth, t.textureHeight, t.offsetX, t.offsetY)
			keys[key] = true
		end
	end
	return keys
end

function Sync.ScanZone(mapID)
	if not mapID then return nil end
	local keys = ReadExploredKeysFromAPI(mapID)
	if not keys then return nil end
	if FLE.charDB then
		FLE.charDB.discoveredCache = FLE.charDB.discoveredCache or {}
		local cache = FLE.charDB.discoveredCache[mapID]
		if type(cache) ~= "table" then
			cache = {}
			FLE.charDB.discoveredCache[mapID] = cache
		end
		for k in pairs(keys) do
			cache[k] = true
		end
	end
	return keys
end

function Sync.ScanCurrentZone()
	if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
	local mapID = FLE.SafeCall(C_Map.GetBestMapForUnit, "player")
	if not mapID then return nil end
	if C_Map.GetMapInfo then
		local zoneType = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
		local info = FLE.SafeCall(C_Map.GetMapInfo, mapID)
		while info and info.mapType and info.mapType > zoneType and info.parentMapID and info.parentMapID > 0 do
			mapID = info.parentMapID
			info = FLE.SafeCall(C_Map.GetMapInfo, mapID)
		end
	end
	return Sync.ScanZone(mapID)
end

function Sync.IsCriterionDone(achID, critIndex)
	if not (achID and critIndex and GetAchievementInfo and GetAchievementCriteriaInfo) then
		return false
	end
	local okA, _, _, _, achDone = pcall(GetAchievementInfo, achID)
	if okA and achDone then return true end
	local okC, _, _, completed = pcall(GetAchievementCriteriaInfo, achID, critIndex)
	return okC and completed == true
end

function Sync.GetZoneStatus(mapID)
	local zone = FLE.Data and FLE.Data.GetZone(mapID)
	if not zone then return nil end

	BuildAchievementIndex()
	local achID = zoneAchID[mapID]
	if achID and GetAchievementInfo and GetAchievementNumCriteria and GetAchievementCriteriaInfo then
		local okN, numCrit = pcall(GetAchievementNumCriteria, achID)
		if okN and type(numCrit) == "number" and numCrit > 0 then
			local okA, _, _, _, achDone = pcall(GetAchievementInfo, achID)
			if okA and achDone then
				return {
					mapID = mapID,
					achID = achID,
					discovered = numCrit,
					total = numCrit,
					remaining = {},
					exploredMap = {},
				}
			end

			local remaining = {}
			local discovered = 0
			for i = 1, numCrit do
				local okC, critName, _, completed = pcall(GetAchievementCriteriaInfo, achID, i)
				if okC and type(critName) == "string" and critName ~= "" then
					if completed then
						discovered = discovered + 1
					else
						local matchedArea = MatchAreaByName(zone, critName)
						local ax, ay = 50, 50
						if matchedArea then
							ax, ay = FLE.Data.GetAreaMapCoords(mapID, matchedArea)
						end
						remaining[#remaining + 1] = {
							key = matchedArea and matchedArea.key or nil,
							areaID = matchedArea and matchedArea.areaID or nil,
							areaIDs = matchedArea and matchedArea.areaIDs or nil,
							achID = achID,
							critIndex = i,
							name = critName,
							x = ax,
							y = ay,
						}
					end
				end
			end

			table.sort(remaining, function(a, b)
				return (a.name or "") < (b.name or "")
			end)

			return {
				mapID = mapID,
				achID = achID,
				discovered = discovered,
				total = numCrit,
				remaining = remaining,
				exploredMap = {},
			}
		end
	end

	-- Fallback to map exploration fog overlays when no matching achievement exists
	local liveKeys = Sync.ScanZone(mapID)
	local cachedKeys = FLE.charDB and FLE.charDB.discoveredCache and FLE.charDB.discoveredCache[mapID]

	local exploredMap = {}
	if liveKeys then
		for k in pairs(liveKeys) do exploredMap[k] = true end
	end
	if cachedKeys then
		for k in pairs(cachedKeys) do exploredMap[k] = true end
	end

	local remaining = {}
	local discovered = 0
	for _, area in ipairs(zone.areas) do
		local name = FLE.Data.GetAreaName(area.areaID)
		if exploredMap[area.key] then
			discovered = discovered + 1
		else
			local ax, ay = FLE.Data.GetAreaMapCoords(mapID, area)
			remaining[#remaining + 1] = {
				key = area.key,
				areaID = area.areaID,
				areaIDs = area.areaIDs,
				name = name,
				x = ax,
				y = ay,
			}
		end
	end

	table.sort(remaining, function(a, b)
		return (a.name or "") < (b.name or "")
	end)

	return {
		mapID = mapID,
		discovered = discovered,
		total = #zone.areas,
		remaining = remaining,
		exploredMap = exploredMap,
	}
end

function Sync.IsAreaDiscovered(mapID, areaKey, achID, critIndex)
	if achID and critIndex then
		return Sync.IsCriterionDone(achID, critIndex)
	end
	if not (mapID and areaKey) then return false end
	local status = Sync.GetZoneStatus(mapID)
	return status ~= nil and status.exploredMap[areaKey] == true
end
