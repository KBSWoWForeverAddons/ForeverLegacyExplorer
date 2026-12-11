-- Forever Legacy Explorer: Zone catalog, starting entrances, road networks,
-- and exact discovery overlay mappings for Eastern Kingdoms & Kalimdor (WoW: Forever 16001).
local _, FLE = ...

FLE.Data = FLE.Data or {}
local Data = FLE.Data

local MAP_W = 1002
local MAP_H = 668

local function Clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end

-- Parse "w:h:ox:oy" overlay key into normalized 0..100 center coordinates.
local function ParseOverlayCenter(key)
	local w, h, ox, oy = key:match("^(%d+):(%d+):(%d+):(%d+)$")
	w, h, ox, oy = tonumber(w), tonumber(h), tonumber(ox), tonumber(oy)
	if not (w and h and ox and oy) or (w == 0 and h == 0) then
		return nil, nil
	end
	local cx = Clamp(((ox + w * 0.5) / MAP_W) * 100, 3, 97)
	local cy = Clamp(((oy + h * 0.5) / MAP_H) * 100, 3, 97)
	return math.floor(cx * 10 + 0.5) / 10, math.floor(cy * 10 + 0.5) / 10
end

local function ParseAreaIDs(areaStr)
	local ids = {}
	for part in tostring(areaStr):gmatch("(%d+)") do
		ids[#ids + 1] = tonumber(part)
	end
	return ids[1], ids
end

local areaNameCache = {}
function Data.GetAreaName(areaID)
	if not areaID then return "Unknown Area" end
	if areaNameCache[areaID] then return areaNameCache[areaID] end
	local name
	if C_Map and C_Map.GetAreaInfo then
		name = FLE.SafeCall(C_Map.GetAreaInfo, areaID)
	end
	if type(name) == "string" and name ~= "" then
		areaNameCache[areaID] = name
		return name
	end
	return "Area " .. tostring(areaID)
end

-- Zone definitions: every explorable zone on Eastern Kingdoms and Kalimdor.
-- Overlays match Leatrix_Maps_Discovery (wowf 1.60.1) so C_MapExplorationInfo keys align 1:1.
local RAW_ZONES = {
	--------------------------------------------------------------------------------
	-- Eastern Kingdoms (23 zones)
	--------------------------------------------------------------------------------
	{
		mapID = 1426, continent = "EK", name = "Dun Morogh", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Coldridge / Anvilmar (SW)", x = 29.5, y = 71.0 },
			{ id = "start2", label = "Ironforge Gate (North)",   x = 53.5, y = 35.0 },
			{ id = "start3", label = "North Gate Pass (East)",   x = 84.0, y = 31.5 },
			{ id = "start4", label = "South Gate Pass (SE)",     x = 82.0, y = 53.5 },
		},
		roads = {
			{ x = 29.0, y = 65.0, label = "Coldridge Pass" },
			{ x = 35.0, y = 52.0, label = "West Dun Morogh road" },
			{ x = 46.8, y = 52.5, label = "Kharanos crossroads" },
			{ x = 49.5, y = 40.5, label = "Ironforge approach road" },
			{ x = 62.5, y = 48.0, label = "Amberstill Ranch road" },
			{ x = 70.0, y = 52.0, label = "Gol'Bolar Quarry fork" },
			{ x = 81.5, y = 49.0, label = "Helm's Bed Lake road" },
			{ x = 83.5, y = 33.5, label = "North Gate tunnel road" },
		},
		overlays = {
			["128:128:573:280"] = "803", ["256:256:155:403"] = "132,77", ["128:128:252:249"] = "137",
			["256:128:274:296"] = "801", ["256:128:295:385"] = "800", ["128:128:217:287"] = "135",
			["256:256:166:184"] = "133", ["256:256:608:291"] = "134", ["256:256:694:273"] = "212",
			["128:256:281:167"] = "211", ["320:256:397:163"] = "1537,809", ["256:256:386:294"] = "131",
			["128:256:502:221"] = "138", ["128:256:759:173"] = "808", ["128:256:347:163"] = "802",
			["128:128:792:279"] = "806", ["256:256:314:311"] = "136", ["256:128:522:322"] = "804",
		},
	},
	{
		mapID = 1429, continent = "EK", name = "Elwynn Forest", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Stormwind Gate (NW)",  x = 32.0, y = 49.5 },
			{ id = "start2", label = "Westfall Bridge (SW)", x = 21.5, y = 79.0 },
			{ id = "start3", label = "Redridge Road (East)", x = 93.0, y = 72.5 },
		},
		roads = {
			{ x = 34.0, y = 51.0, label = "Stormwind road" },
			{ x = 42.0, y = 65.5, label = "Goldshire crossroads" },
			{ x = 29.0, y = 75.5, label = "Westfall bridge road" },
			{ x = 48.0, y = 50.0, label = "Northshire Valley road" },
			{ x = 64.5, y = 66.0, label = "Tower of Azora road" },
			{ x = 83.0, y = 69.5, label = "Eastvale Logging road" },
		},
		overlays = {
			["256:249:577:419"] = "62", ["256:256:422:332"] = "18", ["256:256:704:330"] = "88",
			["256:240:238:428"] = "57", ["256:341:124:327"] = "60", ["256:256:250:270"] = "87",
			["256:237:425:431"] = "797", ["256:256:381:147"] = "9", ["306:233:696:435"] = "798",
			["320:256:587:190"] = "86", ["512:512:0:0"] = "1519,1617,80", ["256:256:551:292"] = "91",
		},
	},
	{
		mapID = 1420, continent = "EK", name = "Tirisfal Glades", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Undercity / Brill Road", x = 61.8, y = 65.0 },
			{ id = "start2", label = "Silverpine Road (SW)",   x = 54.9, y = 72.7 },
			{ id = "start3", label = "The Bulwark (East)",     x = 83.4, y = 70.6 },
		},
		roads = {
			{ x = 30.5, y = 65.0, label = "Deathknell road" },
			{ x = 44.0, y = 58.0, label = "West Tirisfal road" },
			{ x = 60.5, y = 52.5, label = "Brill crossroads" },
			{ x = 57.5, y = 68.5, label = "Silverpine fork" },
			{ x = 73.0, y = 59.0, label = "East Tirisfal road" },
			{ x = 82.5, y = 69.5, label = "Bulwark road" },
		},
		overlays = {
			["256:256:335:139"] = "157", ["256:256:630:326"] = "165", ["256:288:584:139"] = "162",
			["128:256:537:299"] = "159", ["256:128:474:327"] = "166", ["256:128:694:289"] = "167",
			["256:256:227:328"] = "154", ["256:256:497:145"] = "164", ["256:256:746:125"] = "161,160",
			["256:256:363:349"] = "811", ["320:256:463:361"] = "153", ["256:256:689:104"] = "459",
			["256:256:239:250"] = "156", ["256:128:395:277"] = "810", ["256:256:698:362"] = "152",
			["245:256:757:205"] = "812", ["335:424:4:198"] = "16616",
		},
	},
	{
		mapID = 1432, continent = "EK", name = "Loch Modan", minLevel = 10, maxLevel = 20,
		starts = {
			{ id = "start1", label = "South Gate Pass (Dun Morogh)", x = 21.5, y = 66.2 },
			{ id = "start2", label = "North Gate / Dun Algaz (North)", x = 25.4, y = 14.0 },
			{ id = "start3", label = "Thelsamar Flight Master",      x = 33.9, y = 50.8 },
			{ id = "start4", label = "Badlands Pass (South)",        x = 46.8, y = 76.9 },
		},
		roads = {
			{ x = 24.5, y = 66.0, label = "Valley of Kings road" },
			{ x = 31.5, y = 58.0, label = "South Thelsamar road" },
			{ x = 34.5, y = 49.0, label = "Thelsamar crossroads" },
			{ x = 30.0, y = 34.0, label = "Silver Stream fork" },
			{ x = 25.5, y = 18.0, label = "North Gate / Dun Algaz fork" },
			{ x = 44.0, y = 21.0, label = "Stonewrought Dam road" },
			{ x = 62.0, y = 34.0, label = "Northeast Loch road" },
			{ x = 64.5, y = 52.0, label = "Farstrider Lodge fork" },
			{ x = 58.0, y = 66.0, label = "Southeast Loch road" },
			{ x = 46.5, y = 74.0, label = "South Loch / Badlands road" },
		},
		overlays = {
			["320:358:309:310"] = "936", ["384:256:482:321"] = "142", ["320:256:542:48"] = "143",
			["256:320:125:12"] = "838", ["256:320:229:11"] = "149", ["256:320:215:348"] = "923",
			["320:256:339:11"] = "146", ["384:320:546:199"] = "147", ["320:512:352:87"] = "556",
			["256:256:217:203"] = "144", ["256:256:109:370"] = "924",
		},
	},
	{
		mapID = 1421, continent = "EK", name = "Silverpine Forest", minLevel = 10, maxLevel = 20,
		starts = {
			{ id = "start1", label = "Tirisfal Road (North)",     x = 67.7, y = 5.5 },
			{ id = "start2", label = "The Sepulcher (Center)",    x = 45.6, y = 42.4 },
			{ id = "start3", label = "Hillsbrad Road (SE)",       x = 66.3, y = 79.8 },
		},
		roads = {
			{ x = 62.0, y = 14.0, label = "North Silverpine road" },
			{ x = 55.0, y = 26.0, label = "Malden's Orchard road" },
			{ x = 47.0, y = 42.0, label = "Sepulcher crossroads" },
			{ x = 48.0, y = 60.0, label = "Central Silverpine road" },
			{ x = 54.0, y = 78.0, label = "Greymane Wall approach" },
			{ x = 64.5, y = 79.0, label = "Hillsbrad pass road" },
		},
		overlays = {
			["256:256:494:262"] = "233", ["256:251:491:417"] = "231", ["256:256:470:261"] = "213",
			["256:256:593:74"] = "172", ["256:256:465:0"] = "238", ["256:128:323:128"] = "928",
			["256:256:382:252"] = "229", ["256:128:391:446"] = "204", ["256:256:364:359"] = "236",
			["256:256:402:65"] = "240", ["256:256:457:144"] = "237", ["256:222:379:446"] = "230",
			["256:256:352:168"] = "228", ["256:256:459:13"] = "927", ["256:256:286:37"] = "226",
		},
	},
	{
		mapID = 1436, continent = "EK", name = "Westfall", minLevel = 10, maxLevel = 20,
		starts = {
			{ id = "start1", label = "Elwynn Bridge (NE)",       x = 62.0, y = 17.9 },
			{ id = "start2", label = "Sentinel Hill (Center)",   x = 56.6, y = 52.7 },
			{ id = "start3", label = "Duskwood Road (East)",     x = 67.9, y = 62.8 },
		},
		roads = {
			{ x = 60.0, y = 21.0, label = "Furlbrow's Farm road" },
			{ x = 55.0, y = 34.0, label = "Saldean's Farm road" },
			{ x = 55.5, y = 52.0, label = "Sentinel Hill crossroads" },
			{ x = 64.0, y = 61.0, label = "Duskwood road" },
			{ x = 44.0, y = 64.0, label = "Moonbrook road" },
			{ x = 35.0, y = 78.0, label = "Westfall Lighthouse road" },
		},
		overlays = {
			["320:256:204:260"] = "219", ["256:256:208:375"] = "921", ["256:256:387:11"] = "109",
			["256:256:220:102"] = "113", ["256:256:307:29"] = "111", ["256:256:317:331"] = "20",
			["256:256:459:105"] = "107", ["256:256:442:241"] = "108", ["256:250:339:418"] = "920",
			["256:256:524:252"] = "917", ["288:256:523:377"] = "922", ["256:256:488:0"] = "916",
			["256:256:328:148"] = "918", ["288:201:205:467"] = "115",
		},
	},
	{
		mapID = 1433, continent = "EK", name = "Redridge Mountains", minLevel = 15, maxLevel = 25,
		starts = {
			{ id = "start1", label = "Elwynn Road (West)",       x = 4.0,  y = 72.3 },
			{ id = "start2", label = "Lakeshire (SW)",           x = 25.3, y = 59.0 },
			{ id = "start3", label = "Burning Steppes Pass (N)", x = 41.7, y = 8.0 },
		},
		roads = {
			{ x = 14.0, y = 70.0, label = "Three Corners crossroads" },
			{ x = 28.0, y = 58.0, label = "Lakeshire bridge" },
			{ x = 38.0, y = 44.0, label = "Redridge Canyons road" },
			{ x = 42.0, y = 20.0, label = "Alther's Mill / North road" },
			{ x = 66.0, y = 50.0, label = "Stonewatch road" },
			{ x = 86.0, y = 66.0, label = "East Redridge pass" },
		},
		overlays = {
			["331:384:0:260"] = "1002", ["462:324:118:324"] = "1001", ["635:306:0:223"] = "68",
			["430:218:0:187"] = "69", ["399:331:50:0"] = "95,98", ["465:281:202:0"] = "996,998",
			["266:321:334:92"] = "97", ["287:442:436:88"] = "70,999", ["506:299:410:347"] = "997",
			["464:329:538:266"] = "71", ["427:422:548:0"] = "1000,96",
		},
	},
	{
		mapID = 1431, continent = "EK", name = "Duskwood", minLevel = 18, maxLevel = 30,
		starts = {
			{ id = "start1", label = "Darkshire (East)",         x = 77.6, y = 44.4 },
			{ id = "start2", label = "Westfall Road (West)",     x = 8.5,  y = 63.8 },
			{ id = "start3", label = "Stranglethorn Road (S)",   x = 44.6, y = 87.9 },
			{ id = "start4", label = "Deadwind Pass (East)",     x = 88.4, y = 40.9 },
		},
		roads = {
			{ x = 14.0, y = 60.0, label = "West Duskwood road" },
			{ x = 28.0, y = 52.0, label = "Raven Hill fork" },
			{ x = 44.5, y = 52.0, label = "Twilight Grove crossroads" },
			{ x = 44.5, y = 72.0, label = "South Stranglethorn road" },
			{ x = 62.0, y = 48.0, label = "Central Duskwood road" },
			{ x = 76.0, y = 45.0, label = "Darkshire crossroads" },
		},
		overlays = {
			["288:256:55:342"] = "536", ["256:384:504:117"] = "242", ["320:288:631:162"] = "42",
			["256:256:653:120"] = "1098", ["256:256:102:302"] = "94", ["384:320:85:149"] = "492",
			["913:256:89:31"] = "799", ["256:384:19:132"] = "1097", ["256:256:539:369"] = "241",
			["256:256:390:382"] = "245", ["256:256:690:353"] = "121", ["384:512:298:79"] = "856",
			["256:288:243:348"] = "93",
		},
	},
	{
		mapID = 1424, continent = "EK", name = "Hillsbrad Foothills", minLevel = 20, maxLevel = 30,
		starts = {
			{ id = "start1", label = "Silverpine Road (West)",   x = 14.5, y = 46.2 },
			{ id = "start2", label = "Southshore (South)",       x = 49.4, y = 52.1 },
			{ id = "start3", label = "Tarren Mill (North)",      x = 60.2, y = 18.8 },
			{ id = "start4", label = "Arathi Pass (East)",       x = 81.0, y = 56.1 },
		},
		roads = {
			{ x = 20.0, y = 45.0, label = "West Hillsbrad road" },
			{ x = 35.0, y = 44.0, label = "Hillsbrad Fields road" },
			{ x = 50.0, y = 48.0, label = "Southshore crossroads" },
			{ x = 56.0, y = 26.0, label = "Tarren Mill road" },
			{ x = 67.0, y = 45.0, label = "East Hillsbrad road" },
			{ x = 80.0, y = 40.0, label = "Durnholde / Hinterlands fork" },
		},
		overlays = {
			["256:256:175:275"] = "288", ["256:256:414:154"] = "1056", ["256:288:637:294"] = "290",
			["384:384:605:75"] = "275", ["256:320:524:339"] = "294", ["320:288:198:155"] = "286",
			["256:256:541:236"] = "289", ["129:128:108:482"] = "896", ["288:256:2:192"] = "285",
			["256:320:398:196"] = "271", ["256:320:509:0"] = "272", ["288:256:208:368"] = "295",
		},
	},
	{
		mapID = 1437, continent = "EK", name = "Wetlands", minLevel = 20, maxLevel = 30,
		starts = {
			{ id = "start1", label = "Menethil Harbor (West)",   x = 9.5,  y = 59.7 },
			{ id = "start2", label = "Dun Algaz Tunnel (South)", x = 55.5, y = 70.3 },
			{ id = "start3", label = "Thandol Span (North)",     x = 51.3, y = 10.3 },
		},
		roads = {
			{ x = 14.0, y = 58.0, label = "Menethil causeway" },
			{ x = 28.0, y = 55.0, label = "West Wetlands road" },
			{ x = 42.0, y = 48.0, label = "Baradin Bay crossroads" },
			{ x = 51.5, y = 32.0, label = "North Wetlands road" },
			{ x = 53.5, y = 56.0, label = "Dun Algaz approach road" },
			{ x = 67.0, y = 44.0, label = "Dun Modr / East road" },
			{ x = 73.1, y = 46.2, label = "Grim Batol north pass" },
		},
		overlays = {
			["256:256:347:218"] = "1036", ["256:256:77:245"] = "1018", ["256:256:89:142"] = "1022",
			["256:256:507:115"] = "1016", ["256:256:401:21"] = "205", ["384:384:611:230"] = "1037",
			["256:256:349:115"] = "309", ["256:128:13:314"] = "150", ["256:256:527:264"] = "1020",
			["256:256:628:176"] = "1017", ["256:256:237:41"] = "1023", ["320:256:92:82"] = "1024",
			["256:256:456:125"] = "1025", ["256:256:470:371"] = "1021", ["256:256:247:205"] = "118",
		},
	},
	{
		mapID = 1416, continent = "EK", name = "Alterac Mountains", minLevel = 30, maxLevel = 40,
		starts = {
			{ id = "start1", label = "Hillsbrad Road (South)",   x = 51.8, y = 68.8 },
			{ id = "start2", label = "Chillwind Pass (East)",    x = 80.7, y = 34.2 },
			{ id = "start3", label = "Dalaran Crater (West)",    x = 14.0, y = 54.0 },
		},
		roads = {
			{ x = 51.0, y = 66.0, label = "South Alterac road" },
			{ x = 44.0, y = 52.0, label = "Central valley path" },
			{ x = 35.0, y = 60.0, label = "Lordamere east shore" },
			{ x = 64.0, y = 52.0, label = "Strahnbrad road" },
			{ x = 76.0, y = 38.0, label = "Chillwind Pass road" },
		},
		overlays = {
			["376:384:626:253"] = "1684,3486", ["256:288:399:380"] = "1679", ["288:256:334:162"] = "282,283",
			["426:461:0:207"] = "279", ["288:256:276:0"] = "1682", ["256:256:406:279"] = "1357",
			["256:190:225:478"] = "1677", ["256:256:317:372"] = "1683", ["256:288:196:131"] = "1681",
			["454:221:0:447"] = "278", ["256:256:270:197"] = "281", ["256:320:462:307"] = "1678",
			["384:320:549:105"] = "280", ["256:197:314:471"] = "1680", ["256:256:462:77"] = "284",
		},
	},
	{
		mapID = 1417, continent = "EK", name = "Arathi Highlands", minLevel = 30, maxLevel = 40,
		starts = {
			{ id = "start1", label = "Thoradin's Wall (West)",   x = 20.9, y = 30.6 },
			{ id = "start2", label = "Thandol Span (South)",     x = 45.4, y = 88.9 },
			{ id = "start3", label = "Refuge Pointe (Center)",   x = 45.8, y = 46.1 },
			{ id = "start4", label = "Hammerfall (NE)",          x = 73.1, y = 32.6 },
		},
		roads = {
			{ x = 24.0, y = 35.0, label = "Thoradin's Wall road" },
			{ x = 36.0, y = 45.0, label = "Northfold road" },
			{ x = 46.0, y = 49.0, label = "Refuge Pointe crossroads" },
			{ x = 46.0, y = 74.0, label = "Thandol Span road" },
			{ x = 62.0, y = 44.0, label = "Go'Shek Farm road" },
			{ x = 70.0, y = 36.0, label = "Hammerfall road" },
		},
		overlays = {
			["256:256:432:362"] = "316", ["256:256:232:145"] = "1858", ["256:256:558:112"] = "333",
			["256:256:286:310"] = "335", ["256:256:419:293"] = "336", ["256:256:138:54"] = "334",
			["256:256:472:165"] = "315", ["256:244:171:424"] = "327", ["256:256:531:276"] = "314",
			["256:256:656:119"] = "321", ["256:256:192:90"] = "313", ["256:256:370:186"] = "320",
			["256:256:108:287"] = "324", ["256:256:355:412"] = "880", ["256:256:87:138"] = "1857",
			["256:256:559:333"] = "317",
		},
	},
	{
		mapID = 1434, continent = "EK", name = "Stranglethorn Vale", minLevel = 30, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Duskwood Road (North)",    x = 39.2, y = 6.5 },
			{ id = "start2", label = "Grom'gol Base Camp (NW)",  x = 32.5, y = 29.3 },
			{ id = "start3", label = "Booty Bay (South)",        x = 27.5, y = 77.7 },
		},
		roads = {
			{ x = 38.0, y = 12.0, label = "Rebel Camp road" },
			{ x = 35.5, y = 24.0, label = "Nesingwary crossroads" },
			{ x = 32.5, y = 38.0, label = "Central jungle road" },
			{ x = 31.0, y = 54.0, label = "Gurubashi Arena road" },
			{ x = 31.5, y = 68.0, label = "South highway" },
			{ x = 28.0, y = 75.0, label = "Booty Bay tunnel" },
		},
		overlays = {
			["128:128:241:92"] = "123", ["128:256:371:129"] = "127", ["256:256:194:284"] = "1739",
			["256:128:203:433"] = "35", ["128:128:345:276"] = "310", ["128:128:260:132"] = "117",
			["128:128:314:493"] = "297", ["128:128:299:88"] = "125", ["256:256:388:0"] = "101",
			["128:128:331:59"] = "37", ["128:128:280:368"] = "1737", ["128:128:311:131"] = "129",
			["128:256:432:94"] = "105", ["128:128:211:359"] = "1738", ["256:128:269:26"] = "100",
			["256:128:284:0"] = "99", ["128:128:350:335"] = "311", ["128:128:306:301"] = "477",
			["128:256:196:3"] = "102", ["256:128:394:212"] = "103", ["256:256:235:189"] = "1741",
			["256:256:152:90"] = "104", ["128:128:387:64"] = "1740", ["256:246:229:422"] = "43",
			["128:128:364:231"] = "128", ["256:256:483:8"] = "19", ["128:128:156:42"] = "122",
		},
	},
	{
		mapID = 1418, continent = "EK", name = "Badlands", minLevel = 35, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Loch Modan Pass (North)",  x = 51.1, y = 14.8 },
			{ id = "start2", label = "Kargath (West)",           x = 4.5,  y = 44.9 },
			{ id = "start3", label = "Searing Gorge Pass (SW)",  x = 5.3,  y = 61.1 },
		},
		roads = {
			{ x = 51.0, y = 20.0, label = "North Badlands road" },
			{ x = 44.0, y = 38.0, label = "Central Badlands road" },
			{ x = 24.0, y = 48.0, label = "Kargath approach road" },
			{ x = 58.0, y = 52.0, label = "Hammertoe's / East road" },
			{ x = 53.0, y = 78.0, label = "South Badlands path" },
		},
		overlays = {
			["288:279:345:389"] = "345", ["256:256:325:148"] = "338", ["256:256:17:310"] = "337",
			["256:288:501:341"] = "342", ["256:240:12:428"] = "344", ["256:256:551:48"] = "341",
			["256:256:498:209"] = "1898", ["256:256:445:121"] = "346", ["256:256:0:148"] = "340",
			["384:512:611:110"] = "339", ["288:256:148:384"] = "1879", ["288:288:159:199"] = "1878",
			["256:256:389:7"] = "1897", ["256:256:349:256"] = "1877",
		},
	},
	{
		mapID = 1435, continent = "EK", name = "Swamp of Sorrows", minLevel = 35, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Deadwind Pass (West)",     x = 4.5,  y = 61.1 },
			{ id = "start2", label = "Stonard (Center)",         x = 46.1, y = 54.7 },
			{ id = "start3", label = "Blasted Lands Road (S)",   x = 33.4, y = 74.8 },
		},
		roads = {
			{ x = 14.0, y = 58.0, label = "Splinterspear road" },
			{ x = 32.0, y = 54.0, label = "Stonard west road" },
			{ x = 46.0, y = 56.0, label = "Stonard crossroads" },
			{ x = 62.0, y = 52.0, label = "Sunken Temple causeway" },
			{ x = 80.0, y = 45.0, label = "Misty Reed Strand road" },
		},
		overlays = {
			["384:320:492:0"] = "76", ["256:256:0:262"] = "1777", ["256:668:746:0"] = "300",
			["256:320:0:140"] = "116", ["320:288:565:218"] = "74", ["256:384:724:120"] = "1778",
			["288:256:129:236"] = "1780", ["384:256:552:378"] = "1797", ["384:320:279:237"] = "75",
			["256:256:171:145"] = "657", ["320:256:286:110"] = "1798",
		},
	},
	{
		mapID = 2548, continent = "EK", name = "Riverglades", minLevel = 35, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Blackrock Pass (West)",    x = 16.3, y = 69.0 },
			{ id = "start2", label = "Farholde Keep (South)",    x = 60.6, y = 81.6 },
			{ id = "start3", label = "Rog'mar (Center)",         x = 59.6, y = 45.1 },
			{ id = "start4", label = "Powderfuse Port (East)",   x = 80.5, y = 54.6 },
		},
		roads = {
			{ x = 25.0, y = 68.0, label = "West Riverglades road" },
			{ x = 45.0, y = 58.0, label = "Central river crossing" },
			{ x = 59.5, y = 48.0, label = "Rog'mar crossroads" },
			{ x = 60.0, y = 76.0, label = "Farholde approach road" },
			{ x = 75.0, y = 54.0, label = "Powderfuse Port road" },
		},
		overlays = {
			["277:291:493:0"] = "16726", ["382:302:25:320"] = "16737", ["241:241:544:427"] = "16724",
			["334:313:309:0"] = "17780", ["338:261:292:407"] = "16735", ["261:310:625:266"] = "16727",
			["213:200:504:215"] = "16743", ["230:274:371:215"] = "16723", ["220:186:499:330"] = "16729",
			["182:210:292:291"] = "16736", ["343:314:125:98"] = "16685", ["228:195:444:413"] = "16725",
			["323:318:633:52"] = "16731",
		},
	},
	{
		mapID = 1425, continent = "EK", name = "The Hinterlands", minLevel = 40, maxLevel = 50,
		starts = {
			{ id = "start1", label = "Aerie Peak (NW)",          x = 11.1, y = 46.1 },
			{ id = "start2", label = "Hillsbrad Pass (SW)",      x = 7.0,  y = 61.5 },
			{ id = "start3", label = "Revantusk Village (SE)",   x = 81.7, y = 81.9 },
		},
		roads = {
			{ x = 14.0, y = 48.0, label = "Aerie Peak road" },
			{ x = 28.0, y = 52.0, label = "Quel'Danil fork" },
			{ x = 44.0, y = 56.0, label = "Central Hinterlands road" },
			{ x = 60.0, y = 58.0, label = "Seradane / Jintha'Alor fork" },
			{ x = 76.0, y = 68.0, label = "East coast descent" },
		},
		overlays = {
			["256:256:13:245"] = "348", ["256:256:374:164"] = "1884", ["256:256:171:306"] = "1885",
			["256:288:505:333"] = "354", ["256:256:158:149"] = "1882", ["256:256:237:185"] = "350",
			["288:288:509:19"] = "356", ["256:256:240:387"] = "353", ["288:256:571:239"] = "1917",
			["256:256:512:232"] = "351", ["256:256:373:365"] = "355", ["256:256:408:260"] = "1886",
			["256:320:693:303"] = "307", ["256:256:319:302"] = "1883",
		},
	},
	{
		mapID = 1427, continent = "EK", name = "Searing Gorge", minLevel = 43, maxLevel = 50,
		starts = {
			{ id = "start1", label = "Thorium Point (NW)",       x = 37.9, y = 30.9 },
			{ id = "start2", label = "Badlands Pass (East)",     x = 68.8, y = 53.9 },
			{ id = "start3", label = "Blackrock Mountain (S)",   x = 34.8, y = 84.5 },
		},
		roads = {
			{ x = 37.0, y = 32.0, label = "Thorium Point ledge" },
			{ x = 30.0, y = 55.0, label = "West Searing Gorge path" },
			{ x = 44.0, y = 66.0, label = "Cauldron rim south" },
			{ x = 64.0, y = 55.0, label = "East Searing Gorge pass" },
			{ x = 62.0, y = 32.0, label = "Dustfire Valley north rim" },
		},
		overlays = {
			["288:256:77:366"] = "1957", ["512:384:422:8"] = "1959", ["512:512:85:30"] = "1442",
			["320:256:494:300"] = "247", ["320:256:545:407"] = "1958", ["512:384:250:170"] = "246",
			["384:280:247:388"] = "1444",
		},
	},
	{
		mapID = 1419, continent = "EK", name = "Blasted Lands", minLevel = 45, maxLevel = 55,
		starts = {
			{ id = "start1", label = "Swamp of Sorrows Gate (N)", x = 52.2, y = 11.0 },
			{ id = "start2", label = "Nethergarde Keep (NE)",     x = 65.5, y = 24.4 },
		},
		roads = {
			{ x = 52.0, y = 16.0, label = "Dreadmaul Hold road" },
			{ x = 62.0, y = 26.0, label = "Nethergarde approach" },
			{ x = 48.0, y = 34.0, label = "Central crossroads" },
			{ x = 54.0, y = 50.0, label = "Dark Portal road" },
		},
		overlays = {
			["256:256:310:133"] = "1441", ["256:256:361:15"] = "1437", ["256:256:361:195"] = "1439",
			["256:256:472:9"] = "1457", ["256:256:559:30"] = "1438", ["256:256:405:123"] = "2517",
			["256:256:501:140"] = "1440", ["288:256:453:259"] = "72", ["384:490:212:178"] = "73",
		},
	},
	{
		mapID = 1428, continent = "EK", name = "Burning Steppes", minLevel = 50, maxLevel = 58,
		starts = {
			{ id = "start1", label = "Redridge Pass (SE)",       x = 78.3, y = 77.8 },
			{ id = "start2", label = "Morgan's Vigil (East)",    x = 84.4, y = 68.3 },
			{ id = "start3", label = "Flame Crest (North)",      x = 65.6, y = 24.2 },
			{ id = "start4", label = "Blackrock Mountain (W)",   x = 30.0, y = 38.5 },
		},
		roads = {
			{ x = 80.0, y = 68.0, label = "Morgan's Vigil road" },
			{ x = 70.0, y = 52.0, label = "Pillar of Ash road" },
			{ x = 58.0, y = 34.0, label = "Flame Crest fork" },
			{ x = 42.0, y = 44.0, label = "Altar of Storms road" },
			{ x = 28.0, y = 46.0, label = "Blackrock approach" },
		},
		overlays = {
			["256:256:36:109"] = "255", ["256:288:173:101"] = "254", ["288:320:589:279"] = "2417",
			["256:288:334:114"] = "252", ["512:320:56:258"] = "2421", ["256:256:707:168"] = "249",
			["294:288:708:311"] = "2418", ["320:288:377:285"] = "253", ["288:288:513:99"] = "250",
			["280:384:722:46"] = "2420",
		},
	},
	{
		mapID = 1422, continent = "EK", name = "Western Plaguelands", minLevel = 51, maxLevel = 58,
		starts = {
			{ id = "start1", label = "The Bulwark (West)",       x = 28.6, y = 57.5 },
			{ id = "start2", label = "Chillwind Camp (South)",   x = 42.9, y = 85.0 },
			{ id = "start3", label = "Eastern Plaguelands (E)",  x = 69.7, y = 50.3 },
		},
		roads = {
			{ x = 32.0, y = 58.0, label = "Felstone road" },
			{ x = 43.0, y = 78.0, label = "Chillwind road" },
			{ x = 44.0, y = 60.0, label = "Andorhal west approach" },
			{ x = 54.0, y = 48.0, label = "Northridge road" },
			{ x = 66.0, y = 52.0, label = "Thondroril River crossing" },
		},
		overlays = {
			["256:256:137:293"] = "813", ["256:256:600:412"] = "2298", ["256:256:381:265"] = "200",
			["384:288:504:343"] = "2297", ["256:128:300:311"] = "199", ["256:256:520:250"] = "201",
			["384:288:307:16"] = "190", ["256:256:382:164"] = "192", ["288:256:260:355"] = "193",
			["320:206:355:462"] = "197", ["256:256:566:198"] = "198", ["256:256:451:323"] = "202",
			["256:384:590:86"] = "2620",
		},
	},
	{
		mapID = 1423, continent = "EK", name = "Eastern Plaguelands", minLevel = 53, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Thondroril Bridge (West)", x = 11.8, y = 61.5 },
			{ id = "start2", label = "Light's Hope Chapel (E)",  x = 71.7, y = 49.6 },
		},
		roads = {
			{ x = 16.0, y = 60.0, label = "Darrowshire road" },
			{ x = 32.0, y = 56.0, label = "Crown Guard Tower road" },
			{ x = 48.0, y = 54.0, label = "Corin's Crossing" },
			{ x = 52.0, y = 34.0, label = "Stratholme road" },
			{ x = 70.0, y = 50.0, label = "Light's Hope road" },
		},
		overlays = {
			["253:254:352:136"] = "2624", ["226:216:417:259"] = "2264", ["242:206:218:313"] = "2263",
			["231:231:213:405"] = "2262", ["193:200:508:160"] = "2271", ["260:283:409:353"] = "2621",
			["180:217:644:256"] = "2268", ["324:466:678:202"] = "16335", ["227:234:544:62"] = "2272",
			["258:237:386:34"] = "2275", ["361:289:125:28"] = "2277", ["256:160:341:0"] = "2276",
			["419:174:18:0"] = "2279", ["228:313:11:19"] = "2627", ["273:244:203:186"] = "2258",
			["207:255:534:247"] = "2623", ["239:283:86:221"] = "2260", ["393:349:609:0"] = "2270",
			["235:323:331:299"] = "2622", ["231:259:111:399"] = "2261", ["230:462:0:112"] = "2619",
			["286:289:542:366"] = "2266", ["309:172:485:0"] = "2273",
		},
	},
	{
		mapID = 1430, continent = "EK", name = "Deadwind Pass", minLevel = 55, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Duskwood Bridge (West)",   x = 32.0, y = 35.3 },
			{ id = "start2", label = "Swamp of Sorrows (East)",  x = 58.8, y = 42.2 },
		},
		roads = {
			{ x = 36.0, y = 38.0, label = "Deadman's Crossing" },
			{ x = 48.0, y = 48.0, label = "Central pass fork" },
			{ x = 47.0, y = 66.0, label = "Karazhan road" },
		},
		overlays = {
			["384:384:249:76"] = "2697", ["320:256:269:337"] = "2562", ["288:288:426:299"] = "2561",
		},
	},

	--------------------------------------------------------------------------------
	-- Kalimdor (24 zones)
	--------------------------------------------------------------------------------
	{
		mapID = 1411, continent = "KAL", name = "Durotar", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Valley of Trials (South)", x = 43.0, y = 68.5 },
			{ id = "start2", label = "Orgrimmar Gate (North)",   x = 45.5, y = 12.3 },
			{ id = "start3", label = "Barrens Bridge (West)",    x = 35.1, y = 42.4 },
		},
		roads = {
			{ x = 44.0, y = 60.0, label = "Valley of Trials road" },
			{ x = 51.0, y = 44.0, label = "Razor Hill crossroads" },
			{ x = 40.0, y = 42.0, label = "Barrens bridge road" },
			{ x = 48.0, y = 26.0, label = "Orgrimmar highway" },
		},
		overlays = {
			["256:256:427:78"] = "370", ["256:241:549:427"] = "368", ["256:128:413:476"] = "366",
			["512:256:244:0"] = "1637", ["256:256:432:170"] = "362", ["256:256:301:189"] = "816",
			["256:256:474:384"] = "367", ["128:128:464:33"] = "817", ["256:256:327:60"] = "369",
			["256:256:462:286"] = "372", ["256:256:355:320"] = "363",
		},
	},
	{
		mapID = 1412, continent = "KAL", name = "Mulgore", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Camp Narache (South)",     x = 44.8, y = 76.5 },
			{ id = "start2", label = "Thunder Bluff Lift (N)",   x = 39.5, y = 29.4 },
			{ id = "start3", label = "Great Gate (East)",        x = 64.9, y = 64.0 },
		},
		roads = {
			{ x = 45.0, y = 70.0, label = "Camp Narache road" },
			{ x = 47.0, y = 58.0, label = "Bloodhoof Village crossroads" },
			{ x = 56.0, y = 60.0, label = "Great Gate road" },
			{ x = 43.0, y = 44.0, label = "Thunder Bluff south road" },
			{ x = 42.0, y = 24.0, label = "North Mulgore plains" },
		},
		overlays = {
			["462:210:277:448"] = "220", ["171:231:262:349"] = "818", ["238:206:357:328"] = "222",
			["121:136:458:389"] = "396", ["253:151:494:381"] = "821", ["227:214:509:279"] = "360",
			["143:139:451:289"] = "224", ["220:214:419:170"] = "820", ["151:158:369:266"] = "397",
			["194:164:270:265"] = "404", ["284:204:250:131"] = "1638", ["159:157:339:71"] = "398",
			["180:181:496:119"] = "225", ["190:183:416:50"] = "819", ["303:225:218:0"] = "17045",
		},
	},
	{
		mapID = 1438, continent = "KAL", name = "Teldrassil", minLevel = 1, maxLevel = 10,
		starts = {
			{ id = "start1", label = "Shadowglen (NE)",          x = 58.5, y = 41.5 },
			{ id = "start2", label = "Darnassus Gate (West)",    x = 36.2, y = 54.4 },
			{ id = "start3", label = "Rut'theran Village (S)",   x = 58.4, y = 93.9 },
		},
		roads = {
			{ x = 57.0, y = 45.0, label = "Shadowglen exit road" },
			{ x = 55.5, y = 56.0, label = "Dolanaar crossroads" },
			{ x = 44.0, y = 54.0, label = "Darnassus avenue" },
			{ x = 55.0, y = 72.0, label = "South Teldrassil road" },
		},
		overlays = {
			["256:256:382:281"] = "736", ["320:256:101:247"] = "1657,1660,1662", ["256:128:462:323"] = "186",
			["256:128:368:443"] = "261", ["256:256:436:380"] = "259", ["128:256:335:313"] = "478",
			["128:120:494:548"] = "702", ["256:256:491:153"] = "188", ["256:256:561:292"] = "260",
			["256:256:272:127"] = "264", ["256:256:377:93"] = "266",
		},
	},
	{
		mapID = 2521, continent = "KAL", name = "Zephras Isle", minLevel = 1, maxLevel = 12,
		starts = {
			{ id = "start1", label = "Alliance Dock (SE)",       x = 65.8, y = 83.8 },
			{ id = "start2", label = "Horde Zeppelin (SE)",      x = 57.7, y = 81.0 },
			{ id = "start3", label = "Central Hub",              x = 48.0, y = 50.0 },
		},
		roads = {
			{ x = 60.0, y = 76.0, label = "Southern port road" },
			{ x = 50.0, y = 58.0, label = "Central crossroads" },
			{ x = 48.0, y = 36.0, label = "Northern ridge road" },
			{ x = 36.0, y = 50.0, label = "West Zephras path" },
		},
		overlays = {
			["209:191:600:357"] = "17675", ["146:180:460:453"] = "17684", ["141:147:415:289"] = "16636",
			["158:141:457:339"] = "17677", ["227:239:652:222"] = "16630", ["237:265:475:14"] = "16833",
			["290:217:494:122"] = "16631", ["302:257:248:192"] = "16624", ["207:185:526:252"] = "16629",
			["325:267:250:22"] = "16622", ["302:336:479:332"] = "16638,16628", ["198:152:298:351"] = "17674",
			["212:271:350:372"] = "16663", ["207:206:398:230"] = "16625", ["194:150:381:169"] = "17676",
		},
	},
	{
		mapID = 1439, continent = "KAL", name = "Darkshore", minLevel = 10, maxLevel = 20,
		starts = {
			{ id = "start1", label = "Auberdine (Center)",       x = 36.4, y = 45.6 },
			{ id = "start2", label = "Ashenvale Road (South)",   x = 43.3, y = 94.0 },
		},
		roads = {
			{ x = 46.0, y = 26.0, label = "North Darkshore road" },
			{ x = 39.0, y = 46.0, label = "Auberdine crossroads" },
			{ x = 40.0, y = 66.0, label = "Central coast road" },
			{ x = 41.0, y = 86.0, label = "Grove of the Ancients road" },
		},
		overlays = {
			["256:256:324:306"] = "447", ["256:256:318:162"] = "442", ["256:256:365:181"] = "446",
			["256:256:375:94"] = "456", ["256:256:305:412"] = "448", ["256:183:229:485"] = "450",
			["256:256:510:0"] = "443", ["256:160:329:508"] = "449", ["256:256:468:85"] = "444",
		},
	},
	{
		mapID = 1413, continent = "KAL", name = "The Barrens", minLevel = 10, maxLevel = 25,
		starts = {
			{ id = "start1", label = "Crossroads (North)",       x = 51.5, y = 30.4 },
			{ id = "start2", label = "Durotar Bridge (NE)",      x = 62.6, y = 19.2 },
			{ id = "start3", label = "Ratchet (East)",           x = 63.1, y = 37.1 },
			{ id = "start4", label = "The Great Lift (South)",   x = 44.1, y = 91.5 },
		},
		roads = {
			{ x = 49.0, y = 12.0, label = "Mor'shan Rampart road" },
			{ x = 58.0, y = 22.0, label = "Durotar road" },
			{ x = 51.5, y = 30.5, label = "The Crossroads" },
			{ x = 41.0, y = 29.0, label = "Stonetalon road" },
			{ x = 60.0, y = 36.0, label = "Ratchet road" },
			{ x = 47.0, y = 46.0, label = "Gold Road central" },
			{ x = 44.5, y = 59.0, label = "Camp Taurajo crossroads" },
			{ x = 45.0, y = 76.0, label = "South Gold Road" },
			{ x = 44.5, y = 89.0, label = "Great Lift approach" },
		},
		overlays = {
			["256:256:340:234"] = "1700", ["128:128:431:479"] = "359", ["256:128:335:462"] = "1701",
			["128:128:555:0"] = "381", ["128:256:442:298"] = "1698", ["256:128:365:350"] = "378",
			["128:128:419:63"] = "384", ["128:256:564:52"] = "379", ["256:256:355:402"] = "390",
			["128:128:492:63"] = "1704", ["128:128:306:130"] = "1702", ["256:256:365:177"] = "387",
			["256:128:527:307"] = "385", ["128:128:507:294"] = "1697", ["128:128:556:189"] = "392",
			["256:115:407:553"] = "1316", ["128:128:341:537"] = "1717", ["256:128:481:211"] = "388",
			["256:256:431:118"] = "380", ["256:256:317:29"] = "383", ["128:128:384:115"] = "386",
			["128:128:581:247"] = "391", ["128:128:412:0"] = "1703", ["256:128:456:0"] = "382",
			["256:128:498:119"] = "1699",
		},
	},
	{
		mapID = 1442, continent = "KAL", name = "Stonetalon Mountains", minLevel = 15, maxLevel = 27,
		starts = {
			{ id = "start1", label = "Barrens Road (SE)",        x = 80.2, y = 92.4 },
			{ id = "start2", label = "Sun Rock Retreat (SW)",    x = 45.2, y = 59.9 },
			{ id = "start3", label = "Stonetalon Peak (North)",  x = 36.5, y = 7.2 },
			{ id = "start4", label = "Desolace Pass (SW)",       x = 30.4, y = 75.4 },
		},
		roads = {
			{ x = 74.0, y = 84.0, label = "Malaka'jin road" },
			{ x = 64.0, y = 68.0, label = "Windshear Crag fork" },
			{ x = 52.0, y = 62.0, label = "Webwinder Path road" },
			{ x = 44.0, y = 44.0, label = "Mirkfallon Lake road" },
			{ x = 38.0, y = 20.0, label = "Stonetalon Peak trail" },
		},
		overlays = {
			["256:107:572:561"] = "2540", ["256:97:718:571"] = "2538", ["256:128:668:515"] = "2537",
			["128:86:663:582"] = "2539", ["256:256:390:145"] = "464", ["128:128:475:433"] = "2541",
			["288:256:247:0"] = "467", ["256:256:389:320"] = "460", ["256:384:210:234"] = "465",
			["288:384:457:282"] = "1076", ["320:288:553:197"] = "461",
		},
	},
	{
		mapID = 1440, continent = "KAL", name = "Ashenvale", minLevel = 18, maxLevel = 30,
		starts = {
			{ id = "start1", label = "Darkshore Road (NW)",      x = 29.1, y = 14.8 },
			{ id = "start2", label = "Astranaar (Center)",       x = 34.5, y = 48.0 },
			{ id = "start3", label = "Barrens Gate (SE)",        x = 68.6, y = 86.8 },
			{ id = "start4", label = "Azshara Road (East)",      x = 94.2, y = 47.3 },
		},
		roads = {
			{ x = 26.0, y = 24.0, label = "Maestra's Post road" },
			{ x = 35.0, y = 48.0, label = "Astranaar crossroads" },
			{ x = 52.0, y = 52.0, label = "Silverwind / Felwood fork" },
			{ x = 68.0, y = 62.0, label = "Splintertree Post crossroads" },
			{ x = 68.5, y = 80.0, label = "Mor'shan approach" },
			{ x = 86.0, y = 52.0, label = "Satyrnaar / Azshara road" },
		},
		overlays = {
			["256:256:272:251"] = "415", ["146:256:856:151"] = "438", ["256:242:547:426"] = "422",
			["256:256:713:344"] = "434", ["256:256:189:324"] = "417", ["256:256:392:218"] = "424",
			["128:256:131:137"] = "441", ["256:320:205:38"] = "413", ["288:256:356:347"] = "421",
			["256:256:597:258"] = "428", ["256:256:520:238"] = "426", ["288:256:694:225"] = "430",
			["256:256:463:141"] = "419", ["256:256:260:373"] = "418", ["256:256:104:259"] = "416",
			["256:256:19:28"] = "414", ["256:256:203:158"] = "2301", ["206:256:796:311"] = "437",
		},
	},
	{
		mapID = 1441, continent = "KAL", name = "Thousand Needles", minLevel = 25, maxLevel = 35,
		starts = {
			{ id = "start1", label = "The Great Lift (North)",   x = 32.2, y = 23.9 },
			{ id = "start2", label = "Freewind Post (Center)",   x = 45.0, y = 49.1 },
			{ id = "start3", label = "Feralas Road (NW)",        x = 8.3,  y = 11.9 },
			{ id = "start4", label = "Tanaris Pass (SE)",        x = 74.9, y = 93.3 },
		},
		roads = {
			{ x = 16.0, y = 20.0, label = "Highperch / West canyon road" },
			{ x = 32.0, y = 26.0, label = "Great Lift canyon floor" },
			{ x = 44.0, y = 46.0, label = "Freewind Post base" },
			{ x = 62.0, y = 58.0, label = "Shimmering Flats entrance" },
			{ x = 76.0, y = 76.0, label = "Mirage Raceway" },
		},
		overlays = {
			["320:320:0:0"] = "480", ["256:256:259:131"] = "2097", ["256:256:357:264"] = "484",
			["256:256:31:155"] = "482", ["256:256:391:192"] = "481", ["256:256:205:70"] = "485",
			["256:256:179:200"] = "483", ["320:368:610:300"] = "439", ["256:256:492:250"] = "2303",
		},
	},
	{
		mapID = 1443, continent = "KAL", name = "Desolace", minLevel = 30, maxLevel = 40,
		starts = {
			{ id = "start1", label = "Stonetalon Pass (North)",  x = 53.4, y = 5.9 },
			{ id = "start2", label = "Nijel's Point (NE)",       x = 64.7, y = 10.4 },
			{ id = "start3", label = "Shadowprey Village (SW)",  x = 21.6, y = 74.0 },
			{ id = "start4", label = "Feralas Road (South)",     x = 41.6, y = 94.4 },
		},
		roads = {
			{ x = 56.0, y = 16.0, label = "North Desolace road" },
			{ x = 52.0, y = 40.0, label = "Ghost Walker Post road" },
			{ x = 48.0, y = 62.0, label = "Kodo Graveyard road" },
			{ x = 32.0, y = 72.0, label = "Shadowprey road" },
			{ x = 45.0, y = 84.0, label = "Feralas pass road" },
		},
		overlays = {
			["256:256:311:61"] = "2405", ["256:242:293:426"] = "606", ["288:256:387:244"] = "596",
			["256:256:607:215"] = "609", ["256:256:555:181"] = "2407", ["256:288:590:365"] = "604",
			["288:288:399:380"] = "602", ["256:256:554:0"] = "608", ["128:128:241:6"] = "2406",
			["360:328:598:10"] = "603", ["256:224:690:444"] = "2198", ["256:256:167:389"] = "2408",
			["256:256:431:0"] = "2404", ["256:256:447:102"] = "599", ["256:288:212:215"] = "607",
		},
	},
	{
		mapID = 1445, continent = "KAL", name = "Dustwallow Marsh", minLevel = 35, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Barrens Road (West)",      x = 30.0, y = 47.1 },
			{ id = "start2", label = "Brackenwall Village (NW)", x = 35.6, y = 31.8 },
			{ id = "start3", label = "Theramore (East)",         x = 67.5, y = 51.2 },
		},
		roads = {
			{ x = 32.0, y = 44.0, label = "West marsh road" },
			{ x = 37.0, y = 34.0, label = "Brackenwall crossroads" },
			{ x = 50.0, y = 46.0, label = "Central marsh causeway" },
			{ x = 64.0, y = 50.0, label = "Theramore bridge" },
		},
		overlays = {
			["256:256:660:21"] = "2079", ["512:256:239:189"] = "2302,501,517", ["288:288:230:0"] = "496,499,507",
			["256:256:257:313"] = "509,508,498,510", ["256:256:534:224"] = "513,503",
			["288:256:367:381"] = "511,517", ["256:320:422:0"] = "502,518,504,516",
		},
	},
	{
		mapID = 2652, continent = "KAL", name = "Shen'dralas", minLevel = 35, maxLevel = 45,
		starts = {
			{ id = "start1", label = "Valley of Bones (North)",  x = 30.0, y = 6.0 },
			{ id = "start2", label = "Central Crossroads",       x = 50.0, y = 50.0 },
		},
		roads = {
			{ x = 35.0, y = 18.0, label = "Valley of Bones road" },
			{ x = 32.0, y = 48.0, label = "West Shen'dralas path" },
			{ x = 50.0, y = 50.0, label = "Central Shen'dralas road" },
			{ x = 66.0, y = 46.0, label = "East Shen'dralas path" },
		},
		overlays = {
			["334:415:583:0"] = "16677", ["327:488:339:180"] = "16651", ["316:301:150:178"] = "16678",
			["317:331:570:323"] = "16742", ["257:229:495:255"] = "16675", ["344:306:125:362"] = "16676",
			["620:344:81:0"] = "2657",
		},
	},
	{
		mapID = 1444, continent = "KAL", name = "Feralas", minLevel = 40, maxLevel = 50,
		starts = {
			{ id = "start1", label = "Desolace Road (North)",    x = 44.9, y = 7.7 },
			{ id = "start2", label = "Thalanaar (East)",         x = 89.5, y = 45.9 },
			{ id = "start3", label = "Camp Mojache (East-Ctr)",  x = 75.4, y = 44.3 },
			{ id = "start4", label = "Feathermoon Dock (West)",  x = 43.1, y = 42.8 },
		},
		roads = {
			{ x = 48.0, y = 18.0, label = "Twin Colossals road" },
			{ x = 52.0, y = 38.0, label = "Dire Maul crossroads" },
			{ x = 44.0, y = 44.0, label = "Forgotten Coast dock road" },
			{ x = 74.0, y = 45.0, label = "Camp Mojache road" },
			{ x = 86.0, y = 44.0, label = "Thalanaar pass" },
		},
		overlays = {
			["256:256:689:233"] = "1099", ["256:256:454:201"] = "2577", ["128:128:486:329"] = "1105",
			["128:256:478:386"] = "1106", ["256:256:690:141"] = "1103", ["128:256:623:167"] = "1100",
			["256:293:192:375"] = "1121", ["251:256:751:198"] = "1137", ["128:128:493:70"] = "1113",
			["256:256:540:320"] = "2522", ["256:256:305:0"] = "1114", ["256:256:208:234"] = "1120",
			["256:128:454:0"] = "1111", ["256:320:404:256"] = "1108", ["288:256:319:75"] = "1119",
			["256:256:618:298"] = "1101",
		},
	},
	{
		mapID = 1446, continent = "KAL", name = "Tanaris", minLevel = 40, maxLevel = 50,
		starts = {
			{ id = "start1", label = "Thousand Needles Pass (N)", x = 50.6, y = 24.4 },
			{ id = "start2", label = "Gadgetzan (North)",         x = 51.3, y = 27.5 },
			{ id = "start3", label = "Un'Goro Ramp (West)",       x = 27.1, y = 57.7 },
		},
		roads = {
			{ x = 52.0, y = 28.0, label = "Gadgetzan crossroads" },
			{ x = 64.0, y = 26.0, label = "Steamwheedle Port road" },
			{ x = 44.0, y = 44.0, label = "Noonshade / Central road" },
			{ x = 32.0, y = 54.0, label = "Un'Goro pass road" },
			{ x = 52.0, y = 66.0, label = "South desert path" },
		},
		overlays = {
			["256:256:363:194"] = "1939", ["128:256:473:234"] = "1938", ["256:256:561:256"] = "2300",
			["256:256:325:289"] = "983", ["256:256:395:346"] = "984", ["256:256:421:91"] = "976",
			["256:157:445:511"] = "987", ["256:256:629:220"] = "1336", ["128:256:533:104"] = "1937",
			["256:256:299:100"] = "979", ["256:256:499:293"] = "1940", ["256:256:323:359"] = "992",
			["256:256:592:75"] = "977", ["256:256:449:372"] = "981", ["256:256:252:199"] = "982",
			["256:256:203:286"] = "980", ["256:234:291:434"] = "990", ["256:256:509:168"] = "985",
			["128:256:611:147"] = "986", ["256:256:254:0"] = "978",
		},
	},
	{
		mapID = 1447, continent = "KAL", name = "Azshara", minLevel = 45, maxLevel = 55,
		starts = {
			{ id = "start1", label = "Ashenvale Road (SW)",      x = 11.5, y = 76.0 },
			{ id = "start2", label = "Valormok (West)",          x = 22.0, y = 49.7 },
		},
		roads = {
			{ x = 14.0, y = 74.0, label = "Talrendis Point road" },
			{ x = 23.0, y = 52.0, label = "Valormok crossroads" },
			{ x = 36.0, y = 50.0, label = "Central Azshara road" },
			{ x = 52.0, y = 54.0, label = "Ruins of Eldarath road" },
			{ x = 50.0, y = 26.0, label = "North ridge road" },
		},
		overlays = {
			["288:320:479:201"] = "1227", ["256:256:644:40"] = "2497", ["256:256:191:369"] = "1233",
			["256:256:77:331"] = "1236", ["576:256:366:0"] = "1230", ["320:239:296:429"] = "1234",
			["256:256:478:44"] = "1219", ["256:128:552:499"] = "1232", ["288:288:238:221"] = "1221",
			["256:246:35:422"] = "1235", ["384:256:389:353"] = "1231", ["256:256:681:153"] = "1226",
			["256:256:499:119"] = "1220", ["512:128:396:540"] = "1256", ["256:256:404:194"] = "1228",
			["256:288:250:106"] = "1769", ["128:256:818:107"] = "1229", ["256:256:422:95"] = "1225",
			["256:256:84:229"] = "1237",
		},
	},
	{
		mapID = 1448, continent = "KAL", name = "Felwood", minLevel = 48, maxLevel = 55,
		starts = {
			{ id = "start1", label = "Ashenvale Road (South)",   x = 54.5, y = 89.2 },
			{ id = "start2", label = "Bloodvenom Post (Center)", x = 34.4, y = 53.9 },
			{ id = "start3", label = "Timbermaw Hold (North)",   x = 65.0, y = 8.3 },
		},
		roads = {
			{ x = 53.0, y = 84.0, label = "Emerald Sanctuary road" },
			{ x = 44.0, y = 66.0, label = "South Felwood highway" },
			{ x = 41.0, y = 50.0, label = "Bloodvenom crossroads" },
			{ x = 50.0, y = 32.0, label = "North Felwood highway" },
			{ x = 62.0, y = 14.0, label = "Timbermaw approach" },
		},
		overlays = {
			["256:256:292:263"] = "1765", ["256:135:408:533"] = "1761", ["256:239:405:429"] = "2479",
			["256:256:483:0"] = "1762", ["256:256:420:54"] = "1767", ["256:203:332:465"] = "2480",
			["256:256:330:29"] = "2618", ["256:128:271:331"] = "1763", ["256:159:496:509"] = "2478",
			["256:256:297:381"] = "2481", ["256:256:307:123"] = "1766", ["256:256:548:90"] = "1998",
		},
	},
	{
		mapID = 1449, continent = "KAL", name = "Un'Goro Crater", minLevel = 48, maxLevel = 55,
		starts = {
			{ id = "start1", label = "Tanaris Ramp (East)",      x = 70.5, y = 78.6 },
			{ id = "start2", label = "Marshal's Refuge (North)", x = 45.3, y = 6.0 },
			{ id = "start3", label = "Silithus Path (NW)",       x = 29.4, y = 22.3 },
		},
		roads = {
			{ x = 66.0, y = 74.0, label = "East ramp perimeter" },
			{ x = 64.0, y = 44.0, label = "East crater trail" },
			{ x = 47.0, y = 14.0, label = "Marshal's Refuge trail" },
			{ x = 32.0, y = 32.0, label = "West crater trail" },
			{ x = 46.0, y = 78.0, label = "South crater trail" },
		},
		overlays = {
			["320:288:367:178"] = "537", ["320:384:121:151"] = "543", ["288:288:582:67"] = "1943",
			["576:288:160:6"] = "538", ["384:288:158:368"] = "539", ["320:384:560:240"] = "1942",
			["384:288:367:380"] = "540",
		},
	},
	{
		mapID = 1450, continent = "KAL", name = "Moonglade", minLevel = 1, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Timbermaw Tunnel (SW)",    x = 35.7, y = 72.4 },
			{ id = "start2", label = "Nighthaven (Center)",      x = 48.1, y = 67.3 },
		},
		roads = {
			{ x = 38.0, y = 66.0, label = "Nighthaven road" },
			{ x = 52.0, y = 46.0, label = "Lake Elune'ara shore" },
		},
		overlays = {
			["576:512:244:89"] = "493,656,2362,2361",
		},
	},
	{
		mapID = 1451, continent = "KAL", name = "Silithus", minLevel = 55, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Un'Goro Path (NE)",        x = 82.4, y = 16.0 },
			{ id = "start2", label = "Cenarion Hold (Center)",   x = 49.5, y = 35.5 },
		},
		roads = {
			{ x = 76.0, y = 22.0, label = "Valor's Rest road" },
			{ x = 51.0, y = 36.0, label = "Cenarion Hold crossroads" },
			{ x = 44.0, y = 62.0, label = "Central desert road" },
			{ x = 32.0, y = 84.0, label = "Gates of Ahn'Qiraj road" },
		},
		overlays = {
			["512:320:264:11"] = "2742", ["512:384:244:284"] = "2744", ["384:512:96:143"] = "2743",
			["384:384:499:64"] = "2738", ["320:288:103:23"] = "2740", ["288:256:115:412"] = "2737",
			["320:256:343:196"] = "2739",
		},
	},
	{
		mapID = 1452, continent = "KAL", name = "Winterspring", minLevel = 55, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Timbermaw Tunnel (West)",  x = 27.9, y = 34.5 },
			{ id = "start2", label = "Everlook (Center)",        x = 61.5, y = 36.5 },
		},
		roads = {
			{ x = 32.0, y = 38.0, label = "Timbermaw road" },
			{ x = 46.0, y = 42.0, label = "Donova's Post road" },
			{ x = 61.0, y = 37.0, label = "Everlook crossroads" },
			{ x = 59.0, y = 58.0, label = "South Winterspring road" },
			{ x = 55.0, y = 20.0, label = "North Winterspring road" },
		},
		overlays = {
			["256:227:447:441"] = "2256,16005", ["256:256:509:107"] = "2255", ["256:256:222:172"] = "2246",
			["256:256:368:7"] = "2241", ["256:256:523:376"] = "2249", ["128:256:611:242"] = "2247",
			["256:256:401:198"] = "2251", ["256:256:493:258"] = "2245", ["256:256:593:340"] = "2250",
			["256:256:392:137"] = "2253", ["256:256:555:27"] = "2242", ["256:128:229:243"] = "2243",
			["256:128:617:158"] = "2244",
		},
	},
	{
		mapID = 2482, continent = "KAL", name = "Mount Hyjal", minLevel = 60, maxLevel = 60,
		starts = {
			{ id = "start1", label = "Summit of Eternity (East)", x = 68.6, y = 44.1 },
			{ id = "start2", label = "Tainted Foothills (South)", x = 55.1, y = 82.5 },
		},
		roads = {
			{ x = 64.0, y = 44.0, label = "Summit road" },
			{ x = 52.0, y = 54.0, label = "Central Hyjal path" },
			{ x = 55.0, y = 76.0, label = "Foothills trail" },
		},
		overlays = {
			["321:362:195:110"] = "17145", ["361:334:379:79"] = "16866", ["258:338:0:197"] = "16848",
			["307:287:313:381"] = "17050", ["430:305:42:363"] = "17144", ["218:247:138:213"] = "16868",
			["254:214:380:285"] = "16867", ["390:395:612:69"] = "16849", ["502:340:488:328"] = "16853",
		},
	},
}

