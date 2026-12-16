-- macOS bridge handshake. On Mac the native layer cannot hook the game, so it
-- learns the Lua state from this call: os.date reaches libc gmtime/localtime,
-- which the injected dylib interposes. The magic time must fit in 32 bits.
-- It runs once per context so the native side can also route print() to its
-- log. Harmless on Windows, where the DLL has already injected ExposedMembers.CAI.
if os ~= nil and os.date ~= nil then
	pcall(os.date, "ExposedMembers", 1234567890);
end
-- global access to the 'CAI' table, lives on 'ExposedMembers' and created by the dll
CAI = ExposedMembers.CAI

-- Shared services are published by their owning contexts. Read through self so
-- replacement instances and teardown are visible across all Lua contexts.
function CAI:GetUIManager() return self.UIManager end
function CAI:GetAudioManager() return self.AudioManager end
function CAI:GetCursor() return self.Cursor end
function CAI:GetInfo() return self.Info end
function CAI:GetWorldBuilderVisibilityManager() return self.WorldBuilderVisibilityManager end
function CAI:GetWorldClimateHistoryManager() return self.WorldClimateHistoryManager end
function CAI:GetUnitNumbers() return self.UnitNumbers end
function CAI:GetRealEraTracker() return self.RealEraTracker end
function CAI:GetQuickDeals() return self.QuickDeals end
function CAI:GetReports() return self.Reports end
function CAI:GetWorldRankings() return self.WorldRankings end
function CAI:GetTutorialState() return self.TutorialState end
function CAI:GetTutorialWorldAnchor() return self.TutorialWorldAnchor end
function CAI:GetMessageBuffer()
    if self.MessageBuffer == nil then return nil end
    return self.MessageBuffer.GetActive()
end

function CAI:GetPillageRewards() return self.PillageRewards end

-- Read once per context: platform checks can run for every key event. The
-- Mac build is recognized by its native layer: only the dylib has
-- IsCommandDown, and the handshake above has installed it by now. Do not test
-- UI.GetAspyrAppVersion, which the Windows build exposes too.
local m_isMacBuild = (CAI ~= nil and CAI.IsCommandDown ~= nil)

---True on the Aspyr macOS build of the game, where the native layer is the
---injected dylib instead of the DLL. Also the platform check of the full-copy
---vanilla files that carry Aspyr's edits.
---@return boolean
function IsMacBuild()
	return m_isMacBuild
end

---Seconds from a monotonic clock, for CAI timers and delays. On Windows this
---is Automation.GetTime(). On the Mac build Automation.GetTime() advances
---only once per second, so a 0.1 s delay waited up to a full second; the
---dylib supplies a real clock as CAI.GetTime(). The two clocks have
---different origins, so only compare values from this function with each
---other, never with a stored Automation.GetTime() value.
---@return number
function GetMonotonicTime()
	if CAI ~= nil and CAI.GetTime ~= nil then return CAI.GetTime() end
	return Automation.GetTime()
end

-- Mac key rule: Ctrl+arrow bindings read and match as Command+arrow on the
-- Mac build (Shift stacking); no other binding moves. All four Ctrl+arrow
-- combinations are Mission Control shortcuts macOS keeps by default (Ctrl+Up
-- Mission Control, Ctrl+Down application windows, Ctrl+Left/Right switch
-- spaces), so they never reach the game, while Command is free on the arrow
-- keys. Control is not swapped for Command wholesale because Cmd+Space, Tab,
-- Q, W, M and H belong to macOS, and engine hotkey gestures cannot express
-- Command anyway. Command sets no InputStruct modifier flag and arrives as
-- its own key (VK_LWIN), so the state is read live from the dylib, with the
-- key's own down and up events as the fallback.
local m_commandKeyDown = false

---True when a Control binding on this key is Command on the Mac build.
---@param key Keys
---@return boolean
function IsMacCommandKey(key)
	if not m_isMacBuild then return false end
	return key == Keys.VK_LEFT or key == Keys.VK_RIGHT or key == Keys.VK_UP or key == Keys.VK_DOWN
end

---Records Command key-down and key-up events. The UI manager calls this for
---every key event before bindings are matched.
---@param input InputStruct
function TrackCommandKey(input)
	if not m_isMacBuild then return end
	local key = input:GetKey()
	if key == Keys.VK_LWIN or key == Keys.VK_RWIN then
		m_commandKeyDown = (input:GetMessageType() == KeyEvents.KeyDown)
	end
