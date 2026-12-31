local turn, active, network, tooltip = 5, true, true, "Ready"
local settings = { SpeakBetweenTurnsMessage = true, AnnounceMultiplayerTurns = true, SpeakTurnBlockers = true }
local spoken = {}
local function noop() end
local function yes() return true end
local function no() return false end
local function events()
    return setmetatable({}, { __index = function(t, key)
        return { Add = function(callback) t[key] = callback end }
    end })
end
Events, LuaEvents = events(), events()
include, IsExpansion1Active, IsExpansion2Active, IsCAIActive = noop, no, no, yes
CAIModSupport = setmetatable({}, { __index = function() return no end })
PopupDialog = { KeepWidgetThroughButtonActions = noop }
CAI = { GetUIManager = noop }
Input = { GetActionId = function(name) return name end }
ContextPtr = { IsHidden = no, RequestRefresh = noop, SetInputHandler = noop,
    SetRefreshHandler = function(self, callback) self.refresh = callback end }
function WrapFunc(orig, wrapper) return function(...) return wrapper(orig, ...) end end
OnRefresh = noop
Controls = {}
CAIControl = { Tooltip = function() return tooltip end }
CAISettings = { GetBool = function(key) return settings[key] end }
Game = { GetLocalPlayer = function() return 0 end, GetCurrentGameTurn = function() return turn end }
GameConfiguration = { IsNetworkMultiplayer = function() return network end }
Players = { [0] = { IsTurnActive = function() return active end },
    [1] = { IsHuman = yes, IsMajor = yes }, [2] = { IsHuman = no } }
PlayerConfigurations = { [1] = { GetPlayerName = function() return "Alex" end }, [2] = {} }
NotificationManager = { GetFirstEndTurnBlocking = noop }
EndTurnBlockingTypes = { ENDTURN_BLOCKING_UNIT_NEEDS_ORDERS = 1 }
Locale = { Lookup = function(tag, name) return name and tag .. " " .. name or tag end }
function Speak(text) table.insert(spoken, text) end
dofile("src/UI/inGame/ActionPanel_CAI.lua")

local function expect(text)
    assert(#spoken == (text and 1 or 0) and spoken[1] == text, table.concat(spoken, ", "))
    spoken = {}
end
local function refresh(text)
    tooltip = text
    ContextPtr.refresh()
end
refresh("Ready")
expect("Ready")
Events.PlayerTurnActivated(1, true)
Events.RemotePlayerTurnEnd(0)
Events.RemotePlayerTurnEnd(2)
expect()
Events.RemotePlayerTurnEnd(1)
Events.RemotePlayerTurnEnd(1)
expect("LOC_CAI_PLAYER_ENDED_TURN Alex")
active = false
Events.LocalPlayerTurnEnd()
refresh("Waiting")
expect("Waiting")
Events.PlayerTurnActivated(1, false)
Events.PlayerTurnActivated(1, false)
refresh("Waiting for Alex")
expect("LOC_CAI_PLAYER_RESUMED_TURN Alex")
Events.InputActionStarted("ActionPanelSpeakTurnBlockers")
expect("Waiting for Alex")
active = true
refresh("Ready")
expect("Ready")
active = false
Events.LocalPlayerTurnEnd()
refresh("Waiting again")
expect()
settings.AnnounceMultiplayerTurns = false
Events.RemotePlayerTurnEnd(1)
refresh("Waiting")
expect()
turn = turn + 1
Events.LocalPlayerTurnEnd()
refresh("Waiting")
expect("Waiting")
turn = turn + 1
settings.SpeakBetweenTurnsMessage = false
settings.AnnounceMultiplayerTurns = true
Events.LocalPlayerTurnEnd()
refresh("Waiting again")
Events.PlayerTurnActivated(1, true)
Events.RemotePlayerTurnEnd(1)
expect("LOC_CAI_PLAYER_ENDED_TURN Alex")
network = false
settings.SpeakBetweenTurnsMessage = true
Events.PlayerTurnActivated(1, false)
refresh("Please wait")
refresh("Please wait")
expect("Please wait")
print("Action Panel turn speech passed")
