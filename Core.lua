-- Forever Legacy Explorer: Core namespace, saved variables, event hub, and slash commands.
local ADDON_NAME, FLE = ...
ForeverLegacyExplorer = FLE

local format = string.format

FLE.name = ADDON_NAME
FLE.title = "Forever Legacy Explorer"
FLE.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")) or "0.1.0"

local CHAT_PREFIX = "|cff33ccffForever Legacy Explorer:|r "

function FLE.Print(msg, ...)
	if select("#", ...) > 0 then
		msg = format(tostring(msg), ...)
	end
	local frame = DEFAULT_CHAT_FRAME or ChatFrame1
	if frame and frame.AddMessage then
		frame:AddMessage(CHAT_PREFIX .. tostring(msg))
	end
end

function FLE.SafeCall(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, val = pcall(fn, ...)
	if not ok then return nil end
	if issecretvalue and issecretvalue(val) then return nil end
	return val
end

function FLE.After(seconds, fn)
	if C_Timer and C_Timer.After then
		C_Timer.After(seconds, fn)
	else
		fn()
	end
end

--------------------------------------------------------------------------------
-- Event Bus
--------------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")
local eventHandlers = {}

eventFrame:SetScript("OnEvent", function(_, event, ...)
	local list = eventHandlers[event]
	if not list then return end
	for i = 1, #list do
		pcall(list[i], ...)
	end
end)

function FLE.On(event, fn)
	if eventHandlers[event] then
		eventHandlers[event][#eventHandlers[event] + 1] = fn
		return true
	end
	local ok = pcall(eventFrame.RegisterEvent, eventFrame, event)
	if ok then
		eventHandlers[event] = { fn }
	end
	return ok
end

local refreshQueued = false
function FLE.RefreshUI()
	if refreshQueued then return end
	refreshQueued = true
	FLE.After(0.1, function()
		refreshQueued = false
		if FLE.ZonePicker and FLE.ZonePicker.Refresh then FLE.ZonePicker.Refresh() end
		if FLE.RouteGuide and FLE.RouteGuide.Refresh then FLE.RouteGuide.Refresh() end
	end)
end

--------------------------------------------------------------------------------
-- SavedVariables
--------------------------------------------------------------------------------
function FLE.InitDB()
	if type(ForeverLegacyExplorerDB) ~= "table" then ForeverLegacyExplorerDB = {} end
	local db = ForeverLegacyExplorerDB
	db.version = 1
	if db.useTomTomArrow == nil then db.useTomTomArrow = false end
	db.minimap = type(db.minimap) == "table" and db.minimap or {}
	if db.minimap.shown == nil then db.minimap.shown = true end
	if db.minimap.angle == nil then db.minimap.angle = 165 end
	FLE.db = db

	if type(ForeverLegacyExplorerCharDB) ~= "table" then ForeverLegacyExplorerCharDB = {} end
	local cdb = ForeverLegacyExplorerCharDB
	if cdb.selectedContinent ~= "EK" and cdb.selectedContinent ~= "KAL" then
		cdb.selectedContinent = "EK"
	end
	if type(cdb.selectedZone) ~= "number" then cdb.selectedZone = 1432 end -- Loch Modan default
	if type(cdb.selectedStart) ~= "string" then cdb.selectedStart = "start1" end
	if cdb.guideShown == nil then cdb.guideShown = false end
	cdb.activeRoute = type(cdb.activeRoute) == "table" and cdb.activeRoute or nil
	cdb.manualSteps = type(cdb.manualSteps) == "table" and cdb.manualSteps or {}
	cdb.discoveredCache = type(cdb.discoveredCache) == "table" and cdb.discoveredCache or {}
	FLE.charDB = cdb
	FLE.loaded = true
end

--------------------------------------------------------------------------------
-- Lifecycle & Slash Commands
--------------------------------------------------------------------------------
FLE.On("ADDON_LOADED", function(name)
	if name ~= ADDON_NAME then return end
	FLE.InitDB()
end)

FLE.On("PLAYER_LOGIN", function()
	if not FLE.loaded then FLE.InitDB() end
	if FLE.Sync and FLE.Sync.ScanCurrentZone then
		FLE.Sync.ScanCurrentZone()
	end
	if FLE.MinimapButton and FLE.MinimapButton.Init then
		FLE.MinimapButton.Init()
	end
	if FLE.charDB and FLE.charDB.guideShown and FLE.charDB.activeRoute and FLE.RouteGuide then
		FLE.RouteGuide.Show()
	end
	FLE.Print("v%s loaded. Type /fle to open the Exploration Planner.", FLE.version)
end)

local function OnWorldOrExploreEvent()
	if FLE.Sync and FLE.Sync.ScanCurrentZone then
		FLE.Sync.ScanCurrentZone()
	end
	FLE.RefreshUI()
end

local function OnSpeedOrSpellChange()
	if FLE.Travel and FLE.Travel.Reset then FLE.Travel.Reset() end
	FLE.RefreshUI()
end

FLE.On("MAP_EXPLORATION_UPDATED", OnWorldOrExploreEvent)
FLE.On("CRITERIA_UPDATE", OnWorldOrExploreEvent)
FLE.On("ACHIEVEMENT_EARNED", OnWorldOrExploreEvent)
FLE.On("ZONE_CHANGED", OnWorldOrExploreEvent)
FLE.On("ZONE_CHANGED_NEW_AREA", OnWorldOrExploreEvent)
FLE.On("ZONE_CHANGED_INDOORS", OnWorldOrExploreEvent)
FLE.On("PLAYER_MOUNT_DISPLAY_CHANGED", OnSpeedOrSpellChange)
FLE.On("UPDATE_SHAPESHIFT_FORM", OnSpeedOrSpellChange)
FLE.On("PLAYER_LEVEL_UP", OnSpeedOrSpellChange)
FLE.On("SPELLS_CHANGED", OnSpeedOrSpellChange)
FLE.On("SKILL_LINES_CHANGED", OnSpeedOrSpellChange)
FLE.On("PLAYER_TALENT_UPDATE", OnSpeedOrSpellChange)

SLASH_FOREVERLEGACYEXPLORER1 = "/fle"
SLASH_FOREVERLEGACYEXPLORER2 = "/legacyexplore"
SLASH_FOREVERLEGACYEXPLORER3 = "/fla"
SlashCmdList["FOREVERLEGACYEXPLORER"] = function(msg)
	local cmd = (msg or ""):match("^%s*(%S*)")
	cmd = (cmd or ""):lower()

	if cmd == "guide" then
		if FLE.RouteGuide then FLE.RouteGuide.Toggle() end
	elseif cmd == "reset" then
		if FLE.RouteGuide then
			FLE.RouteGuide.Clear()
			FLE.Print("Active exploration route cleared.")
		end
	elseif cmd == "tomtom" then
		if FLE.db then
			FLE.db.useTomTomArrow = not FLE.db.useTomTomArrow
			FLE.Print("TomTom Crazy Arrow %s.", FLE.db.useTomTomArrow and "|cff40ff40ENABLED|r" or "|cffffcc00DISABLED|r")
			FLE.RefreshUI()
		end
	elseif cmd == "help" then
		FLE.Print("/fle - Open Zone Picker")
		FLE.Print("/fle guide - Toggle Route Guide window")
		FLE.Print("/fle tomtom - Toggle TomTom Crazy Arrow")
		FLE.Print("/fle reset - Clear active route")
	else
		if FLE.ZonePicker then FLE.ZonePicker.Toggle() end
	end
end
