---@meta

---@alias SoundHandle integer
---@alias AttenuationModel
---| 0 # None
---| 1 # Inverse
---| 2 # Linear
---| 3 # Exponential

---@class CAIAttenuationModel
---@field None 0
---@field Inverse 1
---@field Linear 2
---@field Exponential 3

---@class CAI
---@field AttenuationModel CAIAttenuationModel
---@field UIManager? UIScreenManager
---@field AudioManager? CAIAudioManager
---@field Cursor? CAICursor
---@field Info? table
---@field WorldBuilderVisibilityManager? table
---@field WorldClimateHistoryManager? table
---@field UnitNumbers? table
---@field RealEraTracker? table
---@field QuickDeals? table
---@field Reports? table
---@field WorldRankings? table
---@field TutorialState? table
---@field TutorialWorldAnchor? table
---@field MessageBuffer? table MessageBuffer provider; use GetMessageBuffer for the active player's instance.
---@field PillageRewards? table Bounded actor/target queue owned by the gameplay reward bridge.
---@field Active? boolean False means suspended; unset means active.
---@field CloudSaveLoadPending? boolean
---@field WorldBuilderInjectedMapPath? string
---@field EspionagePopupDialogId? string
---@field PlagueLensActive? boolean
CAI = {}

---@return UIScreenManager|nil
function CAI:GetUIManager() end
---@return CAIAudioManager|nil
function CAI:GetAudioManager() end
---@return CAICursor|nil
function CAI:GetCursor() end
---@return table|nil
function CAI:GetInfo() end
---@return table|nil
function CAI:GetWorldBuilderVisibilityManager() end
---@return table|nil
function CAI:GetWorldClimateHistoryManager() end
---@return table|nil
function CAI:GetUnitNumbers() end
---@return table|nil
function CAI:GetRealEraTracker() end
---@return table|nil
function CAI:GetQuickDeals() end
---@return table|nil
function CAI:GetReports() end
---@return table|nil
function CAI:GetWorldRankings() end
---@return table|nil
function CAI:GetTutorialState() end
---@return table|nil
function CAI:GetTutorialWorldAnchor() end
---@return MessageBuffer|nil
function CAI:GetMessageBuffer() end

---@return table? rewards Gameplay actor/target records; absent before gameplay initialization.
function CAI:GetPillageRewards() end

---@param section string
---@param key string
---@param defaultValue string
---@return string|nil
function CAI.GetConfigValue(section, key, defaultValue) end

---Mac build only. Seconds from a monotonic clock; the Windows DLL has no
---such function because Automation.GetTime() is fine there. Read it through
---GetMonotonicTime() in caiUtils.lua.
---@return number
function CAI.GetTime() end

---@param section string
---@param key string
---@param value string
function CAI.SetConfigValue(section, key, value) end

---Mac build only. Live Command key state. Prefer the global IsCommandDown(),
---which falls back to VK_LWIN tracking.
---@return boolean
function CAI.IsCommandDown() end

---Mac build only. The next character typed into the game window and the
---GetMonotonicTime() reading at its key-down, or nil when none is queued.
---The Mac native layer cannot call into Lua, so it queues typed characters
---and UIScreenManager:PollCharInput drains them; on Windows the registered
---handler is called directly and this function does not exist.
---@return string|nil char
---@return number|nil time
function CAI.PollCharInput() end

---@param filePath string
---@return SoundHandle|nil
function CAI.LoadSound(filePath) end

---@param handle SoundHandle
---@return boolean
function CAI.DestroySound(handle) end

---@param handle SoundHandle
function CAI.PlaySound(handle) end

---macOS only: restart the sound from the beginning delayMs from now, on the
---audio engine's clock. nil on Windows.
---@param handle SoundHandle
---@param delayMs integer
function CAI.PlaySoundDelayed(handle, delayMs) end

---@param handle SoundHandle
function CAI.PauseSound(handle) end

---@param handle SoundHandle
function CAI.StopSound(handle) end

---@param handle SoundHandle
---@param volume number
function CAI.SetSoundVolume(handle, volume) end

---@param handle SoundHandle
---@return number
function CAI.GetSoundVolume(handle) end

---@param handle SoundHandle
---@param looping boolean
function CAI.SetSoundLooping(handle, looping) end

---@param handle SoundHandle
---@return boolean
function CAI.IsSoundLooping(handle) end

---@param handle SoundHandle
---@return boolean
function CAI.IsSoundPlaying(handle) end

---@param handle SoundHandle
---@param pitch number
function CAI.SetSoundPitch(handle, pitch) end

---@param handle SoundHandle
---@return number
function CAI.GetSoundPitch(handle) end

---@param handle SoundHandle
---@param pan number
function CAI.SetSoundPan(handle, pan) end

---@param handle SoundHandle
---@return number
function CAI.GetSoundPan(handle) end

---@param handle SoundHandle
---@param x number
---@param y number
---@param z number
function CAI.SetSoundPosition(handle, x, y, z) end

---@param handle SoundHandle
---@return number x
---@return number y
---@return number z
function CAI.GetSoundPosition(handle) end

---@param handle SoundHandle
---@param x number
---@param y number
---@param z number
function CAI.SetSoundDirection(handle, x, y, z) end

---@param handle SoundHandle
---@param x number
---@param y number
---@param z number
function CAI.SetSoundVelocity(handle, x, y, z) end

---@param handle SoundHandle
---@param enabled boolean
function CAI.SetSoundSpatializationEnabled(handle, enabled) end

---@param handle SoundHandle
---@return boolean
function CAI.IsSoundSpatializationEnabled(handle) end

---@param handle SoundHandle
---@param distance number
function CAI.SetSoundMinDistance(handle, distance) end

---@param handle SoundHandle
---@param distance number
function CAI.SetSoundMaxDistance(handle, distance) end

---@param handle SoundHandle
---@param model AttenuationModel
function CAI.SetSoundAttenuationModel(handle, model) end

---@param x number
---@param y number
---@param z number
function CAI.SetListenerPosition(x, y, z) end

---@param x number
---@param y number
---@param z number
function CAI.SetListenerDirection(x, y, z) end

---@param x number
---@param y number
---@param z number
function CAI.SetListenerUp(x, y, z) end

---@param x number
---@param y number
---@param z number
function CAI.SetListenerVelocity(x, y, z) end

---@alias PlotInfoType
---|"plotName"
---| "Owner"
---| "Feature"
---| "NationalPark"
---| "Resources"
---| "Geography"
---| "Movement"
---| "Defense"
---| "Appeal"
---| "Continent"
---| "TileType"
---| "NaturalWonder"
---| "Buildings"
---| "Status"



---@class CAICursorMoveState
---@field fromPlotId integer Plot index before the move.
---@field toPlotId integer Plot index after the move.
---@field distance number Hex distance between from and to.
---@field fromX integer X coordinate before the move.
---@field fromY integer Y coordinate before the move.
---@field toX integer X coordinate after the move.
---@field toY integer Y coordinate after the move.
---@field reason "step"|"jump"|"select"|"snap"|"scope" Why the cursor moved.

---@class CAICursor
---@field curX integer The current X coordinate of the cursor.
---@field curY integer The current Y coordinate of the cursor.
---@field lastOwnerZone string|nil Last spoken owner zone text.
---@field lastContinentZone string|nil Last spoken continent zone text.
---@field lastTerritoryZone string|nil Last spoken territory zone text (XP2: deserts, mountains, seas, lakes, oceans).
---@field lastVolcanoZone string|nil Last spoken volcano zone text (XP2).
---@field lastNationalParkZone string|nil Last spoken national park zone text.
CAICursor = {}

---Sets cursor coordinates. Updates zone tracking and announces zone changes.
---@param x integer
---@param y integer
---@return boolean moved True if coordinates were set successfully.
function CAICursor:SetCoords(x, y) end

---Unified move entry point. Resolves plotId, enforces an active city-interface scope,
---updates coordinates and zones, speaks direction on "jump" and "select" reasons,
---and fires LuaEvents.CAICursorMoved(state).
---@param plotId integer Target plot index.
---@param reason "step"|"jump"|"select"|"snap"|"scope" Why the cursor is moving.
function CAICursor:MoveTo(plotId, reason) end

---Clears the cached city-management cursor scope.
function CAICursor:InvalidateCityScope() end

---Moves the cursor to the selected city center when it is outside the active city-interface scope.
function CAICursor:EnsureCityScopePosition() end

---Moves to the adjacent plot in the given hex direction. Calls MoveTo with reason "step".
---@param dir DirectionTypes The direction index (0-5).
function CAICursor:MoveDirection(dir) end

---Returns the unique Index of the plot currently under the cursor.
---@return integer # The plot index, or -1 if the plot is invalid.
function CAICursor:GetPlotId() end

---Updates zone tracking (continent, owner, territory, volcano, natural wonder, national park).
function CAICursor:UpdateZones() end