Data.ZonesByMap = {}
Data.ZonesByContinent = { EK = {}, KAL = {} }

for _, raw in ipairs(RAW_ZONES) do
	local areas = {}
	for key, areaStr in pairs(raw.overlays) do
		local cx, cy = ParseOverlayCenter(key)
		if cx and cy then
			local primaryID, allIDs = ParseAreaIDs(areaStr)
			areas[#areas + 1] = {
				key = key,
				areaID = primaryID,
				areaIDs = allIDs,
				x = cx,
				y = cy,
			}
		end
	end
	table.sort(areas, function(a, b) return (a.areaID or 0) < (b.areaID or 0) end)

	local zone = {
		mapID = raw.mapID,
		continent = raw.continent,
		name = raw.name,
		minLevel = raw.minLevel or 1,
		maxLevel = raw.maxLevel or 60,
		starts = raw.starts or {},
		roads = raw.roads or {},
		areas = areas,
	}
	Data.ZonesByMap[zone.mapID] = zone
	local list = Data.ZonesByContinent[zone.continent]
	if list then
		list[#list + 1] = zone
	end
end

function Data.GetZone(mapID)
	return Data.ZonesByMap[mapID]
end

function Data.GetZones(continent)
	return Data.ZonesByContinent[continent] or {}
end

local function ExtractVecXY(v)
	if type(v) ~= "table" then return nil end
	if v.GetXY then
		local ok, x, y = pcall(v.GetXY, v)
		if ok and type(x) == "number" and type(y) == "number" then return x, y end
	end
	if type(v.x) == "number" and type(v.y) == "number" then
		return v.x, v.y
	end
	return nil
end

local mapCoordCache = {}
function Data.GetAreaMapCoords(mapID, area)
	if not area then return 50, 50 end
	local cacheKey = tostring(mapID) .. ":" .. tostring(area.key)
	local cached = mapCoordCache[cacheKey]
	if cached then return cached[1], cached[2] end

	local worldCoords = Data.AreaWorldCoords
	if worldCoords and C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D then
		local ids = area.areaIDs or { area.areaID }
		for _, aid in ipairs(ids) do
			local wc = aid and worldCoords[aid]
			if wc then
				local inst, wx, wy = wc[1], wc[2], wc[3]
				local vec = CreateVector2D(wx, wy)
				local ok, first, second = pcall(C_Map.GetMapPosFromWorldPos, inst, vec, mapID)
				if ok then
					local mx, my = ExtractVecXY(first)
					if not mx then mx, my = ExtractVecXY(second) end
					if mx and my and mx >= 0 and mx <= 1 and my >= 0 and my <= 1 then
						local px = math.floor(mx * 10000 + 0.5) / 100
						local py = math.floor(my * 10000 + 0.5) / 100
						mapCoordCache[cacheKey] = { px, py }
						return px, py
					end
				end
			end
		end
	end

	return area.x, area.y
end

local boundaryCoordCache = {}
function Data.GetAreaBoundaryPoints(mapID, area)
	if not area then return nil end
	local cacheKey = tostring(mapID) .. ":" .. tostring(area.key)
	local cached = boundaryCoordCache[cacheKey]
	if cached ~= nil then
		return cached or nil
	end

	local boundsTable = Data.AreaBounds
	if not (boundsTable and C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then
		return nil
	end

	local pts = {}
	local ids = area.areaIDs or { area.areaID }
	for _, aid in ipairs(ids) do
		local entry = aid and boundsTable[aid]
		if entry and #entry >= 3 then
			local inst = entry[1]
			for i = 2, #entry - 1, 2 do
				local vec = CreateVector2D(entry[i], entry[i + 1])
				local ok, first, second = pcall(C_Map.GetMapPosFromWorldPos, inst, vec, mapID)
				if ok then
					local mx, my = ExtractVecXY(first)
					if not mx then mx, my = ExtractVecXY(second) end
					if mx and my and mx >= 0 and mx <= 1 and my >= 0 and my <= 1 then
						local px = math.floor(mx * 10000 + 0.5) / 100
						local py = math.floor(my * 10000 + 0.5) / 100
						pts[#pts + 1] = { x = px, y = py }
					end
				end
			end
		end
	end

	if #pts > 0 then
		boundaryCoordCache[cacheKey] = pts
		return pts
	end
	boundaryCoordCache[cacheKey] = false
	return nil
end

-- Mandatory terrain/mountain-pass approach sequences keyed by areaID.
-- Always applied so impassable cliffs/mountains are routed around.
Data.AreaApproaches = {
	[188] = { -- Shadowglen (Teldrassil): enclosed valley; enter from Dolanaar road
		{ x = 62.0, y = 51.0, label = "Shadowglen entrance", text = "Follow road through Dolanaar to Shadowglen entrance" },
	},
	[856] = { -- Twilight Grove (Duskwood): crater walls surround it; enter via south path
		{ x = 47.0, y = 62.0, label = "Twilight Grove entrance path" },
	},
	[1037] = { -- Grim Batol (Wetlands): mountains block south/west; must approach from north
		{ x = 53.5, y = 56.0, label = "Wetlands main road (north of Dun Algaz)" },
		{ x = 67.0, y = 44.0, label = "East Wetlands road" },
		{ x = 73.1, y = 46.2, label = "Grim Batol north pass" },
	},
	[2241] = { -- Frostsaber Rock (Winterspring): mountain wall blocks direct west from Hidden Grove
		{ x = 62.0, y = 23.0, label = "Hidden Grove tunnel exit" },
		{ x = 55.0, y = 21.0, label = "North Winterspring road (west)" },
		{ x = 50.0, y = 17.0, label = "Frostsaber Rock trailhead" },
	},
	[2242] = { -- Hidden Grove (Winterspring): enclosed valley entered via south tunnel
		{ x = 62.0, y = 23.0, label = "Hidden Grove tunnel entrance" },
	},
	[2273] = { -- Zul'Mashar (Eastern Plaguelands): mountain ridge blocks direct north from Fungal Vale
		{ x = 54.0, y = 54.0, label = "Corin's Crossing road" },
		{ x = 55.0, y = 18.0, label = "Zul'Mashar south ramp" },
	},
}

-- High-danger area warnings keyed by areaID (shown in Route Guide step text).
-- Entries may be a string (shown to all) or { faction = "Alliance"|"Horde", text = "..." }.
Data.AreaWarnings = {
	-- Neutral / elite hazards
	[1037] = "DANGER: Lv 58-60 Elites (unsafe unless Lv 60 w/ stealth)",

	-- Alliance warnings (Horde-guarded towns, outposts & capitals)
	-- Eastern Kingdoms
	[154]   = { faction = "Alliance", text = "DANGER (Alliance): Lv 55 Horde gate guards see through stealth" }, -- Deathknell
	[159]   = { faction = "Alliance", text = "DANGER (Alliance): Lv 55 Horde guards see through stealth" },      -- Brill
	[153]   = { faction = "Alliance", text = "DANGER (Alliance): Lv 55+ Horde capital guards see through stealth" }, -- Ruins of Lordaeron / Undercity
	[228]   = { faction = "Alliance", text = "DANGER (Alliance): Lv 55 Horde guards see through stealth" },      -- The Sepulcher
	[272]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Tarren Mill
	[321]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Hammerfall
	[340]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Kargath
	[75]    = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Stonard
	[117]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Grom'gol Base Camp
	[813]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards nearby" },                         -- The Bulwark
	[16743] = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Rog'mar (Riverglades)
	-- Kalimdor
	[363]   = { faction = "Alliance", text = "DANGER (Alliance): Horde starter guards nearby" },                 -- Valley of Trials
	[367]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards nearby" },                         -- Sen'jin Village
	[362]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Razor Hill
	[1637]  = { faction = "Alliance", text = "DANGER (Alliance): Lv 55+ Horde capital guards see through stealth" }, -- Orgrimmar
	[220]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Camp Narache / Red Cloud Mesa
	[222]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Bloodhoof Village
	[1638]  = { faction = "Alliance", text = "DANGER (Alliance): Lv 55+ Horde capital guards see through stealth" }, -- Thunder Bluff
	[380]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- The Crossroads
	[378]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Camp Taurajo
	[414]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- The Zoram Strand / Zoram'gar Outpost
	[437]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards nearby" },                         -- Warsong Lumber Camp
	[460]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Sun Rock Retreat
	[484]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Freewind Post
	[2408]  = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Shadowprey Village
	[496]   = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Brackenwall Village
	[1099]  = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Camp Mojache
	[1237]  = { faction = "Alliance", text = "DANGER (Alliance): Horde guards see through stealth" },            -- Valormok

	-- Horde warnings (Alliance-guarded towns, outposts & capitals)
	-- Eastern Kingdoms
	[9]     = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Northshire Valley
	[87]    = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Goldshire
	[88]    = { faction = "Horde", text = "DANGER (Horde): Alliance guards nearby" },                            -- Eastvale Logging Camp
	[1519]  = { faction = "Horde", text = "DANGER (Horde): Lv 55+ Alliance capital guards see through stealth" }, -- Stormwind City
	[132]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards nearby" },                            -- Coldridge Valley
	[131]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Kharanos
	[1537]  = { faction = "Horde", text = "DANGER (Horde): Lv 55+ Alliance capital guards see through stealth" }, -- Ironforge / Gates of Ironforge
	[108]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Sentinel Hill
	[144]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Thelsamar
	[69]    = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Lakeshire
	[42]    = { faction = "Horde", text = "DANGER (Horde): Lv 55 Night Watch guards see through stealth" },      -- Darkshire
	[150]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Menethil Harbor
	[271]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Southshore
	[1684]  = { faction = "Horde", text = "DANGER (Horde): Alliance Chillwind Camp guards nearby" },             -- Chillwind Point
	[320]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Refuge Pointe
	[348]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance gryphon guards see through stealth" }, -- Aerie Peak
	[1438]  = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Nethergarde Keep
	[2418]  = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Morgan's Vigil
	[16724] = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Farholde Keep (Riverglades)
	-- Kalimdor
	[188]   = { faction = "Horde", text = "DANGER (Horde): Alliance starter guards nearby" },                    -- Shadowglen
	[186]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Dolanaar
	[1657]  = { faction = "Horde", text = "DANGER (Horde): Lv 55+ Alliance capital guards see through stealth" }, -- Darnassus
	[702]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Rut'theran Village
	[442]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Auberdine
	[413]   = { faction = "Horde", text = "DANGER (Horde): Alliance sentinel guards nearby" },                   -- Maestra's Post
	[415]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Astranaar
	[467]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Stonetalon Peak
	[608]   = { faction = "Horde", text = "DANGER (Horde): Alliance guards see through stealth" },               -- Nijel's Point
	[513]   = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Theramore Isle
	[1120]  = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance Sentinels see through stealth" },      -- Sardor Isle / Feathermoon Stronghold
	[1998]  = { faction = "Horde", text = "DANGER (Horde): Lv 55 Alliance guards see through stealth" },         -- Talonbranch Glade
}

-- Bidirectional zone border connections: { mapA, ax, ay, mapB, bx, by, passLabel }
Data.ZoneConnections = {
	-- Eastern Kingdoms
	{ 1429, 24.0, 75.0, 1436, 61.0, 18.5 }, -- Elwynn <-> Westfall
	{ 1429, 43.0, 92.5, 1431, 44.5, 12.0 }, -- Elwynn <-> Duskwood
	{ 1429, 93.5, 73.0, 1433, 15.0, 72.0 }, -- Elwynn <-> Redridge
	{ 1436, 63.0, 62.0, 1431, 8.5,  59.0 }, -- Westfall <-> Duskwood
	{ 1431, 44.8, 86.5, 1434, 42.5, 3.5  }, -- Duskwood <-> Stranglethorn Vale
	{ 1431, 92.0, 43.0, 1430, 14.5, 48.0 }, -- Duskwood <-> Deadwind Pass
	{ 1430, 58.5, 41.0, 1435, 6.5,  61.0 }, -- Deadwind Pass <-> Swamp of Sorrows
	{ 1435, 34.5, 88.5, 1419, 52.0, 10.5 }, -- Swamp of Sorrows <-> Blasted Lands
	{ 1433, 46.5, 8.5,  1428, 78.0, 77.0, "Blackrock Pass" }, -- Redridge <-> Burning Steppes
	{ 1433, 44.8, 9.8,  2548, 16.3, 69.0, "Blackrock Pass" }, -- Redridge <-> Riverglades
	{ 1428, 29.5, 38.0, 1427, 35.0, 84.5, "Blackrock Mountain" }, -- Burning Steppes <-> Searing Gorge
	{ 1427, 73.5, 76.5, 1418, 2.5,  62.0 }, -- Searing Gorge <-> Badlands
	{ 1418, 51.5, 8.5,  1432, 46.5, 86.5 }, -- Badlands <-> Loch Modan
	{ 1418, 54.8, 92.5, 2548, 32.0, 30.2, "Twilight's Shroud" }, -- Badlands <-> Riverglades
	{ 1432, 25.0, 17.5, 1437, 53.8, 70.5, "Dun Algaz" },    -- Loch Modan <-> Wetlands
	{ 1432, 18.5, 62.0, 1426, 85.0, 51.0, "South Gate Pass" }, -- Loch Modan <-> Dun Morogh
	{ 1437, 51.0, 8.5,  1417, 45.5, 89.0, "Thandol Span" }, -- Wetlands <-> Arathi Highlands
	{ 1417, 21.0, 31.5, 1424, 85.5, 48.0, "Thoradin's Wall" }, -- Arathi <-> Hillsbrad Foothills
	{ 1424, 84.0, 32.5, 1425, 7.0,  61.5 }, -- Hillsbrad <-> The Hinterlands
	{ 1424, 55.5, 11.5, 1416, 51.0, 85.0 }, -- Hillsbrad <-> Alterac Mountains
	{ 1424, 14.5, 45.5, 1421, 67.0, 80.5 }, -- Hillsbrad <-> Silverpine Forest
	{ 1421, 65.5, 7.0,  1420, 54.5, 73.0 }, -- Silverpine <-> Tirisfal Glades
	{ 1420, 83.4, 70.6, 1422, 28.6, 57.5, "The Bulwark" },  -- Tirisfal <-> Western Plaguelands
	{ 1416, 80.7, 34.2, 1422, 43.5, 86.5, "Chillwind Pass" }, -- Alterac <-> Western Plaguelands
	{ 1422, 65.3, 86.4, 1425, 24.1, 30.4, "Hinterlands Pass" }, -- Western Plaguelands <-> The Hinterlands
	{ 1422, 69.5, 50.0, 1423, 8.0,  66.0, "Thondroril River Bridge" }, -- Western Plaguelands <-> Eastern Plaguelands

	-- Kalimdor
	{ 1411, 35.0, 42.0, 1413, 62.5, 20.5 }, -- Durotar <-> The Barrens
	{ 1413, 41.5, 58.5, 1412, 68.5, 60.5, "The Great Gate" }, -- The Barrens <-> Mulgore
	{ 1413, 48.5, 5.5,  1440, 68.0, 86.0, "Mor'shan Rampart" }, -- The Barrens <-> Ashenvale
	{ 1413, 35.5, 27.5, 1442, 80.5, 86.0 }, -- The Barrens <-> Stonetalon Mountains
	{ 1413, 44.5, 91.5, 1441, 31.8, 23.8, "The Great Lift" }, -- The Barrens <-> Thousand Needles
	{ 1413, 49.5, 76.0, 1445, 29.5, 47.5 }, -- The Barrens <-> Dustwallow Marsh
	{ 1438, 54.9, 96.0, 1439, 33.2, 40.0 }, -- Teldrassil <-> Darkshore (Boat)
	{ 1440, 28.0, 14.0, 1439, 43.5, 95.0 }, -- Ashenvale <-> Darkshore
	{ 1440, 55.5, 28.0, 1448, 54.5, 94.0 }, -- Ashenvale <-> Felwood
	{ 1440, 94.5, 48.0, 1447, 11.5, 77.5 }, -- Ashenvale <-> Azshara
	{ 1442, 78.2, 42.8, 1440, 42.3, 71.1, "Talondeep Path" }, -- Stonetalon <-> Ashenvale
	{ 1442, 30.0, 80.0, 1443, 53.5, 5.5  }, -- Stonetalon <-> Desolace
	{ 1443, 42.0, 96.0, 1444, 45.0, 10.0 }, -- Desolace <-> Feralas
	{ 1443, 64.4, 81.8, 2652, 30.0, 6.0, "Valley of Bones" }, -- Desolace <-> Shen'dralas
	{ 1444, 89.5, 46.0, 1441, 8.5,  11.5 }, -- Feralas <-> Thousand Needles
	{ 1441, 75.0, 96.5, 1446, 51.0, 14.5 }, -- Thousand Needles <-> Tanaris
	{ 1446, 27.0, 57.5, 1449, 71.5, 76.5 }, -- Tanaris <-> Un'Goro Crater
	{ 1449, 29.0, 78.0, 1451, 81.5, 18.0 }, -- Un'Goro Crater <-> Silithus
	{ 1448, 65.0, 7.5,  1450, 36.0, 68.0, "Timbermaw Hold" }, -- Felwood <-> Moonglade
	{ 1448, 65.0, 7.5,  1452, 27.5, 35.0, "Timbermaw Hold" }, -- Felwood <-> Winterspring
	{ 1452, 60.0, 75.0, 2482, 55.1, 82.5 }, -- Winterspring <-> Mount Hyjal
}

-- Lead-in road steps for cross-zone border transitions keyed by "fromMap:toMap".
Data.BorderApproaches = {
	["1433:2548"] = { -- Redridge Mountains -> Riverglades via main north road & Blackrock Pass
		{ x = 38.0, y = 44.0, label = "Redridge Canyons north road" },
		{ x = 42.0, y = 20.0, label = "Alther's Mill / Blackrock Pass road" },
	},
	["1435:1419"] = { -- Swamp of Sorrows -> Blasted Lands via south road fork
		{ x = 35.0, y = 59.0, label = "Swamp of Sorrows south road fork" },
	},
	["1440:1448"] = { -- Ashenvale -> Felwood via Astranaar & Raynewood Retreat road around northern mountains
		{ x = 36.0, y = 49.0, label = "Astranaar crossroads" },
		{ x = 60.5, y = 51.5, label = "Raynewood Retreat road" },
	},
	["1440:1439"] = { -- Ashenvale -> Darkshore via Raynewood Retreat & Astranaar road around northern mountains
		{ x = 60.5, y = 51.5, label = "Raynewood Retreat road" },
		{ x = 36.0, y = 49.0, label = "Astranaar crossroads" },
	},
}

-- Faction flight masters per zone: { side = "A"|"H"|"AH", x, y, name }
Data.FlightPoints = {
	-- Eastern Kingdoms
	[1417] = { { side = "A", x = 45.7, y = 46.1, name = "Refuge Pointe" }, { side = "H", x = 73.0, y = 32.7, name = "Hammerfall" } },
	[1418] = { { side = "H", x = 4.0, y = 44.8, name = "Kargath" } },
	[1419] = { { side = "A", x = 65.5, y = 24.3, name = "Nethergarde Keep" } },
	[1421] = { { side = "H", x = 45.6, y = 42.6, name = "The Sepulcher" } },
	[1422] = { { side = "A", x = 42.9, y = 85.1, name = "Chillwind Camp" } },
	[1423] = { { side = "AH", x = 71.8, y = 49.6, name = "Light's Hope Chapel" } },
	[1424] = { { side = "A", x = 49.3, y = 52.3, name = "Southshore" }, { side = "H", x = 60.1, y = 18.6, name = "Tarren Mill" } },
	[1425] = { { side = "A", x = 11.1, y = 46.1, name = "Aerie Peak" }, { side = "H", x = 81.7, y = 81.8, name = "Revantusk Village" } },
	[1427] = { { side = "AH", x = 36.4, y = 30.9, name = "Thorium Point" } },
	[1428] = { { side = "A", x = 84.3, y = 68.3, name = "Morgan's Vigil" }, { side = "H", x = 65.7, y = 24.2, name = "Flame Crest" } },
	[1431] = { { side = "A", x = 77.5, y = 44.3, name = "Darkshire" } },
	[1432] = { { side = "A", x = 33.9, y = 51.0, name = "Thelsamar" } },
	[1433] = { { side = "A", x = 30.6, y = 59.4, name = "Lakeshire" } },
	[1434] = { { side = "AH", x = 27.5, y = 77.8, name = "Booty Bay" }, { side = "H", x = 32.5, y = 29.4, name = "Grom'gol" } },
	[1435] = { { side = "H", x = 46.1, y = 54.8, name = "Stonard" } },
	[1436] = { { side = "A", x = 56.5, y = 52.6, name = "Sentinel Hill" } },
	[1437] = { { side = "A", x = 9.5, y = 59.7, name = "Menethil Harbor" } },
	[2548] = { { side = "A", x = 60.6, y = 81.6, name = "Farholde Keep" }, { side = "H", x = 59.6, y = 45.1, name = "Rog'mar" } },
	-- Kalimdor
	[1413] = { { side = "H", x = 51.5, y = 30.3, name = "The Crossroads" }, { side = "AH", x = 63.1, y = 37.2, name = "Ratchet" } },
	[1438] = { { side = "A", x = 58.4, y = 94.0, name = "Rut'theran Village" } },
	[1439] = { { side = "A", x = 36.3, y = 45.6, name = "Auberdine" } },
	[1440] = { { side = "A", x = 34.4, y = 48.0, name = "Astranaar" }, { side = "H", x = 73.2, y = 61.6, name = "Splintertree Post" } },
	[1441] = { { side = "H", x = 45.1, y = 49.1, name = "Freewind Post" } },
	[1442] = { { side = "A", x = 36.4, y = 7.2, name = "Stonetalon Peak" }, { side = "H", x = 45.1, y = 59.8, name = "Sun Rock Retreat" } },
	[1443] = { { side = "A", x = 64.7, y = 10.5, name = "Nijel's Point" }, { side = "H", x = 21.6, y = 74.1, name = "Shadowprey Village" } },
	[1444] = { { side = "A", x = 30.2, y = 43.2, name = "Feathermoon" }, { side = "A", x = 89.5, y = 45.9, name = "Thalanaar" }, { side = "H", x = 75.5, y = 44.4, name = "Camp Mojache" } },
	[1445] = { { side = "A", x = 67.5, y = 51.3, name = "Theramore" }, { side = "H", x = 35.6, y = 31.9, name = "Brackenwall Village" } },
	[1446] = { { side = "AH", x = 51.0, y = 29.3, name = "Gadgetzan" } },
	[1447] = { { side = "A", x = 11.9, y = 77.6, name = "Talrendis Point" }, { side = "H", x = 22.0, y = 49.6, name = "Valormok" } },
	[1448] = { { side = "A", x = 62.5, y = 24.2, name = "Talonbranch Glade" }, { side = "H", x = 34.4, y = 54.0, name = "Bloodvenom Post" } },
	[1449] = { { side = "AH", x = 45.2, y = 5.8, name = "Marshal's Refuge" } },
	[1450] = { { side = "AH", x = 48.1, y = 67.3, name = "Nighthaven" } },
	[1451] = { { side = "AH", x = 50.6, y = 34.5, name = "Cenarion Hold" } },
	[1452] = { { side = "AH", x = 62.3, y = 36.6, name = "Everlook" } },
	[2482] = { { side = "AH", x = 68.6, y = 44.1, name = "Summit of Eternity" }, { side = "AH", x = 55.1, y = 82.5, name = "Tainted Foothills" } },
}

function Data.GetZoneFlightPoint(mapID, side)
	local list = Data.FlightPoints and Data.FlightPoints[mapID]
	if not list then return nil end
	for _, fp in ipairs(list) do
		if fp.side == "AH" or fp.side == side then
			return fp
		end
	end
	return nil
end
