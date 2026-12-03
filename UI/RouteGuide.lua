-- Forever Legacy Explorer: Compact Route Guide window, active map pin, and Directional Arrow.
local _, FLE = ...

local Guide = {}
FLE.RouteGuide = Guide

local GUIDE_W = 315
local MAX_ROWS = 10
local MAX_LIST_H = 320
local ROAD_ARRIVAL_YARDS = 45

local guideFrame, arrowFrame
local rows = {}
local scrollOffset = 0
local lastStepIdx = nil
local activeTomTomUID = nil
local lastSuggestedForMap = nil
local nextSuggestion = nil

local STEP_ICONS = {
	hearth   = "|TInterface\\MINIMAP\\TRACKING\\Innkeeper:0|t ",
	teleport = "|TInterface\\Icons\\Spell_Arcane_TeleportMoonglade:0|t ",
	fly      = "|TInterface\\GossipFrame\\TaxiGossipIcon:0|t ",
	boat     = "|TInterface\\Icons\\INV_Misc_Anchor:0|t ",
	zeppelin = "|TInterface\\Icons\\INV_Misc_Bomb_04:0|t ",
	road     = "|TInterface\\MINIMAP\\POIICONS:0:0:0:0:128:128:96:112:0:16|t ",
	discover = "|TInterface\\Icons\\INV_Misc_Map_01:0|t ",
}

local function ActiveRoute()
	return FLE.charDB and FLE.charDB.activeRoute
end

local function Steps()
	local r = ActiveRoute()
	return (r and r.steps) or {}
end

local function Manual()
	if not FLE.charDB then return {} end
	FLE.charDB.manualSteps = FLE.charDB.manualSteps or {}
	return FLE.charDB.manualSteps
end

local function UseTomTomArrow()
	return FLE.db and FLE.db.useTomTomArrow and TomTom ~= nil and type(TomTom.AddWaypoint) == "function"
end

-- Sets the active step's WoW map pin and optionally drives TomTom Crazy Arrow.
local function SyncArrowTarget(step)
	pcall(function()
		if not (step and step.map and step.x and step.y) then
			if C_Map and C_Map.ClearUserWaypoint then
				C_Map.ClearUserWaypoint()
			end
			return
		end
		if C_Map and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(step.map) then
			C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(step.map, step.x / 100, step.y / 100))
			if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
				C_SuperTrack.SetSuperTrackedUserWaypoint(true)
			end
		end
	end)

	if TomTom then
		pcall(function()
			if activeTomTomUID and TomTom.RemoveWaypoint then
				TomTom:RemoveWaypoint(activeTomTomUID)
				activeTomTomUID = nil
			end
			if UseTomTomArrow() and step and step.map and step.x and step.y and TomTom.AddWaypoint then
				activeTomTomUID = TomTom:AddWaypoint(step.map, step.x / 100, step.y / 100, {
					title = step.label or step.text or "Explore",
					persistent = false,
					minimap = true,
					world = true,
					crazy = true,
					from = "ForeverLegacyExplorer",
				})
				if activeTomTomUID and TomTom.SetCrazyArrow then
					TomTom:SetCrazyArrow(activeTomTomUID, 15, step.label or step.text or "Explore")
				end
			end
		end)
	end
end

