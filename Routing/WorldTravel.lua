-- Forever Legacy Explorer: Dijkstra world travel engine (flights, ships, roads, hearthstone, teleports).
local _, FLE = ...

local Travel = {}
FLE.Travel = Travel

local FLY_SPEED = 20.5               -- effective Classic taxi speed (yards/s)
local FLIGHT_OVERHEAD = 20           -- seconds for mount/takeoff/landing
local CROSSING_COST = 25             -- seconds to cross a zone border
local HEARTH_CONSERVATION_BIAS = 45  -- only suggest Hearth/Astral when saving real time
local HOSTILE_PENALTY = 1200         -- avoid routing through enemy capitals

local graphNodes = nil
local graphByZone = nil
local builtSide = nil
local builtRideSpeed = nil

local HOSTILE_CAPITALS = {
	Alliance = { [1454] = true, [1456] = true, [1458] = true },
	Horde    = { [1453] = true, [1455] = true, [1457] = true },
}

local CAPITAL_FLIGHTS = {
	{ map = 1453, side = "A", x = 71.3, y = 72.2, name = "Stormwind" },
	{ map = 1455, side = "A", x = 55.5, y = 47.8, name = "Ironforge" },
	{ map = 1458, side = "H", x = 63.2, y = 48.6, name = "Undercity" },
	{ map = 1454, side = "H", x = 45.1, y = 63.9, name = "Orgrimmar" },
	{ map = 1456, side = "H", x = 47.0, y = 49.8, name = "Thunder Bluff" },
}

local CAPITAL_CROSSINGS = {
	{ 1453, 67.5, 81.5, 1429, 32.0, 49.5, "Stormwind Gate" },
	{ 1455, 14.5, 86.0, 1426, 53.5, 35.0, "Ironforge Gate" },
	{ 1458, 66.3, 1.5,  1420, 61.8, 66.5, "Undercity Gates" },
	{ 1454, 45.0, 91.0, 1411, 45.5, 11.0, "Orgrimmar Gate" },
	{ 1456, 40.6, 12.1, 1412, 39.8, 29.2, "Thunder Bluff Lift" },
	{ 1457, 86.9, 35.8, 1438, 36.2, 54.4, "Darnassus East Gate" },
}

local PORTALS = {
	{ fromMap = 1438, fx = 55.9, fy = 89.7, toMap = 1457, tx = 30.3, ty = 41.4, secs = 5, label = "Rut'theran Portal", text = "Take portal in Rut'theran Village to Darnassus" },
	{ fromMap = 1457, fx = 30.3, fy = 41.4, toMap = 1438, tx = 55.9, ty = 89.7, secs = 5, label = "Darnassus Portal",  text = "Take portal in Darnassus to Rut'theran Village" },
}