---Public move API: call LuaEvents.CAICursorMoveTo(plotId, reason) to move the cursor.
---Direction-based stepping: call LuaEvents.CAICursorMoveDirection(direction).
---Output event: LuaEvents.CAICursorMoved(state) fires after every move with a CAICursorMoveState table.

-- =============================================================================
-- CAI UI Manager — class and method annotations
-- =============================================================================

---Speak a string through the TTS pipeline.
---@param text string
---@param interrupt? boolean Interrupt any speech in flight. Default false.
---@param processTokens? boolean Run ProcessText on text before speaking. Default true.
---@param force? boolean Speak even while the mod is suspended. Default false.
function Speak(text, interrupt, processTokens, force) end

---@return boolean -- true when the accessibility mod is active (not suspended)
function IsCAIActive() end

---@return boolean -- true when the mod is persisted as suspended
function LoadCAISuspendedFlag() end

---@param suspended boolean
function SaveCAISuspendedFlag(suspended) end

---True on the Aspyr macOS build of the game, where the native layer is the
---injected dylib instead of the DLL. Detected from the dylib-only
---CAI.IsCommandDown; UI.GetAspyrAppVersion exists on Windows too.
---@return boolean
function IsMacBuild() end

---Seconds from a monotonic clock for CAI timers and delays: CAI.GetTime()
---on the Mac build, Automation.GetTime() on Windows. Only compare values
---from this function with each other.
---@return number
function GetMonotonicTime() end

---Mac key rule: true when a Control binding on this key (the four arrow keys)
---reads and matches as Command on the Mac build. Always false on Windows.
---@param key Keys
---@return boolean
function IsMacCommandKey(key) end

---Records Command (VK_LWIN) key-down and key-up events as the fallback for
---IsCommandDown() when the native layer is not loaded. The UI manager calls
---this for every key event.
---@param input InputStruct
function TrackCommandKey(input) end

---Live Command key state on the Mac build (CAI.IsCommandDown when available,
---else the tracked VK_LWIN state). Always false on Windows.
---@return boolean
function IsCommandDown() end

---Input.GetGestureDisplayString for speech: on the Mac build the Alt modifier
---is renamed Option, since the engine still names the Option key Alt.
---Unchanged on Windows.
---@param actionId number
---@param slot integer
---@return string|nil
function GetGestureDisplayText(actionId, slot) end

---Speak each line in turn. When interrupt is true only the first line cuts
---ongoing speech; the rest queue so per-widget lines don't trample each other.
---@param lines string[]
---@param interrupt? boolean
---@param processTokens? boolean
function SpeakLines(lines, interrupt, processTokens) end

---Split text into natural spoken lines by combining complete sentences up to
---the requested character length. Oversized sentences remain intact.
---@param text any
---@param maxLength? integer Defaults to the configured token split length.
---@return string[]
function CAIText.SplitTextIntoLines(text, maxLength) end

---Names of events emitted by widgets via UIWidget:Emit(name, ...).
---@alias CAIWidgetEvent
---| "focus_enter"     # widget or a descendant became part of the current focus path
---| "focus_leave"     # widget left the focus path
---| "dismiss"         # owner cancels a dismissible root without accepting its action
---| "activate"        # button / menu item / tree-leaf activation
---| "value_changed"   # ValueWidget value changed (Toggle, Increment, EditBox Commit, SetValue without silent)
---| "text_changed"    # EditBox buffer changed; emitted after the edit is spoken
---| "expanded"        # TreeItem or SubMenu was expanded
---| "collapsed"       # TreeItem or SubMenu was collapsed
---| "row_focus_enter" # DataTable focus entered a different logical row
---| "cell_focus_enter" # DataTable focus entered a cell
---| "row_activate"    # DataTable actionable row activated from one of its cells
---| "sort_changed"    # DataTable sort column or direction changed
---| "rebuilt"         # DataTable completed a rebuild
---| "navigation_wrap" # navigation crossed a wrapping container or tab-control boundary; extra arg is direction (+1/-1)
---| "destroy"         # widget is being destroyed; clean up subscriptions

---Edit modes constraining character input on EditBoxWidget.
---@class EditModesEnum
---@field Normal integer
---@field LettersOnly integer
---@field NumbersOnly integer
---@field AlphanumericOnly integer
EditModes = {}

---A single key binding installed on a widget's InputMap.
---@class InputBinding
---@field Key Keys
---@field Action fun(w:UIWidget):boolean
---@field MSG? KeyEvents  defaults to KeyEvents.KeyUp
---@field IsShift? boolean
---@field IsControl? boolean
---@field IsAlt? boolean
---@field IsCommand? boolean  Mac only: the Command key, for bindings on keys other than the four arrows (those use IsControl, see IsMacCommandKey)
---@field Description? string  LOC tag describing the binding for the input help overlay
---@field Common? boolean  Grouped with common commands in input help
---@field Global? boolean  Honored even while the mod is suspended (mod-toggle binding only)
---@field Activation? boolean  Consume without running while disabled
---@field BubbleWhenDisabled? boolean  Pass this binding to the parent while disabled

---One option in a Dropdown.
---@class DropdownOption
---@field label string
---@field value any
---@field tooltip? string|fun(...):string
---@field extraEvents? table<string,fun(UIWidget, ...):string>

---One column in a GridWidget. `width` is the number of side-by-side tiers
---the column holds (default 1).
---@class GridColumn
---@field header string|fun():string
---@field width? integer

---@class GraphGroup
---@field key string|number Stable group identity.
---@field label string|fun():string Live localized group label.

---@class GraphNodeOptions
---@field group? string|number Optional GraphGroup key.

---Opaque value returned by Manager:CaptureFocusKey and consumed by RestoreFocus.
---@class FocusCapture
---@field key? string
---@field path integer[]

---Opaque return destination for a transient child view. Only the manager reads it.
---@class UIReturnFocusCapture
---@field root UIWidget
---@field path {key: string|nil, widget: UIWidget}[]

---@class CAIAudioPlayOptions
---@field SkipIfPlaying? boolean Suppress playback when the sound handle is already playing.
---@field ListenerPlot? integer|table Explicit listener plot id or Plot; defaults to the current CAI cursor.
---@field MaxDistance? number Audible hex distance for positional falloff; defaults to 30.

---@class CAIAudioDefinitionRow
---@field SoundId string
---@field RelativePath string
---@field Tag string
---@field IsPositional boolean

---@class CAIAudioPlotState
---@field SourcePlotId integer
---@field ListenerPlotId? integer
---@field MaxDistance number

---@class CAIAudioRecord
---@field SoundId string
---@field RelativePath string
---@field FullPath string
---@field Tag string
---@field Handle SoundHandle
---@field IsPositional boolean
---@field BaseGain number
---@field PlotGain number
---@field PlotState? CAIAudioPlotState

---@class CAIAudioQueueItem
---@field SoundId string
---@field SourcePlotId? integer
---@field DueTime number
---@field Options? CAIAudioPlayOptions

---@class CAIAudioManager
---@field MasterVolumeScalar number|nil
---@field Owner any
---@field ModRoot string|nil
---@field IsInitialized boolean
---@field SettingsHooked boolean
---@field SettingsChangedListener fun(settingId:string)|nil
---@field DefinitionsById table<string, CAIAudioDefinitionRow>
---@field LoadedSoundsById table<string, CAIAudioRecord>
---@field SoundsByTag table<string, CAIAudioRecord[]>
---@field Queue CAIAudioQueueItem[]
CAIAudioManager = {}

---@param owner? any
---@return CAIAudioManager
function CAIAudioManager:New(owner) end

---@return number
function CAIAudioManager:GetMasterVolumeScalar() end

---@return boolean changed
function CAIAudioManager:SyncMasterVolume() end

---@return string|nil
function CAIAudioManager:ResolveModRoot() end

---@param relativePath string
---@return string|nil
function CAIAudioManager:BuildFullPath(relativePath) end

---@return CAIAudioDefinitionRow[]
function CAIAudioManager:GetDefinitionRows() end

function CAIAudioManager:LoadDefinitions() end

---@param record CAIAudioRecord|nil
function CAIAudioManager:ApplyTagVolume(record) end

function CAIAudioManager:UnloadSounds() end

function CAIAudioManager:LoadSounds() end

---@param soundId string
---@return CAIAudioRecord|nil
function CAIAudioManager:GetSound(soundId) end

---@param tag string
---@return CAIAudioRecord[]
function CAIAudioManager:GetSoundsByTag(tag) end

---@param prefix string
---@param tag string
---@return string|nil
function CAIAudioManager:FindTagSettingId(prefix, tag) end

---@param tag string
---@return string|nil
function CAIAudioManager:GetTagEnabledSettingId(tag) end

---@param tag string
---@return string|nil
function CAIAudioManager:GetTagVolumeSettingId(tag) end

---@param tag string
---@return boolean
function CAIAudioManager:IsTagEnabled(tag) end

---@param tag string
---@return number
function CAIAudioManager:GetTagVolumeScalar(tag) end

---@param soundId string
function CAIAudioManager:ClearQueuedSound(soundId) end

