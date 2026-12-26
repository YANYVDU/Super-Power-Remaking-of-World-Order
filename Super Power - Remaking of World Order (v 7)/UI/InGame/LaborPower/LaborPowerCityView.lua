-------------------------------------------------
-- Labor Power: the block in the city screen, included by CityView.lua. What is built here, who comes, what is next
-------------------------------------------------
include("InstanceManager")
include("LaborPowerCommon")

local g_rows = InstanceManager:new("LaborPowerRowInstance", "LaborPowerRow", Controls.LaborPowerRows)
local g_bHeadingOpen = true
local g_iCity = nil

local function AddRow(name, sub, turns, color, tip, iWorking, iComing)
	local row = g_rows:GetInstance()
	row.LaborPowerRowName:SetText(name)
	row.LaborPowerRowName:SetOffsetVal(44, sub == "" and 0 or -9)
	row.LaborPowerRowSub:SetText(sub)
	row.LaborPowerRowTurns:SetText(turns)
	row.LaborPowerRowTurns:SetOffsetVal(8, iWorking + iComing > 0 and -9 or 0)
	row.Ring:SetColor(LaborPower.COLORS[color])
	row.LaborPowerRow:SetToolTipString(tip)
	LaborPower.SetPips(row, iWorking, iComing, color)
	return row
end

local function GetComingFrom(iCity)
	local city = iCity and LaborPower.GetPlayer():GetCityByID(iCity)
	return city and LaborPower.Text("CITY_FROM", city:GetName()) or ""
end

-- What is built in this city, and what the player sent here that has not arrived
local function UpdateRows(city, c)
	g_rows:ResetInstances()
	for _, site in ipairs(LaborPower.GetPlayer():GetLaborPowerSites()) do
		if site.City == city:GetID() then
			local plot = Map.GetPlot(site.X, site.Y)
			local name = LaborPower.GetWorkName(site.Build, plot)
			local row
			if site.Stopped then
				local why = LaborPower.Red(Locale.ConvertTextKey(site.Stopped))
				row = AddRow(name, why, LaborPower.Red(LaborPower.Text("STOPPED")), "STOPPED", name .. "[NEWLINE]" .. why, 0, 0)
			else
				row = AddRow(name, site.Coming > 0 and GetComingFrom(site.From) or "", LaborPower.GetTurnsText(site.TurnsLeft), site.Ordered and "ORDER" or "LABOR_POWER",
					name .. "[NEWLINE]" .. LaborPower.Text(site.Ordered and "SIGN_ORDER" or "SIGN_LABOR_POWER"), site.LaborPower, site.Coming)
			end
			LaborPower.SetBuildIcon(row, site.Build, plot, false)
		end
	end
	if not c.InPool then
		for _, laborer in ipairs(c.Visitors) do
			if laborer.Arrival then
				-- The first turn it works on
				local turns = LaborPower.GetTurnsText(laborer.Arrival - Game.GetGameTurn() - 1)
				local row = AddRow(LaborPower.Text("LABOR"), GetComingFrom(laborer.Home), turns, "ORDER", LaborPower.Text("LABOR") .. "[NEWLINE]" .. GetComingFrom(laborer.Home), 0, 1)
				LaborPower.SetIcon(row.Icon, "HAMMER")
				row.Hammer:SetHide(true)
			end
		end
	end
	Controls.LaborPowerRows:CalculateSize()
end

-- "3 worked tiles, 1 luxury or strategic resource, 9 other tiles", in the order of the laborers
local function GetNextText(waiting)
	local text = nil
	for _, key in ipairs({ "Repair", "NewLand", "Locked", "Worked", "Resource", "Rest" }) do
		if waiting[key] > 0 then
			local part = LaborPower.Text("NEXT_" .. key:upper(), waiting[key])
			text = text and LaborPower.Text("NEXT_JOIN", text, part) or part
		end
	end
	return text and LaborPower.Text("NEXT", text) or LaborPower.Text("NEXT_NOTHING")
end

local function SetSendButton(button, why, tip)
	button:SetDisabled(why ~= nil)
	button:SetAlpha(why and 0.5 or 1)
	button:SetToolTipString(why and LaborPower.Red(Locale.ConvertTextKey(why)) or LaborPower.Text(tip, GameDefines.LABOR_POWER_SEND_TURNS))
end

