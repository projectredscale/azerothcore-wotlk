-- Bind Ferocious Bite and Conflagrate spell scripts
DELETE FROM `spell_script_names` WHERE `spell_id` = -22568 AND `ScriptName` = 'spell_dru_ferocious_bite';
DELETE FROM `spell_script_names` WHERE `spell_id` = 17962 AND `ScriptName` = 'spell_warl_conflagrate';
INSERT INTO `spell_script_names` (`spell_id`, `ScriptName`) VALUES
(-22568, 'spell_dru_ferocious_bite'),
(17962, 'spell_warl_conflagrate');