---@param tag string
function CAIAudioManager:ClearQueuedTag(tag) end

---@param record CAIAudioRecord|nil
---@param options? CAIAudioPlayOptions
---@return boolean
function CAIAudioManager:ShouldSkipPlay(record, options) end

---@param plotOrId integer|table
---@return table|nil plot
---@return integer|nil plotId
function CAIAudioManager:ResolvePlot(plotOrId) end

---@return table|nil plot
---@return integer|nil plotId
function CAIAudioManager:GetDefaultListenerPlot() end

---@param record CAIAudioRecord
---@return boolean
function CAIAudioManager:ApplyPlotAudioParameters(record) end

---@param soundId string
---@param options? CAIAudioPlayOptions
---@return boolean played True when playback was started.
function CAIAudioManager:Play(soundId, options) end

---@param soundId string
---@param sourcePlotOrId integer|table
---@param options? CAIAudioPlayOptions
---@return boolean played
function CAIAudioManager:PlayAtPlot(soundId, sourcePlotOrId, options) end

---@param soundId string
---@param delaySeconds? number
---@param options? CAIAudioPlayOptions
---@return boolean queued True when the sound was accepted into the queue.
function CAIAudioManager:QueueSound(soundId, delaySeconds, options) end

---@param soundId string
---@param sourcePlotOrId integer|table
---@param delaySeconds? number
---@param options? CAIAudioPlayOptions
---@return boolean queued
function CAIAudioManager:QueueSoundAtPlot(soundId, sourcePlotOrId, delaySeconds, options) end

---@param soundId string
---@return boolean
function CAIAudioManager:StopSound(soundId) end

---@param soundId string
---@return boolean
function CAIAudioManager:PauseSound(soundId) end

---@param soundId string
---@param volume number
---@return boolean
function CAIAudioManager:SetSoundVolume(soundId, volume) end

---@param tag string
---@param volume number
---@return boolean
function CAIAudioManager:SetTagVolume(tag, volume) end

---@param tag string
---@return boolean
function CAIAudioManager:StopTag(tag) end

---@param tag string
---@return boolean
function CAIAudioManager:PauseTag(tag) end

function CAIAudioManager:ApplySettings() end

---@param settingId string
function CAIAudioManager:OnSettingsChanged(settingId) end

function CAIAudioManager:HookSettingsChanged() end

function CAIAudioManager:UnhookSettingsChanged() end

function CAIAudioManager:Update() end

---@param owner? any
function CAIAudioManager:Initialize(owner) end

function CAIAudioManager:Shutdown() end

-- -----------------------------------------------------------------------------
-- CAIUITutorialManager
-- -----------------------------------------------------------------------------

---@alias CAITutorialLocalizedText string|fun(context:any, item:CAITutorialItemDefinition):string

---@class CAITutorialItemDefinition
---@field Id string Stable persistence identifier.
---@field RaiseEvents string[] Named events which may raise this item.
---@field Title CAITutorialLocalizedText Localization tag or live localized-text getter.
---@field Content CAITutorialLocalizedText[] Ordered static-text rows.
---@field Order? number Lower values are evaluated first.
---@field Queueable? boolean Whether the item may wait behind another tutorial.
---@field Prerequisites? string[] Item ids which must already be seen.
---@field CanRaise? fun(context:any, item:CAITutorialItemDefinition):boolean
---@field OnOpen? fun(context:any, item:CAITutorialItemDefinition)
---@field OnContinue? fun(context:any, item:CAITutorialItemDefinition)
---@field private _registrationOrder? integer

---@class CAITutorialQueueItem
---@field Item CAITutorialItemDefinition
---@field Owner UIWidget
---@field Context? any

---@class CAITutorialActiveState : CAITutorialQueueItem
---@field Host PanelWidget
---@field Dialog DialogWidget
---@field PreviousFocus? UIWidget

---@class CAIUITutorialManager
---@field Manager? UIScreenManager
---@field Items table<string, CAITutorialItemDefinition>
---@field Listeners table<string, CAITutorialItemDefinition[]>
---@field Queue CAITutorialQueueItem[]
---@field Active? CAITutorialActiveState
---@field NextRegistrationOrder integer
---@field IsClosing boolean
---@field SettingsChangedListener? fun(settingId:string, value:any)
---@field SettingsHooked boolean
CAIUITutorialManager = {}

---@param mgr UIScreenManager
---@return CAIUITutorialManager
function CAIUITutorialManager:New(mgr) end

---@param item CAITutorialItemDefinition
---@return boolean
function CAIUITutorialManager:RegisterItem(item) end

---@param items CAITutorialItemDefinition[]
---@return boolean
function CAIUITutorialManager:RegisterItems(items) end

---@param eventName string
---@param owner UIWidget
---@param context? any
---@return boolean opened
function CAIUITutorialManager:Check(eventName, owner, context) end

---@param itemId string
---@return boolean
function CAIUITutorialManager:IsSeen(itemId) end

---@param itemId string
---@return boolean
function CAIUITutorialManager:MarkSeen(itemId) end

---@param itemId string
---@return boolean
function CAIUITutorialManager:ResetSeen(itemId) end

---@return boolean
function CAIUITutorialManager:ResetAllSeen() end

---@return integer
function CAIUITutorialManager:GetResetGeneration() end

---@return boolean
function CAIUITutorialManager:AreTutorialsEnabled() end

---@return boolean
function CAIUITutorialManager:IsActive() end

---@return boolean
function CAIUITutorialManager:Continue() end

function CAIUITutorialManager:ClearQueue() end

---@param settingId string
---@param value? any
function CAIUITutorialManager:OnSettingsChanged(settingId, value) end

function CAIUITutorialManager:HookSettingsChanged() end

function CAIUITutorialManager:UnhookSettingsChanged() end

---@return boolean opened
function CAIUITutorialManager:OnRouteChanged() end

function CAIUITutorialManager:Shutdown() end

---@class CAIUITutorialCatalog
---@field Manager UIScreenManager
---@field ByRoot table[]
CAIUITutorialCatalog = {}

---@param mgr UIScreenManager
---@return CAIUITutorialCatalog
function CAIUITutorialCatalog:New(mgr) end

---@param root UIWidget
function CAIUITutorialCatalog:OnRootPushed(root) end

-- -----------------------------------------------------------------------------
-- UIWidget — base class
-- -----------------------------------------------------------------------------

---Base widget class. Owns identity, tree ops, predicate getters/setters,
---event listeners, input bindings, and speech assembly.
---@class UIWidget
---@field Id? string
---@field Type? string
---@field Role? string
---@field Parent? UIWidget
---@field Children UIWidget[]
---@field Manager? UIScreenManager
---@field InputMap InputBinding[]
---@field SpeechSettings table<string, boolean>
---@field FocusKey? string             stable identifier that survives rebuilds
---@field Transparent boolean          when true, skipped by BuildAnnouncement
---@field UseDirectionalEntry? boolean Transparent containers use directional first/last entry unless this is false.
---@field DefaultIndex? integer
UIWidget = {}

---@param child UIWidget
---@param focus? boolean Focus the child immediately after adding
function UIWidget:AddChild(child, focus) end

---@param children UIWidget[]
---@param focusIndex? integer
function UIWidget:AddChildren(children, focusIndex) end

---@param index integer
---@param child UIWidget
function UIWidget:InsertChild(index, child) end

---@param index integer
function UIWidget:RemoveChild(index) end

function UIWidget:RemoveFromParent() end

function UIWidget:ClearChildren() end

---Destroy this widget, its descendants, and detach from parent. Emits "destroy"
---before tearing down. Calls Manager:NotifyDestroy so the focus path prunes.
function UIWidget:Destroy() end

---@return integer
function UIWidget:GetIndexInParent() end

---@param child UIWidget
---@return integer
function UIWidget:GetChildIndex(child) end

---@param id string
---@param recurse? boolean
---@return UIWidget|nil
function UIWidget:GetChildById(id, recurse) end

---@return UIWidget[]
function UIWidget:GetVisibleChildren() end

---@return integer|nil visibleIndex, integer visibleTotal
function UIWidget:GetVisiblePosition() end

---Localized spoken position supplied only by an ordered navigation container.
---Returns nil for widgets under ordinary layout parents.
---@return string|nil
function UIWidget:GetPositionString() end

---Manager-derived: the child currently in this widget's segment of CurrentPath,
---or the cached _lastFocusedChild hint when the widget is off-path.
---@return UIWidget|nil
function UIWidget:GetFocusedChild() end

---@return boolean
function UIWidget:IsFocused() end

---@param idx integer
function UIWidget:SetDefaultIndex(idx) end

---Set a label literal or getter function. Resolved at speech time.
---@param arg string|fun(w:UIWidget):string|nil
function UIWidget:SetLabel(arg) end

---@param arg string|fun(w:UIWidget):string|nil
function UIWidget:SetTooltip(arg) end

---@param fn fun(w:UIWidget):any
function UIWidget:SetValueGetter(fn) end

