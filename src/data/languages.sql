-- Register Czech (cs_CZ) as an unofficial language, modeled on Polish (pl_PL)
-- with English (en_US) as fallback and default audio language and Czech plural
-- rules (PluralRule = 9).
INSERT OR REPLACE INTO "Languages" VALUES('cs_CZ','Čeština',null,9,1);
INSERT OR REPLACE INTO "DefaultAudioLanguages" VALUES('cs_CZ','English(US)');
INSERT OR REPLACE INTO "SteamLanguages" VALUES('czech','cs_CZ');
INSERT OR REPLACE INTO "EpicLanguages" VALUES('cs','cs_CZ');
INSERT OR REPLACE INTO "EpicLanguages" VALUES('cs-CZ','cs_CZ');
INSERT OR REPLACE INTO "LanguagePriorities" VALUES('cs_CZ','cs_CZ',100);
INSERT OR REPLACE INTO "LanguagePriorities" VALUES('cs_CZ','en_US',50);
INSERT OR REPLACE INTO "FontStyleSheets" VALUES('cs_CZ','Civ6_FontStyles_EFIGS.xml', null, 'MinionPro-Medium.otf');
