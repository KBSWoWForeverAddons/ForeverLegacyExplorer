-- Forever Legacy Explorer: Draggable minimap button with a fancy gold "E".
local _, FLE = ...

local Mini = {}
FLE.MinimapButton = Mini

local btn

local function PlaceButton()
	if not (btn and Minimap and Minimap.GetWidth) then return end
	local angle = math.rad((FLE.db and FLE.db.minimap and FLE.db.minimap.angle) or 165)
	local rx = (Minimap:GetWidth() or 140) / 2 + 8
	local ry = (Minimap:GetHeight() or 140) / 2 + 8
	local x = math.cos(angle) * rx
	local y = math.sin(angle) * ry
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function CreateButton()
	if btn or not Minimap then return btn end
	local b = CreateFrame("Button", "FLE_MinimapButton", Minimap)
	b:SetSize(31, 31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")

	-- Dark sapphire circular backing
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetSize(22, 22)
	bg:SetPoint("CENTER", 0, 0)
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	bg:SetVertexColor(0.06, 0.14, 0.24, 0.95)

	-- Fancy bold gold "E"
	local glyph = b:CreateFontString(nil, "ARTWORK")
	local fontPath = "Fonts\\FRIZQT__.TTF"
	if not glyph:SetFont(fontPath, 18, "THICKOUTLINE") then
		glyph:SetFont(GameFontNormalLarge:GetFont(), 18, "THICKOUTLINE")
	end
	glyph:SetPoint("CENTER", b, "CENTER", 2, -1)
	glyph:SetJustifyH("CENTER")
	glyph:SetJustifyV("MIDDLE")
	glyph:SetText("E")
	glyph:SetTextColor(1, 0.85, 0.12)
	glyph:SetShadowOffset(1, -1)
	glyph:SetShadowColor(0, 0, 0, 1)
	b.Glyph = glyph

	local border = b:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT", 0, 0)
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

	b:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local sc = Minimap:GetEffectiveScale()
			if FLE.db and FLE.db.minimap then
				FLE.db.minimap.angle = math.deg(math.atan2(cy / sc - my, cx / sc - mx))
			end
			PlaceButton()
		end)
	end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)

	b:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then
			if FLE.RouteGuide then FLE.RouteGuide.Toggle() end
		else
			if FLE.ZonePicker then FLE.ZonePicker.Toggle() end
		end
	end)

	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Forever Legacy Explorer", 1, 0.82, 0)
		local pt = FLE.Router and FLE.Router.PlayerPoint()
		if pt and pt.map and FLE.Data and FLE.Sync then
			local z = FLE.Data.GetZone(pt.map)
			local st = z and FLE.Sync.GetZoneStatus(pt.map)
			if z and st then
				GameTooltip:AddLine(string.format("%s: %d/%d explored", z.name, st.discovered, st.total), 0.45, 0.92, 1)
			end
		end
		GameTooltip:AddLine("Left-click: Open Zone Picker", 1, 1, 1)
		GameTooltip:AddLine("Right-click: Toggle Route Guide", 1, 1, 1)
		GameTooltip:AddLine("Drag: Move button", 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)

	btn = b
	PlaceButton()
	return b
end

function Mini.ApplyVisibility()
	CreateButton()
	if not btn then return end
	local show = not FLE.db or not FLE.db.minimap or FLE.db.minimap.shown ~= false
	btn:SetShown(show)
	PlaceButton()
end

function Mini.Init()
	Mini.ApplyVisibility()
end