---@param fn fun(w:UIWidget):string
function UIWidget:SetStateGetter(fn) end

---@param fn fun(w:UIWidget):boolean
function UIWidget:SetHiddenPredicate(fn) end

---@param fn fun(w:UIWidget):boolean
function UIWidget:SetDisabledPredicate(fn) end

---@param role string
function UIWidget:SetRole(role) end

---@param key string|nil
function UIWidget:SetFocusKey(key) end

---@param b boolean
function UIWidget:SetTransparent(b) end

---Sound to play on focus_enter (passed to UI.PlaySound). nil disables.
---@param soundName string|nil
function UIWidget:SetFocusSound(soundName) end

---@return string
function UIWidget:GetLabel() end

---@return string
function UIWidget:GetTooltip() end

---@return any
function UIWidget:GetValue() end

---@return string
function UIWidget:GetState() end

---@return boolean
function UIWidget:IsHidden() end

---@return boolean
function UIWidget:IsDisabled() end

---Register a listener for a widget event. Returns an opaque token consumed by Off.
---@param event CAIWidgetEvent
---@param fn fun(w:UIWidget, ...)
---@return table token
function UIWidget:On(event, fn) end

---@param event CAIWidgetEvent
---@param token table
function UIWidget:Off(event, token) end

---Dispatch an event. Iterates a snapshot of listeners so handlers can add/remove
---during dispatch without iteration glitches.
---@param event CAIWidgetEvent
function UIWidget:Emit(event, ...) end

---@param binding InputBinding
function UIWidget:AddInputBinding(binding) end

---@param bindings InputBinding[]
function UIWidget:AddInputBindings(bindings) end

---Base input handler. Walks InputMap; returns true to consume.
---@param input InputStruct
---@param globalOnly? boolean When true, only Global bindings are considered (suspended mode)
---@return boolean
function UIWidget:OnHandleInput(input, globalOnly) end

---Set the popup priority used by the manager's stack sort. Root widgets only.
---@param priority PopupPriority
function UIWidget:SetPriority(priority) end

---Build the spoken description for this widget. Pass an explicit subset of keys
---("label","role","state","value","tooltip","position") to limit output.
---@param elements? string[]
---@return string|nil
function UIWidget:BuildSpeech(elements) end

---@return string[]
function UIWidget:GetSpeechOrder() end

---Speak this widget's info on demand. Used by screens after a value updates
---outside the focus path.
---@param elements? string[]
function UIWidget:Announce(elements) end

---Legacy alias for Announce.
---@param elements? string[]
function UIWidget:SpeakElements(elements) end

---@return table<string, string|nil>
function UIWidget:GetInfoStrings() end

-- -----------------------------------------------------------------------------
-- ContainerWidget — navigable parent
-- -----------------------------------------------------------------------------

---ContainerWidget adds sibling navigation + default-child resolution. The base
---class for Panel, Dialog, List, HorizontalList, Tree, TabPage, SubMenu.
---Containers also own the Ctrl+F search integration: set AllowSearch = true
---(or call EnableSearch / SetSearchQueryHandler) to let the user open a
---SearchPanel overlay via Ctrl+F. Lists and Trees enable search by default.
---@class ContainerWidget : UIWidget
---@field WrapAround boolean
---@field PageSize integer
---@field AllowSearch boolean
---@field _searchQueryMode "terms"|"raw"
ContainerWidget = {}

---@param b boolean
function ContainerWidget:SetWrapAround(b) end

---@param n integer  set to 0 to disable PgUp/PgDn behavior on this container
function ContainerWidget:SetPageSize(n) end

---@param b boolean
function ContainerWidget:SetAllowSearch(b) end

function ContainerWidget:EnableSearch() end

function ContainerWidget:DisableSearch() end

---Set a custom query handler for Ctrl+F search on this container.
---Implicitly enables search. The handler receives (query, maxResults)
---and must return a list of {key, label, onActivate?, widget?, tooltip?}.
---In the default "terms" mode, multi-term AND and "--term" exclusion are
---handled by the SearchPanel and the handler is called once per term. In
---"raw" mode, the handler receives the complete edit-box query once.
---@param handler fun(query:string, maxResults:integer):table[]
function ContainerWidget:SetSearchQueryHandler(handler) end

---@return fun(query:string, maxResults:integer):table[]|nil
function ContainerWidget:GetSearchQueryHandler() end

---Choose how Ctrl+F passes text to the query handler. "terms" is the default;
---"raw" passes the complete query once without CAI term/exclusion parsing.
---@param mode "terms"|"raw"
function ContainerWidget:SetSearchQueryMode(mode) end

---@return "terms"|"raw"
function ContainerWidget:GetSearchQueryMode() end

---Set the history context name for search on this container. Defaults to
---the container's Id. Containers sharing a context name share history.
---@param context string
function ContainerWidget:SetSearchHistoryContext(context) end

---@return string|nil
function ContainerWidget:GetSearchHistoryContext() end

---Forward results to the SearchPanel if it is currently open on this container.
---@param results table[]
function ContainerWidget:SetSearchResults(results) end

---Return the SearchPanel if it is currently open and targeting this container.
---@return SearchPanelWidget|nil
function ContainerWidget:GetSearchPanel() end

---Default child for re-entry / programmatic focus. Resolution:
---  1. _lastFocusedKey (by FocusKey)  2. _lastFocusedChild (widget ref)
---  3. DefaultIndex  4. First visible
---@return UIWidget|nil
function ContainerWidget:GetDefaultChild() end

---Direction-aware entry: 1=first visible, -1=last visible, nil/0=default.
---Transparent containers only use directional first/last entry when
---UseDirectionalEntry ~= false; otherwise they restore their default child.
---@param direction 1|-1|0|nil
---@return UIWidget|nil
function ContainerWidget:GetEntryChild(direction) end

---@param direction 1|-1
---@return boolean
function ContainerWidget:Navigate(direction) end

---@return boolean
function ContainerWidget:NavigateNext() end

---@return boolean
function ContainerWidget:NavigatePrev() end

---@return boolean
function ContainerWidget:NavigateToFirst() end

---@return boolean
function ContainerWidget:NavigateToLast() end

---Jump PageSize visible siblings forward (1) or backward (-1).
---@param direction 1|-1
---@return boolean
function ContainerWidget:NavigatePage(direction) end

-- -----------------------------------------------------------------------------
-- ValueWidget — stateful widget base
-- -----------------------------------------------------------------------------

---ValueWidget owns a mutable value with bound setter and optional commit phase.
---Base for Dropdown, Checkbox, Slider, EditBox.
---@class ValueWidget : UIWidget
ValueWidget = {}

---@param fn fun(w:ValueWidget, value:any)
function ValueWidget:SetValueSetter(fn) end

---Update value, invoke setter, emit "value_changed", and speak. silent=true
---updates internal state only (used for programmatic refresh).
---@param value any
---@param silent? boolean
function ValueWidget:SetValue(value, silent) end

---@return any
function ValueWidget:GetValue() end

-- -----------------------------------------------------------------------------
-- Concrete widgets
-- -----------------------------------------------------------------------------

---@class ButtonWidget : UIWidget
ButtonWidget = {}
---Emits "activate" unless the widget is currently disabled.
---@return boolean
function ButtonWidget:Activate() end

---@class MenuItemWidget : UIWidget
MenuItemWidget = {}
---@return boolean
function MenuItemWidget:Activate() end

---@class StaticTextWidget : UIWidget
StaticTextWidget = {}

---@class PanelWidget : ContainerWidget
PanelWidget = {}

---@class DialogWidget : ContainerWidget
DialogWidget = {}
---@param child UIWidget|nil
function DialogWidget:SetDefaultActionWidget(child) end

---Create (or replace) the action button row. The row is Transparent so focus
---speech announces the button directly. Returns the row container.
---@param buttons ButtonWidget[]
---@param defaultIndex? integer
---@return ContainerWidget
function DialogWidget:SetButtons(buttons, defaultIndex) end

---@return UIWidget[]
function DialogWidget:GetActionButtons() end

---@return UIWidget[]
function DialogWidget:GetContent() end

---@class DropdownWidget : ContainerWidget
DropdownWidget = {}
---@param options DropdownOption[]
function DropdownWidget:SetOptions(options) end

---@param index integer
---@param silent? boolean
function DropdownWidget:SetSelectedIndex(index, silent) end

---@param silent? boolean
function DropdownWidget:ClearSelection(silent) end

---@param index integer
---@param silent? boolean
function DropdownWidget:Commit(index, silent) end

---@return integer committed selection
function DropdownWidget:GetSelectedIndex() end

function DropdownWidget:Open() end

---@param silent? boolean
function DropdownWidget:Close(silent) end

---@return boolean
function DropdownWidget:IsOpen() end

---Open silently while the manager prepares focus for a descendant.
function DropdownWidget:OpenForDescendantFocus() end

---@param fn fun(w:DropdownWidget, value:any)
function DropdownWidget:SetValueSetter(fn) end

---@param value any
---@param silent? boolean
function DropdownWidget:SetValue(value, silent) end

