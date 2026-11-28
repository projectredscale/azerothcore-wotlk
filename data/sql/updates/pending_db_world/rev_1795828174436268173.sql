--
-- `.learn` help rows: port the rest of the TrinityCore refactor (cc8287927b). Adds the help row for
-- the new `learn all debug`, shows the optional player argument on `learn all crafts`, and corrects
-- the rows whose text no longer matched its handler.
DELETE FROM `command` WHERE `name` IN ('learn all crafts', 'learn all debug', 'learn all gm', 'learn all lang', 'learn all my class', 'learn all my quest', 'learn all my talents', 'learn all my trainer', 'learn all recipes');
INSERT INTO `command` (`name`, `security`, `help`) VALUES
('learn all crafts', 2, 'Syntax: .learn all crafts [$playername]\r\n\r\nLearn all professions and recipes for the selected or $playername player, and set their profession skills to max.'),
('learn all debug', 2, 'Syntax: .learn all debug\r\n\r\nLearn a set of spells useful for testing raid encounters.'),
('learn all gm', 2, 'Syntax: .learn all gm\r\n\r\nLearn all spells of the internal skill, the utility spells Game Masters use.'),
('learn all lang', 2, 'Syntax: .learn all lang\r\n\r\nLearn all languages.'),
('learn all my class', 2, 'Syntax: .learn all my class\r\n\r\nLearn all spells (trainer, talent, and quest rewards) for your class.'),
('learn all my quest', 2, 'Syntax: .learn all my quest\r\n\r\nLearn all spells rewarded from quest for your class.'),
('learn all my talents', 2, 'Syntax: .learn all my talents\r\n\r\nLearn all talents available for your class.'),
('learn all my trainer', 2, 'Syntax: .learn all my trainer\r\n\r\nLearn all spells taught by trainers for your class.'),
('learn all recipes', 2, 'Syntax: .learn all recipes <profession>\r\n\r\nLearn all recipes of the given profession for the selected player, with that skill raised to its maximum. The profession name is required.\r\n\r\nExample: .learn all recipes enchanting');
