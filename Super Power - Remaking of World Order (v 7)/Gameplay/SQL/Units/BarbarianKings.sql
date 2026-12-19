-- ==================== Barbarian Kings ====================
-- Start option GAMEOPTION_SP_BARBARIAN_KING. The MPDLL tables BarbarianKings and BarbarianCity_FreeBuildings let a
-- barbarian camp turn into a city ruled by a king, who joins whoever defeats him or takes his city.
-- This file must run before CityStatesAndBarbarianOverrides.sql, which keeps barbarian cities from training kings.

-- What every barbarian city starts with
INSERT INTO BarbarianCity_FreeBuildings(BuildingType) VALUES
('BUILDING_WALLS'),
('BUILDING_BARRACKS'),
('BUILDING_ARMORY');

-- Icons and flags, one column per king: Vercingetorix, Fritigern, Theodoric, Arminius, Rollo, Alfred, Genseric, Modu.
-- The promotion sheet holds the kings' shared promotion, then Fritigern's.
INSERT INTO IconTextureAtlases(Atlas, IconSize, Filename, IconsPerRow, IconsPerColumn) VALUES
('SP_BARBARIAN_KING_ATLAS', 256, 'SPBarbarianKings256.dds', 8, 1),
('SP_BARBARIAN_KING_ATLAS', 128, 'SPBarbarianKings128.dds', 8, 1),
('SP_BARBARIAN_KING_ATLAS',  80, 'SPBarbarianKings80.dds',  8, 1),
('SP_BARBARIAN_KING_ATLAS',  64, 'SPBarbarianKings64.dds',  8, 1),
('SP_BARBARIAN_KING_ATLAS',  45, 'SPBarbarianKings45.dds',  8, 1),
('SP_BARBARIAN_KING_ATLAS',  32, 'SPBarbarianKings32.dds',  8, 1),
('SP_BARBARIAN_KING_FLAG_ATLAS', 32, 'SPBarbarianKingFlags.dds', 8, 1),
('SP_BARBARIAN_KING_PROMOTION_ATLAS', 256, 'SPBarbarianKingPromotions256.dds', 2, 1),
('SP_BARBARIAN_KING_PROMOTION_ATLAS',  64, 'SPBarbarianKingPromotions64.dds',  2, 1),
('SP_BARBARIAN_KING_PROMOTION_ATLAS',  45, 'SPBarbarianKingPromotions45.dds',  2, 1),
('SP_BARBARIAN_KING_PROMOTION_ATLAS',  32, 'SPBarbarianKingPromotions32.dds',  2, 1),
('SP_BARBARIAN_KING_PROMOTION_ATLAS',  16, 'SPBarbarianKingPromotions16.dds',  2, 1);

-- The strength every king has only while barbarians own him
INSERT INTO UnitPromotions(Type, Description, Help, Sound, CannotBeChosen, LostWithUpgrade, CombatPercent, PortraitIndex, IconAtlas, PediaType, PediaEntry)
SELECT 'PROMOTION_BARBARIAN_KING', 'TXT_KEY_PROMOTION_BARBARIAN_KING', 'TXT_KEY_PROMOTION_BARBARIAN_KING_HELP', 'AS2D_IF_LEVELUP', 1, 1, 50, 0, 'SP_BARBARIAN_KING_PROMOTION_ATLAS', 'PEDIA_ATTRIBUTES', 'TXT_KEY_PROMOTION_BARBARIAN_KING';

-- All kings share one class. It cannot be trained.
INSERT INTO UnitClasses(Type, Description, DefaultUnit)
SELECT 'UNITCLASS_BARBARIAN_KING', 'TXT_KEY_UNITCLASS_BARBARIAN_KING', 'UNIT_BARBARIAN_KING_FRITIGERN';

-- ==================== Fritigern (Visigoths), heavy cavalry ====================
-- LostAllMovesAttackCity is a counter: -1 cancels the heavy cavalry's loss of all movement when it attacks a city.
INSERT INTO UnitPromotions(Type, Description, Help, Sound, CannotBeChosen, LostWithUpgrade, MovesChange, ExtraAttacks, CanMoveAfterAttacking, FreePillageMoves, LostAllMovesAttackCity, PortraitIndex, IconAtlas, PediaType, PediaEntry)
SELECT 'PROMOTION_KING_FRITIGERN', 'TXT_KEY_PROMOTION_KING_FRITIGERN', 'TXT_KEY_PROMOTION_KING_FRITIGERN_HELP', 'AS2D_IF_LEVELUP', 1, 0, 1, 1, 1, 1, -1, 1, 'SP_BARBARIAN_KING_PROMOTION_ATLAS', 'PEDIA_ATTRIBUTES', 'TXT_KEY_PROMOTION_KING_FRITIGERN';