---@return any
function DropdownWidget:GetRawValue() end

---@class ListWidget : ContainerWidget
---@field SearchDepth integer
ListWidget = {}
---@param char string
---@return boolean
function ListWidget:OnCharInput(char) end

---@class HorizontalListWidget : ContainerWidget
HorizontalListWidget = {}

---@class SubMenuWidget : ContainerWidget
---@field IsExpanded boolean
SubMenuWidget = {}
---Expand the submenu (state only; the caller moves focus). `silent` suppresses
---the `expanded` event.
---@param silent? boolean
---@return boolean
function SubMenuWidget:Expand(silent) end

---Collapse the submenu and (always silently) every descendant. `silent`
---suppresses this node's `collapsed` event.
---@param silent? boolean
---@return boolean
function SubMenuWidget:Collapse(silent) end

---@class TreeWidget : ContainerWidget
---@field SearchDepth integer
TreeWidget = {}
---@param char string
---@return boolean
function TreeWidget:OnCharInput(char) end

---@class TreeItemWidget : ContainerWidget
---@field IsExpanded boolean
---@field IsTreeItem boolean
TreeItemWidget = {}
---@return boolean
function TreeItemWidget:IsLeaf() end

---Expand this node. `silent` suppresses the `expanded` event and speech.
---@param silent? boolean
---@return boolean
function TreeItemWidget:Expand(silent) end

---Collapse this node and (always silently) every descendant. `silent`
---suppresses this node's `collapsed` event and speech.
---@param silent? boolean
---@return boolean
function TreeItemWidget:Collapse(silent) end

---@class CheckboxWidget : ValueWidget
CheckboxWidget = {}
---@param b boolean
---@param silent? boolean
function CheckboxWidget:SetChecked(b, silent) end

---@return boolean
function CheckboxWidget:IsChecked() end

function CheckboxWidget:Toggle() end

---@class SliderWidget : ValueWidget
SliderWidget = {}
---Configure the minimum; any resulting clamp is silent.
---@param n number
function SliderWidget:SetMin(n) end

---Configure the maximum; any resulting clamp is silent.
---@param n number
function SliderWidget:SetMax(n) end

---@param n number
function SliderWidget:SetStepSize(n) end

---@param n number
function SliderWidget:SetPageStep(n) end

---@param n? integer
---@return boolean
function SliderWidget:Increment(n) end

---@param n? integer
---@return boolean
function SliderWidget:Decrement(n) end

---@return boolean
function SliderWidget:PageIncrement() end

---@return boolean
function SliderWidget:PageDecrement() end

---@class EditBoxWidget : ValueWidget
EditBoxWidget = {}
---Normalizes [NEWLINE]/\r\n, updates the edit buffer, and emits text_changed
---after any non-silent value announcement.
---@param text string
---@param silent? boolean
function EditBoxWidget:SetText(text, silent) end

---@return string
function EditBoxWidget:GetText() end

---@param b boolean
function EditBoxWidget:SetReadOnly(b) end

---@param b boolean
function EditBoxWidget:SetAlwaysEdit(b) end

---@param b boolean
function EditBoxWidget:SetHighlightOnEdit(b) end

---@param n integer|nil
function EditBoxWidget:SetMaxCharacters(n) end

---Per-keystroke / paste guard. Receives the proposed full buffer; return false to reject.
---@param fn fun(text:string):boolean
function EditBoxWidget:SetValidator(fn) end

---Commit-time guard. Return nil to allow commit, or a string (spoken to the user) to block.
---@param fn fun(text:string):string|nil
function EditBoxWidget:SetCommitValidator(fn) end

---@param b boolean  when false, Enter bubbles instead of committing (default true)
function EditBoxWidget:SetEnterToCommit(b) end

---@param b boolean
function EditBoxWidget:SetPasswordMask(b) end

---When true, _value is kept in sync with _buffer on every change, so
---GetText() always returns the live content without needing an explicit Commit.
---@param b boolean
function EditBoxWidget:SetCommitOnBufferChanged(b) end

---@param b boolean  when false, AlwaysEdit writable boxes do not auto-commit on focus leave (default true)
function EditBoxWidget:SetCommitOnFocusLeave(b) end

---@param mode integer  one of EditModes.*
function EditBoxWidget:SetEditMode(mode) end

---@param silent? boolean  silent=true flips state without speaking; used for focus-driven activation
function EditBoxWidget:BeginEdit(silent) end

function EditBoxWidget:Commit() end

function EditBoxWidget:Cancel() end

---@class TabControlWidget : ContainerWidget
TabControlWidget = {}
---@param labelOrFn string|fun():string
---@return TabPageWidget
function TabControlWidget:AddPage(labelOrFn) end

---@return integer
function TabControlWidget:GetPageCount() end

---@param i integer
---@return TabPageWidget|nil
function TabControlWidget:GetPage(i) end

---@param id string
---@return TabPageWidget|nil
function TabControlWidget:GetPageById(id) end

---@return TabPageWidget|nil
function TabControlWidget:GetActivePage() end

---@return integer
function TabControlWidget:GetActivePageIndex() end

---@param i integer
---@param silent? boolean
function TabControlWidget:SetActivePage(i, silent) end

---@param id string
---@param silent? boolean
function TabControlWidget:SetActivePageById(id, silent) end

---@param silent? boolean
---@return boolean
function TabControlWidget:NextPage(silent) end

---@param silent? boolean
---@return boolean
function TabControlWidget:PreviousPage(silent) end

---@class TabWidget : UIWidget
TabWidget = {}

---@class TabPageWidget : ContainerWidget
TabPageWidget = {}

---Three-level grid: Grid -> Column -> Tier -> item cell. A column speaks
---only its header label (role/position muted) and owns its cells through
---tiers, so the column header is announced when focus crosses into it.
---@class GridWidget : ContainerWidget
GridWidget = {}
---Append a column holding `width` side-by-side tiers. Returns the column widget.
---@param col GridColumn
---@return ContainerWidget column
function GridWidget:AddColumn(col) end

---@return integer
function GridWidget:GetColumnCount() end

---@param i integer
---@return ContainerWidget|nil
function GridWidget:GetColumnWidget(i) end

---@param column ContainerWidget|integer
---@param tierIndex? integer
---@return ContainerWidget|nil
function GridWidget:GetTier(column, tierIndex) end

---Append an item cell to a column's tier (vertical stack).
---@param column ContainerWidget|integer
---@param tierIndex integer|nil
---@param widget UIWidget
---@return integer itemIndex
function GridWidget:AddItem(column, tierIndex, widget) end

---Grid convenience: one cell into each column's first tier, in column order.
---@param cells (UIWidget|nil)[]
---@return integer rowIndex
function GridWidget:AddRow(cells) end

---@param row integer
---@param col integer
---@param widget UIWidget|nil
function GridWidget:SetCell(row, col, widget) end

---@param row integer
---@param col integer
---@return UIWidget|nil
function GridWidget:GetCell(row, col) end

---@return integer
function GridWidget:GetRowCount() end

---Table-style row/column position for a direct grid cell. Every visible tier
---counts as one column.
---@param widget UIWidget
---@return string|nil
function GridWidget:GetCellPositionString(widget) end

---@param row integer
function GridWidget:RemoveRow(row) end

function GridWidget:ClearRows() end

---Type-to-find candidates are every visible item cell across all tiers.
---@param includeTooltips boolean
---@return SearchCandidate[]
function GridWidget:GetTypeToFindCandidates(includeTooltips) end

---Directed relationship graph containing arbitrary node widgets. The manager's
---focus path owns the focused node; Graph caches only the alternatives created
---by the last incoming/outgoing traversal.
---@class GraphWidget : ContainerWidget
GraphWidget = {}

---@param group GraphGroup
---@return ContainerWidget groupWidget
function GraphWidget:AddGroup(group) end

---@param key string|number
---@param widget UIWidget
---@param options? GraphNodeOptions
---@return UIWidget
function GraphWidget:AddNode(key, widget, options) end

---@param fromKey string|number
---@param toKey string|number
function GraphWidget:AddEdge(fromKey, toKey) end

---@param key string|number
---@return UIWidget|nil
function GraphWidget:GetNode(key) end

---@return string|number|nil
function GraphWidget:GetFocusedNodeKey() end

---@param key string|number
function GraphWidget:SetDefaultNode(key) end

---@param key string|number
---@param options? boolean|{ direction?: 1|-1, announce?: boolean }
---@return boolean
function GraphWidget:FocusNode(key, options) end

---@param key string|number
---@return (string|number)[]
function GraphWidget:GetIncoming(key) end

---@param key string|number
---@return (string|number)[]
function GraphWidget:GetOutgoing(key) end

---@return (string|number)[]
function GraphWidget:GetRoots() end

---Position of a registered node in the live Up/Down alternative set.
---@param widget UIWidget
---@return string|nil
function GraphWidget:GetNodePositionString(widget) end

function GraphWidget:ClearGraph() end