local function IsStepDone(i)
	local s = Steps()[i]
	if not s then return false end
	if Manual()[i] then return true end

	if s.kind == "discover" and s.map and (s.achID or s.areaKey) then
		if FLE.Sync and FLE.Sync.IsAreaDiscovered(s.map, s.areaKey, s.achID, s.critIndex) then
			return true
		end
	elseif s.kind == "hearth" or s.kind == "teleport" then
		if s.destMap then
			local pt = FLE.Router and FLE.Router.PlayerPoint()
			if pt and pt.map == s.destMap then
				Manual()[i] = true
				return true
			end
		end
	elseif s.kind == "boat" or s.kind == "zeppelin" then
		if s.destMap then
			local pt = FLE.Router and FLE.Router.PlayerPoint()
			if pt and pt.map == s.destMap and pt.map ~= s.map then
				Manual()[i] = true
				return true
			end
		end
	elseif s.kind == "fly" then
		if FLE.SafeCall(UnitOnTaxi, "player") then
			Manual()[i] = true
			return true
		end
		if s.destMap then
			local pt = FLE.Router and FLE.Router.PlayerPoint()
			if pt and pt.map == s.destMap then
				Manual()[i] = true
				return true
			end
		end
	elseif s.kind == "road" and s.map and s.x and s.y then
		if s.destMap then
			local pt = FLE.Router and FLE.Router.PlayerPoint()
			if pt and pt.map == s.destMap then
				Manual()[i] = true
				return true
			end
		end
		local dist = FLE.Router and FLE.Router.VectorFromPlayer(s.map, s.x, s.y)
		if dist and dist <= ROAD_ARRIVAL_YARDS then
			Manual()[i] = true
			return true
		end
	end
	return false
end

