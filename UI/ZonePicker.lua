-- Forever Legacy Explorer: Zone Picker & Starting Point selector UI.
local _, FLE = ...

local Picker = {}
FLE.ZonePicker = Picker

local WIN_W, WIN_H = 540, 560
local ROW_H = 24
local VISIBLE_ROWS = 10

local frame
local zoneRows = {}
local scrollOffset = 0
local startButtons = {}

local function CreateBackdrop(f, bgAlpha)
	f:SetBackdrop({
		bgFile   = "Interface\\Tooltips\\UI-Tooltip-Background",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		tile = true, tileSize = 16, edgeSize = 14,
		insets = { left = 3, right = 3, top = 3, bottom = 3 },
	})
	f:SetBackdropColor(0.05, 0.06, 0.09, bgAlpha or 0.96)
	f:SetBackdropBorderColor(0.28, 0.58, 0.75, 1)
end

local function EnsureFrame()
	if frame then return frame end

	local f = CreateFrame("Frame", "FLE_ZonePickerFrame", UIParent, "BackdropTemplate")
	f:SetSize(WIN_W, WIN_H)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	f:SetFrameStrata("HIGH")
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetClampedToScreen(true)
	CreateBackdrop(f, 0.96)
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		if FLE.charDB then
			local p, _, rp, x, y = self:GetPoint()
			FLE.charDB.pickerPos = { p, rp, x, y }
		end
	end)
	f:Hide()

	if UISpecialFrames then
		table.insert(UISpecialFrames, "FLE_ZonePickerFrame")
	end

	-- Title bar
	local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 14, -12)
	title:SetText("Forever Legacy Explorer")

	local subtitle = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	subtitle:SetPoint("LEFT", title, "RIGHT", 8, -1)
	subtitle:SetTextColor(0.65, 0.85, 0.95)
	subtitle:SetText("Explorer Route Planner")

	local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	closeBtn:SetPoint("TOPRIGHT", -4, -4)
	closeBtn:SetScript("OnClick", function() Picker.Hide() end)

	-- Continent tabs + Current Zone quick button
	local function MakeTabButton(text, xOffset, continent)
		local btn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
		btn:SetSize(140, 24)
		btn:SetPoint("TOPLEFT", xOffset, -40)
		btn:SetText(text)
		btn:SetScript("OnClick", function()
			if FLE.charDB then
				FLE.charDB.selectedContinent = continent
				local list = FLE.Data.GetZones(continent)
				if list[1] then
					local stillValid = false
					for _, z in ipairs(list) do
						if z.mapID == FLE.charDB.selectedZone then stillValid = true break end
					end
					if not stillValid then
						FLE.charDB.selectedZone = list[1].mapID
						FLE.charDB.selectedStart = "start1"
					end
				end
				scrollOffset = 0
			end
			Picker.Refresh()
		end)
		return btn
	end

	f.TabEK = MakeTabButton("Eastern Kingdoms", 14, "EK")
	f.TabKAL = MakeTabButton("Kalimdor", 160, "KAL")

	local curZoneBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
	curZoneBtn:SetSize(130, 24)
	curZoneBtn:SetPoint("TOPRIGHT", -14, -40)
	curZoneBtn:SetText("My Current Zone")
	curZoneBtn:SetScript("OnClick", function()
		local pt = FLE.Router and FLE.Router.PlayerPoint()
		if pt and pt.map then
			local z = FLE.Data.GetZone(pt.map)
			if z and FLE.charDB then
				FLE.charDB.selectedContinent = z.continent
				FLE.charDB.selectedZone = z.mapID
				FLE.charDB.selectedStart = "current"
				scrollOffset = 0
				Picker.Refresh()
				return
			end
		end
		FLE.Print("Current zone is not an Eastern Kingdoms or Kalimdor exploration zone.")
	end)
	f.CurZoneBtn = curZoneBtn

	-- Scrollable zone list container
	local listBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
	listBox:SetPoint("TOPLEFT", 14, -70)
	listBox:SetPoint("TOPRIGHT", -14, -70)
	listBox:SetHeight(VISIBLE_ROWS * ROW_H + 8)
	CreateBackdrop(listBox, 0.75)
	listBox:SetBackdropBorderColor(0.2, 0.35, 0.45, 0.9)
	listBox:EnableMouseWheel(true)
	listBox:SetScript("OnMouseWheel", function(_, delta)
		local cont = (FLE.charDB and FLE.charDB.selectedContinent) or "EK"
		local list = FLE.Data.GetZones(cont)
		local maxOff = math.max(0, #list - VISIBLE_ROWS)
		scrollOffset = math.max(0, math.min(maxOff, scrollOffset - delta))
		Picker.Refresh()
	end)
	f.ListBox = listBox

	for i = 1, VISIBLE_ROWS do
		local row = CreateFrame("Button", nil, listBox, "BackdropTemplate")
		row:SetHeight(ROW_H - 2)
		row:SetPoint("TOPLEFT", 5, -4 - (i - 1) * ROW_H)
		row:SetPoint("TOPRIGHT", -5, -4 - (i - 1) * ROW_H)
		row:SetBackdrop({ bgFile = "Interface\\BUTTONS\\WHITE8X8" })

		row.Name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.Name:SetPoint("LEFT", 8, 0)
		row.Name:SetJustifyH("LEFT")

		row.Lvl = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		row.Lvl:SetPoint("RIGHT", -95, 0)
		row.Lvl:SetTextColor(0.7, 0.7, 0.7)

		row.Progress = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		row.Progress:SetPoint("RIGHT", -8, 0)
		row.Progress:SetJustifyH("RIGHT")

		row:SetScript("OnClick", function(self)
			if not self.mapID or not FLE.charDB then return end
			FLE.charDB.selectedZone = self.mapID
			if FLE.charDB.selectedStart ~= "current" then
				FLE.charDB.selectedStart = "start1"
			end
			Picker.Refresh()
		end)
		zoneRows[i] = row
	end

	-- Selected zone details panel
	local detail = CreateFrame("Frame", nil, f, "BackdropTemplate")
	detail:SetPoint("TOPLEFT", listBox, "BOTTOMLEFT", 0, -8)
	detail:SetPoint("BOTTOMRIGHT", -14, 14)
	CreateBackdrop(detail, 0.85)
	detail:SetBackdropBorderColor(0.2, 0.4, 0.55, 0.9)
	f.Detail = detail

	detail.ZoneTitle = detail:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	detail.ZoneTitle:SetPoint("TOPLEFT", 10, -10)

	detail.ZoneSub = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	detail.ZoneSub:SetPoint("TOPRIGHT", -10, -10)
	detail.ZoneSub:SetTextColor(0.55, 0.9, 1)

	detail.RemainingText = detail:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	detail.RemainingText:SetPoint("TOPLEFT", 10, -28)
	detail.RemainingText:SetPoint("TOPRIGHT", -10, -28)
	detail.RemainingText:SetJustifyH("LEFT")
	detail.RemainingText:SetJustifyV("TOP")
	detail.RemainingText:SetTextColor(0.85, 0.85, 0.85)

	local startHdr = detail:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	startHdr:SetPoint("TOPLEFT", 10, -72)
	startHdr:SetText("Choose Starting Point:")

	-- Up to 5 starting point buttons (4 zone entrances + Current Position)
	for i = 1, 5 do
		local sb = CreateFrame("Button", nil, detail, "BackdropTemplate")
		sb:SetSize(242, 20)
		local col = (i - 1) % 2
		local r = math.floor((i - 1) / 2)
		sb:SetPoint("TOPLEFT", 10 + col * 248, -88 - r * 22)
		sb:SetBackdrop({
			bgFile = "Interface\\BUTTONS\\WHITE8X8",
			edgeFile = "Interface\\BUTTONS\\WHITE8X8",
			edgeSize = 1,
		})
		sb.Text = sb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		sb.Text:SetPoint("LEFT", 6, 0)
		sb.Text:SetPoint("RIGHT", -6, 0)
		sb.Text:SetJustifyH("LEFT")
		sb:SetScript("OnClick", function(self)
			if not self.startId or not FLE.charDB then return end
			FLE.charDB.selectedStart = self.startId
			Picker.Refresh()
		end)
		startButtons[i] = sb
	end

	-- Start Route Button
	local startBtn = CreateFrame("Button", nil, detail, "UIPanelButtonTemplate")
	startBtn:SetSize(150, 26)
	startBtn:SetPoint("BOTTOMRIGHT", -10, 10)
	startBtn:SetText("Plan & Start Route")
	startBtn:SetScript("OnClick", function()
		if not FLE.charDB then return end
		local mapID = FLE.charDB.selectedZone
		local startId = FLE.charDB.selectedStart
		local route = FLE.Router.BuildRoute(mapID, startId)
		if not route then
			FLE.Print("Could not build route for this zone.")
			return
		end
		if route.remainingCount == 0 then
			FLE.Print("%s is already 100%% explored!", route.zoneName)
			return
		end
		FLE.RouteGuide.SetRoute(route)
		Picker.Hide()
	end)
	detail.StartBtn = startBtn

	frame = f
	if FLE.charDB and FLE.charDB.pickerPos then
		local p, rp, x, y = unpack(FLE.charDB.pickerPos)
		frame:ClearAllPoints()
		frame:SetPoint(p, UIParent, rp, x, y)
	end
	return frame
end

function Picker.Refresh()
	if not frame or not frame:IsShown() or not FLE.charDB then return end
	local cont = FLE.charDB.selectedContinent or "EK"
	local zones = FLE.Data.GetZones(cont)

	-- Visual tab highlight
	frame.TabEK:SetEnabled(cont ~= "EK")
	frame.TabKAL:SetEnabled(cont ~= "KAL")

	local maxOff = math.max(0, #zones - VISIBLE_ROWS)
	scrollOffset = math.max(0, math.min(maxOff, scrollOffset))

	for i = 1, VISIBLE_ROWS do
		local row = zoneRows[i]
		local z = zones[scrollOffset + i]
		if z then
			row:Show()
			row.mapID = z.mapID
			local status = FLE.Sync.GetZoneStatus(z.mapID)
			local disc = status and status.discovered or 0
			local tot = status and status.total or #z.areas
			local complete = (tot > 0 and disc >= tot)

			if z.mapID == FLE.charDB.selectedZone then
				row:SetBackdropColor(0.14, 0.34, 0.44, 0.95)
			else
				row:SetBackdropColor(0.09, 0.10, 0.13, 0.75)
			end

			row.Name:SetText(z.name)
			row.Name:SetTextColor(complete and 0.4 or 1, complete and 1 or 0.95, complete and 0.4 or 0.85)
			row.Lvl:SetText(string.format("Lv %d-%d", z.minLevel, z.maxLevel))
			if complete then
				row.Progress:SetText(string.format("|cff40ff40%d/%d Done|r", disc, tot))
			else
				row.Progress:SetText(string.format("|cffffd200%d/%d|r", disc, tot))
			end
		else
			row.mapID = nil
			row:Hide()
		end
	end

	-- Populate Detail Panel for selectedZone
	local zone = FLE.Data.GetZone(FLE.charDB.selectedZone)
	if not zone then return end
	local status = FLE.Sync.GetZoneStatus(zone.mapID)
	local detail = frame.Detail

	local previewRoute = FLE.Router.BuildRoute(zone.mapID, FLE.charDB.selectedStart)

	detail.ZoneTitle:SetText(string.format("%s  (Lv %d-%d)", zone.name, zone.minLevel, zone.maxLevel))
	if previewRoute and previewRoute.remainingCount > 0 then
		detail.ZoneSub:SetText(string.format("Est: ~%s (%s)", FLE.Speed.FormatTime(previewRoute.estSeconds), previewRoute.speedLabel))
	else
		detail.ZoneSub:SetText("|cff40ff40Fully Explored|r")
	end

	if status and #status.remaining > 0 then
		local names = {}
		local limit = math.min(#status.remaining, 6)
		for idx = 1, limit do
			names[#names + 1] = status.remaining[idx].name
		end
		local extra = #status.remaining > limit and string.format(" (+%d more)", #status.remaining - limit) or ""
		detail.RemainingText:SetText(string.format("Missing (%d of %d): %s%s", #status.remaining, status.total, table.concat(names, ", "), extra))
	else
		detail.RemainingText:SetText("All areas in this zone are already discovered!")
	end

	-- Starting points: zone entrances + Current Position
	local options = {}
	for _, s in ipairs(zone.starts) do
		options[#options + 1] = { id = s.id, label = s.label }
	end
	options[#options + 1] = { id = "current", label = "Current Position (if in zone)" }

	local selStart = FLE.charDB.selectedStart or "start1"
	local foundSel = false
	for _, opt in ipairs(options) do
		if opt.id == selStart then foundSel = true break end
	end
	if not foundSel and options[1] then
		selStart = options[1].id
		FLE.charDB.selectedStart = selStart
	end

	for i = 1, 5 do
		local sb = startButtons[i]
		local opt = options[i]
		if opt then
			sb:Show()
			sb.startId = opt.id
			sb.Text:SetText(opt.label)
			if opt.id == selStart then
				sb:SetBackdropColor(0.14, 0.36, 0.45, 1)
				sb:SetBackdropBorderColor(0.35, 0.78, 0.95, 1)
			else
				sb:SetBackdropColor(0.11, 0.12, 0.15, 0.9)
				sb:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
			end
		else
			sb.startId = nil
			sb:Hide()
		end
	end
end

function Picker.Show()
	local f = EnsureFrame()
	if FLE.Sync and FLE.Sync.ScanCurrentZone then
		FLE.Sync.ScanCurrentZone()
	end
	f:Show()
	Picker.Refresh()
end

function Picker.Hide()
	if frame then frame:Hide() end
end

function Picker.Toggle()
	if frame and frame:IsShown() then
		Picker.Hide()
	else
		Picker.Show()
	end
end