INSERT INTO Units(Type, Description, Civilopedia, Strategy, Help, Class, CombatClass, Domain, DefaultUnitAI, Combat, Cost, Moves, BaseSightRange, MilitarySupport, MilitaryProduction, Pillage,
    GoodyHutUpgradeUnitClass, AdvancedStartCost, CombatLimit, XPValueAttack, XPValueDefense, MoveRate, ShowInPedia, UnitArtInfo, UnitFlagIconOffset, UnitFlagAtlas, PortraitIndex, IconAtlas)
SELECT 'UNIT_BARBARIAN_KING_FRITIGERN', 'TXT_KEY_UNIT_BARBARIAN_KING_FRITIGERN', 'TXT_KEY_UNIT_BARBARIAN_KING_FRITIGERN_TEXT', 'TXT_KEY_UNIT_BARBARIAN_KING_STRATEGY', 'TXT_KEY_PROMOTION_KING_FRITIGERN_HELP',
    'UNITCLASS_BARBARIAN_KING', CombatClass, Domain, DefaultUnitAI, Combat, -1, Moves, BaseSightRange, MilitarySupport, MilitaryProduction, Pillage,
    GoodyHutUpgradeUnitClass, -1, CombatLimit, XPValueAttack, XPValueDefense, MoveRate, 1, 'ART_DEF_UNIT_BARBARIAN_KING_FRITIGERN', 1, 'SP_BARBARIAN_KING_FLAG_ATLAS', 1, 'SP_BARBARIAN_KING_ATLAS'
FROM Units WHERE Type = 'UNIT_HORSEMAN';

INSERT INTO Unit_AITypes(UnitType, UnitAIType)         SELECT 'UNIT_BARBARIAN_KING_FRITIGERN', UnitAIType         FROM Unit_AITypes       WHERE UnitType = 'UNIT_HORSEMAN';
INSERT INTO Unit_Flavors(UnitType, FlavorType, Flavor) SELECT 'UNIT_BARBARIAN_KING_FRITIGERN', FlavorType, Flavor FROM Unit_Flavors       WHERE UnitType = 'UNIT_HORSEMAN';
INSERT INTO Unit_ClassUpgrades(UnitType, UnitClassType) SELECT 'UNIT_BARBARIAN_KING_FRITIGERN', UnitClassType     FROM Unit_ClassUpgrades WHERE UnitType = 'UNIT_HORSEMAN';
INSERT INTO UnitGameplay2DScripts(UnitType, SelectionSound, FirstSelectionSound)
SELECT 'UNIT_BARBARIAN_KING_FRITIGERN', SelectionSound, FirstSelectionSound FROM UnitGameplay2DScripts WHERE UnitType = 'UNIT_HORSEMAN';
INSERT INTO Unit_FreePromotions(UnitType, PromotionType) VALUES
('UNIT_BARBARIAN_KING_FRITIGERN', 'PROMOTION_KNIGHT_COMBAT'),
('UNIT_BARBARIAN_KING_FRITIGERN', 'PROMOTION_KING_FRITIGERN');

INSERT INTO BarbarianKings(Type, UnitType, LineUnitClassType, WildPromotionType, CityName, LandWeight, SeaWeight) VALUES
('BARBARIAN_KING_FRITIGERN', 'UNIT_BARBARIAN_KING_FRITIGERN', 'UNITCLASS_HORSEMAN', 'PROMOTION_BARBARIAN_KING', 'TXT_KEY_CITY_NAME_VISIGOTH', 100, 50);