local function EnsureFrames()
	if guideFrame then return end

	local bd = {
		bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 14,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	}

	local g = CreateFrame("Frame", "FLE_RouteGuideFrame", UIParent, "BackdropTemplate")
	g:SetWidth(GUIDE_W)
	g:SetHeight(160)
	g:SetPoint("RIGHT", UIParent, "RIGHT", -40, 60)
	g:SetFrameStrata("MEDIUM")
	g:SetMovable(true)
	g:EnableMouse(true)
	g:RegisterForDrag("LeftButton")
	g:SetClampedToScreen(true)
	g:SetBackdrop(bd)
	g:SetBackdropColor(0.05, 0.06, 0.09, 0.94)
	g:SetBackdropBorderColor(0.28, 0.58, 0.75, 1)
	g:Hide()

	-- Header bar
	local hdr = CreateFrame("Frame", nil, g, "BackdropTemplate")
	hdr:SetHeight(24)
	hdr:SetPoint("BOTTOMLEFT", g, "TOPLEFT", 0, -1)
	hdr:SetPoint("BOTTOMRIGHT", g, "TOPRIGHT", 0, -1)
	hdr:SetBackdrop(bd)
	hdr:SetBackdropColor(0.04, 0.08, 0.12, 0.98)
	hdr:SetBackdropBorderColor(0.28, 0.58, 0.75, 1)
	hdr:EnableMouse(true)
	hdr:RegisterForDrag("LeftButton")

	local title = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("LEFT", 8, 0)
	title:SetText("Legacy Explorer")
	g.Title = title

	local closeBtn = CreateFrame("Button", nil, hdr, "UIPanelCloseButton")
	closeBtn:SetSize(20, 20)
	closeBtn:SetPoint("RIGHT", -2, 0)
	closeBtn:SetScript("OnClick", function() Guide.Hide() end)

	local clearBtn = CreateFrame("Button", nil, hdr)
	clearBtn:SetSize(16, 16)
	clearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
	clearBtn:SetNormalTexture("Interface\\Buttons\\UI-GroupLoot-Pass-Up")
	clearBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	clearBtn:SetScript("OnClick", function() Guide.Clear() end)
	clearBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Clear Route")
		GameTooltip:Show()
	end)
	clearBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local recalcBtn = CreateFrame("Button", nil, hdr)
	recalcBtn:SetSize(16, 16)
	recalcBtn:SetPoint("RIGHT", clearBtn, "LEFT", -5, 0)
	recalcBtn:SetNormalTexture("Interface\\Buttons\\UI-RefreshButton")
	recalcBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	recalcBtn:SetScript("OnClick", function()
		local r = ActiveRoute()
		if not (r and FLE.Router) then return end
		local pt = FLE.Router.PlayerPoint and FLE.Router.PlayerPoint()
		if pt and pt.map and pt.map ~= r.mapID and FLE.Router.SuggestNextZone then
			local sug = FLE.Router.SuggestNextZone(pt.map)
			if sug then
				if FLE.charDB then
					FLE.charDB.selectedContinent = sug.continent
					FLE.charDB.selectedZone = sug.mapID
					FLE.charDB.selectedStart = sug.startId
				end
				local newRoute = FLE.Router.BuildRoute(sug.mapID, sug.startId)
				if newRoute then
					Guide.SetRoute(newRoute)
					if sug.viaHint and sug.viaHint ~= "" then
						FLE.Print("Travel: %s.", sug.viaHint)
					end
					return
				end
			end
		end
		local newRoute = FLE.Router.BuildRoute(r.mapID, "current")
		if newRoute then Guide.SetRoute(newRoute) end
	end)
	recalcBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Re-route from Current Position\n(Outside target zone: re-evaluates best next zone)")
		GameTooltip:Show()
	end)
	recalcBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local zonesBtn = CreateFrame("Button", nil, hdr)
	zonesBtn:SetSize(16, 16)
	zonesBtn:SetPoint("RIGHT", recalcBtn, "LEFT", -5, 0)
	zonesBtn:SetNormalTexture("Interface\\Icons\\INV_Misc_Map_01")
	zonesBtn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	zonesBtn:SetScript("OnClick", function()
		if FLE.ZonePicker then FLE.ZonePicker.Toggle() end
	end)
	zonesBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText("Open Zone Picker")
		GameTooltip:Show()
	end)
	zonesBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local countText = hdr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	countText:SetPoint("RIGHT", zonesBtn, "LEFT", -6, 0)
	g.Count = countText

	-- Summary bar: overall ETA + speed
	local summary = CreateFrame("Frame", nil, g, "BackdropTemplate")
	summary:SetHeight(18)
	summary:SetPoint("TOPLEFT", g, "TOPLEFT", 2, -2)
	summary:SetPoint("TOPRIGHT", g, "TOPRIGHT", -2, -2)
	summary:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })
	summary:SetBackdropColor(0.06, 0.14, 0.19, 0.95)
	summary.Eta = summary:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	summary.Eta:SetPoint("LEFT", 6, 0)
	summary.Eta:SetTextColor(0.45, 0.92, 1)
	summary.Speed = summary:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	summary.Speed:SetPoint("RIGHT", -6, 0)
	summary.Speed:SetTextColor(0.75, 0.85, 0.75)
	g.Summary = summary

	local function SaveGuidePos()
		g:StopMovingOrSizing()
		if FLE.charDB then
			local p, _, rp, x, y = g:GetPoint()
			FLE.charDB.guidePos = { p, rp, x, y }
		end
	end
	g:SetScript("OnDragStart", function() g:StartMoving() end)
	g:SetScript("OnDragStop", SaveGuidePos)
	hdr:SetScript("OnDragStart", function() g:StartMoving() end)
	hdr:SetScript("OnDragStop", SaveGuidePos)

	g:EnableMouseWheel(true)
	g:SetScript("OnMouseWheel", function(_, delta)
		scrollOffset = scrollOffset - delta
		Guide.Refresh()
	end)

	for r = 1, MAX_ROWS do
		local row = CreateFrame("Frame", nil, g, "BackdropTemplate")
		row:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })

		row.Num = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		row.Num:SetPoint("TOPLEFT", 6, -5)
		row.Num:SetWidth(20)
		row.Num:SetJustifyH("LEFT")

		row.Text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.Text:SetPoint("TOPLEFT", 26, -5)
		row.Text:SetWidth(GUIDE_W - 58)
		row.Text:SetJustifyH("LEFT")
		row.Text:SetJustifyV("TOP")
		row.Text:SetSpacing(2)

		row.Check = CreateFrame("Button", nil, row)
		row.Check:SetSize(16, 16)
		row.Check:SetPoint("TOPRIGHT", -6, -4)
		row.Check:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
		row.Check:SetScript("OnClick", function()
			if not row.stepIndex then return end
			local m = Manual()
			m[row.stepIndex] = not m[row.stepIndex] or nil
			Guide.Refresh()
		end)
		rows[r] = row
	end

	local nextBtn = CreateFrame("Button", nil, g, "UIPanelButtonTemplate")
	nextBtn:SetHeight(24)
	nextBtn:SetPoint("TOPLEFT", 6, -52)
	nextBtn:SetPoint("TOPRIGHT", -6, -52)
	nextBtn:SetText("Start Next Zone")
	nextBtn:SetScript("OnClick", function()
		if not (nextSuggestion and FLE.Router and FLE.charDB) then return end
		FLE.charDB.selectedContinent = nextSuggestion.continent
		FLE.charDB.selectedZone = nextSuggestion.mapID
		FLE.charDB.selectedStart = nextSuggestion.startId
		local newRoute = FLE.Router.BuildRoute(nextSuggestion.mapID, nextSuggestion.startId)
		if newRoute then
			Guide.SetRoute(newRoute)
		end
	end)
	nextBtn:Hide()
	g.NextBtn = nextBtn

	-- Draggable Built-in Directional Arrow (no map markers)
	local a = CreateFrame("Frame", "FLE_DirectionArrow", UIParent)
	a:SetSize(64, 64)
	a:SetPoint("TOP", UIParent, "TOP", 0, -110)
	a:SetMovable(true)
	a:EnableMouse(true)
	a:RegisterForDrag("LeftButton")
	a:SetClampedToScreen(true)
	a:SetScript("OnDragStart", a.StartMoving)
	a:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if FLE.charDB then
			local p, _, rp, x, y = self:GetPoint()
			FLE.charDB.arrowPos = { p, rp, x, y }
		end
	end)
	a.Tex = a:CreateTexture(nil, "ARTWORK")
	a.Tex:SetAllPoints()
	a.Tex:SetTexture("Interface\\Minimap\\MinimapArrow")
	a.Text = a:CreateFontString(nil, "OVERLAY")
	a.Text:SetFont(GameFontNormal:GetFont(), 14, "OUTLINE")
	a.Text:SetPoint("TOP", a, "BOTTOM", 0, -6)
	a.Text:SetJustifyH("CENTER")
	a:Hide()

	local poll = 0
	g:SetScript("OnUpdate", function(_, elapsed)
		poll = poll + elapsed
		if poll > 0.5 then
			poll = 0
			Guide.Refresh()
		end
	end)

	local tick = 0
	a:SetScript("OnUpdate", function(self, elapsed)
		tick = tick + elapsed
		if tick < 0.04 then return end
		tick = 0

		local curIdx = FLE.charDB and FLE.charDB.currentStep or 1
		local step = Steps()[curIdx]
		if not (step and step.map and step.x and step.y) then
			self.Tex:SetAlpha(0)
			self.Text:SetText("")
			return
		end
		local dist, angle = FLE.Router.VectorFromPlayer(step.map, step.x, step.y)
		if not dist then
			self.Tex:SetAlpha(angle == "continent" and 0.35 or 0)
			self.Tex:SetRotation(0)
			self.Text:SetText((step.label or "Target") .. "\n" .. (angle == "continent" and "|cffff6633Other Continent|r" or "..."))
			return
		end
		if dist < 15 then
			self.Tex:SetAlpha(0)
			self.Text:SetText((step.label or "Target") .. "\n|cff40ff40Here!|r")
			return
		end
		local facing = FLE.SafeCall(GetPlayerFacing)
		if facing and angle then
			self.Tex:SetAlpha(1)
			self.Tex:SetRotation(angle - facing)
		else
			self.Tex:SetAlpha(0)
		end
		local tag = step.kind == "road" and "|cff88ddffRoad:|r " or ""
		self.Text:SetText(string.format("%s%s\n(%d yd)", tag, step.label or "Target", math.floor(dist)))
	end)

	guideFrame = g
	arrowFrame = a

	if FLE.charDB then
		if FLE.charDB.guidePos then
			local p, rp, x, y = unpack(FLE.charDB.guidePos)
			g:ClearAllPoints()
			g:SetPoint(p, UIParent, rp, x, y)
		end
		if FLE.charDB.arrowPos then
			local p, rp, x, y = unpack(FLE.charDB.arrowPos)
			a:ClearAllPoints()
			a:SetPoint(p, UIParent, rp, x, y)
		end
	end
