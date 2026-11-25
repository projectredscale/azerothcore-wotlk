-- fixes no animation when using Sapta item near a Shrine
-- GameObjects
SET @EARTH_TAUREN_SHRINE := 100028;
SET @EARTH_ORC_SHRINE := 101749;
SET @FIRE_SHRINE := 101748;
SET @WATER_SHRINE := 101750;
SET @AIR_SHRINE := 101751;
-- Spells
SET @EARTH := 8202;
SET @FIRE := 8898;
SET @WATER := 8899;
-- SET @AIR := xxxx; -- Entry does not exist

DELETE FROM `conditions` WHERE (`SourceTypeOrReferenceId` = 13) AND (`SourceGroup` = 4) AND (`SourceEntry` IN (@EARTH, @FIRE, @WATER)) AND (`SourceId` = 0) AND (`ConditionTypeOrReference` = 31) AND (`ConditionTarget` = 0) AND (`ConditionValue1` = 5) AND (`ConditionValue3` = 0);
INSERT INTO `conditions` (`SourceTypeOrReferenceId`, `SourceGroup`, `SourceEntry`, `SourceId`, `ElseGroup`, `ConditionTypeOrReference`, `ConditionTarget`, `ConditionValue1`, `ConditionValue2`, `ConditionValue3`, `NegativeCondition`, `ErrorType`, `ErrorTextId`, `ScriptName`, `Comment`) VALUES
(13, 4, @EARTH, 0, 0, 31, 0, 5, @EARTH_TAUREN_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @EARTH, 0, 1, 31, 0, 5, @EARTH_ORC_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @EARTH, 0, 2, 31, 0, 5, @FIRE_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @EARTH, 0, 3, 31, 0, 5, @WATER_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @EARTH, 0, 4, 31, 0, 5, @AIR_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @FIRE, 0, 0, 31, 0, 5, @EARTH_TAUREN_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @FIRE, 0, 1, 31, 0, 5, @EARTH_ORC_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @FIRE, 0, 2, 31, 0, 5, @FIRE_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @FIRE, 0, 3, 31, 0, 5, @WATER_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @FIRE, 0, 4, 31, 0, 5, @AIR_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @WATER, 0, 0, 31, 0, 5, @EARTH_TAUREN_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @WATER, 0, 1, 31, 0, 5, @EARTH_ORC_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @WATER, 0, 2, 31, 0, 5, @FIRE_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @WATER, 0, 3, 31, 0, 5, @WATER_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine'),
(13, 4, @WATER, 0, 4, 31, 0, 5, @AIR_SHRINE, 0, 0, 0, 0, '', 'target must be Shaman Shrine');
