-- Labor Power takes the place of workers with GAMEOPTION_SP_CITY_CREWS. These bonuses do nothing without it.
-- More numbers: the LABOR_POWER_ rows of Defines from the DLL mod.

UPDATE Buildings SET LaborPowerSpeedModifier = 25 WHERE Type = 'BUILDING_PYRAMID';				-- in place of the free workers
UPDATE Policies SET NewCityLaborPowerSpeedModifier = 100 WHERE Type = 'POLICY_CITIZENSHIP';		-- in place of a free worker in each new city
UPDATE Policies SET ConnectsCoastForLaborPower = 1 WHERE Type = 'POLICY_EXPLORATION';			-- coastal cities share laborers without a road
UPDATE Technologies SET AllowsLaborPowerAtSea = 1 WHERE Type = 'TECH_FISHERY';
