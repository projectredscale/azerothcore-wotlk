--
-- Typo 'permanetly' -> 'permanently'
UPDATE `acore_string` SET `content_default`='Server: {} has banned character {} permanently, reason: {}' WHERE `entry`=11005;
UPDATE `acore_string` SET `content_default`='Server: {} has banned account {} permanently, reason: {}' WHERE `entry`=11007;
UPDATE `acore_string` SET `content_default`='Server: {} has banned ip {} permanently, reason: {}' WHERE `entry`=11018;