end

---Live Command key state on the Mac build. Always false on Windows.
---@return boolean
function IsCommandDown()
	if not m_isMacBuild then return false end
	if CAI ~= nil and CAI.IsCommandDown ~= nil then return CAI.IsCommandDown() end
	return m_commandKeyDown
end

---The engine's display string for one keyboard gesture of an input action,
---for speech. The Aspyr build reports the Option key as Alt and the engine
---still names it Alt, so on the Mac the Alt modifier is renamed Option.
---Unchanged on Windows.
---@param actionId number
---@param slot integer 0 or 1
---@return string|nil
function GetGestureDisplayText(actionId, slot)
	local gesture = Input.GetGestureDisplayString(actionId, slot)
	if not m_isMacBuild or gesture == nil or gesture == "" then return gesture end
	local alt = Locale.Lookup("LOC_OPTIONS_KEY_ALT")
	local option = Locale.Lookup("LOC_CAI_KEY_OPTION")
	local parts, pos = {}, 1
	while true do
		local first, last = gesture:find(alt, pos, true)
		if first == nil then break end
		-- Only the modifier, which a plus follows; a gesture on the Alt key
		-- itself keeps its name.
		if gesture:find("^ *%+", last + 1) then
			parts[#parts + 1] = gesture:sub(pos, first - 1) .. option
		else
			parts[#parts + 1] = gesture:sub(pos, last)
		end
		pos = last + 1
	end
	parts[#parts + 1] = gesture:sub(pos)
	return table.concat(parts)
end

include("textProcessing")
include("CAIControl")
include("CAICollection")
include("CAISettings")
include("CAI_logging")

-- ===========================================================================
-- Mod suspend/resume (hotseat)
-- The authoritative live flag lives on CAI so every Lua context
-- reads one shared value; CAI.Active == false means suspended.
-- Persistence is the raw CAI config store (the same backend CAISettings uses).
-- ===========================================================================
local CAI_SUSPEND_SECTION = "CAI"
local CAI_SUSPEND_KEY = "Suspended"

---Returns whether the mod is currently active (not suspended). Defaults to
---active when the flag has never been set.
---@return boolean
function IsCAIActive()
    return CAI.Active ~= false
end

---Reads the persisted suspend flag from the CAI config store.
---@return boolean -- true when persisted as suspended
function LoadCAISuspendedFlag()
    if not (CAI and CAI.GetConfigValue) then return false end
    local raw = tostring(CAI.GetConfigValue(CAI_SUSPEND_SECTION, CAI_SUSPEND_KEY, "false")):lower()
    return raw == "true" or raw == "1" or raw == "yes" or raw == "on"
end

---Persists the suspend flag to the CAI config store.
---@param suspended boolean
function SaveCAISuspendedFlag(suspended)
    if not (CAI and CAI.SetConfigValue) then return end
    CAI.SetConfigValue(CAI_SUSPEND_SECTION, CAI_SUSPEND_KEY, suspended and "true" or "false")
end

-- ===========================================================================
-- Viewing player / observer
-- CAI keys per-player state (cursor, message buffer, scanner, reveal) and
-- ownership on the "viewing" player. Normally that is the local player; World
-- Builder/observer contexts may expose either no local player or the observer
-- sentinel directly, and otherwise fall back to the observer. PlayerTypes.OBSERVER (1000) is a positive sentinel that owns
-- nothing and sees everything, so it is safe as a state key (Players[1000] is
-- nil) but callers must treat it as a neutral, see-all viewer, never a real
-- player. Use IsObserverView() to collapse ownership to neutral in that mode.
-- ===========================================================================

---The player id CAI should treat as the current viewer: the local player when
---one exists, otherwise the observer (which may be a real player id or the
---PlayerTypes.OBSERVER sentinel). nil only when neither exists.
---@return integer|nil
function GetViewingPlayerID()
    local playerID = Game.GetLocalPlayer()
    if playerID == PlayerTypes.OBSERVER then
        return playerID
    end
    if playerID ~= nil and playerID >= 0 then
        return playerID
    end

    local observerID = Game.GetLocalObserver()
    if observerID ~= nil and observerID ~= PlayerTypes.NONE then
        return observerID
    end

    return nil
end

---True when CAI is viewing as a generic observer that owns nothing. Civ VI may
---expose PlayerTypes.OBSERVER through either local-player or observer state,
---depending on the context. In this mode ownership collapses to neutral.
---@return boolean
function IsObserverView()
    local playerID = Game.GetLocalPlayer()
    if playerID == PlayerTypes.OBSERVER then
        return true
    end
    if playerID ~= nil and playerID >= 0 then
        return false
    end

    return Game.GetLocalObserver() == PlayerTypes.OBSERVER
end

---World Builder reveal gate. While the Set Visibility tool is armed on a player,
---CAI surfaces (cursor, surveyor, world scanner, plot tooltip) fog plots by that
---player's revealed state instead of the see-all observer view, so placing units
---and revealing/hiding tiles change what can be read according to the game's
---sight rules. Returns (false) when the gate is inactive -- not in the World
---Builder, the Set Visibility tool not armed, or the manager unavailable -- and
---callers keep their normal observer/local-player path. When active, returns
---(true, revealed) for the plot. plot may be a plot object or a plot index.
---@param plot table|integer|nil
---@return boolean isGated, boolean revealed
function GetWorldBuilderRevealGate(plot)
    if plot == nil then return false, false end
    if WorldBuilder == nil or not WorldBuilder.IsActive() then return false, false end
    local visMgr = CAI:GetWorldBuilderVisibilityManager()
    local info = CAI:GetInfo()
    if visMgr == nil or visMgr.IsRevealed == nil
        or info == nil or info.GetWorldBuilderVisibilityPlayer == nil then
        return false, false
    end
    local player = info.GetWorldBuilderVisibilityPlayer()
    if player == nil then return false, false end
    local plotIndex = type(plot) == "number" and plot or plot:GetIndex()
    return true, visMgr.IsRevealed(player, plotIndex) == true
end

---Utility wrapper for 'CAI.output'
---@param text string -- the text to speak
---@param interrupt? boolean -- whether to interrupt any currently speaking text. False by default
---@param processTokens? boolean -- run ProcessText on text before speaking. True by default
---@param force? boolean -- speak even while the mod is suspended (toggle confirmations only)
function Speak(text, interrupt, processTokens, force)
    if not force and CAI.Active == false then return end
    if CAI and CAI.Output then
        local out = tostring(text)
        if processTokens ~= false then out = ProcessText(out) end
        CAI.Output(out, interrupt)
    end
end

---Speak each line in turn. If interrupt is true, only the first line interrupts
---ongoing speech; the rest are queued so they don't cut each other off. Used
---by the manager so focus changes interrupt prior speech without breaking the
---one-line-per-widget Windows screen-reader model.
---@param lines string[]
---@param interrupt? boolean
---@param processTokens? boolean
function SpeakLines(lines, interrupt, processTokens)
    if not lines or #lines == 0 then return end
    for i, line in ipairs(lines) do
        if line and line ~= "" then
            Speak(line, interrupt and i == 1, processTokens)
        end
    end
end

---@param msg any
function LogMessage(msg)
    return CAILogging.Message(msg)
end

---@param msg any
function LogWarn(msg)
    return CAILogging.Warn(msg)
end

---@param msg any
function LogError(msg)
    return CAILogging.Error(msg)
end

---Prints a table to the lua log. Do not use with recursives
---@param tbl table -- the table to print
---@param indent number -- the current indentation level (used for recursive calls, should probably not be set manually)
function PrintTable(tbl, indent)
    if not indent then indent = 0 end
    for k, v in pairs(tbl) do
        local formatting = string.rep("  ", indent) .. tostring(k) .. ": "
        if type(v) == "table" then
            print(formatting)
            PrintTable(v, indent + 1)
        else
            print(formatting .. tostring(v))
        end
    end
end

---Utility helper to wrap a function
---@param orig function -- the original function to wrap
---@param wrapper function -- the wrapper function that takes the original function as the first argument, followed by the original arguments
---@return function -- the wrapped function
function WrapFunc(orig, wrapper)
    return function(...)
        return wrapper(orig, ...)
    end
end

-- TutorialUIRoot_CAI publishes the current detailed item's enabled controls
-- here. CAI-only hotkeys use this state to mirror the controls that vanilla's
-- tutorial overlay permits instead of bypassing that overlay.
function IsCAITutorialControlAllowed(controlId)
    if not IsTutorialRunning or not IsTutorialRunning() then return true end
    local state = CAI:GetTutorialState()
    if not state then return false end
    if state.HasDetailedItem then
        if state.EnabledControlIds and state.EnabledControlIds[controlId] then return true end
        local hash = UITutorialManager:GetHash(controlId)
        return state.EnabledControlHashes and state.EnabledControlHashes[hash] == true
    end
    return state.ActiveItemId == nil
end

function IsCAITutorialControlHashAllowed(controlHash)
    if not IsTutorialRunning or not IsTutorialRunning() then return true end
    local state = CAI:GetTutorialState()
    if not state then return false end
    if state.HasDetailedItem then
        return state.EnabledControlHashes ~= nil
            and state.EnabledControlHashes[controlHash] == true
    end
    return state.ActiveItemId == nil
end

function IsCAITutorialDetailedItem(itemId)
    if not IsTutorialRunning or not IsTutorialRunning() then return false end
    local state = CAI:GetTutorialState()
    return state ~= nil and state.DetailedItemId == itemId
end

---Returns whether the player may dismiss the current full-screen surface.
---During an active tutorial item, closing is allowed only when that detailed
---item explicitly enables one of the supplied vanilla close controls. With no
---controls supplied, closing is restricted until tutorial free roam.
---@param ... string|number Vanilla close-control IDs or hashes
---@return boolean
function IsCAITutorialScreenCloseAllowed(...)
    if not IsTutorialRunning or not IsTutorialRunning() then return true end
    local state = CAI:GetTutorialState()
    if not state then return false end
    if state.ActiveItemId == nil then return true end
    if not state.HasDetailedItem then return false end

    for i = 1, select("#", ...) do
        local control = select(i, ...)
        if type(control) == "number" then
            if state.EnabledControlHashes and state.EnabledControlHashes[control] then
                return true
            end
        elseif type(control) == "string" then
            if state.EnabledControlIds and state.EnabledControlIds[control] then
                return true
            end
            local hash = UITutorialManager:GetHash(control)
            if state.EnabledControlHashes and state.EnabledControlHashes[hash] then
                return true
            end
        end
    end
    return false
end

function AnnounceCAITutorialScreenCloseBlocked()
    Speak(Locale.Lookup("LOC_CAI_UI_CLOSE_BLOCKED_BY_TUTORIAL"))
end

function IsCAIEscapeKeyUp(input)
    return input ~= nil
        and input:GetMessageType() == KeyEvents.KeyUp
        and input:GetKey() == Keys.VK_ESCAPE
end

---Civ VI's tables are read only, meaning that you cannot overright their pairs. This is a workaround by using a proxy for the native table
---@param originalTable table
---@param overrides table
---@return table
function HijackTable(originalTable, overrides)
    if not originalTable then
        print("Error: originalTable cannot be nil")
        return originalTable
    end

    local base = originalTable

    local proxy = setmetatable({}, {
        __index = function(_, key)
            if overrides[key] ~= nil then
                return overrides[key]
            end
            return base[key]
        end
    })

    return proxy
end

-- ===========================================================================
-- Safe action id lookup
-- Custom CAI input actions are registered by data/hotkey_config_CAI.xml. On a
-- sighted install that config is intentionally not loaded, so
-- Input.GetActionId("<CAI action>") returns nil. A nil value is fatal when used
-- as a table key (aborts the whole file load), so this returns a unique,
-- negative sentinel instead. The sentinel is safe as a table key and can never
-- equal a real dispatched action id, so `actionId == SafeActionId("X")`
-- comparisons simply never match when the action is not registered.
-- ===========================================================================
local _cai_missingActionSeq = 0
---Resolves an input action name to its id, or a unique non-nil sentinel when
---the action is not registered. Pass action NAMES only, not numeric indices.
---@param name string
---@return number
function SafeActionId(name)
    local id = Input.GetActionId(name)
    if id ~= nil then
        return id
    end
    _cai_missingActionSeq = _cai_missingActionSeq - 1
    return _cai_missingActionSeq
end

---Returns a list of input action ids given a category string
---@param cat string
---@return number[]
function GetInputActionsByCategory(cat)
    local count = Input.GetActionCount()
    local actions = {}
    for i = 0, count - 1, 1 do
        local action = Input.GetActionId(i);
        local category = Input.GetActionCategory(action)
        if category == cat and Input then
            table.insert(actions, action)
        end
    end
    return actions
end