---@param includeTooltips boolean
---@return SearchCandidate[]
function GraphWidget:GetTypeToFindCandidates(includeTooltips) end

---@class DataTableColumn
---@field key string Stable column identity.
---@field header string|fun():string Live localized column header.
---@field getCell fun(row:any):string Live displayed value.
---@field getTooltip? fun(row:any):string
---@field getState? fun(row:any):string
---@field isDisabled? fun(row:any):boolean
---@field sortKey? fun(row:any):any Presence makes the header sortable.
---@field sortAscendingDescription? string Localization tag describing ascending order.
---@field sortDescendingDescription? string Localization tag describing descending order.
---@field sortLabel? string|fun():string Optional spoken sort label; caller opts into its use.

---@class CAIColumnSortPolicy
---@field separator string Existing speech separator between heading and direction.
---@field natural? {column?:string, ascending:boolean} Optional first natural-order choice.
---@field descendingFirst? boolean Default is ascending first.
---@field preferSortLabel? boolean Use sortLabel before header when supplied.
---@field includeColumn? fun(column:DataTableColumn):boolean Overrides the default truthy sortKey filter.

---@class DataTableSort
---@field column string Stable DataTableColumn key.
---@field ascending? boolean

---@class DataTableCellWidget : UIWidget
---@field Table DataTableWidget
---@field Column DataTableColumn
---@field ColumnIndex integer
---@field Row any|nil Nil for a header cell.
---@field RowIndex integer Zero for a header cell.
---@field RowKey any|nil
DataTableCellWidget = {}

---Sortable homogeneous-row table. Its player-facing role remains `Table`;
---transparent row containers use `TableRow` and focusable cells use `TableCell`.
---Register `row_activate` before Rebuild to make Enter or Space on any cell
---activate its owning row.
---@class DataTableWidget : ContainerWidget
DataTableWidget = {}

---@param columns DataTableColumn[]
function DataTableWidget:SetColumns(columns) end

---@param provider fun():any[]
function DataTableWidget:SetRowsProvider(provider) end

---@param getter fun(row:any):any
function DataTableWidget:SetRowKeyGetter(getter) end

---@param getter fun(row:any):string
function DataTableWidget:SetRowLabelGetter(getter) end

---@param sort DataTableSort|nil
function DataTableWidget:SetDefaultSort(sort) end

---Re-read, sort, and rebuild the table while preserving a stable focused cell.
function DataTableWidget:Rebuild() end

---@return integer
function DataTableWidget:GetColumnCount() end

---@return integer
function DataTableWidget:GetRowCount() end

---@param column string|integer
---@return integer|nil
function DataTableWidget:GetColumnIndex(column) end

---@return string|nil columnKey, boolean ascending
function DataTableWidget:GetSort() end

---@param rowIndex integer One-based data row index.
---@param column string|integer
---@return DataTableCellWidget|nil
function DataTableWidget:GetCell(rowIndex, column) end

---@param column string|integer
---@return DataTableCellWidget|nil
function DataTableWidget:GetHeader(column) end

---@return any|nil row, any|nil rowKey, integer|nil rowIndex
function DataTableWidget:GetFocusedRow() end

---@return DataTableColumn|nil column, integer|nil columnIndex
function DataTableWidget:GetFocusedColumn() end

---@param columnKey string
function DataTableWidget:CycleSort(columnKey) end

---Type-to-find candidates are row labels only, targeted at the active column.
---@param includeTooltips boolean
---@return SearchCandidate[]
function DataTableWidget:GetTypeToFindCandidates(includeTooltips) end

---@class GameViewWidget : ContainerWidget
GameViewWidget = {}

---@class InterfaceModeWidget : ContainerWidget
---@field ModeId? integer
---@field PendingConfirmation? DialogWidget
---@field HoldConfirmation fun(self:InterfaceModeWidget, dialog:DialogWidget):boolean
InterfaceModeWidget = {}

-- -----------------------------------------------------------------------------
-- SearchPanelWidget — Ctrl+F overlay
-- -----------------------------------------------------------------------------

---Overlay search panel. Opened via Ctrl+F on a container with AllowSearch=true.
---Indexes the container's descendants (or uses a custom query handler) through
---the game's Search.* API, presents results as a navigable list, and jumps to
---the selected widget (or fires onActivate) on Enter.
---The default "terms" mode supports multi-term AND queries and "--term"
---exclusion syntax. "raw" mode sends the complete query to the handler or
---Search.Search once, which is useful for full-text indexes.
---Per-context search history is navigable with PageUp/PageDown in the edit box.
---Emits "search_open", "search_close", and "search_text_changed" events.
---@class SearchPanelWidget : PanelWidget
---@field _editBox EditBoxWidget
---@field _resultList ListWidget
---@field _targetContainer ContainerWidget
---@field _queryHandler? fun(query:string, maxResults:integer):table[]
---@field _queryMode "terms"|"raw"
---@field _contextReady boolean
---@field _historyContext string
---@field _historyIndex integer
SearchPanelWidget = {}

---@param container ContainerWidget
function SearchPanelWidget:Open(container) end

---@param skipFocusRestore? boolean
function SearchPanelWidget:Close(skipFocusRestore) end

---@param handler fun(query:string, maxResults:integer):table[]
function SearchPanelWidget:SetQueryHandler(handler) end

---@param mode "terms"|"raw"
function SearchPanelWidget:SetQueryMode(mode) end

---@param context string
function SearchPanelWidget:SetHistoryContext(context) end

---@param results table[]
function SearchPanelWidget:SetResults(results) end

-- -----------------------------------------------------------------------------
-- UIScreenManager
-- -----------------------------------------------------------------------------

---Manager singleton. Lives at CAI:GetUIManager().
---@class UIScreenManager
---@field Stack UIWidget[]
---@field CurrentPath UIWidget[]
---@field EnterKeyIsDown boolean Whether the manager has observed an unmatched Enter key-down.
---@field EnterKeyDownOwner? UIWidget Focused leaf that received the current Enter key-down.
---@field FocusRestoreKeyOverride? string Temporary logical target used during a synchronous action-driven rebuild.
---@field TypeToFindTarget? UIWidget Container that owns the persistent type-to-find session.
---@field CAISettings table<string, any>
---@field AudioManager CAIAudioManager|nil
---@field TutorialManager CAIUITutorialManager|nil
---@field TutorialCatalog CAIUITutorialCatalog|nil
---@field WidgetHelpers CAIWidgetHelpers Manager-bound quick widget helpers (dialog builders, etc.).
UIScreenManager = {}

---Manager-bound quick widget helpers. Populated at init by helper modules
---calling their Install(mgr). All entries are closures over the owning manager,
---so screens never need to thread `mgr` into builder calls.
---@class CAIWidgetHelpers
---@field MakeGeneralDialog fun(titleFn: fun():string, actionButtons: ButtonWidget[], contentRows?: UIWidget[], defaultActionIndex?: integer): DialogWidget|nil
---@field CreatePopupDialog fun(popup: table): DialogWidget|nil
---@field CreateLeaderPickerButton fun(config: CAILeaderPickerConfig): ButtonWidget A button that opens a pushed leader-picker panel (sortable leader list + F2 descriptions).
---@field RemoveLeaderPickerPanel fun(panelId: string) Remove an open leader-picker panel from the stack (screen teardown).
CAIWidgetHelpers = {}

---Config for CreateLeaderPickerButton. Each option in getOptions carries
---leaderName/civName (sort keys) and leaderType (F2 description + row key).
---@class CAILeaderPickerConfig
---@field id string Button widget id.
---@field panelId string Picker panel widget id (one panel open at a time per screen).
---@field focusKey? string Button focus key.
---@field label fun():string Button label / panel title.
---@field tooltip fun():string Button tooltip.
---@field getSelectedLabel? fun():string Spoken button value (selected leader).
---@field getOptions fun():table[], integer Options and selected index.
---@field onSelect fun(value: any) Commit the chosen leader value.
---@field hiddenPredicate? fun():boolean
---@field disabledPredicate? fun():boolean
---@field focusSound? string

---Generate a unique widget id. Optional prefix; defaults to "CAIWidget".
---@param prefix? string
---@return string
function UIScreenManager:GenerateWidgetId(prefix) end

---Construct a widget via the registry.
---@param id string
---@param type string
---@param props? table
---@return UIWidget|nil
function UIScreenManager:CreateWidget(id, type, props) end

---Push a widget root onto the stack. opts.focus may be a widget or a FocusKey
---string; only applied when the pushed widget becomes the new top.
---@param w UIWidget
---@param opts? { priority?: PopupPriority, focus?: UIWidget|string, ignoreFocus?: boolean, announce?: boolean, stickyTop?: boolean, below?: string }|PopupPriority
function UIScreenManager:Push(w, opts) end

---Pop the top of the stack.
---@return UIWidget|nil
function UIScreenManager:Pop() end

---Remove a specific widget root by id. Pass announce=false when a synchronous
---parent refresh will choose and announce the final return focus.
---@param id string
---@param announce? boolean
---@return UIWidget|nil
function UIScreenManager:RemoveFromStack(id, announce) end

