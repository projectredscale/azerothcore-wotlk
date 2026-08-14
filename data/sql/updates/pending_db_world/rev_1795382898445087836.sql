--
-- Skills 40 (vanilla Poison) and 242 are not in SkillLine.dbc, so these six requirements could never
-- be met and the core now zeroes them. Cleared here, with the rank that went with them.
UPDATE `item_template` SET `RequiredSkill` = 0, `RequiredSkillRank` = 0 WHERE `entry` IN (2895, 2896, 2927, 5654, 5657, 7869);
