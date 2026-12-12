-------------------------------------------------
-- MapLabelManager.lua
-- Continent / ocean / river names drawn on the world map.
-- Data comes from the DLL: Game.GetMapRegions() / Game.GetMapRivers().
-- Region names come from a small pool; a river's name is derived from the
-- root of the region it flows through (Xuanzhou -> Xuan River / 玄洲 -> 玄水).
-- Everything is deterministic, so the labels need no synchronization.
-------------------------------------------------
include("InstanceManager")

print("SP_MAPLABELS: loaded")

local g_RegionIM = InstanceManager:new("RegionLabel", "Anchor", Controls.MapLabelStack)
local g_RiverIM  = InstanceManager:new("RiverLabel", "Anchor", Controls.MapLabelStack)

local g_bVisible = true
local g_iMinRiverLength = 4
local g_Pools = nil

local function GetTextLocalized(sName)
	return Locale.ConvertTextKey("TXT_KEY_SP_" .. sName)
end

local function BuildPools()
	if g_Pools then
		return g_Pools
	end
	local t = {
		landNames = {},
		landRoots = {},
		seaNames = {},
		seaRoots = {},
		suffix = {},
	}
	for i = 1, 12 do
		t.landNames[i] = GetTextLocalized("LAND_NAME_" .. i)
		t.landRoots[i] = GetTextLocalized("LAND_ROOT_" .. i)
	end
	for i = 1, 8 do
		t.seaNames[i] = GetTextLocalized("SEA_NAME_" .. i)
		t.seaRoots[i] = GetTextLocalized("SEA_ROOT_" .. i)
	end
	for i = 1, 7 do
		t.suffix[i] = GetTextLocalized("RIVER_SUFFIX_" .. i)
	end
	g_Pools = t
	return t
end

-- Latin scripts put a space between root and suffix; CJK does not.
local sJoiner = nil
local function GetJoiner()
	if sJoiner == nil then
		sJoiner = ""
		local ok, sLang = pcall(function() return Locale.GetCurrentLanguage() end)
		if ok and sLang and not string.find(sLang, "zh") then
			sJoiner = " "
		end
	end
	return sJoiner
end

-- Deterministic shuffle of the name pools: the offset depends only on the map's own region data, so every client and
-- every load of this map gets the same order, while another map (other areas, sizes, positions) starts elsewhere.
local function PoolOffset(aRegions, bWater)
	local h = 2166136261
	for i = 1, #aRegions do
		local r = aRegions[i]
		if (r.water and true or false) == bWater then
			h = (h * 31 + r.areaID * 7 + r.tiles * 13 + r.x * 17 + r.y * 19) % 1000000007
		end
	end
	return h
end

