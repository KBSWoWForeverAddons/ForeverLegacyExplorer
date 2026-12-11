-- Forever Legacy Explorer: Zone route planner and world geometry.
local _, FLE = ...

local Router = {}
FLE.Router = Router

local FALLBACK_YARDS_PER_UNIT = 32 -- approximate fallback when world projection is unavailable

local function GetHBD()
	return LibStub and LibStub("HereBeDragons-2.0", true) or nil
end

function Router.ZoneOf(mapID)
	if not mapID or not C_Map or not C_Map.GetMapInfo then return mapID end
	local zoneType = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
	local info = FLE.SafeCall(C_Map.GetMapInfo, mapID)
	while info and info.mapType and info.mapType > zoneType and info.parentMapID and info.parentMapID > 0 do
		mapID = info.parentMapID
		info = FLE.SafeCall(C_Map.GetMapInfo, mapID)
	end
	return mapID
end

function Router.Point(mapID, x, y)
	if not (mapID and x and y) then return nil end
	local hbd = GetHBD()
	if hbd then
		local wx, wy, inst = hbd:GetWorldCoordinatesFromZone(x / 100, y / 100, mapID)
		if wx and wy and inst then
			return { map = mapID, x = x, y = y, inst = inst, wx = wx, wy = wy }
		end
	end
	if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
		local ok, inst, vec = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x / 100, y / 100))
		if ok and inst and vec then
			local a, b = vec:GetXY()
			if hbd then a, b = b, a end
			return { map = mapID, x = x, y = y, inst = inst, wx = a, wy = b }
		end
	end
	return nil
end

function Router.PlayerPoint()
	if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
	local m = FLE.SafeCall(C_Map.GetBestMapForUnit, "player")
	if not m then return nil end
	local z = Router.ZoneOf(m)
	local pos = FLE.SafeCall(C_Map.GetPlayerMapPosition, z, "player") or FLE.SafeCall(C_Map.GetPlayerMapPosition, m, "player")
	if not pos then return nil end
	local x, y = pos:GetXY()
	if not (x and y) then return nil end
	local pt = Router.Point(z, x * 100, y * 100)
	if pt then return pt end
	return { map = z, x = x * 100, y = y * 100 }
end

function Router.VectorFromPlayer(mapID, x, y)
	local hbd = GetHBD()
	if hbd then
		local tx, ty, ti = hbd:GetWorldCoordinatesFromZone(x / 100, y / 100, mapID)
		local px, py, pi = hbd:GetPlayerWorldPosition()
		if not (tx and px) then return nil, "nopos" end
		if ti ~= pi then return nil, "continent" end
		local angle, dist = hbd:GetWorldVector(pi, px, py, tx, ty)
		return dist, angle
	end
	local p = Router.PlayerPoint()
	local t = Router.Point(mapID, x, y)
	if not (p and t) then return nil, "nopos" end
	if p.inst and t.inst and p.inst ~= t.inst then return nil, "continent" end
	if not (p.wx and t.wx) then
		if p.map ~= t.map then return nil, "nopos" end
		local dx = (t.x - p.x) * FALLBACK_YARDS_PER_UNIT
		local dy = (t.y - p.y) * FALLBACK_YARDS_PER_UNIT
		return math.sqrt(dx * dx + dy * dy), math.atan2(-dx, dy)
	end
	local dx, dy = t.wx - p.wx, t.wy - p.wy
	local o = Router.Point(p.map, 50, 50)
	local e = Router.Point(p.map, 60, 50)
	local s = Router.Point(p.map, 50, 60)
	if not (o and e and s) then return math.sqrt(dx * dx + dy * dy), 0 end
	local exv, eyv = e.wx - o.wx, e.wy - o.wy
	local sxv, syv = s.wx - o.wx, s.wy - o.wy
	local east = (dx * exv + dy * eyv) / math.sqrt(exv * exv + eyv * eyv)
	local south = (dx * sxv + dy * syv) / math.sqrt(sxv * sxv + syv * syv)
	return math.sqrt(dx * dx + dy * dy), math.atan2(-east, -south)
end

local function MapDist(ax, ay, bx, by)
	local dx, dy = bx - ax, by - ay
	return math.sqrt(dx * dx + dy * dy)
end