local SHIPS = {
	-- Neutral Boats
	{ kind = "boat", side = "AH", fromMap = 1413, fx = 63.7, fy = 38.6, toMap = 1434, tx = 25.9, ty = 73.1, time = 240, label = "Boat: Ratchet -> Booty Bay" },
	{ kind = "boat", side = "AH", fromMap = 1434, fx = 25.9, fy = 73.1, toMap = 1413, tx = 63.7, ty = 38.6, time = 240, label = "Boat: Booty Bay -> Ratchet" },
	{ kind = "boat", side = "AH", fromMap = 2548, fx = 80.5, fy = 55.0, toMap = 1446, tx = 68.5, ty = 23.3, time = 240, label = "Boat: Powderfuse Port -> Steamwheedle Port" },
	{ kind = "boat", side = "AH", fromMap = 1446, fx = 68.5, fy = 23.3, toMap = 2548, tx = 80.5, ty = 55.0, time = 240, label = "Boat: Steamwheedle Port -> Powderfuse Port" },
	-- Alliance Boats
	{ kind = "boat", side = "A", fromMap = 1437, fx = 4.7,  fy = 57.1, toMap = 1439, tx = 32.4, ty = 43.8, time = 240, label = "Boat: Menethil Harbor -> Auberdine" },
	{ kind = "boat", side = "A", fromMap = 1439, fx = 32.4, fy = 43.8, toMap = 1437, tx = 4.7,  ty = 57.1, time = 240, label = "Boat: Auberdine -> Menethil Harbor" },
	{ kind = "boat", side = "A", fromMap = 1437, fx = 5.0,  fy = 63.5, toMap = 1445, tx = 71.6, ty = 56.5, time = 240, label = "Boat: Menethil Harbor -> Theramore" },
	{ kind = "boat", side = "A", fromMap = 1445, fx = 71.6, fy = 56.5, toMap = 1437, tx = 5.0,  ty = 63.5, time = 240, label = "Boat: Theramore -> Menethil Harbor" },
	{ kind = "boat", side = "A", fromMap = 1439, fx = 33.2, fy = 40.0, toMap = 1438, tx = 54.9, ty = 96.0, time = 150, label = "Boat: Auberdine -> Rut'theran Village" },
	{ kind = "boat", side = "A", fromMap = 1438, fx = 54.9, fy = 96.0, toMap = 1439, tx = 33.2, ty = 40.0, time = 150, label = "Boat: Rut'theran Village -> Auberdine" },
	{ kind = "boat", side = "A", fromMap = 1453, fx = 22.5, fy = 55.8, toMap = 1439, tx = 32.4, ty = 43.8, time = 240, label = "Boat: Stormwind Harbor -> Auberdine" },
	{ kind = "boat", side = "A", fromMap = 1439, fx = 32.4, fy = 43.8, toMap = 1453, tx = 22.5, ty = 55.8, time = 240, label = "Boat: Auberdine -> Stormwind Harbor" },
	{ kind = "boat", side = "A", fromMap = 1416, fx = 12.8, fy = 51.2, toMap = 2521, tx = 65.8, ty = 83.8, time = 180, label = "Boat: Alterac Coast -> Zephras Isle" },
	{ kind = "boat", side = "A", fromMap = 2521, fx = 65.8, fy = 83.8, toMap = 1416, tx = 12.8, ty = 51.2, time = 180, label = "Boat: Zephras Isle -> Alterac Coast" },
	-- Horde Zeppelins
	{ kind = "zeppelin", side = "H", fromMap = 1411, fx = 50.8, fy = 13.8, toMap = 1420, tx = 60.6, ty = 58.8, time = 220, label = "Zeppelin: Orgrimmar -> Undercity" },
	{ kind = "zeppelin", side = "H", fromMap = 1420, fx = 60.6, fy = 58.8, toMap = 1411, tx = 50.8, ty = 13.8, time = 220, label = "Zeppelin: Undercity -> Orgrimmar" },
	{ kind = "zeppelin", side = "H", fromMap = 1411, fx = 50.6, fy = 12.6, toMap = 1434, tx = 31.4, ty = 30.1, time = 220, label = "Zeppelin: Orgrimmar -> Grom'gol" },
	{ kind = "zeppelin", side = "H", fromMap = 1434, fx = 31.4, fy = 30.1, toMap = 1411, tx = 50.6, ty = 12.6, time = 220, label = "Zeppelin: Grom'gol -> Orgrimmar" },
	{ kind = "zeppelin", side = "H", fromMap = 1420, fx = 61.9, fy = 59.1, toMap = 1434, tx = 31.6, ty = 29.1, time = 220, label = "Zeppelin: Undercity -> Grom'gol" },
	{ kind = "zeppelin", side = "H", fromMap = 1434, fx = 31.6, fy = 29.1, toMap = 1420, tx = 61.9, ty = 59.1, time = 220, label = "Zeppelin: Grom'gol -> Undercity" },
	{ kind = "zeppelin", side = "H", fromMap = 1456, fx = 41.3, fy = 55.9, toMap = 1458, tx = 84.6, ty = 16.3, time = 220, label = "Zeppelin: Thunder Bluff -> Undercity" },
	{ kind = "zeppelin", side = "H", fromMap = 1458, fx = 84.6, fy = 16.3, toMap = 1456, tx = 41.3, ty = 55.9, time = 220, label = "Zeppelin: Undercity -> Thunder Bluff" },
	{ kind = "zeppelin", side = "H", fromMap = 1412, fx = 34.3, fy = 26.1, toMap = 2521, tx = 57.7, ty = 81.0, time = 180, label = "Zeppelin: Mulgore -> Zephras Isle" },
	{ kind = "zeppelin", side = "H", fromMap = 2521, fx = 57.7, fy = 81.0, toMap = 1412, tx = 34.3, ty = 26.1, time = 180, label = "Zeppelin: Zephras Isle -> Mulgore" },
}

