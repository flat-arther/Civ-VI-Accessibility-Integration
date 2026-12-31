-- ===========================================================================
-- CAI Settings
-- ===========================================================================

CREATE TABLE IF NOT EXISTS CAI_Settings (
    SettingId       TEXT NOT NULL PRIMARY KEY,
    Section         TEXT NOT NULL,
    SortIndex       INTEGER NOT NULL DEFAULT 0,

    ValueType       TEXT NOT NULL,
    UIType          TEXT NOT NULL,

    DefaultValue    TEXT NOT NULL,

    Label           TEXT NOT NULL,
    Tooltip         TEXT,

    MinValue        REAL,
    MaxValue        REAL,
    StepValue       REAL,
    PageStepValue   REAL,

    EditMode        TEXT,
    ActionValue     TEXT,
    DisplayContext  TEXT NOT NULL DEFAULT 'Any',
    -- 'Any', 'Windows' or 'Mac': which build lists the setting.
    Platform        TEXT NOT NULL DEFAULT 'Any'
);

CREATE TABLE IF NOT EXISTS CAI_SettingOptions (
    SettingId   TEXT NOT NULL,
    Value       TEXT NOT NULL,
    Label       TEXT NOT NULL,
    Tooltip     TEXT,
    SortIndex   INTEGER NOT NULL DEFAULT 0,

    PRIMARY KEY (SettingId, Value)
);

INSERT OR REPLACE INTO CAI_Settings
    (SettingId, Section, SortIndex, ValueType, UIType, DefaultValue, Label, Tooltip, EditMode)
