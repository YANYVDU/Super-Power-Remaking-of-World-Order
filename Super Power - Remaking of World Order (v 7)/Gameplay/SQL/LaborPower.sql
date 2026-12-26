-- Labor Power takes the place of workers with GAMEOPTION_SP_CITY_CREWS. These bonuses do nothing without it.
-- More numbers: the LABOR_POWER_ rows of Defines from the DLL mod.

-- The DLL mod makes both tables. An older one does not: then they are made here, so that nothing fails, and nobody reads them.
CREATE TABLE IF NOT EXISTS LaborPower_Bonuses (
	SourceType text not null,
	Kind text not null,
	Value integer not null,
	BuildType text default null
);
CREATE TABLE IF NOT EXISTS CityScale_LaborPowerCap (
	CityScaleType text references CityScales(Type),
	Cap integer not null default 0
);

-- What technologies, policies, tenets, buildings, wonders and traits do for Labor Power. All rows of a kind add up. Kinds:
--   SPEED, NEW_CITY_SPEED: percent. SPEED can have a BuildType, then it is only for this build
--   AT_SEA: work on water tiles. COAST_SHARES: coastal cities share without a road
--   CAP: Labor Power more in each city. TRAINING_COST: percent of the price, -20 is cheaper. TRANSFER_TURNS: turns more, -1 is one less
--   NEED_UNOWNED, NEED_ENEMY: Labor Power more for a tile outside of own land, in enemy land. ENEMY_LAND_PER_UNIT: Labor Power more for each own unit there
-- The help of the source shows a line for each row, see LaborPowerHelp.lua.
INSERT INTO LaborPower_Bonuses(SourceType, Kind, Value) VALUES
('BUILDING_PYRAMID', 'SPEED', 25),				-- in place of the free workers
('POLICY_CITIZENSHIP', 'NEW_CITY_SPEED', 100),	-- in place of a free worker in each new city
('POLICY_EXPLORATION', 'COAST_SHARES', 1),
('TECH_FISHERY', 'AT_SEA', 1);

-- The most Labor Power that a city of each size can have. Transfers on the way to it count. The price of training is LABOR_POWER_TRAINING_COST in Defines.
INSERT INTO CityScale_LaborPowerCap(CityScaleType, Cap) VALUES
('CITYSCALE_TOWN', 3),
('CITYSCALE_SMALL', 4),
('CITYSCALE_MEDIUM', 6),
('CITYSCALE_LARGE', 10),
('CITYSCALE_XL', 15),
('CITYSCALE_XXL', 20),
('CITYSCALE_GLOBAL', 30);