---@return UIWidget|nil
function UIScreenManager:GetTop() end

---@param priority number
function UIScreenManager:DismissAbovePriority(priority) end

---@class CAIInputHelp
---@field GetActionKeyBindings fun(actionId:integer):InputBinding[] Resolve both live keyboard gesture slots.
---@type CAIInputHelp
CAIWidgetHelpers_InputHelp = {}

---@return boolean
function UIScreenManager:IsEmpty() end

function UIScreenManager:Clear() end

---@return UIWidget|nil
function UIScreenManager:GetFocusedWidget() end

---Focus a widget. opts.direction (1 forward, -1 backward) controls container
---entry per Windows tab-stop convention. Omit direction for re-entry /
---programmatic focus, which uses the cached default child.
---@param widget UIWidget
---@param opts? boolean|{ direction?: 1|-1, announce?: boolean }
---@return boolean
function UIScreenManager:SetFocus(widget, opts) end

---Re-speak the current focus leaf without re-firing focus_enter/leave.
function UIScreenManager:Refocus() end

---@param root UIWidget
---@param key string
---@return UIWidget|nil
function UIScreenManager:FindByFocusKey(root, key) end

---Capture the current focus position under root for later restoration.
---@param root UIWidget
---@return FocusCapture|nil
function UIScreenManager:CaptureFocusKey(root) end

---Capture active focus or an inactive stack root's default descent without moving focus.
---@param root UIWidget
---@return UIReturnFocusCapture|nil
function UIScreenManager:CaptureReturnFocus(root) end

---Return after transient teardown, using sibling keys then live identities. Missing
---targets fall back to an ancestor's default; another stack top is never interrupted.
---@param root UIWidget
---@param capture UIReturnFocusCapture|nil
---@return boolean
function UIScreenManager:RestoreReturnFocus(root, capture) end

---Restore focus inside root from a capture token. Tries FocusKey, then index
---path, then first visible child.
---@param root UIWidget
---@param capture FocusCapture|nil
---@return boolean
function UIScreenManager:RestoreFocus(root, capture) end

---Called by UIWidget:Destroy; prunes CurrentPath silently.
---@param w UIWidget
function UIScreenManager:NotifyDestroy(w) end

---Clears any unmatched Enter key-down and its focus owner.
function UIScreenManager:CancelEnterKeyOwnership() end

---Clears Enter ownership when its recorded focus leaf is absent from path.
---@param path UIWidget[]
function UIScreenManager:CancelEnterKeyOwnershipOutsidePath(path) end

---@param input InputStruct
---@return boolean
function UIScreenManager:HandleInput(input) end

---@param char string
---@param time? number Mac: GetMonotonicTime() reading at the character's key-down.
---@return boolean
function UIScreenManager:HandleCharInput(char, time) end

---Mac: record the moment a screen or text field takes focus; queued
---characters typed before it are dropped. No-op on Windows.
function UIScreenManager:MarkCharInputBarrier() end

---Mac: drain the native typed-character queue into HandleCharInput. No-op on
---Windows.
function UIScreenManager:PollCharInput() end

---@return boolean -- true when the accessibility mod is active (not suspended)
function UIScreenManager:IsCAIActive() end

---@param active boolean
function UIScreenManager:SetCAIActive(active) end

function UIScreenManager:ToggleCAIActive() end

---@param closer fun()
---@return integer token
function UIScreenManager:RegisterSuspendCloser(closer) end

---@param token integer|nil
function UIScreenManager:UnregisterSuspendCloser(token) end

function UIScreenManager:CloseSuspendModals() end

---@param id string
---@param recurse? boolean
---@return UIWidget|nil
function UIScreenManager:GetWidgetById(id, recurse) end

---@param c string
function UIScreenManager:AppendSearchChar(c) end

---@param target UIWidget
function UIScreenManager:BeginTypeToFind(target) end

---@return string
function UIScreenManager:GetSearchBuffer() end

---@return UIWidget|nil
function UIScreenManager:GetSearchAnchor() end

---Open the Ctrl+F search overlay on a container. Applies the container's
---query handler and query mode to the shared SearchPanel before opening.
---@param container ContainerWidget
function UIScreenManager:OpenSearch(container) end

---@return SearchPanelWidget|nil
function UIScreenManager:GetSearchPanel() end

---@return CAIAudioManager|nil
function UIScreenManager:GetAudioManager() end

---@return CAIUITutorialManager|nil
function UIScreenManager:GetTutorialManager() end

function UIScreenManager:InitializeTutorialManager() end

function UIScreenManager:ShutdownTutorialManager() end

---@param source? table
---@param direction? integer
function UIScreenManager:HandleNavigationWrap(source, direction) end

-- -----------------------------------------------------------------------------
-- Widget registry
-- -----------------------------------------------------------------------------

---@class CAIWidgetRegistry
CAIWidgetRegistry = {}

---@param typeName string
---@param ctor fun(mgr:UIScreenManager, id:string, props?:table):UIWidget
function CAIWidgetRegistry.Register(typeName, ctor) end

---@param typeName string
---@return fun(mgr:UIScreenManager, id:string, props?:table):UIWidget|nil
function CAIWidgetRegistry.GetCtor(typeName) end

---Apply per-instance prop overrides; props with Set<Name> setters route through
---the setter, others assign directly.
---@param w UIWidget
---@param props table
function CAIWidgetRegistry.ApplyProps(w, props) end

-- -----------------------------------------------------------------------------
-- Dialog builder helper
-- -----------------------------------------------------------------------------

---Dialog builder module. Functions take the owning manager explicitly;
---screens should prefer the manager-bound versions on `mgr.WidgetHelpers`
---(installed by Install(mgr) at init).
---@class CAIWidgetHelpers_DialogBuilder
CAIWidgetHelpers_DialogBuilder = {}

---Bind dialog builder methods onto `mgr.WidgetHelpers`.
---@param mgr UIScreenManager
function CAIWidgetHelpers_DialogBuilder.Install(mgr) end

---@param mgr UIScreenManager
---@param titleFn fun():string
---@param actionButtons ButtonWidget[]
---@param contentRows? UIWidget[]
---@param defaultActionIndex? integer
---@return DialogWidget|nil
function CAIWidgetHelpers_DialogBuilder.MakeGeneralDialog(mgr, titleFn, actionButtons, contentRows, defaultActionIndex) end

---Wrap a vanilla PopupDialog instance, walking PopupControls to build matching
---CAI widgets.
---@param mgr UIScreenManager
---@param popup table
---@return DialogWidget|nil
function CAIWidgetHelpers_DialogBuilder.CreatePopupDialog(mgr, popup) end

--Candidate for type to find search
---@class SearchCandidate
---@field Widget UIWidget
---@field Label string
---@field LabelLower string
---@field Tooltip string
---@field TooltipLower string
---@field BFSIndex integer

---@class SearchWord
---@field Text string
---@field StartPos integer

---@class SearchResult
---@field Candidate SearchCandidate
---@field Tier integer
---@field SourceRank integer 0 for a label match, 1 for a tooltip-only match.
---@field MatchPosition integer
---@field LabelLength integer
---@field Proximity? integer Depth of the deepest ancestor shared with the type-to-find anchor; larger is closer. Used to prefer matches at the current tree depth.

---Fold search text for type-to-find: lowercase ASCII A-Z and map accented Latin
---letters (Latin-1 Supplement + Extended-A) to their base ASCII letter, so a
---plain query letter matches every accented form (a == à/á/â/ä, c == ç, ...).
---Locale-safe: bytes outside the listed Latin ranges (e.g. CJK) are untouched.
---@param s string
---@return string
function CAIWidgetHelpers_Search.FoldText(s) end

---Classify one label against a query using the shared type-to-find tiers.
---@param label string
---@param query string
---@return SearchResult|nil
function CAIWidgetHelpers_Search.MatchSearchText(label, query) end

---Build a normalized candidate for a custom type-to-find candidate source.
---@param widget UIWidget
---@param label string
---@param bfsIndex integer
---@param tooltip? string
---@return SearchCandidate
function CAIWidgetHelpers_Search.MakeSearchCandidate(widget, label, bfsIndex, tooltip) end