function Router.DistanceYards(mapID, ax, ay, bx, by)
	local pa = Router.Point(mapID, ax, ay)
	local pb = Router.Point(mapID, bx, by)
	if pa and pb and pa.wx and pb.wx and pa.inst == pb.inst then
		local dx, dy = pb.wx - pa.wx, pb.wy - pa.wy
		return math.sqrt(dx * dx + dy * dy)
	end
	return MapDist(ax, ay, bx, by) * FALLBACK_YARDS_PER_UNIT
end

-- Closest interior ADT boundary point to (fromX, fromY), falling back to centroid (area.x, area.y).
-- Areas with mandatory AreaApproaches keep their authored target point.
local function NearestEntryPoint(fromX, fromY, mapID, area)
	local approach = FLE.Data and FLE.Data.AreaApproaches and area.areaID and FLE.Data.AreaApproaches[area.areaID]
	if approach and #approach > 0 then
		return area.x, area.y
	end
	local pts = FLE.Data and FLE.Data.GetAreaBoundaryPoints and FLE.Data.GetAreaBoundaryPoints(mapID, area)
	if not (pts and #pts > 0) then
		return area.x, area.y
	end
	local bestX, bestY, bestD2 = area.x, area.y, math.huge
	for i = 1, #pts do
		local pt = pts[i]
		local dx, dy = pt.x - fromX, pt.y - fromY
		local d2 = dx * dx + dy * dy
		if d2 < bestD2 then
			bestD2 = d2
			bestX, bestY = pt.x, pt.y
		end
	end
	return bestX, bestY
end

-- Travel distance from (fromX, fromY) to area, respecting mandatory AreaApproaches detours
-- and using the nearest interior ADT boundary cell when available. Returns distance, entryX, entryY.
local function AreaLegDist(fromX, fromY, mapID, area)
	local approach = FLE.Data and FLE.Data.AreaApproaches and area.areaID and FLE.Data.AreaApproaches[area.areaID]
	if not (approach and #approach > 0) then
		local ex, ey = NearestEntryPoint(fromX, fromY, mapID, area)
		return MapDist(fromX, fromY, ex, ey), ex, ey
	end
	local startIdx = 1
	local bestD = math.huge
	for idx, wp in ipairs(approach) do
		local d = MapDist(fromX, fromY, wp.x, wp.y)
		if d < bestD then
			bestD = d
			startIdx = idx
		end
	end
	local sum = 0
	local cx, cy = fromX, fromY
	for idx = startIdx, #approach do
		local wp = approach[idx]
		sum = sum + MapDist(cx, cy, wp.x, wp.y)
		cx, cy = wp.x, wp.y
	end
	return sum + MapDist(cx, cy, area.x, area.y), area.x, area.y
end

-- Nearest-neighbor + 2-opt TSP ordering of remaining discovery areas (optionally anchored to an exit point).
-- Uses nearest-edge entry points when AreaBounds data is available (TSPN).
local function SolveAreaOrder(startX, startY, remaining, endX, endY, mapID)
	local n = #remaining
	if n == 0 then return {} end
	if n == 1 then return { remaining[1] } end

	local used = {}
	local order = {}
	local curX, curY = startX, startY
	for _ = 1, n do
		local bestIdx, bestDist, bestEX, bestEY = nil, math.huge, curX, curY
		for i = 1, n do
			if not used[i] then
				local d, ex, ey = AreaLegDist(curX, curY, mapID, remaining[i])
				if d < bestDist then
					bestDist = d
					bestIdx = i
					bestEX, bestEY = ex, ey
				end
			end
		end
		used[bestIdx] = true
		order[#order + 1] = remaining[bestIdx]
		curX, curY = bestEX, bestEY
	end

	-- 2-opt + single-node relocation refinement (fixing startX, startY and optional exit endX, endY)
	local function PathCost(ord)
		local sum = 0
		local cx, cy = startX, startY
		for i = 1, #ord do
			local d, ex, ey = AreaLegDist(cx, cy, mapID, ord[i])
			sum = sum + d
			cx, cy = ex, ey
		end
		if endX and endY then
			sum = sum + MapDist(cx, cy, endX, endY)
		end
		return sum
	end

	local improved = true
	local bestCost = PathCost(order)
	local guard = 0
	while improved and guard < 60 do
		improved = false
		guard = guard + 1
		for i = 1, n - 1 do
			for j = i + 1, n do
				-- Reverse segment i..j
				local l, r = i, j
				while l < r do
					order[l], order[r] = order[r], order[l]
					l = l + 1
					r = r - 1
				end
				local newCost = PathCost(order)
				if newCost + 0.05 < bestCost then
					bestCost = newCost
					improved = true
				else
					-- Revert
					l, r = i, j
					while l < r do
						order[l], order[r] = order[r], order[l]
						l = l + 1
						r = r - 1
					end
				end
			end
		end
		for i = 1, n do
			for j = 1, n do
				if i ~= j then
					local item = table.remove(order, i)
					table.insert(order, j, item)
					local newCost = PathCost(order)
					if newCost + 0.05 < bestCost then
						bestCost = newCost
						improved = true
					else
						table.remove(order, j)
						table.insert(order, i, item)
					end
				end
			end
		end
	end

	return order
end

-- Finds the best border exit in mapID leading to an incomplete neighboring zone.
local function FindPreferredExit(mapID, startX, startY)
	if not (FLE.Data and FLE.Data.ZoneConnections and FLE.Sync) then return nil, nil end
	local playerLevel = FLE.SafeCall(UnitLevel, "player") or 60
	local bestX, bestY, bestScore = nil, nil, math.huge

	for _, edge in ipairs(FLE.Data.ZoneConnections) do
		local exitX, exitY, nMap
		if edge[1] == mapID then
			exitX, exitY, nMap = edge[2], edge[3], edge[4]
		elseif edge[4] == mapID then
			exitX, exitY, nMap = edge[5], edge[6], edge[1]
		end
		if exitX and nMap then
			local nz = FLE.Data.GetZone(nMap)
			local st = nz and FLE.Sync.GetZoneStatus(nMap)
			if nz and st and #st.remaining > 0 then
				local fromStart = MapDist(startX, startY, exitX, exitY)
				local sameGatePenalty = (fromStart < 10) and 50 or 0
				local lvlPenalty = (playerLevel < (nz.minLevel or 1) - 3) and 100 or 0
				local score = sameGatePenalty + lvlPenalty - fromStart * 0.01
				if score < bestScore then
					bestScore = score
					bestX, bestY = exitX, exitY
				end
			end
		end
	end

	return bestX, bestY
end

function Router.ResolveStart(zone, startId)
	if startId == "current" then
		local p = Router.PlayerPoint()
		if p and p.map == zone.mapID then
			return p.x, p.y, "Current Position"
		end
	end
	for _, s in ipairs(zone.starts or {}) do
		if s.id == startId then
			return s.x, s.y, s.label
		end
	end
	local first = zone.starts and zone.starts[1]
	if first then
		return first.x, first.y, first.label
	end
	return 50, 50, "Zone Center"
end

function Router.BuildRoute(mapID, startId)
	local zone = FLE.Data and FLE.Data.GetZone(mapID)
	local status = FLE.Sync and FLE.Sync.GetZoneStatus(mapID)
	if not (zone and status) then return nil end

	local startX, startY, startLabel = Router.ResolveStart(zone, startId)

	local steps = {}
	local travelSecs = 0
	local pt = Router.PlayerPoint()
	if #status.remaining > 0 and pt and pt.map and pt.map ~= mapID and FLE.Travel and FLE.Travel.ShortestPath then
		local tx, ty = startX, startY
		if startId == "current" then
			local sx, sy = 0, 0
			for _, a in ipairs(status.remaining) do
				sx = sx + a.x
				sy = sy + a.y
			end
			tx = sx / #status.remaining
			ty = sy / #status.remaining
		end
		local targetPt = Router.Point(mapID, tx, ty)
		if targetPt then
			local tSecs, travelSteps = FLE.Travel.ShortestPath(pt, targetPt)
			if travelSteps and #travelSteps > 0 then
				for _, ts in ipairs(travelSteps) do
					steps[#steps + 1] = ts
				end
				travelSecs = tSecs or 0
				local last = travelSteps[#travelSteps]
				if startId == "current" and last.destMap == mapID and last.destX and last.destY then
					startX, startY = last.destX, last.destY
				end
			end
		end
	end

	local origStartX, origStartY = startX, startY
	local remaining = status.remaining
	-- If starting in Rut'theran Village (Teldrassil y > 84), explore any local Rut'theran area first,
	-- then route through the instantaneous Rut'theran -> Darnassus portal -> Darnassus East Gate.
	if mapID == 1438 and #remaining > 0 and startY > 84 and (not pt or pt.map == 1438) then
		local lowerAreas, upperAreas = {}, {}
		for _, a in ipairs(remaining) do
			if a.y > 84 then
				lowerAreas[#lowerAreas + 1] = a
			else
				upperAreas[#upperAreas + 1] = a
			end
		end
		local px, py = startX, startY
		for _, a in ipairs(lowerAreas) do
			steps[#steps + 1] = {
				kind = "discover",
				map = mapID,
				x = a.x,
				y = a.y,
				areaKey = a.key,
				areaID = a.areaID,
				achID = a.achID,
				critIndex = a.critIndex,
				label = a.name,
				text = "Explore " .. a.name,
			}
			px, py = a.x, a.y
		end
		if #upperAreas > 0 and FLE.Travel and FLE.Travel.ShortestPath then
			local pFrom = Router.Point(1438, px, py)
			local pTo = Router.Point(1438, 36.2, 54.4)
			if pFrom and pTo then
				local tSecs, travelSteps = FLE.Travel.ShortestPath(pFrom, pTo)
				if travelSteps and #travelSteps > 0 then
					for _, ts in ipairs(travelSteps) do
						steps[#steps + 1] = ts
					end
					travelSecs = travelSecs + (tSecs or 0)
					startX, startY = 36.2, 54.4
				end
			end
		end
		remaining = upperAreas
	end

	local exitX, exitY = FindPreferredExit(mapID, startX, startY)
	local order = SolveAreaOrder(startX, startY, remaining, exitX, exitY, mapID)

	local curX, curY = startX, startY

	for _, area in ipairs(order) do
		local approach = FLE.Data.AreaApproaches and area.areaID and FLE.Data.AreaApproaches[area.areaID]

		if approach and #approach > 0 then
			local startIdx = 1
			local bestD = math.huge
			for idx, wp in ipairs(approach) do
				local d = MapDist(curX, curY, wp.x, wp.y)
				if d < bestD then
					bestD = d
					startIdx = idx
				end
			end
			for idx = startIdx, #approach do
				local wp = approach[idx]
				if MapDist(curX, curY, wp.x, wp.y) >= 3.5 then
					steps[#steps + 1] = {
						kind = "road",
						map = mapID,
						x = wp.x,
						y = wp.y,
						label = wp.label,
						text = wp.text or ("Follow road to " .. wp.label),
					}
					curX, curY = wp.x, wp.y
				end
			end
		end

		local text = "Explore " .. area.name
		local warning = FLE.Data.AreaWarnings and area.areaID and FLE.Data.AreaWarnings[area.areaID]
		if not warning and FLE.Data.AreaWarnings and area.areaIDs then
			for _, aid in ipairs(area.areaIDs) do
				if FLE.Data.AreaWarnings[aid] then
					warning = FLE.Data.AreaWarnings[aid]
					break
				end
			end
		end
		if type(warning) == "table" then
			local faction = FLE.SafeCall(UnitFactionGroup, "player")
			if warning.faction == nil or warning.faction == faction then
				warning = warning.text
			else
				warning = nil
			end
		end
		if type(warning) == "string" and warning ~= "" then
			text = text .. "\n|cffff6633" .. warning .. "|r"
		end

		local ex, ey = NearestEntryPoint(curX, curY, mapID, area)
		steps[#steps + 1] = {
			kind = "discover",
			map = mapID,
			x = ex,
			y = ey,
			areaKey = area.key,
			areaID = area.areaID,
			achID = area.achID,
			critIndex = area.critIndex,
			label = area.name,
			text = text,
		}
		curX, curY = ex, ey
	end

	-- Calculate total route yards inside target zone + travel seconds to reach it
	local totalYards = 0
	local px, py = startX, startY
	local sawUpperStart = false
	for _, st in ipairs(steps) do
		if st.secs then
			if st.destMap == mapID and st.destX and st.destY then
				px, py = st.destX, st.destY
				sawUpperStart = true
			end
		elseif st.map == mapID then
			if mapID == 1438 and not sawUpperStart and st.y > 84 then
				totalYards = totalYards + Router.DistanceYards(mapID, origStartX, origStartY, st.x, st.y)
			else
				totalYards = totalYards + Router.DistanceYards(mapID, px, py, st.x, st.y)
				px, py = st.x, st.y
			end
		end
	end

	local speedYds, speedLabel = 7.0, "On foot"
	if FLE.Speed and FLE.Speed.PlayerGroundSpeed then
		speedYds, speedLabel = FLE.Speed.PlayerGroundSpeed()
	end
	local intraSecs = FLE.Speed and FLE.Speed.EstimateSeconds(totalYards, speedYds) or 0
	local estSeconds = intraSecs + travelSecs

	return {
		mapID = mapID,
		zoneName = zone.name,
		continent = zone.continent,
		startId = startId,
		startLabel = startLabel,
		remainingCount = #status.remaining,
		totalCount = status.total,
		totalYards = math.floor(totalYards + 0.5),
		estSeconds = estSeconds,
		speedYds = speedYds,
		speedLabel = speedLabel,
		steps = steps,
	}
end

local function BestStartForPoint(zone, tx, ty)
	local bestId, bestLabel = "start1", nil
	local bestDist = math.huge
	for _, s in ipairs(zone.starts or {}) do
		local d = MapDist(s.x, s.y, tx, ty)
		if d < bestDist then
			bestDist = d
			bestId = s.id
			bestLabel = s.label
		end
	end
	return bestId, bestLabel or "Zone Entrance"
end

-- Suggests the fastest logical incomplete zone using ground speed, flights, ships, roads, hearthstone, and teleports.
function Router.SuggestNextZone(fromMapID)
	local curZone = FLE.Data and FLE.Data.GetZone(fromMapID)
	local pt = Router.PlayerPoint()
	if not pt then
		pt = curZone and Router.Point(fromMapID, 50, 50)
	end
	if not pt then return nil end

	local playerLevel = FLE.SafeCall(UnitLevel, "player") or 60
	local continents = {}
	if curZone and curZone.continent then
		continents[1] = curZone.continent
		continents[2] = (curZone.continent == "EK") and "KAL" or "EK"
	else
		continents = { "EK", "KAL" }
	end

	local function PickBestInContinent(cont)
		local best = nil
		local bestScore = math.huge
		for _, z in ipairs(FLE.Data.GetZones(cont)) do
			if z.mapID ~= pt.map then
				local st = FLE.Sync and FLE.Sync.GetZoneStatus(z.mapID)
				if st and #st.remaining > 0 then
					local sx, sy = 0, 0
					for _, a in ipairs(st.remaining) do
						sx = sx + a.x
						sy = sy + a.y
					end
					local cx = sx / #st.remaining
					local cy = sy / #st.remaining
					local targetPt = Router.Point(z.mapID, cx, cy)
					local secs, tSteps = 900, {}
					if targetPt and FLE.Travel and FLE.Travel.ShortestPath then
						secs, tSteps = FLE.Travel.ShortestPath(pt, targetPt)
					end
					local lvlPenalty = (playerLevel < (z.minLevel or 1) - 3) and 180 or 0
					local score = secs + lvlPenalty
					if score < bestScore then
						bestScore = score
						local startId = "start1"
						local startLabel = (z.starts and z.starts[1] and z.starts[1].label) or "Zone Entrance"
						local viaHint = nil
						if tSteps and #tSteps > 0 then
							local last = tSteps[#tSteps]
							if last.destMap == z.mapID and last.destX and last.destY then
								startId, startLabel = BestStartForPoint(z, last.destX, last.destY)
							end
							local parts = {}
							for _, ts in ipairs(tSteps) do
								if ts.kind == "hearth" or ts.kind == "teleport" or ts.kind == "fly" or ts.kind == "boat" or ts.kind == "zeppelin" then
									parts[#parts + 1] = ts.text
								end
							end
							if #parts > 0 then
								viaHint = table.concat(parts, " -> ")
							else
								viaHint = tSteps[#tSteps].text
							end
						end
						best = {
							mapID = z.mapID,
							zoneName = z.name,
							continent = z.continent,
							remainingCount = #st.remaining,
							totalCount = st.total,
							startId = startId,
							startLabel = startLabel,
							viaHint = viaHint or startLabel,
							travelSecs = secs,
						}
					end
				end
			end
		end
		return best
	end

	for _, cont in ipairs(continents) do
		local hit = PickBestInContinent(cont)
		if hit then return hit end
	end
	return nil
end