local function RegionName(kRegion, iOffset)
	local pools = BuildPools()
	local aNames = kRegion.water and pools.seaNames or pools.landNames
	local iIndex = ((kRegion.index - 1 + iOffset) % #aNames) + 1
	return aNames[iIndex]
end

local function RegionRoot(kRegion, iOffset)
	local pools = BuildPools()
	local aRoots = kRegion.water and pools.seaRoots or pools.landRoots
	local iIndex = ((kRegion.index - 1 + iOffset) % #aRoots) + 1
	return aRoots[iIndex]
end

local function IsRevealed(iX, iY, iTeam)
	local pPlot = Map.GetPlot(iX, iY)
	return pPlot ~= nil and pPlot:IsRevealed(iTeam)
end

local function SyncLabels()
	print("SP_MAPLABELS: sync, api=" .. tostring(Game.GetMapRegions ~= nil) .. "/" .. tostring(Game.GetMapRivers ~= nil))
	g_RegionIM:ResetInstances()
	g_RiverIM:ResetInstances()

	if not g_bVisible then
		return
	end
	if not Game.GetMapRegions or not Game.GetMapRivers then
		return
	end

	local iTeam = Game.GetActiveTeam()
	local sJoin = GetJoiner()

	-- areaID -> region, and the region labels themselves
	local mapAreas = {}
	local aRegions = Game.GetMapRegions()
	print("SP_MAPLABELS: regions=" .. tostring(#aRegions))
	local iLandOffset = PoolOffset(aRegions, false)
	local iSeaOffset = PoolOffset(aRegions, true)
	local iNamed, iShown = 0, 0
	for i, kRegion in ipairs(aRegions) do
		mapAreas[kRegion.areaID] = kRegion
		if kRegion.index > 0 then
			iNamed = iNamed + 1
			iShown = iShown + 1
			local kInstance = g_RegionIM:GetInstance()
			if kInstance then
				kInstance.Label:SetText(RegionName(kRegion, kRegion.water and iSeaOffset or iLandOffset))
				local bScaled = pcall(function() kInstance.Label:SetScale(2.0) end)
				if i == 1 then print("SP_MAPLABELS: setscale=" .. tostring(bScaled)) end
				local iX, iY, iZ = GridToWorld(kRegion.x, kRegion.y)
				if iX then
					kInstance.Anchor:SetWorldPositionVal(iX, iY, iZ + 20)
				end
			end
		end
	end
	print("SP_MAPLABELS: named=" .. iNamed .. " shown=" .. iShown)

	-- a river takes the root of the region it flows through;
	-- the suffix cycles within the region so one river system does not repeat
	local aRegionRiverCount = {}
	local aRivers = Game.GetMapRivers()
	print("SP_MAPLABELS: rivers=" .. tostring(#aRivers))
	for i, kRiver in ipairs(aRivers) do
		if kRiver.length >= g_iMinRiverLength then
			local pPlot = Map.GetPlot(kRiver.x1, kRiver.y1)
			local iAreaID = -1
			if pPlot then
				iAreaID = pPlot:GetArea()
			end
			local kRegion = mapAreas[iAreaID]
			local sName = nil
			if kRegion and kRegion.index > 0 then
				local iCount = (aRegionRiverCount[iAreaID] or 0) + 1
				aRegionRiverCount[iAreaID] = iCount
				local pools = BuildPools()
				local sSuffix = pools.suffix[((iCount - 1) % #pools.suffix) + 1]
				sName = RegionRoot(kRegion, kRegion.water and iSeaOffset or iLandOffset) .. sJoin .. sSuffix
			else
				sName = Locale.ConvertTextKey("TXT_KEY_SP_MAP_RIVER", i)
			end

			do
				local kInstance = g_RiverIM:GetInstance()
				if kInstance then
					kInstance.Label:SetText(sName)
					pcall(function() kInstance.Label:SetScale(1.4) end)
					local iX1, iY1, iZ1 = GridToWorld(kRiver.x1, kRiver.y1)
					local iX2, iY2, iZ2 = GridToWorld(kRiver.x2, kRiver.y2)
					if iX1 and iX2 then
						kInstance.Anchor:SetWorldPositionVal((iX1 + iX2) * 0.5, (iY1 + iY2) * 0.5, (iZ1 + iZ2) * 0.5 + 8)
					end
				end
			end
		end
	end
end

function SetMapLabelsVisible(bVisible)
	g_bVisible = bVisible
	if bVisible then
		SyncLabels()
	else
		g_RegionIM:ResetInstances()
		g_RiverIM:ResetInstances()
	end
	local kUserData = Modding.OpenUserData("SP_UserInterfaceOptions", 2)
	if kUserData then
		kUserData.SetValue("ShowMapLabels", bVisible and 1 or 0)
	end
end

local function LoadMapLabelSettings()
	local kUserData = Modding.OpenUserData("SP_UserInterfaceOptions", 2)
	if kUserData then
		local iSaved = kUserData.GetValue("ShowMapLabels")
		if iSaved == 0 then
			g_bVisible = false
		end
	end
end

LuaEvents.MapLabelToggleLabels.Add(SetMapLabelsVisible)
Events.SerialEventEnterCityScreen.Add(function() Controls.MapLabelStack:SetHide(true) end)
Events.SerialEventExitCityScreen.Add(function() Controls.MapLabelStack:SetHide(false); SyncLabels() end)
Events.LoadScreenClose.Add(SyncLabels)

LoadMapLabelSettings()
SyncLabels()
