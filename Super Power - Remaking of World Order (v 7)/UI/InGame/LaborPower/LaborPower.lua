-------------------------------------------------
-- Labor Power: the Works view. Click a tile and choose what is built there and by how many laborers, plan roads, sort and cancel
-- the own orders. Opened with the button at the minimap or the key J. The signs on the map are in LaborPowerSigns.lua.
-------------------------------------------------
include("InstanceManager")
include("LaborPowerCommon")

local INTERFACEMODE_LABOR_POWER = GameInfoTypes.INTERFACEMODE_LABOR_POWER
if not Game.IsOption("GAMEOPTION_SP_CITY_CREWS") or INTERFACEMODE_LABOR_POWER == nil then
	ContextPtr:SetHide(true)
	return
end

-- Highlight style of the base game without a color of its own
local STYLE_SELECTED = "EditorHexStyle1"

local REFRESH_DELAY = 0.3
local CONFIRM_SECONDS = 4
-- Sizes from LaborPower.xml
local PANEL_TOP, PANEL_WIDTH, PANEL_HEAD, PANEL_FOOT, SCROLL_BAR_WIDTH = 38, 316, 44, 54, 20
local ROW_HEIGHT, LATER_HEIGHT = 50, 30
local MENU_WIDTH, STRIP_WIDTH = 292, 560
local GAP = 6
-- The core moves an order by these
local MOVE_TOP, MOVE_UP, MOVE_DOWN, MOVE_BOTTOM = -2, -1, 1, 2

local g_choices = InstanceManager:new("ChoiceInstance", "ChoiceButton", Controls.ChoiceStack)
local g_actions = InstanceManager:new("ActionInstance", "ActionButton", Controls.ActionStack)
local g_orders = InstanceManager:new("OrderInstance", "OrderRow", Controls.OrdersStack)
local g_dots = InstanceManager:new("RoadDotInstance", "Anchor", Controls.RoadDots)

local g_iScreenWidth, g_iScreenHeight = UIManager:GetScreenSizeVal()
local g_bOpen = false
local g_plot = nil              -- the tile of the menu
local g_iPower = 1              -- how many laborers its next order gets
local g_road = nil              -- the road that is planned: from, to (both tiles, to only after the second click), preview
local g_suggestCity = nil       -- city screen asked for a road to this city
local g_bConfirm = false        -- the next click on Cancel all cancels
local g_bAgain = false

-- Our panels are plain boxes with a thin line around them. Some have a title
local function SizePanel(name, iWidth, iHeight, bTitle)
	Controls[name]:SetSizeVal(iWidth, iHeight)
	Controls[name .. "Left"]:SetSizeY(iHeight)
	Controls[name .. "Right"]:SetSizeY(iHeight)
	Controls[name .. "Top"]:SetSizeX(iWidth)
	Controls[name .. "Bottom"]:SetSizeX(iWidth)
	if bTitle then
		Controls[name .. "Head"]:SetSizeX(iWidth)
		Controls[name .. "Line"]:SetSizeX(iWidth)
	end
	Controls[name .. "Right"]:ReprocessAnchoring()
	Controls[name .. "Bottom"]:ReprocessAnchoring()
	Controls[name]:ReprocessAnchoring()
end

local function Enable(button, bEnabled, fAlpha)
	button:SetDisabled(not bEnabled)
	button:SetAlpha(bEnabled and 1 or fAlpha or 0.45)
end

-------------------------------------------------
-- Map
-------------------------------------------------
local function Highlight(plot, color, style)
	Events.SerialEventHexHighlight(ToHexFromGrid(Vector2(plot:GetX(), plot:GetY())), true, color, style)
end

local function HasLightningWarfare()
	local iPolicy = GameInfoTypes.POLICY_LIGHTNING_WARFARE
	local player = LaborPower.GetPlayer()
	return player:HasPolicy(iPolicy) and not player:IsPolicyBlocked(iPolicy)
end

local function AddDot(x, y, z, color, bLarge, iNeed)
	local dot = g_dots:GetInstance()
	dot.Anchor:SetWorldPositionVal(x, y, z)
	dot.Dot:SetTextureOffsetVal(bLarge and 260 or 276, 200)
	dot.Dot:SetColor(LaborPower.COLORS[color])
	dot.Need:SetText(iNeed > 1 and tostring(iNeed) or "")
end

