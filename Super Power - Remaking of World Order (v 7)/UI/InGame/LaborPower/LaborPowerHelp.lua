-------------------------------------------------
-- Labor Power: help texts that speak of workers have a second version for games without them
-------------------------------------------------
local g_laborPowerHelp = {
	TXT_KEY_WONDER_CHICHEN_ITZA_HELP = true, -- Pyramids
	TXT_KEY_POLICY_CITIZENSHIP_HELP = true,
	TXT_KEY_POLICY_BRANCH_EXPLORATION_HELP = true,
	TXT_KEY_SP_TECH_AUTOMATION_T_HELP = true,
	TXT_KEY_SP_TECH_AUTOMATION_T_HELP_SHORT = true,
	TXT_KEY_GOODY_CHOOSE_WORKER = true,
}

-- The Civilopedia of the main menu has no game
function IsLaborPower()
	return Game ~= nil and Game.IsOption ~= nil and Game.IsOption("GAMEOPTION_SP_CITY_CREWS")
end

function GetLaborPowerHelpKey(key)
	return g_laborPowerHelp[key] and IsLaborPower() and key .. "_LABOR_POWER" or key
end