local BIND_LOOKUP = {
	{ pattern = "Stormwind",       map = 1453, x = 52.6, y = 65.7 },
	{ pattern = "Trade District",  map = 1453, x = 52.6, y = 65.7 },
	{ pattern = "Ironforge",       map = 1455, x = 18.6, y = 51.6 },
	{ pattern = "Darnassus",       map = 1457, x = 67.4, y = 15.6 },
	{ pattern = "Orgrimmar",       map = 1454, x = 54.1, y = 68.4 },
	{ pattern = "Valley of Strength", map = 1454, x = 54.1, y = 68.4 },
	{ pattern = "Thunder Bluff",   map = 1456, x = 45.8, y = 64.7 },
	{ pattern = "Undercity",       map = 1458, x = 67.6, y = 38.2 },
	{ pattern = "Goldshire",       map = 1429, x = 43.8, y = 65.8 },
	{ pattern = "Kharanos",        map = 1426, x = 47.4, y = 52.5 },
	{ pattern = "Dolanaar",        map = 1438, x = 55.6, y = 59.8 },
	{ pattern = "Sentinel Hill",   map = 1436, x = 52.9, y = 53.6 },
	{ pattern = "Lakeshire",       map = 1433, x = 27.0, y = 44.9 },
	{ pattern = "Darkshire",       map = 1431, x = 73.8, y = 44.4 },
	{ pattern = "Thelsamar",       map = 1432, x = 35.5, y = 48.4 },
	{ pattern = "Menethil",        map = 1437, x = 10.7, y = 60.9 },
	{ pattern = "Southshore",      map = 1424, x = 51.2, y = 58.9 },
	{ pattern = "Refuge Pointe",   map = 1417, x = 45.7, y = 46.1 },
	{ pattern = "Aerie Peak",      map = 1425, x = 14.1, y = 41.5 },
	{ pattern = "Booty Bay",       map = 1434, x = 27.1, y = 77.3 },
	{ pattern = "Auberdine",       map = 1439, x = 37.0, y = 44.1 },
	{ pattern = "Astranaar",       map = 1440, x = 37.0, y = 49.2 },
	{ pattern = "Theramore",       map = 1445, x = 66.6, y = 45.2 },
	{ pattern = "Feathermoon",     map = 1444, x = 30.9, y = 43.5 },
	{ pattern = "Gadgetzan",       map = 1446, x = 52.5, y = 27.9 },
	{ pattern = "Everlook",        map = 1452, x = 61.3, y = 38.8 },
	{ pattern = "Cenarion Hold",   map = 1451, x = 51.8, y = 39.2 },
	{ pattern = "Brill",           map = 1420, x = 61.7, y = 52.1 },
	{ pattern = "Sepulcher",       map = 1421, x = 43.2, y = 41.2 },
	{ pattern = "Tarren Mill",     map = 1424, x = 62.8, y = 19.0 },
	{ pattern = "Hammerfall",      map = 1417, x = 73.8, y = 32.6 },
	{ pattern = "Kargath",         map = 1418, x = 2.8,  y = 45.9 },
	{ pattern = "Stonard",         map = 1435, x = 45.0, y = 54.4 },
	{ pattern = "Grom'gol",        map = 1434, x = 31.5, y = 29.7 },
	{ pattern = "Razor Hill",      map = 1411, x = 51.5, y = 41.6 },
	{ pattern = "Bloodhoof",       map = 1412, x = 46.6, y = 61.1 },
	{ pattern = "Crossroads",      map = 1413, x = 52.0, y = 29.9 },
	{ pattern = "Ratchet",         map = 1413, x = 62.1, y = 39.0 },
	{ pattern = "Freewind Post",   map = 1441, x = 46.1, y = 51.5 },
	{ pattern = "Sun Rock",        map = 1442, x = 47.5, y = 62.1 },
	{ pattern = "Light's Hope",    map = 1423, x = 75.6, y = 52.3 },
}

local MAGE_TELEPORTS = {
	{ spellID = 3561, side = "Alliance", minLevel = 20, name = "Teleport: Stormwind",     map = 1453, x = 49.6, y = 87.2 },
	{ spellID = 3562, side = "Alliance", minLevel = 20, name = "Teleport: Ironforge",     map = 1455, x = 27.2, y = 8.6  },
	{ spellID = 3565, side = "Alliance", minLevel = 30, name = "Teleport: Darnassus",     map = 1457, x = 40.4, y = 81.8 },
	{ spellID = 3567, side = "Horde",    minLevel = 20, name = "Teleport: Orgrimmar",     map = 1454, x = 38.6, y = 85.4 },
	{ spellID = 3563, side = "Horde",    minLevel = 20, name = "Teleport: Undercity",     map = 1458, x = 85.2, y = 17.0 },
	{ spellID = 3566, side = "Horde",    minLevel = 30, name = "Teleport: Thunder Bluff", map = 1456, x = 22.2, y = 13.8 },
}

local function PlayerSide()
	local f = FLE.SafeCall(UnitFactionGroup, "player")
	return (f == "Horde") and "Horde" or "Alliance"
end

local function SideMatches(entrySide, sideName)
	local tag = (sideName == "Horde") and "H" or "A"
	return entrySide == "AH" or entrySide == tag
end