end

function Guide.Refresh()
	if not guideFrame or not FLE.charDB then return end
	if not guideFrame:IsShown() then return end

	local route = ActiveRoute()
	local list = Steps()
	local cur = 1
	while list[cur] and IsStepDone(cur) do
		cur = cur + 1
	end

	FLE.charDB.currentStep = cur
	guideFrame.Title:SetText((route and route.zoneName) or "Legacy Explorer")
	scrollOffset = math.max(1 - cur, math.min(scrollOffset, #list - cur))
	guideFrame.Count:SetText(#list > 0 and string.format("%d/%d", math.min(cur, #list), #list) or "0/0")

	if cur ~= lastStepIdx then
		lastStepIdx = cur
		scrollOffset = 0
		SyncArrowTarget(#list > 0 and list[cur] or nil)
	end

	local y = -4
	if list[cur] and route and guideFrame.Summary then
		local speedYds, speedLabel = FLE.Speed.PlayerGroundSpeed()
		local remSecs = 0
		local prevMap, prevX, prevY
		local pt = FLE.Router.PlayerPoint()
		if pt then
			prevMap, prevX, prevY = pt.map, pt.x, pt.y
		end
		for i = cur, #list do
			local st = list[i]
			if not Manual()[i] and st.x and st.y then
				if type(st.secs) == "number" then
					if i == cur and ((st.kind ~= "hearth" and st.kind ~= "teleport") or st.isPortal) and prevMap == st.map and prevX and prevY then
						local d = FLE.Router.DistanceYards(st.map, prevX, prevY, st.x, st.y)
						remSecs = remSecs + FLE.Speed.EstimateSeconds(d, speedYds)
					end
					remSecs = remSecs + st.secs
				elseif prevMap == st.map and prevX and prevY then
					local d = FLE.Router.DistanceYards(st.map, prevX, prevY, st.x, st.y)
					remSecs = remSecs + FLE.Speed.EstimateSeconds(d, speedYds)
				end
				if st.destMap and st.destX and st.destY then
					prevMap, prevX, prevY = st.destMap, st.destX, st.destY
				else
					prevMap, prevX, prevY = st.map, st.x, st.y
				end
			end
		end
		guideFrame.Summary.Eta:SetText("Est. remaining: ~" .. FLE.Speed.FormatTime(remSecs))
		guideFrame.Summary.Speed:SetText(speedLabel or "")
		guideFrame.Summary:Show()
		y = -23
	elseif guideFrame.Summary then
		guideFrame.Summary:Hide()
	end

	local full = false
	for r = 1, MAX_ROWS do
		local row = rows[r]
		local idx = cur + scrollOffset + r - 1
		local step = (not full) and list[idx] or nil
		row.stepIndex = step and idx or nil
		if step then
			row:Show()
			if idx == cur then
				row:SetBackdropColor(0.10, 0.28, 0.34, 1)
			else
				row:SetBackdropColor(0.11, 0.11, 0.13, 0.9)
			end
			row.Num:SetText(idx)
			row.Text:SetText((STEP_ICONS[step.kind] or "") .. (step.text or ""))
			row.Text:SetAlpha(idx == cur and 1 or (idx < cur and 0.45 or 0.78))
			row.Check:Show()
			row.Check:SetNormalTexture(Manual()[idx] and "Interface\\Buttons\\UI-CheckBox-Check" or "Interface\\Buttons\\UI-CheckBox-Up")
			local h = math.max(26, row.Text:GetStringHeight() + 10)
			if r > 1 and (-y + h) > MAX_LIST_H then
				full = true
				row:Hide()
				row.stepIndex = nil
		row.Check:Hide()
			else
				row:SetHeight(h)
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", 4, y)
				row:SetPoint("TOPRIGHT", -4, y)
				y = y - h - 2
			end
		else
			row:Hide()
		end
	end

	if not list[cur] then
		SyncArrowTarget(nil)
		local row = rows[1]
		row:Show()
		row.stepIndex = nil
		row.Check:Hide()
		row:SetBackdropColor(0.10, 0.28, 0.22, 1)
		row.Num:SetText("")
		row.Text:SetAlpha(1)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 4, -4)
		row:SetPoint("TOPRIGHT", -4, -4)
		arrowFrame:Hide()

		if #list == 0 then
			row.Text:SetText("No active route. Click the map icon above or type /fle to pick a zone.")
			row:SetHeight(36)
			if guideFrame.NextBtn then guideFrame.NextBtn:Hide() end
			y = -44
		else
			nextSuggestion = route and FLE.Router and FLE.Router.SuggestNextZone and FLE.Router.SuggestNextZone(route.mapID) or nil
			if nextSuggestion then
				local viaHint = nextSuggestion.viaHint or nextSuggestion.startLabel or "Entrance"
				row.Text:SetText(string.format("|cff40ff40%s complete!|r\nNext: |cffffd200%s|r (%d left — %s)",
					route.zoneName or "Zone",
					nextSuggestion.zoneName,
					nextSuggestion.remainingCount,
					viaHint
				))
				local h = math.max(38, row.Text:GetStringHeight() + 10)
				row:SetHeight(h)
				if guideFrame.NextBtn then
					guideFrame.NextBtn:ClearAllPoints()
					guideFrame.NextBtn:SetPoint("TOPLEFT", 6, -4 - h - 4)
					guideFrame.NextBtn:SetPoint("TOPRIGHT", -6, -4 - h - 4)
					guideFrame.NextBtn:SetText("Start Next: " .. nextSuggestion.zoneName)
					guideFrame.NextBtn:Show()
					y = -4 - h - 32
				else
					y = -4 - h - 4
				end
				if lastSuggestedForMap ~= route.mapID then
					lastSuggestedForMap = route.mapID
					FLE.Print("%s complete! Suggested next zone: |cffffd200%s|r (%d areas left — %s). Click 'Start Next' in the guide.",
						route.zoneName or "Zone", nextSuggestion.zoneName, nextSuggestion.remainingCount, viaHint)
				end
			else
				row.Text:SetText("|cff40ff40Continent exploration complete!|r Pick another zone or clear.")
				row:SetHeight(36)
				if guideFrame.NextBtn then guideFrame.NextBtn:Hide() end
				y = -44
			end
		end
	elseif guideFrame:IsShown() then
		lastSuggestedForMap = nil
		nextSuggestion = nil
		if guideFrame.NextBtn then guideFrame.NextBtn:Hide() end
		if UseTomTomArrow() then
			arrowFrame:Hide()
		else
			arrowFrame:Show()
		end
	end

	guideFrame:SetHeight(-y + 6)
end

function Guide.SetRoute(route)
	EnsureFrames()
	if not FLE.charDB then return end
	FLE.charDB.activeRoute = route
	FLE.charDB.manualSteps = {}
	FLE.charDB.guideShown = true
	lastStepIdx = nil
	scrollOffset = 0
	Guide.Show()
	FLE.Print("%s route planned (%d areas, ~%s at %s).",
		route.zoneName,
		route.remainingCount,
		FLE.Speed.FormatTime(route.estSeconds),
		route.speedLabel
	)
end

function Guide.Show()
	EnsureFrames()
	if FLE.charDB then FLE.charDB.guideShown = true end
	guideFrame:Show()
	Guide.Refresh()
end

function Guide.Hide()
	if FLE.charDB then FLE.charDB.guideShown = false end
	if guideFrame then guideFrame:Hide() end
	if arrowFrame then arrowFrame:Hide() end
	SyncArrowTarget(nil)
end

function Guide.Toggle()
	EnsureFrames()
	if guideFrame:IsShown() then
		Guide.Hide()
	else
		Guide.Show()
	end
end

function Guide.Clear()
	if FLE.charDB then
		FLE.charDB.activeRoute = nil
		FLE.charDB.manualSteps = {}
		FLE.charDB.guideShown = false
	end
	lastStepIdx = nil
	scrollOffset = 0
	SyncArrowTarget(nil)
	if guideFrame then Guide.Refresh() end
end