function UpdateLaborPower(city)
	local bShow = LaborPower.IsOn() and city:GetOwner() == Game.GetActivePlayer()
	Controls.LaborPowerHeader:SetHide(not bShow)
	Controls.LaborPowerBox:SetHide(not bShow or not g_bHeadingOpen)
	if not bShow then
		return
	end
	g_iCity = city:GetID()
	local c = LaborPower.GetPlayer():GetLaborPowerCity(g_iCity)
	Controls.LaborPowerHeaderLabel:SetText((g_bHeadingOpen and "[ICON_MINUS] " or "[ICON_PLUS] ") .. LaborPower.Text("CITY_HEADER", c.Size))
	Controls.LaborPowerHeaderLabel:SetToolTipString(LaborPower.Text("CITY_HEADER_TT"))
	if not g_bHeadingOpen then
		return
	end

	Controls.LaborPowerStatusDot:SetColor(LaborPower.COLORS[c.InPool and "CONNECTED" or "ALONE"])
	local iHere = c.LaborPower
	for _, laborer in ipairs(c.Visitors) do
		iHere = iHere - (laborer.Arrival and 1 or 0)
	end
	local status = LaborPower.Text(c.InPool and "CITY_CONNECTED" or "CITY_ALONE", c.InPool and c.Pool or iHere)
	Controls.LaborPowerStatusText:SetText(c.Free > 0 and LaborPower.Text("NEXT_JOIN", status, LaborPower.Text("CITY_FREE", c.Free)) or status)
	Controls.LaborPowerStatus:SetToolTipString(LaborPower.Text(c.InPool and "CITY_CONNECTED_TT" or "CITY_ALONE_TT"))
	UpdateRows(city, c)
	Controls.LaborPowerNext:SetText(GetNextText(c.Waiting))

	-- Cities that share laborers can be preferred. To the others the player sends them
	Controls.LaborPowerPriorityButton:SetHide(not c.InPool or LaborPower.GetPlayer():GetNumCities() < 2)
	Controls.LaborPowerPriorityButtonOn:SetHide(not c.Priority)
	Controls.LaborPowerPriorityButtonStar:SetColor(LaborPower.COLORS[c.Priority and "LABOR_POWER" or "ORDER"])
	Controls.LaborPowerPriorityButtonText:SetText(LaborPower.Text(c.Priority and "PRIORITY_ON" or "PRIORITY_SET"))
	Controls.LaborPowerPriorityButton:SetToolTipString(LaborPower.Text(c.Priority and "PRIORITY_ON_TT" or "PRIORITY_SET_TT"))
	Controls.LaborPowerPriorityButton:SetVoid1(c.Priority and 0 or 1)
	Controls.LaborPowerSendButtons:SetHide(c.InPool)
	SetSendButton(Controls.LaborPowerSendButton, c.SendWhy, "SEND_TT")
	SetSendButton(Controls.LaborPowerAwayButton, c.AwayWhy, "SEND_AWAY_TT")
	Controls.LaborPowerSendButtons:CalculateSize()
	Controls.LaborPowerSuggestButton:SetHide(c.Connected or LaborPower.GetPlayer():GetLaborPowerRoadSuggestion(g_iCity) == nil)
	Controls.LaborPowerBox:CalculateSize()
	Controls.LaborPowerBox:ReprocessAnchoring()
end

Controls.LaborPowerHeader:SetHide(true)
Controls.LaborPowerBox:SetHide(true)
Controls.LaborPowerHeader:RegisterCallback(Mouse.eLClick, function()
	g_bHeadingOpen = not g_bHeadingOpen
	OnCityViewUpdate()
end)
Controls.LaborPowerPriorityButton:RegisterCallback(Mouse.eLClick, function(iPriority)
	LaborPower.Send("LaborPowerPriority", g_iCity, iPriority == 1)
end)
Controls.LaborPowerSendButton:RegisterCallback(Mouse.eLClick, function()
	LaborPower.Send("LaborPowerSend", g_iCity)
end)
Controls.LaborPowerAwayButton:RegisterCallback(Mouse.eLClick, function()
	LaborPower.Send("LaborPowerSendAway", g_iCity)
end)
Controls.LaborPowerSuggestButton:RegisterCallback(Mouse.eLClick, function()
	LuaEvents.LaborPowerSuggestRoad(g_iCity)
end)
LuaEvents.LaborPowerChanged.Add(function() OnCityViewUpdate() end)