-- Research screen adapters keep vanilla context captures and domain operations local.
---@class CAIResearchTreeAdapter
---@field IdPrefix string
---@field GridIdPrefix string
---@field NodeSuffix string
---@field DebugName string
---@field SettingID string
---@field ViewFocusKey string
---@field FocusPrefix string
---@field SearchContext string
---@field PrereqStart string
---@field Text table<string,string> QueueAction, BackAction, Jump, Current, FilterResults, QueueList, Filter, MainList, Unlocks, Prerequisites, LeadsTo, Path localization keys.
---@field FilterDefinitions string[][] Ordered vanilla filter name/localization key pairs.
---@field GetEntries fun():table<string,table>
---@field GetEras fun():table
---@field GetFilters fun():table|nil
---@field GetTitle fun():string
---@field GetColumn fun(itemType:string, entry:table):number
---@field GetTypeForIndex fun(index:integer):string|nil
---@field GetName fun(itemType:string):string
---@field GetRelatedLabel fun(itemType:string, eraType:string|nil):string
---@field GetUiNode fun(itemType:string):table|nil
---@field FormatLabel fun(itemType:string):string
---@field FormatTooltip fun(itemType:string):string
---@field CanResearch fun(itemType:string):boolean
---@field IsRevealed fun(itemType:string):boolean
---@field SetCurrent fun(itemType:string)
---@field AppendToQueue fun(itemType:string)
---@field GetUnlocks fun(itemType:string):table[]
---@field GetLeadsTo fun(itemType:string):string[]|nil
---@field GetPath fun(hash:integer):integer[]|nil
---@field ReadQueue fun():integer|nil, integer[]|nil
---@field ApplyFilter fun(entry:table)
---@field Prepare fun()
---@field ResetData fun()
---@field AddExtraPanels? fun(panel:UIWidget) Optional domain-owned siblings, before the view selector.
---@field RefreshExtra? fun() Refresh optional domain siblings on initial construction.

---@class CAIResearchTreeController
---@field Open fun()
---@field Close fun()
---@field IsOpen fun():boolean|nil
---@field HasPanel fun():boolean
---@field RebuildViews fun()
---@field RebuildQueue fun()
---@field RefocusRow fun()

---@class CAIResearchDataAdapter
---@field GetLiveData fun(itemType:string):table|nil
---@field GetUiNode fun(itemType:string):table|nil
---@field GetRow fun(itemType:string):table|nil
---@field GetStatic fun(itemType:string):table|nil
---@field GetEra fun(eraType:string):table|nil
---@field GetTier fun(itemType:string):integer|nil
---@field GetQueue fun():integer[]|nil
---@field Statuses table<string,integer>
---@field Text table<string,string> Unrevealed, Cost, Turns, Progress, Researched, Current, Blocked, HiddenStatus localization keys.

---@class CAIWorldBuilderInputAdapter
---@field GetPlotId fun():integer|nil
---@field GetCursor fun():table Live cursor object, including coordinate reads and MoveTo.
---@field GetScanner fun():table|nil Live scanner, absent before initialization if applicable.

---@class CAIWorldBuilderInputController
---@field Build fun():InterfaceModeWidget|false
---@field GetMarkedPlot fun():integer|nil
---@field OnPlacementStatus fun(status:string)
---@field OnCursorMoved fun(state:table) Called after WorldInput validates the destination.
---@field Update fun() Consumes pending sight refresh before other WorldInput updates.

---@class CAIPlotInteractionsAdapter
---@field GetPlotId fun():integer|nil Live CAI cursor with the existing native fallback.
---@field HasInterfaceWidget fun():boolean
---@field IsPlotSelectionAllowed fun(plotId:integer):boolean
---@field FormatUnitName fun(unit:table):string|nil
---@field SetAlwaysReceiveInput fun(enabled:boolean) WorldInput context tutorial registration.

---@class CAIPlotInteractionsController
---@field Primary fun():boolean
---@field Secondary fun():boolean

---@class CAITradeOriginAdapter
---@field GetControls fun():table Live context controls.
---@field Activate fun(city:table, button:table|nil) Vanilla clicks the control; BTS relocates directly.
---@field OnClose fun()

---@class CAITradeOriginController
---@field AddCity fun(city:table)
---@field BeginRefresh fun():FocusCapture|nil Capture focus before resetting captured rows.
---@field EndRefresh fun(capture:FocusCapture|nil)
---@field Open fun()
---@field Close fun()
---@field HandleInput fun(input:table):boolean

---@class CAITradeOverviewAdapter
---@field GetEntries fun():table[] Native capture order; schemas stay with each integration.
---@field HeaderProps fun(entry:table):table|nil Nil for non-header entries.
---@field CreateRouteRow fun(entry:table):TreeItemWidget
---@field SelectUnit fun(unit:table)
---@field IsHidden fun():boolean
---@field CloseScreen fun()
---@field GetTitle fun():string
---@field TabLabels (string|fun():string)[] My Routes, Routes To Cities, Available Routes.
---@field ClickTab fun(index:integer) One-based accessible page mapped to native callback.
---@field AddExtras? fun(panel:UIWidget)
---@field RefreshExtras? fun()
---@field ClearExtras? fun()

---@class CAITradeOverviewController
---@field GetCurrentTab fun():integer Zero-based native tab enum.
---@field SetCurrentTab fun(index:integer)
---@field Refresh fun()
---@field Open fun()
---@field Close fun()
---@field HandleInput fun(input:table):boolean

---@class CAIWorldInputModesController
---@field GetData fun(mode:integer):table|nil Descriptor including Properties and optional InputActions.
---@field Build fun(mode:integer):InterfaceModeWidget|false|nil Constructs without pushing; context owns lifecycle.

---Vanilla/BRS shared report records retain engine-specific fields in addition to these.
---@class CAIReportCityData : table
---@field City table
---@field Order number
---@field CAIPlotIndex? integer Added by shared refresh.
---@field CAIBuildingPlotIndices table<string,integer> Added by shared refresh.

---@class CAIReportCityTotals
---@field Income table<integer|string,number>
---@field Expenses table<integer|string,number>
---@field Net table<integer|string,number>
---@field Treasury table<integer|string,number>

---@class CAIReportResourceEntry
---@field EntryText string
---@field ControlText string
---@field Amount number

---@class CAIReportResourceData
---@field EntryList CAIReportResourceEntry[]
---@field Total number
---@field IsStrategic boolean
---@field IsLuxury boolean
---@field IsBonus boolean
---@field Stockpile? number Gathering Storm stockpile.
---@field Maximum? number Gathering Storm cap.

---Five positional returns preserve the vanilla GetData contract; BRS supplies its copied provider.
---@alias CAIReportsDataSource fun():CAIReportCityData[],CAIReportCityTotals,table<integer,CAIReportResourceData>,table<string,table>,table[]

---@class CAIReportGossipContext
---@field GetLocalPlayerID fun():integer|nil

---@class CAIReportGossipController
---@field Gather fun() Reads visible gossip from met major players.
---@field Filter fun() Applies the current player/group selections.
---@field Rebuild fun(entry:table) Rebuilds entry.tree and builds filters on entry.page once per entry.

---@class CAIReportResourcesContext : CAIReportGossipContext
---@field GetResourceData fun():table<integer,CAIReportResourceData>
---@field IsExpansion2 boolean
---@field MakeTreeItem fun(props:table):TreeItemWidget
---@field MakeStaticText fun(props:table):StaticTextWidget
---@field AddLeaf fun(parent:UIWidget,key:string,label:fun():string,tooltip?:fun():string,activate?:function):UIWidget
---@field FormatSigned fun(value:number|nil):string

---@class CAIReportResourcesController
---@field Rebuild fun(tree:UIWidget) Uses the current report data and player resource flow.

---@class CAIRankingsPresentation
---@field Values string[]
---@field Details string[]
---@field Tooltips string[]

---@class CAIRankingsCapturedRecord
---@field Kind 'player'|'team'
---@field PlayerData? table
---@field TeamData? table
---@field Children? CAIRankingsCapturedRecord[] Team records contain nested native population results.
---@field Presentation? CAIRankingsPresentation

---@class CAIRankingsPresenterContext
---@field MakeTreeItem fun(props:table):TreeItemWidget
---@field MakeStaticText fun(props:table):StaticTextWidget
---@field AddLeaf fun(parent:UIWidget,key:string,label:fun():string):UIWidget
---@field AddAdvisorLeaf fun(parent:UIWidget,text:string)
---@field GetRankingsPlayerLabel fun(playerID:integer):string
---@field GetRankingsTeamLabel fun(teamID:integer):string

---@class CAIRankingsScoreContext : CAIRankingsPresenterContext
---@field GetCapturedRows fun():CAIRankingsCapturedRecord[]|nil Reads the latest completed native score capture.
---@field GatherScoreData fun():table[] Native context fallback; preserves scenario-specific data.
---@field FormatContribution fun(playerID:integer,value:any):string
---@field MakeCompetitorColumn fun():table
---@field ConfigureRankingTable fun(view:DataTableWidget,columns:table[],rows:table[],defaultSort:table)

---@class CAIRankingsScorePresenter
---@field RebuildTree fun(tree:UIWidget)
---@field RebuildTable fun(view:DataTableWidget)

---@class CAIRankingsGenericContext : CAIRankingsPresenterContext
---@field IsExpansion2 boolean
---@field IsBBG boolean
---@field TraditionalDominationVictory string
---@field GetGenericVictoryRows fun(victoryType:string):CAIRankingsCapturedRecord[]|nil Host owns optional external adapter protection.
---@field GatherGenericData fun():table[] Native context fallback.

---@class CAIRankingsGenericPresenter
---@field RebuildTree fun(tree:UIWidget,victoryType:string)