local function SafeNum(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return 0 end
	return tonumber(v) or 0
end

local function IsSpellKnownSafe(spellID)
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

local function SpellCooldownRemaining(spellID)
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, info = pcall(C_Spell.GetSpellCooldown, spellID)
		if ok and type(info) == "table" then
			local st = SafeNum(info.startTime)
			local dur = SafeNum(info.duration)
			if st > 0 and dur > 1.5 then
				return math.max(0, (st + dur) - GetTime())
			end
		end
	elseif GetSpellCooldown then
		local ok, start, dur = pcall(GetSpellCooldown, spellID)
		if ok then
			local st = SafeNum(start)
			local d = SafeNum(dur)
			if st > 0 and d > 1.5 then
				return math.max(0, (st + d) - GetTime())
			end
		end
	end
	return 0
end

local function ItemCooldownRemaining(itemID)
	if C_Container and C_Container.GetItemCooldown then
		local ok, start, dur = pcall(C_Container.GetItemCooldown, itemID)
		if ok then
			local st = SafeNum(start)
			local d = SafeNum(dur)
			if st > 0 and d > 1.5 then
				return math.max(0, (st + d) - GetTime())
			end
		end
	elseif GetItemCooldown then
		local ok, start, dur = pcall(GetItemCooldown, itemID)
		if ok then
			local st = SafeNum(start)
			local d = SafeNum(dur)
			if st > 0 and d > 1.5 then
				return math.max(0, (st + d) - GetTime())
			end
		end
	end
	return 0
end

local function WorldDist(a, b)
	if not (a and b and a.wx and b.wx) then return math.huge end
	if a.inst ~= b.inst then return math.huge end
	local dx, dy = a.wx - b.wx, a.wy - b.wy
	return math.sqrt(dx * dx + dy * dy)
end

local function ZoneLabel(mapID)
	local z = FLE.Data and FLE.Data.GetZone(mapID)
	if z then return z.name end
	if C_Map and C_Map.GetMapInfo then
		local info = FLE.SafeCall(C_Map.GetMapInfo, mapID)
		if info and info.name then return info.name end
	end
	return "Zone " .. tostring(mapID)
end

local function SelectBorderApproachWaypoints(fromMap, fromX, fromY, toMap, exitX, exitY)
	local bApproach = FLE.Data and FLE.Data.BorderApproaches and FLE.Data.BorderApproaches[fromMap .. ":" .. toMap]
	if not (bApproach and #bApproach > 0) then return nil end
	local startIdx = 1
	local bestWpDist = math.huge
	local toExit = math.sqrt((exitX - fromX)^2 + (exitY - fromY)^2)
	for idx, wp in ipairs(bApproach) do
		local d = math.sqrt((wp.x - fromX)^2 + (wp.y - fromY)^2)
		if d < bestWpDist then
			bestWpDist = d
			startIdx = idx
		end
	end
	local selected = {}
	local prevX, prevY = fromX, fromY
	for idx = startIdx, #bApproach do
		local wp = bApproach[idx]
		local wpToExit = math.sqrt((exitX - wp.x)^2 + (exitY - wp.y)^2)
		local stepFromPrev = math.sqrt((wp.x - prevX)^2 + (wp.y - prevY)^2)
		if toExit >= 8 and stepFromPrev >= 3.5 and toExit >= wpToExit * 0.6 then
			selected[#selected + 1] = wp
			prevX, prevY = wp.x, wp.y
		end
	end
	return (#selected > 0) and selected or nil
end

local function IntraZoneRideYards(a, b)
	if b and b.kind == "road" and b.destMap and a and a.map == b.map and FLE.Router and FLE.Router.DistanceYards then
		local wps = SelectBorderApproachWaypoints(a.map, a.x, a.y, b.destMap, b.x, b.y)
		if wps then
			local sum = 0
			local px, py = a.x, a.y
			for _, wp in ipairs(wps) do
				sum = sum + FLE.Router.DistanceYards(a.map, px, py, wp.x, wp.y)
				px, py = wp.x, wp.y
			end
			sum = sum + FLE.Router.DistanceYards(a.map, px, py, b.x, b.y)
			return sum
		end
	end
	return WorldDist(a, b)
end

local function IntraZoneExtraSecs(a, b)
	-- Feathermoon Stronghold (x < 36) is on Sardor Isle, separated from Feralas mainland by water/ferry
	if a and b and a.map == 1444 and b.map == 1444 and ((a.x < 36) ~= (b.x < 36)) then
		return 90
	end
	return 0
end

function Travel.Reset()
	graphNodes = nil
	graphByZone = nil
	builtSide = nil
	builtRideSpeed = nil
end

local function BuildGraph()
	local side = PlayerSide()
	local rideSpeed = (FLE.Speed and FLE.Speed.PlayerGroundSpeed()) or 7.0
	if graphNodes and builtSide == side and builtRideSpeed == rideSpeed then
		return graphNodes, graphByZone
	end

	local nodes = {}
	local byZone = {}
	local hostile = HOSTILE_CAPITALS[side] or {}

	local function AddNode(n)
		local idx = #nodes + 1
		n.idx = idx
		n.edges = {}
		nodes[idx] = n
		if n.map then
			byZone[n.map] = byZone[n.map] or {}
			byZone[n.map][#byZone[n.map] + 1] = n
		end
		return n
	end

	local function AddEdge(a, b, cost, kind, label, extra)
		a.edges[#a.edges + 1] = {
			to = b.idx,
			cost = cost,
			kind = kind,
			label = label,
			passLabel = extra and extra.passLabel or nil,
		}
	end

	-- 1. All faction-accessible flight points (outdoor zones + capitals)
	local flightNodes = {}
	for mapID, list in pairs((FLE.Data and FLE.Data.FlightPoints) or {}) do
		for _, fp in ipairs(list) do
			if SideMatches(fp.side, side) then
				local pt = FLE.Router and FLE.Router.Point(mapID, fp.x, fp.y)
				if pt then
					flightNodes[#flightNodes + 1] = AddNode({
						kind = "flight",
						name = fp.name,
						map = mapID,
						x = fp.x,
						y = fp.y,
						inst = pt.inst,
						wx = pt.wx,
						wy = pt.wy,
					})
				end
			end
		end
	end
	for _, fp in ipairs(CAPITAL_FLIGHTS) do
		if SideMatches(fp.side, side) then
			local pt = FLE.Router and FLE.Router.Point(fp.map, fp.x, fp.y)
			if pt then
				flightNodes[#flightNodes + 1] = AddNode({
					kind = "flight",
					name = fp.name,
					map = fp.map,
					x = fp.x,
					y = fp.y,
					inst = pt.inst,
					wx = pt.wx,
					wy = pt.wy,
				})
			end
		end
	end

	for i = 1, #flightNodes do
		for j = i + 1, #flightNodes do
			local a, b = flightNodes[i], flightNodes[j]
			if a.inst == b.inst then
				local d = WorldDist(a, b)
				local secs = math.floor(d / FLY_SPEED + FLIGHT_OVERHEAD + 0.5)
				AddEdge(a, b, secs, "fly", "Fly: " .. a.name .. " -> " .. b.name)
				AddEdge(b, a, secs, "fly", "Fly: " .. b.name .. " -> " .. a.name)
			end
		end
	end

	-- 2. Faction boats & zeppelins
	for _, ship in ipairs(SHIPS) do
		if SideMatches(ship.side, side) then
			local pFrom = FLE.Router and FLE.Router.Point(ship.fromMap, ship.fx, ship.fy)
			local pTo = FLE.Router and FLE.Router.Point(ship.toMap, ship.tx, ship.ty)
			if pFrom and pTo then
				local na = AddNode({
					kind = ship.kind,
					name = ship.label,
					map = ship.fromMap,
					x = ship.fx,
					y = ship.fy,
					inst = pFrom.inst,
					wx = pFrom.wx,
					wy = pFrom.wy,
				})
				local nb = AddNode({
					kind = "landing",
					name = ZoneLabel(ship.toMap),
					map = ship.toMap,
					x = ship.tx,
					y = ship.ty,
					inst = pTo.inst,
					wx = pTo.wx,
					wy = pTo.wy,
				})
				AddEdge(na, nb, ship.time or 240, ship.kind, ship.label)
			end
		end
	end

	-- 3. Bidirectional zone border crossings (+ capital crossings)
	local function AddCrossing(rc)
		local pa = FLE.Router and FLE.Router.Point(rc[1], rc[2], rc[3])
		local pb = FLE.Router and FLE.Router.Point(rc[4], rc[5], rc[6])
		if not (pa and pb) then return end
		local na = AddNode({
			kind = "road",
			name = ZoneLabel(rc[4]),
			map = rc[1],
			destMap = rc[4],
			x = rc[2],
			y = rc[3],
			inst = pa.inst,
			wx = pa.wx,
			wy = pa.wy,
		})
		local nb = AddNode({
			kind = "road",
			name = ZoneLabel(rc[1]),
			map = rc[4],
			destMap = rc[1],
			x = rc[5],
			y = rc[6],
			inst = pb.inst,
			wx = pb.wx,
			wy = pb.wy,
		})
		local penA = hostile[rc[4]] and HOSTILE_PENALTY or 0
		local penB = hostile[rc[1]] and HOSTILE_PENALTY or 0
		AddEdge(na, nb, CROSSING_COST + penA, "road", nil, { passLabel = rc[7] })
		AddEdge(nb, na, CROSSING_COST + penB, "road", nil, { passLabel = rc[7] })
	end

	for _, rc in ipairs((FLE.Data and FLE.Data.ZoneConnections) or {}) do
		AddCrossing(rc)
	end
	for _, rc in ipairs(CAPITAL_CROSSINGS) do
		AddCrossing(rc)
	end

	-- 3b. Instantaneous world portals (e.g. Rut'theran Village <-> Darnassus)
	for _, pr in ipairs(PORTALS) do
		local pa = FLE.Router and FLE.Router.Point(pr.fromMap, pr.fx, pr.fy)
		local pb = FLE.Router and FLE.Router.Point(pr.toMap, pr.tx, pr.ty)
		if pa and pb then
			local na = AddNode({
				kind = "portal",
				name = pr.label,
				map = pr.fromMap,
				x = pr.fx,
				y = pr.fy,
				inst = pa.inst,
				wx = pa.wx,
				wy = pa.wy,
			})
			local nb = AddNode({
				kind = "portal",
				name = ZoneLabel(pr.toMap),
				map = pr.toMap,
				x = pr.tx,
				y = pr.ty,
				inst = pb.inst,
				wx = pb.wx,
				wy = pb.wy,
			})
			AddEdge(na, nb, pr.secs or 5, "teleport", pr.text)
		end
	end

	-- 4. Intra-zone riding edges weighted by player ground speed
	for mapID, list in pairs(byZone) do
		local pen = hostile[mapID] and HOSTILE_PENALTY or 0
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				-- Rut'theran Village (y > 84) is separated from upper Teldrassil (y <= 84) by an impassable cliff
				local cliffBlocked = (mapID == 1438) and ((a.y > 84) ~= (b.y > 84))
				if a.inst == b.inst and not cliffBlocked then
					local extra = IntraZoneExtraSecs(a, b)
					local rideAB = IntraZoneRideYards(a, b) / rideSpeed * 1.15 + pen + extra
					local rideBA = IntraZoneRideYards(b, a) / rideSpeed * 1.15 + pen + extra
					AddEdge(a, b, rideAB, "ride")
					AddEdge(b, a, rideBA, "ride")
				end
			end
		end
	end

	graphNodes = nodes
	graphByZone = byZone
	builtSide = side
	builtRideSpeed = rideSpeed
	return nodes, byZone
end

-- Returns off-cooldown Hearthstone / Astral Recall / Teleport: Moonglade / Mage Teleports.
function Travel.GetAvailableTeleports()
	local list = {}
	if not (FLE.Router and FLE.Router.Point) then return list end

	local classToken
	if UnitClass then
		local _, tok = FLE.SafeCall(UnitClass, "player")
		if not tok then
			local ok, _, t = pcall(UnitClass, "player")
			if ok then classToken = t end
		else
			classToken = tok
		end
	end
	local playerLevel = FLE.SafeCall(UnitLevel, "player") or 60
	local side = PlayerSide()

	-- 1. Hearthstone (item 6948) & Shaman Astral Recall (spell 556)
	local bind = FLE.SafeCall(GetBindLocation)
	local bindDest
	if type(bind) == "string" and bind ~= "" then
		for _, entry in ipairs(BIND_LOOKUP) do
			if bind:find(entry.pattern, 1, true) then
				bindDest = FLE.Router.Point(entry.map, entry.x, entry.y)
				break
			end
		end
	end

	if bindDest then
		if ItemCooldownRemaining(6948) <= 0 then
			list[#list + 1] = {
				kind = "hearth",
				name = "Hearthstone (" .. bind .. ")",
				cast = 15,
				bias = HEARTH_CONSERVATION_BIAS,
				dest = bindDest,
			}
		end
		if classToken == "SHAMAN" and IsSpellKnownSafe(556) and SpellCooldownRemaining(556) <= 0 then
			list[#list + 1] = {
				kind = "hearth",
				name = "Astral Recall (" .. bind .. ")",
				cast = 15,
				bias = HEARTH_CONSERVATION_BIAS,
				dest = bindDest,
			}
		end
	end

	-- 2. Druid: Teleport: Moonglade (18960)
	if classToken == "DRUID" and (IsSpellKnownSafe(18960) or playerLevel >= 10) then
		local dest = FLE.Router.Point(1450, 54.0, 32.0)
		if dest then
			list[#list + 1] = {
				kind = "teleport",
				name = "Teleport: Moonglade",
				cast = 15,
				bias = 0,
				dest = dest,
			}
		end
	end

	-- 3. Mage Teleports
	if classToken == "MAGE" then
		for _, tp in ipairs(MAGE_TELEPORTS) do
			if tp.side == side and (IsSpellKnownSafe(tp.spellID) or playerLevel >= tp.minLevel) then
				local dest = FLE.Router.Point(tp.map, tp.x, tp.y)
				if dest then
					list[#list + 1] = {
						kind = "teleport",
						name = tp.name,
						cast = 15,
						bias = 0,
						dest = dest,
					}
				end
			end
		end
	end

	return list
end

local function AppendBorderWithApproaches(steps, fromMap, fromX, fromY, toMap, exitX, exitY, arrX, arrY, passLabel, rideSpeed)
	local destName = ZoneLabel(toMap)
	local bPrevX, bPrevY = fromX, fromY
	local wps = SelectBorderApproachWaypoints(fromMap, fromX, fromY, toMap, exitX, exitY)
	if wps then
		for _, wp in ipairs(wps) do
			local yds = FLE.Router.DistanceYards(fromMap, bPrevX, bPrevY, wp.x, wp.y)
			steps[#steps + 1] = {
				kind = "road",
				map = fromMap,
				x = wp.x,
				y = wp.y,
				destMap = toMap,
				label = wp.label,
				text = "Follow road to " .. wp.label,
				secs = math.floor(yds / rideSpeed * 1.15 + 0.5),
			}
			bPrevX, bPrevY = wp.x, wp.y
		end
	end
	local lastYds = FLE.Router.DistanceYards(fromMap, bPrevX, bPrevY, exitX, exitY)
	steps[#steps + 1] = {
		kind = "road",
		map = fromMap,
		x = exitX,
		y = exitY,
		destMap = toMap,
		destX = arrX,
		destY = arrY,
		label = passLabel or (destName .. " border"),
		text = passLabel and ("Pass through " .. passLabel .. " into " .. destName) or ("Cross border into " .. destName),
		secs = math.floor(lastYds / rideSpeed * 1.15 + CROSSING_COST + 0.5),
	}
end

local function SameZoneRideAllowed(a, b)
	if not (a and b and a.map == b.map and a.inst == b.inst) then return false end
	if a.map == 1438 and ((a.y > 84) ~= (b.y > 84)) then return false end
	return true
end

-- Computes fastest travel path (seconds, steps) between startPt and endPt using
-- player ground speed, flights, ships, roads, Hearthstone, and class teleports.
function Travel.ShortestPath(startPt, endPt)
	if not (startPt and endPt) then return 600, {} end
	local rideSpeed = (FLE.Speed and FLE.Speed.PlayerGroundSpeed()) or 7.0

	if SameZoneRideAllowed(startPt, endPt) then
		local direct = WorldDist(startPt, endPt) / rideSpeed * 1.1 + IntraZoneExtraSecs(startPt, endPt)
		if direct < 120 then
			return direct, {}
		end
	end

	local nodes, byZone = BuildGraph()
	local N = #nodes
	local startIdx = N + 1
	local endIdx = N + 2

	local dist = {}
	local prev = {}
	local prevEdge = {}
	local visited = {}
	for i = 1, endIdx do dist[i] = math.huge end
	dist[startIdx] = 0

	local startEdges = {}
	if SameZoneRideAllowed(startPt, endPt) then
		local direct = WorldDist(startPt, endPt) / rideSpeed * 1.15 + IntraZoneExtraSecs(startPt, endPt)
		startEdges[#startEdges + 1] = { to = endIdx, cost = direct, kind = "ride" }
	end
	for _, n in ipairs(byZone[startPt.map] or {}) do
		if SameZoneRideAllowed(startPt, n) then
			startEdges[#startEdges + 1] = { to = n.idx, cost = IntraZoneRideYards(startPt, n) / rideSpeed * 1.15 + IntraZoneExtraSecs(startPt, n), kind = "ride" }
		end
	end
	if #startEdges == 0 then
		local nearest = {}
		for _, n in ipairs(nodes) do
			if n.inst == startPt.inst then
				nearest[#nearest + 1] = { idx = n.idx, d = WorldDist(startPt, n) }
			end
		end
		table.sort(nearest, function(a, b) return a.d < b.d end)
		for i = 1, math.min(3, #nearest) do
			startEdges[#startEdges + 1] = { to = nearest[i].idx, cost = nearest[i].d / rideSpeed * 1.25, kind = "ride" }
		end
	end

	-- Virtual edges for off-cooldown Hearthstone, Astral Recall, Teleport: Moonglade, and Mage Teleports
	for _, tp in ipairs(Travel.GetAvailableTeleports()) do
		local dest = tp.dest
		local bias = tp.bias or 0
		if dest and dest.map == endPt.map and dest.inst == endPt.inst then
			local rideAfter = WorldDist(dest, endPt) / rideSpeed * 1.15 + IntraZoneExtraSecs(dest, endPt)
			startEdges[#startEdges + 1] = {
				to = endIdx,
				cost = tp.cast + bias + rideAfter,
				realSecs = tp.cast + rideAfter,
				kind = tp.kind,
				label = tp.name,
				destPt = dest,
			}
		end
		if dest then
			for _, n in ipairs(byZone[dest.map] or {}) do
				if n.inst == dest.inst then
					local rideAfter = IntraZoneRideYards(dest, n) / rideSpeed * 1.15 + IntraZoneExtraSecs(dest, n)
					startEdges[#startEdges + 1] = {
						to = n.idx,
						cost = tp.cast + bias + rideAfter,
						realSecs = tp.cast + rideAfter,
						kind = tp.kind,
						label = tp.name,
						destPt = dest,
					}
				end
			end
		end
	end

	local toEndCost = {}
	local endZoneNodes = byZone[endPt.map] or {}
	if #endZoneNodes > 0 then
		for _, n in ipairs(endZoneNodes) do
			if SameZoneRideAllowed(n, endPt) then
				toEndCost[n.idx] = WorldDist(n, endPt) / rideSpeed * 1.15 + IntraZoneExtraSecs(n, endPt)
			end
		end
	end
	if not next(toEndCost) then
		local nearest = {}
		for _, n in ipairs(nodes) do
			if n.inst == endPt.inst then
				nearest[#nearest + 1] = { idx = n.idx, d = WorldDist(n, endPt) }
			end
		end
		table.sort(nearest, function(a, b) return a.d < b.d end)
		for i = 1, math.min(3, #nearest) do
			toEndCost[nearest[i].idx] = nearest[i].d / rideSpeed * 1.25
		end
	end

	for _ = 1, endIdx do
		local u, bestD = nil, math.huge
		for i = 1, endIdx do
			if not visited[i] and dist[i] < bestD then
				u, bestD = i, dist[i]
			end
		end
		if not u or u == endIdx then break end
		visited[u] = true

		local edges = (u == startIdx) and startEdges or (nodes[u] and nodes[u].edges) or nil
		if edges then
			for _, e in ipairs(edges) do
				local nd = bestD + e.cost
				if nd < dist[e.to] then
					dist[e.to] = nd
					prev[e.to] = u
					prevEdge[e.to] = e
				end
			end
		end
		local ec = toEndCost[u]
		if ec then
			local nd = bestD + ec
			if nd < dist[endIdx] then
				dist[endIdx] = nd
				prev[endIdx] = u
				prevEdge[endIdx] = { to = endIdx, cost = ec, kind = "ride" }
			end
		end
	end

	if dist[endIdx] == math.huge then
		return 900, {}
	end

	local chain = {}
	local cur = endIdx
	while cur and cur ~= startIdx do
		local p = prev[cur]
		local e = prevEdge[cur]
		if p and e then
			chain[#chain + 1] = { from = p, to = cur, edge = e }
		end
		cur = p
	end

	local steps = {}
	local realTotalSecs = 0
	local curMap, curX, curY = startPt.map, startPt.x, startPt.y
	for i = #chain, 1, -1 do
		local seg = chain[i]
		local e = seg.edge
		local fromNode = nodes[seg.from]
		local toNode = nodes[seg.to]
		realTotalSecs = realTotalSecs + (e.realSecs or e.cost or 0)

		if e.kind == "hearth" or e.kind == "teleport" then
			if fromNode and toNode then
				steps[#steps + 1] = {
					kind = e.kind,
					isPortal = true,
					map = fromNode.map,
					x = fromNode.x,
					y = fromNode.y,
					destMap = toNode.map,
					destX = toNode.x,
					destY = toNode.y,
					label = fromNode.name,
					text = e.label,
					secs = math.floor((e.cost or 5) + 0.5),
				}
				curMap, curX, curY = toNode.map, toNode.x, toNode.y
			else
				local dPt = e.destPt
				local destMap = dPt and dPt.map or (toNode and toNode.map) or endPt.map
				local destX = dPt and dPt.x or (toNode and toNode.x) or endPt.x
				local destY = dPt and dPt.y or (toNode and toNode.y) or endPt.y
				steps[#steps + 1] = {
					kind = e.kind,
					map = startPt.map,
					x = startPt.x,
					y = startPt.y,
					destMap = destMap,
					destX = destX,
					destY = destY,
					label = e.label,
					text = e.label,
					secs = 15,
				}
				curMap, curX, curY = destMap, destX, destY
			end
		elseif e.kind == "fly" and fromNode and toNode then
			steps[#steps + 1] = {
				kind = "fly",
				map = fromNode.map,
				x = fromNode.x,
				y = fromNode.y,
				destMap = toNode.map,
				destX = toNode.x,
				destY = toNode.y,
				label = fromNode.name .. " Flight Master",
				text = e.label,
				secs = math.floor(e.cost + 0.5),
			}
			curMap, curX, curY = toNode.map, toNode.x, toNode.y
		elseif (e.kind == "boat" or e.kind == "zeppelin") and fromNode and toNode then
			steps[#steps + 1] = {
				kind = e.kind,
				map = fromNode.map,
				x = fromNode.x,
				y = fromNode.y,
				destMap = toNode.map,
				destX = toNode.x,
				destY = toNode.y,
				label = e.label,
				text = e.label,
				secs = math.floor(e.cost + 0.5),
			}
			curMap, curX, curY = toNode.map, toNode.x, toNode.y
		elseif e.kind == "road" and fromNode and toNode then
			local refX = (fromNode.map == curMap) and curX or fromNode.x
			local refY = (fromNode.map == curMap) and curY or fromNode.y
			AppendBorderWithApproaches(steps, fromNode.map, refX, refY, toNode.map, fromNode.x, fromNode.y, toNode.x, toNode.y, e.passLabel, rideSpeed)
			curMap, curX, curY = toNode.map, toNode.x, toNode.y
		end
	end

	return math.floor(realTotalSecs + 0.5), steps
end