VALUES
    ('SpeakTooltip', 'UI', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_TOOLTIP', 'LOC_CAI_SETTING_SPEAK_TOOLTIP_TOOLTIP', NULL),

    ('SpeakPosition', 'UI', 20, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_POSITION', 'LOC_CAI_SETTING_SPEAK_POSITION_TOOLTIP', NULL),

    ('SpeakRole', 'UI', 30, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_ROLE', 'LOC_CAI_SETTING_SPEAK_ROLE_TOOLTIP', NULL),

    ('FocusTabStripOnFirstEntry', 'UI', 35, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_FOCUS_TAB_STRIP', 'LOC_CAI_SETTING_FOCUS_TAB_STRIP_TOOLTIP', NULL),

    ('AutoFocusFirstSearchResult', 'UI', 40, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_AUTO_FOCUS_FIRST_SEARCH_RESULT', 'LOC_CAI_SETTING_AUTO_FOCUS_FIRST_SEARCH_RESULT_TOOLTIP', NULL),

    ('TreeHomeEndCurrentDepth', 'UI', 50, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_TREE_HOME_END_CURRENT_DEPTH', 'LOC_CAI_SETTING_TREE_HOME_END_CURRENT_DEPTH_TOOLTIP', NULL),

    ('SimplifyTreeNavigation', 'UI', 52, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SIMPLIFY_TREE_NAVIGATION', 'LOC_CAI_SETTING_SIMPLIFY_TREE_NAVIGATION_TOOLTIP', NULL),

    ('SpeakTreeItemCount', 'UI', 54, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_TREE_ITEM_COUNT', 'LOC_CAI_SETTING_SPEAK_TREE_ITEM_COUNT_TOOLTIP', NULL),

    ('TokenSplitLength', 'UI', 60, 'number', 'editbox', '75',
     'LOC_CAI_SETTING_TOKEN_SPLIT_LENGTH', 'LOC_CAI_SETTING_TOKEN_SPLIT_LENGTH_TOOLTIP', 'NumbersOnly'),

    ('TypeToFindIncludeTooltips', 'UI', 70, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_TYPE_TO_FIND_INCLUDE_TOOLTIPS', 'LOC_CAI_SETTING_TYPE_TO_FIND_INCLUDE_TOOLTIPS_TOOLTIP', NULL),

    ('TypeToFindResultNavigation', 'UI', 80, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_TYPE_TO_FIND_RESULT_NAVIGATION', 'LOC_CAI_SETTING_TYPE_TO_FIND_RESULT_NAVIGATION_TOOLTIP', NULL),

    ('SearchTimeout', 'UI', 90, 'number', 'editbox', '1.0',
     'LOC_CAI_SETTING_SEARCH_TIMEOUT', 'LOC_CAI_SETTING_SEARCH_TIMEOUT_TOOLTIP', 'NumbersOnly'),

    ('ShowTutorials', 'UI', 100, 'bool', 'checkbox', 'true',
     'LOC_CAI_TUTORIAL_SHOW_TUTORIALS', 'LOC_CAI_TUTORIAL_SHOW_TUTORIALS_TOOLTIP', NULL),

    ('SpeakTurnBlockers', 'Events', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_TURN_BLOCKERS', 'LOC_CAI_SETTING_SPEAK_TURN_BLOCKERS_TOOLTIP', NULL),

    ('SpeakBetweenTurnsMessage', 'Events', 20, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_BETWEEN_TURNS_MESSAGE', 'LOC_CAI_SETTING_SPEAK_BETWEEN_TURNS_MESSAGE_TOOLTIP', NULL),

    ('AnnounceMultiplayerTurns', 'Events', 25, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_MULTIPLAYER_TURNS', 'LOC_CAI_SETTING_MULTIPLAYER_TURNS_TOOLTIP', NULL),

    ('AudioTagEnabled_CURSOR', 'Cursor', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_CURSOR_AUDIO_ENABLED', 'LOC_CAI_SETTING_CURSOR_AUDIO_ENABLED_TOOLTIP', NULL),

    ('AudioTagVolume_CURSOR', 'Cursor', 20, 'number', 'slider', '100',
     'LOC_CAI_SETTING_CURSOR_AUDIO_VOLUME', 'LOC_CAI_SETTING_CURSOR_AUDIO_VOLUME_TOOLTIP', NULL),

    ('AutoMoveCursorToSelectedCity', 'Cursor', 30, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_AUTO_MOVE_CURSOR_TO_SELECTED_CITY', 'LOC_CAI_SETTING_AUTO_MOVE_CURSOR_TO_SELECTED_CITY_TOOLTIP', NULL),

    ('AutoMoveCursorToSelectedUnit', 'Cursor', 40, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_AUTO_MOVE_CURSOR_TO_SELECTED_UNIT', 'LOC_CAI_SETTING_AUTO_MOVE_CURSOR_TO_SELECTED_UNIT_TOOLTIP', NULL),

    ('ScannerBeaconEnabled', 'WorldScanner', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SCANNER_BEACON_ENABLED', 'LOC_CAI_SETTING_SCANNER_BEACON_ENABLED_TOOLTIP', NULL),

    ('AudioTagVolume_BEACONS', 'WorldScanner', 20, 'number', 'slider', '100',
     'LOC_CAI_SETTING_SCANNER_BEACON_VOLUME', 'LOC_CAI_SETTING_SCANNER_BEACON_VOLUME_TOOLTIP', NULL),

    ('ScannerAutoMoveCursor', 'WorldScanner', 30, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SCANNER_AUTO_MOVE_CURSOR', 'LOC_CAI_SETTING_SCANNER_AUTO_MOVE_CURSOR_TOOLTIP', NULL),

    ('ScannerCoordinates', 'WorldScanner', 40, 'string', 'dropdown', 'disabled',
     'LOC_CAI_SETTING_SCANNER_COORDINATES', 'LOC_CAI_SETTING_SCANNER_COORDINATES_TOOLTIP', NULL),

    ('ScannerAutoFocusValidTargets', 'WorldScanner', 50, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_VALID_TARGETS', 'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_VALID_TARGETS_TOOLTIP', NULL),

    ('ScannerAutoFocusActiveLens', 'WorldScanner', 60, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_ACTIVE_LENS', 'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_ACTIVE_LENS_TOOLTIP', NULL),

    ('ScannerAutoFocusCityManagement', 'WorldScanner', 70, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_CITY_MANAGEMENT', 'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_CITY_MANAGEMENT_TOOLTIP', NULL),

    ('ScannerAutoFocusRecommendations', 'WorldScanner', 80, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_RECOMMENDATIONS', 'LOC_CAI_SETTING_SCANNER_AUTO_FOCUS_RECOMMENDATIONS_TOOLTIP', NULL),

    ('ScannerGroupCitiesByCivilization', 'WorldScanner', 90, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SCANNER_GROUP_CITIES_BY_CIVILIZATION', 'LOC_CAI_SETTING_SCANNER_GROUP_CITIES_BY_CIVILIZATION_TOOLTIP', NULL),

    ('CursorCoordinates', 'Cursor', 50, 'string', 'dropdown', 'disabled',
     'LOC_CAI_SETTING_CURSOR_COORDINATES', 'LOC_CAI_SETTING_CURSOR_COORDINATES_TOOLTIP', NULL),

    ('SpeakOwnerZone', 'Cursor', 60, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_OWNER_ZONE', 'LOC_CAI_SETTING_SPEAK_OWNER_ZONE_TOOLTIP', NULL),

    ('SpeakTerritoryZone', 'Cursor', 70, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_TERRITORY_ZONE', 'LOC_CAI_SETTING_SPEAK_TERRITORY_ZONE_TOOLTIP', NULL),

    ('SpeakContinentZone', 'Cursor', 80, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_CONTINENT_ZONE', 'LOC_CAI_SETTING_SPEAK_CONTINENT_ZONE_TOOLTIP', NULL),

    ('AnnounceVisibilityChangesTurnStart', 'Events', 30, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_TURN_START', 'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_TURN_START_TOOLTIP', NULL),

    ('AnnounceVisibilityChangesOutsideTurn', 'Events', 40, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_OUTSIDE_TURN', 'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_OUTSIDE_TURN_TOOLTIP', NULL),

    ('AnnounceVisibilityChangesWhileMoving', 'Events', 50, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_WHILE_MOVING', 'LOC_CAI_SETTING_ANNOUNCE_VISIBILITY_WHILE_MOVING_TOOLTIP', NULL),

    ('AnnounceUnitMovesOwn', 'Events', 60, 'string', 'dropdown', 'none',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_OWN', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_OWN_TOOLTIP', NULL),

    ('AnnounceUnitMovesTeammate', 'Events', 70, 'string', 'dropdown', 'none',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_TEAMMATE', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_TEAMMATE_TOOLTIP', NULL),

    ('AnnounceUnitMovesHostile', 'Events', 80, 'string', 'dropdown', 'none',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_HOSTILE', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_HOSTILE_TOOLTIP', NULL),

    ('AnnounceUnitMovesNeutral', 'Events', 90, 'string', 'dropdown', 'none',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_NEUTRAL', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_NEUTRAL_TOOLTIP', NULL),

    ('AnnounceUnitMovesCityState', 'Events', 100, 'string', 'dropdown', 'none',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_CITY_STATE', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_CITY_STATE_TOOLTIP', NULL),

    ('AnnounceUnitMovesBarbarian', 'Events', 110, 'string', 'dropdown', 'both',
     'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_BARBARIAN', 'LOC_CAI_SETTING_ANNOUNCE_UNIT_MOVES_BARBARIAN_TOOLTIP', NULL),

    ('AnnounceUnownedCombatResults', 'Events', 120, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_ANNOUNCE_UNOWNED_COMBAT_RESULTS', 'LOC_CAI_SETTING_ANNOUNCE_UNOWNED_COMBAT_RESULTS_TOOLTIP', NULL),

    ('SpeakMessageBufferNotifications', 'MessageBuffer', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_NOTIFICATIONS', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_NOTIFICATIONS_TOOLTIP', NULL),

    ('SpeakMessageBufferTutorials', 'MessageBuffer', 20, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_TUTORIALS', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_TUTORIALS_TOOLTIP', NULL),

    ('SpeakMessageBufferReveals', 'MessageBuffer', 30, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_REVEALS', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_REVEALS_TOOLTIP', NULL),

    ('SpeakMessageBufferCombat', 'MessageBuffer', 40, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_COMBAT', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_COMBAT_TOOLTIP', NULL),

    ('SpeakMessageBufferMovement', 'MessageBuffer', 50, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_MOVEMENT', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_MOVEMENT_TOOLTIP', NULL),

    ('SpeakMessageBufferChat', 'MessageBuffer', 60, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_CHAT', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_CHAT_TOOLTIP', NULL),

    ('SpeakMessageBufferGossip', 'MessageBuffer', 70, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_GOSSIP', 'LOC_CAI_SETTING_SPEAK_MESSAGE_BUFFER_GOSSIP_TOOLTIP', NULL),

    ('MessageBufferLimit', 'MessageBuffer', 80, 'number', 'editbox', '5000',
     'LOC_CAI_SETTING_MESSAGE_BUFFER_LIMIT', 'LOC_CAI_SETTING_MESSAGE_BUFFER_LIMIT_TOOLTIP', 'NumbersOnly'),

    ('WrapUnitCycling', 'Gameplay', 10, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_WRAP_UNIT_CYCLING', 'LOC_CAI_SETTING_WRAP_UNIT_CYCLING_TOOLTIP', NULL),

    ('UnitCyclingFollowPanelSort', 'Gameplay', 20, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_UNIT_CYCLING_FOLLOW_SORT', 'LOC_CAI_SETTING_UNIT_CYCLING_FOLLOW_SORT_TOOLTIP', NULL),

    ('WrapCityCycling', 'Gameplay', 30, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_WRAP_CITY_CYCLING', 'LOC_CAI_SETTING_WRAP_CITY_CYCLING_TOOLTIP', NULL),

    ('CityCyclingFollowReportSort', 'Gameplay', 40, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_CITY_CYCLING_FOLLOW_SORT', 'LOC_CAI_SETTING_CITY_CYCLING_FOLLOW_SORT_TOOLTIP', NULL),

    ('ShowResearchPopupsInMultiplayer', 'Gameplay', 50, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_MULTIPLAYER_RESEARCH_POPUPS', 'LOC_CAI_SETTING_MULTIPLAYER_RESEARCH_POPUPS_TOOLTIP', NULL),

    ('OrderGeographyRiversDownstream', 'Gameplay', 60, 'bool', 'checkbox', 'true',
     'LOC_CAI_SETTING_GEOGRAPHY_RIVERS_DOWNSTREAM', 'LOC_CAI_SETTING_GEOGRAPHY_RIVERS_DOWNSTREAM_TOOLTIP', NULL);

INSERT OR REPLACE INTO CAI_Settings
    (SettingId, Section, SortIndex, ValueType, UIType, DefaultValue, Label, Tooltip,
     EditMode, ActionValue, DisplayContext)
VALUES
    ('ResetModTutorials', 'UI', 110, 'action', 'button', 'reset',
     'LOC_CAI_TUTORIAL_RESET', 'LOC_CAI_TUTORIAL_RESET_TOOLTIP',
     NULL, 'reset', 'Any'),

    ('ManageScannerCategories', 'WorldScanner', 100, 'action', 'button', 'open',
     'LOC_CAI_SETTING_MANAGE_SCANNER_CATEGORIES',
     'LOC_CAI_SETTING_MANAGE_SCANNER_CATEGORIES_TOOLTIP', NULL, 'open', 'InGame');

UPDATE CAI_Settings
SET MinValue = 0, MaxValue = 100, StepValue = 5, PageStepValue = 10
WHERE SettingId IN ('AudioTagVolume_CURSOR', 'AudioTagVolume_BEACONS');

INSERT OR REPLACE INTO CAI_SettingOptions
    (SettingId, Value, Label, Tooltip, SortIndex)
VALUES
    ('CursorCoordinates', 'disabled',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_DISABLED',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_DISABLED_TOOLTIP', 10),

    ('CursorCoordinates', 'append',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_APPEND',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_APPEND_TOOLTIP', 20),

    ('CursorCoordinates', 'prepend',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_PREPEND',
     'LOC_CAI_SETTING_CURSOR_COORDINATES_PREPEND_TOOLTIP', 30),

    ('ScannerCoordinates', 'disabled',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_DISABLED',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_DISABLED_TOOLTIP', 10),

    ('ScannerCoordinates', 'append',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_APPEND',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_APPEND_TOOLTIP', 20),

    ('ScannerCoordinates', 'prepend',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_PREPEND',
     'LOC_CAI_SETTING_SCANNER_COORDINATES_PREPEND_TOOLTIP', 30),

    ('AnnounceUnitMovesOwn', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesOwn', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesOwn', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesOwn', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40),

    ('AnnounceUnitMovesTeammate', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesTeammate', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesTeammate', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesTeammate', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40),

    ('AnnounceUnitMovesHostile', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesHostile', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesHostile', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesHostile', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40),

    ('AnnounceUnitMovesNeutral', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesNeutral', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesNeutral', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesNeutral', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40),

    ('AnnounceUnitMovesCityState', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesCityState', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesCityState', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesCityState', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40),

    ('AnnounceUnitMovesBarbarian', 'military', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_MILITARY_TOOLTIP', 10),
    ('AnnounceUnitMovesBarbarian', 'civilian', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_CIVILIAN_TOOLTIP', 20),
    ('AnnounceUnitMovesBarbarian', 'both', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_BOTH_TOOLTIP', 30),
    ('AnnounceUnitMovesBarbarian', 'none', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE', 'LOC_CAI_SETTING_UNIT_MOVE_FILTER_NONE_TOOLTIP', 40);

-- Speech on the macOS build. The Windows DLL speaks through the running
-- screen reader and has no choice to offer.
INSERT OR REPLACE INTO CAI_Settings
    (SettingId, Section, SortIndex, ValueType, UIType, DefaultValue, Label, Tooltip, Platform)
VALUES
    ('SpeakThroughVoiceOver', 'Speech', 10, 'bool', 'checkbox', 'false',
     'LOC_CAI_SETTING_SPEAK_THROUGH_VOICEOVER', 'LOC_CAI_SETTING_SPEAK_THROUGH_VOICEOVER_TOOLTIP', 'Mac');