-- A dot on every tile that is still to do, and a small one on the way to the next
local function DrawPath(path, GetColor)
	local last = nil
	for _, tile in ipairs(path) do
		local x, y, z = GridToWorld(tile.X, tile.Y)
		local color = GetColor(tile)
		if tile.Open then
			AddDot(x, y, z, color, true, tile.LaborPowerNeeded)
		end
		-- Not across the edge where the map begins again
		if last and (tile.Open or last.tile.Open) and math.abs(last.tile.X - tile.X) <= 1 then
			AddDot((x + last.x) / 2, (y + last.y) / 2, (z + last.z) / 2, color, false, 1)
		end
		last = { tile = tile, x = x, y = y, z = z }
	end
end

-- While a road is planned the map shows only this road
local function DrawRoads()
	g_dots:ResetInstances()
	if not g_bOpen then
		return
	end
	if g_road then
		local p = g_road.preview
		local bUsable = HasLightningWarfare()
		DrawPath(p and p.Path or {}, function(tile)
			local bEnemy = p.EnemyPlayer ~= nil and Map.GetPlot(tile.X, tile.Y):GetOwner() == p.EnemyPlayer
			return bEnemy and not bUsable and "STOPPED" or "ORDER"
		end)
		return
	end
	for _, road in ipairs(LaborPower.GetPlayer():GetLaborPowerRoads()) do
		DrawPath(road.Path, function() return road.Stopped and "STOPPED" or road.Urgent and "ORDER" or "LABOR_POWER" end)
	end
end

-------------------------------------------------
-- Header and the player's own orders
-------------------------------------------------
local function GetPanelRight()
	return Controls.OrdersPanel:IsHidden() and 0 or GAP + Controls.OrdersPanel:GetSizeX()
end

-- In the middle of what the orders leave free
-- The first of the texts that fits between the orders and the edge of the screen, the last one always
local function SetHeader(...)
	local iLeft, iWidth = GetPanelRight() + GAP, 0
	for _, text in ipairs({ ... }) do
		Controls.HeaderText:SetText(text)
		SizePanel("Header", Controls.HeaderText:GetSizeX() + 60, 36)
		Controls.TopBar:CalculateSize()
		iWidth = Controls.TopBar:GetSizeX()
		if iLeft + iWidth + GAP <= g_iScreenWidth then
			break
		end
	end
	Controls.TopBar:SetOffsetVal(math.max(iLeft, math.floor((iLeft + g_iScreenWidth - iWidth) / 2)), PANEL_TOP)
	Controls.TopBar:ReprocessAnchoring()
end

local function UpdateHeader()
	if g_road then
		SetHeader(LaborPower.Text(g_road.from == nil and "ROAD_START" or g_road.to == nil and "ROAD_END" or "ROAD_READY"))
		Controls.Header:SetToolTipString("")
		return
	end
	local n = LaborPower.GetPlayer():GetLaborPowerTotals()
	local text = LaborPower.Text("HEADER", n.LaborPower, n.Working, n.Travelling, n.Free)
	local full = n.Missing > 0 and LaborPower.Text("HEADER_MISSING", text, n.Missing) or text
	SetHeader(full, text, LaborPower.Text("CITY_HEADER", n.LaborPower))
	Controls.Header:SetToolTipString(full .. "[NEWLINE]" .. LaborPower.Text("HEADER_TT"))
end

local function LookAt(x, y)
	UI.LookAt(Map.GetPlot(x, y), 0)
end

