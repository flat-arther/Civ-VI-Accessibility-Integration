-- Fill missing Czech language settings without overriding an installed translation.
INSERT OR IGNORE INTO Languages VALUES ('cs_CZ', 'Čeština', NULL, 9, 1);
INSERT OR IGNORE INTO DefaultAudioLanguages VALUES ('cs_CZ', 'English(US)');
INSERT OR IGNORE INTO SteamLanguages VALUES ('czech', 'cs_CZ');
INSERT OR IGNORE INTO EpicLanguages VALUES ('cs', 'cs_CZ');
INSERT OR IGNORE INTO EpicLanguages VALUES ('cs-CZ', 'cs_CZ');
INSERT OR IGNORE INTO LanguagePriorities VALUES ('cs_CZ', 'cs_CZ', 100);
INSERT OR IGNORE INTO LanguagePriorities VALUES ('cs_CZ', 'en_US', 50);
INSERT OR IGNORE INTO FontStyleSheets VALUES ('cs_CZ', 'Civ6_FontStyles_EFIGS.xml', NULL, 'MinionPro-Medium.otf');