-- He rides at the head of four guards. All use the model of the companion cavalry, his a third larger, and he falls last.
INSERT INTO ArtDefine_UnitInfos(Type, DamageStates, Formation)
SELECT 'ART_DEF_UNIT_BARBARIAN_KING_FRITIGERN', DamageStates, Formation FROM ArtDefine_UnitInfos WHERE Type = 'ART_DEF_UNIT_U_GREEK_COMPANIONCAVALRY';
INSERT INTO ArtDefine_UnitInfoMemberInfos(UnitInfoType, UnitMemberInfoType, NumMembers) VALUES
('ART_DEF_UNIT_BARBARIAN_KING_FRITIGERN', 'ART_DEF_UNIT_MEMBER_BARBARIAN_KING_FRITIGERN', 1),
('ART_DEF_UNIT_BARBARIAN_KING_FRITIGERN', 'ART_DEF_UNIT_MEMBER_U_GREEK_COMPANIONCAVALRY', 4);
INSERT INTO ArtDefine_UnitMemberInfos(Type, Scale, ZOffset, Domain, Model, MaterialTypeTag, MaterialTypeSoundOverrideTag)
SELECT 'ART_DEF_UNIT_MEMBER_BARBARIAN_KING_FRITIGERN', Scale * 1.33, ZOffset, Domain, Model, MaterialTypeTag, MaterialTypeSoundOverrideTag
FROM ArtDefine_UnitMemberInfos WHERE Type = 'ART_DEF_UNIT_MEMBER_U_GREEK_COMPANIONCAVALRY';
INSERT INTO ArtDefine_UnitMemberCombats(UnitMemberType, EnableActions, DisableActions, MoveRadius, ShortMoveRadius, ChargeRadius, AttackRadius, RangedAttackRadius, MoveRate, ShortMoveRate, TurnRateMin, TurnRateMax,
    TurnFacingRateMin, TurnFacingRateMax, RollRateMin, RollRateMax, PitchRateMin, PitchRateMax, LOSRadiusScale, TargetRadius, TargetHeight, HasShortRangedAttack, HasLongRangedAttack, HasLeftRightAttack,
    HasStationaryMelee, HasStationaryRangedAttack, HasRefaceAfterCombat, ReformBeforeCombat, HasIndependentWeaponFacing, HasOpponentTracking, HasCollisionAttack, AttackAltitude, AltitudeDecelerationDistance,
    OnlyTurnInMovementActions, RushAttackFormation, LastToDie)
SELECT 'ART_DEF_UNIT_MEMBER_BARBARIAN_KING_FRITIGERN', EnableActions, DisableActions, MoveRadius, ShortMoveRadius, ChargeRadius, AttackRadius, RangedAttackRadius, MoveRate, ShortMoveRate, TurnRateMin, TurnRateMax,
    TurnFacingRateMin, TurnFacingRateMax, RollRateMin, RollRateMax, PitchRateMin, PitchRateMax, LOSRadiusScale, TargetRadius, TargetHeight, HasShortRangedAttack, HasLongRangedAttack, HasLeftRightAttack,
    HasStationaryMelee, HasStationaryRangedAttack, HasRefaceAfterCombat, ReformBeforeCombat, HasIndependentWeaponFacing, HasOpponentTracking, HasCollisionAttack, AttackAltitude, AltitudeDecelerationDistance,
    OnlyTurnInMovementActions, RushAttackFormation, 1
FROM ArtDefine_UnitMemberCombats WHERE UnitMemberType = 'ART_DEF_UNIT_MEMBER_U_GREEK_COMPANIONCAVALRY';
INSERT INTO ArtDefine_UnitMemberCombatWeapons(UnitMemberType, "Index", SubIndex, ID, VisKillStrengthMin, VisKillStrengthMax, ProjectileSpeed, ProjectileTurnRateMin, ProjectileTurnRateMax, HitEffect, HitEffectScale,
    HitRadius, ProjectileChildEffectScale, AreaDamageDelay, ContinuousFire, WaitForEffectCompletion, TargetGround, IsDropped, WeaponTypeTag, WeaponTypeSoundOverrideTag, MissTargetSlopRadius)
SELECT 'ART_DEF_UNIT_MEMBER_BARBARIAN_KING_FRITIGERN', "Index", SubIndex, ID, VisKillStrengthMin, VisKillStrengthMax, ProjectileSpeed, ProjectileTurnRateMin, ProjectileTurnRateMax, HitEffect, HitEffectScale,
    HitRadius, ProjectileChildEffectScale, AreaDamageDelay, ContinuousFire, WaitForEffectCompletion, TargetGround, IsDropped, WeaponTypeTag, WeaponTypeSoundOverrideTag, MissTargetSlopRadius
FROM ArtDefine_UnitMemberCombatWeapons WHERE UnitMemberType = 'ART_DEF_UNIT_MEMBER_U_GREEK_COMPANIONCAVALRY';
INSERT INTO ArtDefine_StrategicView(StrategicViewType, TileType, Asset)
SELECT 'ART_DEF_UNIT_BARBARIAN_KING_FRITIGERN', TileType, Asset FROM ArtDefine_StrategicView WHERE StrategicViewType = 'ART_DEF_UNIT_U_GREEK_COMPANIONCAVALRY';