-- Tiles and roads in one list, as the core works on them
local function GetQueue()
	local player = LaborPower.GetPlayer()
	local queue = {}
	for _, order in ipairs(player:GetLaborPowerOrders()) do
		local plot = Map.GetPlot(order.X, order.Y)
		queue[#queue + 1] = {
			place = order.Place, x = order.X, y = order.Y, id = -1, stopped = order.Stopped, working = order.LaborPower, coming = order.Coming,
			name = LaborPower.GetWorkName(order.Build, plot), sub = LaborPower.GetPlace(plot) or "", turns = LaborPower.GetTurnsText(order.TurnsLeft),
			SetIcon = function(row) LaborPower.SetBuildIcon(row, order.Build, plot, false) end,
			Cancel = function() LaborPower.Send("LaborPowerCancel", order.X, order.Y) end,
		}
	end
	for _, road in ipairs(player:GetLaborPowerRoads()) do
		local last = road.Path[#road.Path]
		queue[#queue + 1] = {
			place = road.Place, x = last.X, y = last.Y, id = road.ID, later = not road.Urgent, stopped = road.Stopped, working = road.LaborPower, coming = road.Coming,
			name = LaborPower.GetRoadName(road), sub = "", turns = LaborPower.Text("TILES", road.TilesLeft),
			SetIcon = function(row) LaborPower.SetIcon(row.Icon, GameInfo.Routes[road.Route].Type) row.Hammer:SetHide(true) end,
			Cancel = function() LaborPower.Send("LaborPowerCancelRoad", road.ID) end,
		}
	end
	table.sort(queue, function(a, b) return a.place < b.place end)
	return queue
end

local function Move(item, iStep, iEnd)
	local iMove = UI.ShiftKeyDown() and iEnd or iStep
	if item.id >= 0 then
		LaborPower.Send("LaborPowerMove", -1, -1, item.id, iMove)
	else
		LaborPower.Send("LaborPowerMove", item.x, item.y, -1, iMove)
	end
end

local function AddOrder(queue, i)
	local item, nextItem = queue[i], queue[i + 1]
	local row = g_orders:GetInstance()
	local bFirstLater = item.later and (i == 1 or not queue[i - 1].later)
	row.Later:SetHide(not bFirstLater)
	row.OrderRow:SetSizeY(bFirstLater and ROW_HEIGHT + LATER_HEIGHT or ROW_HEIGHT)
	row.OrderButton:ReprocessAnchoring()

	local color = item.stopped and "STOPPED" or item.later and "LABOR_POWER" or "ORDER"
	local why = item.stopped and LaborPower.Red(Locale.ConvertTextKey(item.stopped))
	local sub = why or item.sub
	local bPips = not item.stopped and item.working + item.coming > 0
	row.OrderPlace:SetText(tostring(i))
	row.Ring:SetColor(LaborPower.COLORS[color])
	item.SetIcon(row)
	row.OrderName:SetText(item.name)
	row.OrderName:SetOffsetVal(66, sub == "" and 0 or -9)
	row.OrderSub:SetText(sub)
	row.OrderTurns:SetText(item.stopped and LaborPower.Red(LaborPower.Text("STOPPED")) or item.turns)
	row.OrderTurns:SetOffsetVal(52, (bPips or item.stopped) and -9 or 0)
	LaborPower.SetPips(row, bPips and item.working or 0, bPips and item.coming or 0, color)

	local lines = { item.name, item.sub ~= "" and item.sub or nil }
	lines[#lines + 1] = why or item.turns
	if bPips then
		lines[#lines + 1] = LaborPower.Text("SIGN_WORKING", item.working)
	end
	row.OrderButton:SetToolTipString(table.concat(lines, "[NEWLINE]"))
	row.OrderButton:RegisterCallback(Mouse.eLClick, function() LookAt(item.x, item.y) end)
	row.OrderUp:RegisterCallback(Mouse.eLClick, function() Move(item, MOVE_UP, MOVE_TOP) end)
	row.OrderDown:RegisterCallback(Mouse.eLClick, function() Move(item, MOVE_DOWN, MOVE_BOTTOM) end)
	row.OrderCancel:RegisterCallback(Mouse.eLClick, item.Cancel)
	-- Only roads cross the line to the idle times
	Enable(row.OrderUp, i > 1 or item.later == true, 0.2)
	Enable(row.OrderDown, item.id >= 0 and (not item.later or nextItem ~= nil) or nextItem ~= nil and not nextItem.later, 0.2)
end

local function UpdateOrders()
	Controls.OrdersPanel:SetHide(g_road ~= nil)
	local queue = GetQueue()
	g_orders:ResetInstances()
	local iList = 0
	for i, item in ipairs(queue) do
		AddOrder(queue, i)
		iList = iList + ROW_HEIGHT + (item.later and (i == 1 or not queue[i - 1].later) and LATER_HEIGHT or 0)
	end
	Controls.OrdersStack:CalculateSize()

	local bNone = #queue == 0
	g_bConfirm = g_bConfirm and not bNone
	Controls.OrdersCount:SetText(bNone and "" or tostring(#queue))
	Controls.NoOrders:SetHide(not bNone)
	Controls.OrdersScroll:SetHide(bNone)
	Controls.CancelAllButton:SetHide(bNone)
	Controls.CancelAllButtonText:SetText(LaborPower.Text(g_bConfirm and "CANCEL_ALL_SURE" or "CANCEL_ALL"))

	-- As high as the screen
	local iHeight = g_iScreenHeight - PANEL_TOP - GAP
	local iRoom = iHeight - PANEL_HEAD - PANEL_FOOT
	local bScroll = iList > iRoom
	SizePanel("OrdersPanel", PANEL_WIDTH + (bScroll and SCROLL_BAR_WIDTH or 0), iHeight, true)
	Controls.OrdersCount:ReprocessAnchoring()
	Controls.CancelAllButton:ReprocessAnchoring()
	Controls.OrdersScroll:SetSizeY(math.min(iList, iRoom))
	for _, control in ipairs({ Controls.OrdersScrollBar, Controls.OrdersScrollUp, Controls.OrdersScrollDown }) do
		control:SetHide(not bScroll)
	end
	Controls.OrdersScrollBar:SetSizeY(iRoom - 36)
	Controls.OrdersScroll:CalculateInternalSize()
end

local function CancelAll()
	local player = LaborPower.GetPlayer()
	for _, order in ipairs(player:GetLaborPowerOrders()) do
		LaborPower.Send("LaborPowerCancel", order.X, order.Y)
	end
	for _, road in ipairs(player:GetLaborPowerRoads()) do
		LaborPower.Send("LaborPowerCancelRoad", road.ID)
	end
end

-------------------------------------------------
-- Menu of a tile
-------------------------------------------------
local ShowMenu, StartRoad

local function SetClick(button, tip, f, fAlpha)
	button:SetToolTipString(tip or "")
	Enable(button, f ~= nil, fAlpha)
	if f then
		button:RegisterCallback(Mouse.eLClick, f)
	else
		button:ClearCallback(Mouse.eLClick)
	end
end

local function AddAction(name, tip, icon, f)
	local row = g_actions:GetInstance()
	row.ActionName:SetText(name)
	LaborPower.SetIcon(row.Icon, icon)
	SetClick(row.ActionButton, tip, f)
end

-- A build and its turns. With more laborers also what it was with one
local function AddChoice(plot, iBuild, tip, turns, before, f)
	local row = g_choices:GetInstance()
	row.ChoiceName:SetText(LaborPower.GetWorkName(iBuild, plot))
	LaborPower.SetBuildIcon(row, iBuild, plot, false)
	row.TurnsBefore:SetText(before or "")
	row.TurnsBefore:SetHide(before == nil)
	row.Arrow:SetHide(before == nil)
	row.Turns:SetText(turns)
	row.ChoiceTurns:CalculateSize()
	row.ChoiceTurns:ReprocessAnchoring()
	SetClick(row.ChoiceButton, tip, f, 0.5)
	return row
end

-- Something that was possible a moment ago may be refused now
local function Order(name, ...)
	local x, y = g_plot:GetX(), g_plot:GetY()
	ShowMenu(nil)
	if not LaborPower.Send(name, x, y, ...) then
		Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_LABOR_POWER_WHY_CANNOT_BUILD"))
	end
end

-- What can be built, the choice of the laborers first and in a frame. What cannot be built now is gray and says why
local function AddBuilds(plot, tile)
	local possible, blocked, why = {}, {}, nil
	for _, b in ipairs(tile.Builds) do
		if b.Why == nil then
			table.insert(possible, b)
		else
			why = why or b.Why
			if b.Why ~= "TXT_KEY_LABOR_POWER_WHY_NO_TECH" and b.Why ~= "TXT_KEY_LABOR_POWER_WHY_CANNOT_BUILD" then
				table.insert(blocked, b)
			end
		end
	end
	local iRepair = GameInfoTypes.BUILD_REPAIR
	local function Rank(b)
		return b.Build == tile.Ordered and 0 or b.Build == iRepair and 1 or b.Build == tile.Wanted and 2 or 3
	end
	table.sort(possible, function(a, b)
		if Rank(a) ~= Rank(b) then return Rank(a) < Rank(b) end
		return a.Build < b.Build
	end)
	if #possible == 0 then
		-- One reason in place of a list of gray buttons
		return Locale.ConvertTextKey(blocked[1] and blocked[1].Why or why or "TXT_KEY_LABOR_POWER_UI_NOTHING")
	end

	local iNow = plot:GetImprovementType()
	for _, b in ipairs(possible) do
		local lines = {}
		if b.Build == tile.Ordered then
			lines[#lines + 1] = LaborPower.Text("SIGN_ORDER")
		elseif b.Build == tile.Wanted then
			lines[#lines + 1] = LaborPower.Text("WANTED")
		end
		if b.LaborPowerNeeded > 1 then
			lines[#lines + 1] = LaborPower.Text("LABOR_POWER_NEEDED", b.LaborPowerNeeded)
		end
		if iNow ~= -1 and GameInfo.Builds[b.Build].ImprovementType then
			lines[#lines + 1] = LaborPower.Text("REPLACES", Locale.ConvertTextKey(GameInfo.Improvements[iNow].Description))
		end
		local iTurns = b.TurnsWith[math.min(g_iPower, #b.TurnsWith)] or b.Turns
		local before = b.TurnsWith[1] and b.TurnsWith[1] ~= iTurns and tostring(b.TurnsWith[1]) or nil
		local row = AddChoice(plot, b.Build, table.concat(lines, "[NEWLINE]"), LaborPower.GetTurnsText(iTurns), before, function() Order("LaborPowerBuild", b.Build, g_iPower) end)
		row.WantedFrame:SetHide(b.Build ~= (tile.Ordered or tile.Wanted))
	end
	for _, b in ipairs(blocked) do
		AddChoice(plot, b.Build, LaborPower.Red(Locale.ConvertTextKey(b.Why)), "", nil, nil).WantedFrame:SetHide(true)
	end
	return nil
end

-- "Berlin: 2 at once, Munich: 1 in 1 turn"
local function GetPowerText(tile)
	local groups, list = {}, {}
	for i = 1, math.min(g_iPower, #tile.Available) do
		local from = tile.Available[i]
		local key = from.City .. "," .. from.Turns
		if groups[key] == nil then
			groups[key] = { city = from.City, turns = from.Turns, count = 0 }
			list[#list + 1] = groups[key]
		end
		groups[key].count = groups[key].count + 1
	end
	local text = nil
	for _, group in ipairs(list) do
		local city = LaborPower.GetPlayer():GetCityByID(group.city)
		if city then
			local part = LaborPower.Text(group.turns > 0 and "FROM_LATER" or "FROM_NOW", city:GetName(), group.count, group.turns)
			text = text and LaborPower.Text("NEXT_JOIN", text, part) or part
		end
	end
	return text or LaborPower.Text("POWER_NONE")
end

-- One, two or three laborers for this tile. More are offered only where they save a turn
local function UpdatePower(plot, tile)
	local bShow, saves = false, { true }
	for _, b in ipairs(tile.Builds) do
		if b.Why == nil and not GameInfo.Builds[b.Build].RouteType then
			bShow = true
			for i = 2, 3 do
				saves[i] = saves[i] or b.TurnsWith[i] ~= nil and b.TurnsWith[i] < b.TurnsWith[i - 1]
			end
		end
	end
	bShow = bShow and plot:GetOwner() == Game.GetActivePlayer()
	Controls.PowerRow:SetHide(not bShow)
	Controls.PowerInfo:SetHide(not bShow)
	Controls.PowerLine:SetHide(not bShow)
	if not bShow then
		g_iPower = 1
		return
	end
	while g_iPower > 1 and not saves[g_iPower] do
		g_iPower = g_iPower - 1
	end
	for i = 1, 3 do
		local bFew = i > 1 and #tile.Available < i
		local tip = bFew and LaborPower.Text("POWER_TOO_FEW", #tile.Available) or saves[i] and LaborPower.Text("POWER_TT", i) or LaborPower.Text("POWER_NO_USE")
		Controls["Power" .. i .. "On"]:SetHide(i ~= g_iPower)
		SetClick(Controls["Power" .. i], tip, saves[i] and not bFew and function()
			g_iPower = i
			-- The order is there already: it changes at once
			if tile.Ordered then
				LaborPower.Send("LaborPowerBuild", plot:GetX(), plot:GetY(), tile.Ordered, i)
			end
			ShowMenu(plot, true)
		end or nil)
	end
	Controls.PowerInfo:SetText(GetPowerText(tile))
end

-- The road plan of the player that still has work on a tile
local function GetRoadAt(plot)
	for _, road in ipairs(LaborPower.GetPlayer():GetLaborPowerRoads()) do
		for _, tile in ipairs(road.Path) do
			if tile.Open and tile.X == plot:GetX() and tile.Y == plot:GetY() then
				return road
			end
		end
	end
end

-- The Inca can clear sheep from hills, workers did it before
local function CanRemoveSheep(plot, player)
	return plot:GetOwner() == player:GetID() and plot:IsHills() and not plot:IsCity() and plot:GetResourceType(-1) == GameInfoTypes.RESOURCE_SHEEP
		and player:HasTrait(GameInfoTypes.TRAIT_GREAT_ANDEAN_ROAD)
end

local function AddActions(plot, tile)
	local player = LaborPower.GetPlayer()
	if tile.Ordered then
		AddAction(LaborPower.Text("CANCEL_ORDER"), LaborPower.Text("CANCEL_ORDER_TT"), "CANCEL", function() Order("LaborPowerCancel") end)
	end
	local road = GetRoadAt(plot)
	if road then
		AddAction(LaborPower.Text("ROAD_CANCEL"), LaborPower.Text("ROAD_CANCEL_TT"), "BUILD_REMOVE_ROUTE", function()
			ShowMenu(nil)
			LaborPower.Send("LaborPowerCancelRoad", road.ID)
		end)
	end
	if not plot:IsWater() then
		AddAction(LaborPower.Text("ROAD_FROM"), LaborPower.Text("ROAD_FROM_TT"), "ROUTE_ROAD", function() StartRoad(plot) end)
	end
	if CanRemoveSheep(plot, player) then
		AddAction(LaborPower.Text("REMOVE_SHEEP"), Locale.ConvertTextKey("TXT_KEY_SP_BTNNOTE_REMOVE_SHEEP_ON_THE_HILLS"), "SHEEP", function()
			ShowMenu(nil)
			plot:SendAndExecuteLuaFunction("CvLuaPlot::lSetResourceType", -1)
			LuaEvents.LaborPowerChanged()
		end)
	end
	if plot:GetOwner() == player:GetID() and not plot:IsCity() then
		if tile.LeftAlone then
			AddAction(LaborPower.Text("RELEASE"), LaborPower.Text("RELEASE_TT"), "GEAR", function() Order("LaborPowerLeaveAlone", false) end)
		else
			AddAction(LaborPower.Text("LEAVE_ALONE"), LaborPower.Text("LEAVE_ALONE_TT"), "NO_GEAR", function() Order("LaborPowerLeaveAlone", true) end)
		end
	end
end

-- Next to the mouse, all of it on the screen and not over the orders
local function PlaceMenu(iHeight)
	local x, y = UIManager:GetMousePos()
	x = x + 50 + MENU_WIDTH <= g_iScreenWidth and x + 50 or x - 50 - MENU_WIDTH
	x = math.max(GetPanelRight() + GAP, x)
	y = math.max(80, math.min(y - 80, g_iScreenHeight - GAP - iHeight))
	Controls.TileMenu:SetOffsetVal(x, y)
end

function ShowMenu(plot, bStay)
	local tile = plot and LaborPower.GetPlayer():GetLaborPowerTile(plot:GetX(), plot:GetY())
	if plot ~= g_plot or not bStay then
		g_iPower = tile and tile.Ordered and tile.OrderedLaborPower or 1
	end
	g_plot = plot
	Controls.TileMenu:SetHide(plot == nil)
	Events.ClearHexHighlightStyle(STYLE_SELECTED)
	if plot == nil then
		return
	end
	Highlight(plot, LaborPower.COLORS.LABOR_POWER, STYLE_SELECTED)

	g_choices:ResetInstances()
	g_actions:ResetInstances()
	Controls.TileTitle:SetText(LaborPower.GetPlotName(plot))
	Controls.TileCity:SetText(not plot:IsCity() and LaborPower.GetPlace(plot) or "")
	UpdatePower(plot, tile)
	local info = not plot:IsCity() and AddBuilds(plot, tile) or nil
	if tile.LeftAlone then
		info = LaborPower.Text("LEFT_ALONE") .. (info and "[NEWLINE]" .. info or "")
	end
	Controls.TileInfo:SetHide(info == nil)
	Controls.TileInfo:SetText(info or "")
	AddActions(plot, tile)
	Controls.TileLine:SetHide(plot:IsCity())

	for _, stack in ipairs({ Controls.ChoiceStack, Controls.ActionStack, Controls.TileStack }) do
		stack:CalculateSize()
		stack:ReprocessAnchoring()
	end
	local iHeight = Controls.TileStack:GetSizeY() + PANEL_HEAD + 8
	SizePanel("TileMenu", MENU_WIDTH, iHeight, true)
	Controls.TileCity:ReprocessAnchoring()
	if not bStay then
		PlaceMenu(iHeight)
	end
	Controls.TileMenu:ReprocessAnchoring()
end

-------------------------------------------------
-- Roads: click the start, the route follows the mouse, click the end
-------------------------------------------------
local function GetPreviewText(p)
	if p == nil then
		return "", "", ""
	elseif p.Why then
		return LaborPower.Red(Locale.ConvertTextKey(p.Why)), "", ""
	end
	-- No turns when too little Labor Power can reach the road
	local text = p.Turns >= 0 and LaborPower.Text("ROAD_COST", p.Tiles, p.Turns, p.Upkeep) or LaborPower.Text("ROAD_COST_NO_LABOR_POWER", p.Tiles, p.Upkeep)
	local land, warning = {}, ""
	if p.Neutral > 0 then
		land[#land + 1] = LaborPower.Text("ROAD_NEUTRAL", p.Neutral, GameDefines.LABOR_POWER_ON_NEUTRAL_TILE)
	end
	if p.EnemyPlayer then
		local iPerUnit = GameDefines.LABOR_POWER_PER_UNIT_IN_ENEMY_LAND
		land[#land + 1] = LaborPower.Text("ROAD_ENEMY", GameDefines.LABOR_POWER_ON_ENEMY_ROAD, p.EnemyLandCap, math.floor(p.EnemyLandCap / iPerUnit), iPerUnit)
		if not HasLightningWarfare() then
			warning = LaborPower.Red(LaborPower.Text("ROAD_NO_LIGHTNING"))
		end
	end
	return text, table.concat(land, "[NEWLINE]"), warning
end

local function UpdateRoad()
	Controls.RoadStrip:SetHide(g_road == nil)
	Events.ClearHexHighlightStyle(STYLE_SELECTED)
	DrawRoads()
	Controls.RoadButton:SetHide(g_road ~= nil)
	Controls.CloseButton:SetHide(g_road ~= nil)
	Controls.AutomationButton:SetHide(g_road ~= nil or not Teams[Game.GetActiveTeam()]:IsHasTech(GameInfoTypes.TECH_AUTOMATION_T))
	if g_road == nil then
		return
	end
	if g_road.from then
		Highlight(g_road.from, LaborPower.COLORS.ORDER, STYLE_SELECTED)
	end
	local p = g_road.preview
	local text, land, warning = GetPreviewText(p)
	Controls.RoadText:SetText(text ~= "" and text or LaborPower.Text(g_road.from and "ROAD_END" or "ROAD_START"))
	Controls.RoadLand:SetText(land)
	Controls.RoadLand:SetHide(land == "")
	Controls.RoadWarning:SetText(warning)
	Controls.RoadWarning:SetHide(warning == "")
	local bReady = g_road.to ~= nil and p ~= nil and p.Why == nil
	Enable(Controls.RoadBuild, bReady)
	Enable(Controls.RoadLater, bReady)
	Controls.RoadTextStack:CalculateSize()
	SizePanel("RoadStrip", STRIP_WIDTH, Controls.RoadTextStack:GetSizeY() + 72)
	Controls.RoadTextStack:ReprocessAnchoring()
	Controls.RoadButtons:ReprocessAnchoring()
end

local function SetRoad(road)
	g_road = road
	UpdateOrders()
	UpdateRoad()
	UpdateHeader()
end

local function PreviewTo(plot)
	g_road.preview = plot and plot ~= g_road.from
		and LaborPower.GetPlayer():GetLaborPowerRoadPreview(g_road.from:GetX(), g_road.from:GetY(), plot:GetX(), plot:GetY(), -1) or nil
end

function StartRoad(plot)
	ShowMenu(nil)
	SetRoad({ from = plot })
end

local function BuildRoad(bUrgent)
	local from, to = g_road.from, g_road.to
	SetRoad(nil)
	if LaborPower.Send("LaborPowerPlanRoad", from:GetX(), from:GetY(), to:GetX(), to:GetY(), -1, bUrgent) == -1 then
		Events.GameplayAlertMessage(Locale.ConvertTextKey("TXT_KEY_LABOR_POWER_WHY_NO_PATH"))
	end
end

-------------------------------------------------
-- Mouse on the map, forwarded by WorldView.lua while in our interface mode
-------------------------------------------------
local function GetPlotUnderMouse()
	local plot = Map.GetPlot(UI.GetMouseOverHex())
	return plot and plot:IsRevealed(Game.GetActiveTeam(), false) and plot or nil
end

local function OnClick()
	local plot = GetPlotUnderMouse()
	if not g_bOpen or plot == nil then
		return
	end
	if g_road == nil then
		ShowMenu(plot)
	elseif g_road.from == nil then
		if not plot:IsWater() then
			SetRoad({ from = plot })
		end
	elseif plot ~= g_road.from then
		-- Another click moves the end
		PreviewTo(plot)
		g_road.to = plot
		UpdateHeader()
		UpdateRoad()
	end
end

local function OnMouseOverHex()
	if g_bOpen and g_road and g_road.from and g_road.to == nil then
		PreviewTo(GetPlotUnderMouse())
		UpdateRoad()
	end
end

-------------------------------------------------
-- Open and close
-------------------------------------------------
local function Refresh()
	UpdateOrders()
	UpdateRoad()
	UpdateHeader()
	if g_plot then
		ShowMenu(g_plot, true)
	end
end

local function Open()
	if not g_bOpen then
		g_bOpen = true
		g_bConfirm = false
		UI.ClearSelectionList()
		UI.SetInterfaceMode(INTERFACEMODE_LABOR_POWER)
		LuaEvents.LaborPowerView(true)
		Controls.Works:SetHide(false)
		Refresh()
	end
end

local function Close()
	if not g_bOpen then
		return
	end
	g_bOpen = false
	g_road = nil
	ShowMenu(nil)
	UpdateRoad()
	Controls.Works:SetHide(true)
	LuaEvents.LaborPowerView(false)
	if UI.GetInterfaceMode() == INTERFACEMODE_LABOR_POWER then
		UI.SetInterfaceMode(InterfaceModeTypes.INTERFACEMODE_SELECTION)
	end
end

-- Right click and Escape: one step back
local function Back()
	if g_plot then
		ShowMenu(nil)
	elseif g_road and g_road.to then
		g_road.to = nil
		UpdateHeader()
		UpdateRoad()
	elseif g_road then
		SetRoad(nil)
	else
		Close()
	end
end

local function Toggle()
	if g_bOpen then
		Close()
	elseif LaborPower.IsOn() and not UI.IsCityScreenUp() then
		Open()
	end
end

-- A road to a city that is not connected, asked for in the city screen
local function Suggest()
	local city = LaborPower.GetPlayer():GetCityByID(g_suggestCity)
	g_suggestCity = nil
	local p = city and LaborPower.GetPlayer():GetLaborPowerRoadSuggestion(city:GetID())
	if p then
		Open()
		SetRoad({ from = Map.GetPlot(p.FromX, p.FromY), to = Map.GetPlot(p.ToX, p.ToY), preview = p })
		LookAt(p.ToX, p.ToY)
	end
end

local g_refresh
g_refresh = LaborPower.NewTimer(function()
	if g_suggestCity then
		Suggest()
	end
	if g_bOpen then
		Refresh()
	end
	if g_bAgain then
		g_bAgain = false
		g_refresh(1)
	end
end)

local g_confirm = 0
Controls.CancelAllButton:RegisterCallback(Mouse.eLClick, function()
	if g_bConfirm and os.clock() - g_confirm < CONFIRM_SECONDS then
		g_bConfirm = false
		CancelAll()
	else
		g_bConfirm = true
		g_confirm = os.clock()
	end
	UpdateOrders()
end)
Controls.CloseButton:RegisterCallback(Mouse.eLClick, Close)
Controls.RoadButton:RegisterCallback(Mouse.eLClick, function() ShowMenu(nil) SetRoad({}) end)
Controls.AutomationButton:RegisterCallback(Mouse.eLClick, function()
	ShowMenu(nil)
	LuaEvents.LaborPowerAutomation()
	LuaEvents.LaborPowerChanged()
end)
Controls.RoadBuild:RegisterCallback(Mouse.eLClick, function() BuildRoad(true) end)
Controls.RoadLater:RegisterCallback(Mouse.eLClick, function() BuildRoad(false) end)
Controls.RoadCancel:RegisterCallback(Mouse.eLClick, function() SetRoad(nil) end)

ContextPtr:SetInputHandler(function(uiMsg, wParam)
	if uiMsg == KeyEvents.KeyDown then
		if wParam == Keys.VK_ESCAPE and g_bOpen then
			Back()
			return true
		elseif wParam == Keys.J and not UI.CtrlKeyDown() and not UI.AltKeyDown() and not UI.ShiftKeyDown() then
			Toggle()
			return true
		end
	end
	return false
end)

LaborPower.Listen(LuaEvents.LaborPowerToggle, Toggle)
LaborPower.Listen(LuaEvents.LaborPowerClick, OnClick)
LaborPower.Listen(LuaEvents.LaborPowerBack, function() if g_bOpen then Back() end end)
LaborPower.Listen(Events.SerialEventMouseOverHex, OnMouseOverHex)
LaborPower.Listen(LuaEvents.LaborPowerSuggestRoad, function(iCity)
	-- After the city screen has closed
	g_suggestCity = iCity
	Events.SerialEventExitCityScreen()
	g_refresh(REFRESH_DELAY)
end)
LaborPower.Listen(LuaEvents.LaborPowerChanged, function()
	g_bAgain = Game.IsNetworkMultiPlayer()
	if g_bOpen then
		g_refresh(0)
	end
end)
for _, name in ipairs({ "ActivePlayerTurnStart", "SerialEventImprovementCreated", "SerialEventCityCaptured", "SerialEventCityDestroyed", "WarStateChanged" }) do
	LaborPower.Listen(Events[name], function()
		if g_bOpen then
			g_refresh(REFRESH_DELAY)
		end
	end)
end
-- Something else took over, for example a unit was selected
LaborPower.Listen(Events.InterfaceModeChanged, function(_, iMode)
	if iMode ~= INTERFACEMODE_LABOR_POWER then
		Close()
	end
end)
LaborPower.Listen(Events.SerialEventEnterCityScreen, Close)
LaborPower.Listen(Events.GameplaySetActivePlayer, Close)

ContextPtr:SetShutdown(function()
	ContextPtr:ClearUpdate()
	LaborPower.StopListening()
end)
