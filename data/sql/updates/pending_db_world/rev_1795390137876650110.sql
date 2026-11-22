--
-- Will of the Necropolis: the talent chain is missing, so spell_dk_will_of_the_necropolis cannot
-- resolve its rank and `_Validate` drops the script from all three aura ranks (52284-52286).
-- `Validate` asks `GetSpellWithRank(49189, rank, strict)`, which returns 0 without a chain, and the
-- absorb percentage lives in the talent row's effect 0. The aura chain (52284-52286) is already in
-- `spell_ranks`; only the talent chain (49189, 50149, 50150) is missing, and `spell_id` is UNIQUE so
-- none of the three is in another chain.
DELETE FROM `spell_ranks` WHERE `first_spell_id` = 49189 AND `rank` IN (1, 2, 3);
INSERT INTO `spell_ranks` (`first_spell_id`, `spell_id`, `rank`) VALUES
(49189, 49189, 1),
(49189, 50149, 2),
(49189, 50150, 3);
