-- Production adapters/widgets with mocked native lifecycle and controls.
local Trade = dofile("scripts/test-support/TradeHarness.lua")
local count = 0
local function check(value, message)
    count = count + 1
    assert(value, message)
end
local function isFocused(mgr, widget)
    for _, node in ipairs(mgr.CurrentPath) do
        if node == widget then return true end
    end
    return false
end

for _, bts in ipairs({ false, true }) do
    for _, kind in ipairs({ "Origin", "Route", "Overview" }) do
        for _, popupFirst in ipairs({ false, true }) do
            local mgr, state = Trade.Create(kind, bts)
            local world = mgr:CreateWidget("world", "Panel", { Label = "World" })
            mgr:Push(world, { priority = 99 })
            local popup = mgr:CreateWidget("popup", "Panel", { Label = "Popup" })
            local popupInput = 0
            popup:AddInputBinding({ Key = Keys.Z, Action = function()
                popupInput = popupInput + 1
                return true
            end })
            if popupFirst then mgr:Push(popup, { priority = PopupPriority.Low }) end
            Open()
            local prefix = kind == "Overview" and "CAITradeOv" or "CAITrade" .. kind
            local panel = assert(mgr:GetWidgetById(prefix .. "_Panel"))
            check(panel.__priority == 99, "native trade panel has explicit non-popup priority")
            if not popupFirst then mgr:Push(popup, { priority = PopupPriority.Low }) end
            check(mgr:GetTop() == popup and mgr.CurrentPath[1] == popup,
                "Low popup retains top and focus in either arrival order")
            check(state.input(Trade.Key(Keys.Z)) and popupInput == 1,
                "screen input bridge routes to the focused popup")
            mgr:RemoveFromStack("popup")
            check(mgr:GetTop() == panel and mgr.CurrentPath[1] == panel,
                "popup close restores the underlying screen")
            -- CAI-only transient views keep their existing inheritance behavior.
            local childView = mgr:CreateWidget("transient", "Panel", { Label = "Transient" })
            mgr:Push(childView)
            check(childView.__priority == 99 and mgr:GetTop() == childView,
                "CAI-only view inherits the screen's new priority")
        end
    end
end

local Harness = dofile("scripts/test-support/WidgetHarness.lua")
do
    local noop = function() end
    local calls, requestClose, accessibleInput = {}, nil, false
    local dialog = {
        Close = noop, AddTitle = noop, AddText = noop, AddButton = noop,
        Open = function() calls[#calls + 1] = "open" end,
    }
    local event = { Add = noop }
    local env = setmetatable({
        include = noop, PopupDialog = { new = function() return dialog end, KeepWidgetThroughButtonActions = noop },
        ContextPtr = { SetInputHandler = function(_, _, enabled) accessibleInput = enabled end },
        UIManager = { QueuePopup = noop }, Events = { FrontEndPopup = event },
        LuaEvents = { MultiplayerPopup = event, MainMenu_LaunchError = event,
            MainMenu_UserRequestClose = { Add = function(fn) requestClose = fn end } },
        CAI = { GetUIManager = noop, Silence = function() calls[#calls + 1] = "silence" end },
        Locale = { Lookup = tostring, ToUpper = string.upper },
        WrapFunc = function(orig, fn) return function(...) return fn(orig, ...) end end,
    }, { __index = _G })
    local path = "src/UI/frontEnd/FrontEndPopup.lua"
    local file = assert(io.open(path, "r"))
    local source = file:read("a"):gsub(":string", "")
    file:close()
    assert(load(source, "@" .. path, "t", env))()
    check(accessibleInput, "frontend popup keeps the accessible input handler after initialization")
    requestClose()
    check(table.concat(calls, ",") == "silence,open", "exit interrupts speech before opening confirmation")
    env.OnFrontEndPopup("Message", "Title")
    check(table.concat(calls, ",") == "silence,open,open", "ordinary frontend popups keep queued speech")
end

do
    local mgr = Harness.CreateManager()
    local panel = mgr:CreateWidget("pedia", "Panel", { Label = "Civilopedia" })
    local sections = mgr:CreateWidget("sections", "Button", { Label = "Sections" })
    local tree = mgr:CreateWidget("body", "Tree", { Label = "Article" })
    panel:AddChild(sections)
    panel:AddChild(tree)
    mgr:Push(panel, { focus = sections })
    local current, trail = nil, {}
    local env = setmetatable({
        mgr = mgr, m_ui = { panel = panel, articleTree = tree, pageNodes = {} },
        m_state = { history = { pageIndex = 0, pages = {} } }, MAX_HISTORY_CRUMBS = 10,
        GetCurrentPage = function() return "section", current end,
        GetPageTitle = function(_, id) return id end,
        PageKey = function(_, id) return id end,
        ResetCapturedArticleState = function() end,
        NavigateTo = function(_, id) current = id; table.insert(trail, id) end,
        NavigateToPageTrailIndex = function(index) current = trail[index] end,
        WrapFunc = function(orig, fn) return function(...) return fn(orig, ...) end end,
        RebuildArticleTree = function()
            tree:ClearChildren()
            local chapter = mgr:CreateWidget("chapter", "TreeItem", { Label = "Chapter" })
            tree:AddChild(chapter)
            for i = 1, 2 do
                chapter:AddChild(mgr:CreateWidget("row" .. i, "Button", { Label = current .. i }))
            end
            chapter:Expand(true)
        end,
    }, { __index = _G })
    local file = assert(io.open("src/UI/inGame/CivilopediaScreen_CAI.lua", "r"))
    local source = file:read("a")
    file:close()
    local history = assert(source:match("(local function RememberArticleFocus.-)local function EnsureRootBuilt"))
    local leave = assert(source:match('(m_ui.articleTree:On%("focus_leave".-end%))'))
    local navigation = assert(source:match("(NavigateTo = WrapFunc.-)OnNavBackward = WrapFunc"))
    assert(load(history .. leave .. "\n" .. navigation, "pedia", "t", env))()
    local function row(i) return tree.Children[1].Children[i] end
    env.NavigateTo("section", "A")
    mgr:SetFocus(row(2))
    env.NavigateTo("section", "B")
    check(mgr:GetFocusedWidget() == tree.Children[1], "fresh article starts at its heading")
    mgr:SetFocus(row(1))
    mgr:SetFocus(sections)
    env.NavigateTo("section", "A")
    mgr:SetFocus(row(1))
    env.NavigateToPageTrailIndex(2)
    check(mgr:GetFocusedWidget() == row(1), "history remembers body focus after leaving for sections")
    env.NavigateToPageTrailIndex(1)
    check(mgr:GetFocusedWidget() == row(2), "back restores the first visit's nested row")
    env.NavigateToPageTrailIndex(3)
    check(mgr:GetFocusedWidget() == row(1), "forward restores a separate visit to the same article")
end

for _, spec in ipairs({
    { "MapSelect", "setup:map-picker" },
    { "LeaderPicker", "setup:leader-picker" },
    { "CityStatePicker", "setup:city-state-picker" },
    { "MultiSelectWindow", "setup:multi-picker" },
}) do
    local mgr = Harness.CreateManager()
    local owner = mgr:CreateWidget("setup", "Panel", { Label = "Setup" })
    local opener = mgr:CreateWidget("opener", "Button", { Label = "Open picker" })
    owner:AddChild(opener)
    mgr:Push(owner, { priority = PopupPriority.Current, focus = opener })
    local escapedToOwner = 0
    owner:AddInputBinding({ Key = Keys.Z, Action = function()
        escapedToOwner = escapedToOwner + 1
        return true
    end })
    local shown, hidden, input
    local control = {
        GetText = function() return "Native control" end,
        GetToolTipString = function() return "" end,
        IsDisabled = function() return false end,
        GetButton = function(self) return self end,
    }
    local noop = function() end
    local env = setmetatable({
        Controls = setmetatable({}, { __index = function() return control end }),
        UI = { PlaySound = noop },
        ContextPtr = {
            SetShowHandler = function(_, fn) shown = fn end,
            SetHideHandler = function(_, fn) hidden = fn end,
            SetInputHandler = function(_, fn) input = fn end,
        },
        Close = function() hidden() end,
        ParameterInitialize = noop, RefreshList = noop, RefreshCountWarning = noop,
        SelectLeadersWithNoWins = noop, SetAllItems = noop,
        LoadMaps = noop, PopulateMapSelectPanel = noop,
        m_kAllMaps = {}, m_sortType = 0,
    }, { __index = _G })
    local path = "src/UI/frontEnd/" .. spec[1] .. ".lua"
    local file = assert(io.open(path, "rb"))
    local source = file:read("a"); file:close()
    local first = assert(source:find("--#Accessibility integration", 1, true))
    local last = assert(source:find("--#End of accessibility integration", first, true))
    assert(load(source:sub(first, last - 1), "@" .. path, "t", env))()
    shown()
    local picker = assert(mgr:FindByFocusKey(owner, spec[2]))
    check(#mgr.Stack == 1 and picker.Parent == owner and picker.__priority == nil,
        "frontend picker is an owned child, not an independently prioritized root")
    check(isFocused(mgr, picker), "owned picker receives focus above queued setup")
    for _ = 1, 12 do input(Harness.Key(Keys.VK_TAB, { Message = KeyEvents.KeyDown })) end
    check(isFocused(mgr, picker), "picker Tab navigation stays inside the child view")
    input(Harness.Key(Keys.Z))
    check(escapedToOwner == 0, "picker traps input before setup bindings")
    local popup = mgr:CreateWidget("frontend-popup", "Panel", { Label = "Popup" })
    mgr:Push(popup, { priority = PopupPriority.Current })
    hidden()
    check(picker.Parent == owner, "temporary native hiding retains picker ownership")
    shown()
    picker = assert(mgr:FindByFocusKey(owner, spec[2]))
    check(picker.Parent == owner and mgr:GetTop() == popup and mgr.CurrentPath[1] == popup,
        "picker rebuild preserves its owner without stealing popup focus")
    mgr:RemoveFromStack("frontend-popup")
    check(isFocused(mgr, picker), "popup close restores rebuilt owned picker")
    env.Close()
    check(mgr:FindByFocusKey(owner, spec[2]) == nil and mgr:GetFocusedWidget() == opener,
        "picker closure destroys child and restores opening control")
    shown()
    input(Harness.Key(Keys.VK_ESCAPE))
    check(mgr:GetFocusedWidget() == opener and #owner.Children == 1,
        "Escape closes reopened picker without leaving stale children")
end
for _, name in ipairs({ "ChooseArtifact", "DisloyalCityChooser", "EspionageEscape", "TreatWithTribePopup" }) do
    for _, ownerPriority in ipairs({ 99, 9999 }) do
        local mgr = Harness.CreateManager({ [name] = true })
        Harness.Run("src/UI/uiManager/helpers/CAIWidgetHelpers_DialogBuilder.lua")
        CAIWidgetHelpers_DialogBuilder.Install(mgr)
        local owner = mgr:CreateWidget("dialog-owner", "Panel", { Label = "Owner" })
        mgr:Push(owner, { priority = ownerPriority })
        local noop = function() end
        local control = {
            GetText = function() return "Native control" end,
            GetToolTipString = function() return "" end,
            IsDisabled = function() return false end,
            IsHidden = function() return false end,
            RegisterCallback = noop,
        }
        local env = setmetatable({
            Controls = setmetatable({}, { __index = function() return control end }),
            ContextPtr = { IsHidden = function() return false end,
                SetInputHandler = noop, SetHideHandler = noop },
            Game = { GetLocalPlayer = function() return -1 end },
            OnOpen = noop, OnClose = noop, OnKeepButton = noop, OnRejectButton = noop,
            OnInputHandler = noop, OnOpenTreatWithTribePopup = noop, ClosePopup = noop,
        }, { __index = _G })
        local path = "src/UI/inGame/" .. name .. "_CAI.lua"
        local file = assert(io.open(path, "rb"))
        local source = file:read("a"); file:close()
        assert(load(source, "@" .. path, "t", env))()
        if name == "TreatWithTribePopup" then env.OnOpenTreatWithTribePopup(55)
        else env.OnOpen() end
        local dialog = mgr:GetTop()
        check(dialog ~= owner and dialog.Type == "Dialog", "native owner-relative dialog opens")
        check(dialog.__priority == ownerPriority and mgr.CurrentPath[1] == dialog,
            "dialog inherits above its opener even when the opener is above 99")
        mgr:RemoveFromStack(dialog:GetId())
        check(mgr:GetTop() == owner and mgr.CurrentPath[1] == owner,
            "dialog close restores its owner")
    end
end
do
    local mgr = Harness.CreateManager()
    Harness.Run("src/UI/uiManager/helpers/CAIWidgetHelpers_DialogBuilder.lua")
    CAIWidgetHelpers_DialogBuilder.Install(mgr)
    local world = mgr:CreateWidget("popup-world", "Panel", { Label = "World" })
    mgr:Push(world, 99)
    local owner = mgr:CreateWidget("popup-owner", "Panel", { Label = "Owner" })
    mgr:Push(owner, PopupPriority.Low)

    local native = { PopupControls = {}, Controls = {} }
    local title = ""
    native.Controls.PopupTitle = { GetText = function() return title end }
    function native:Open()
        self.shown = true
    end
    function native:Close()
        self.shown = false
        self.PopupControls = {}
    end
    function native:AddButton(label, callback, command)
        local control = {
            GetText = function() return label end,
            GetToolTipString = function() return "" end,
            IsDisabled = function() return false end,
            RegisterCallback = function(self, _, handler) self.action = handler end,
            DoLeftClick = function(self) self.action() end,
        }
        local function action()
            self:Close()
            if callback then callback() end
        end
        control:RegisterCallback(Mouse.eLClick, action)
        self.PopupControls[#self.PopupControls + 1] = {
            Type = "Button", Control = control, Callback = action, Command = command,
        }
    end
    local nativeAddButton = native.AddButton
    native.COMMAND_CONFIRM = "confirm"
    native.COMMAND_CANCEL = "cancel"
    PopupDialog = native
    ContextPtr = { IsHidden = function() return false end }
    Harness.Run("src/UI/shared/PopupDialog.lua", function(source)
        return assert(source:match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    end)
    PopupDialog.KeepWidgetThroughButtonActions()

    local function open(label, callback)
        title = label
        native:AddButton("OK", callback, "confirm")
        native:Open()
        return mgr:GetTop(), native.PopupControls[1]
    end
    local function collectSpeech(action)
        local speech = {}
        local speak = Speak
        Speak = function(line) speech[#speech + 1] = line end
        action()
        Speak = speak
        return speech
    end

    local _, dismissed = open("Dismiss")
    local speech = collectSpeech(dismissed.Callback)
    check(mgr:GetTop() == owner and #speech == 1 and speech[1] == "Owner", "ordinary dismissal returns to the owner")

    local _, refresh = open("Refresh", function() owner:SetLabel("Updated owner") end)
    speech = collectSpeech(refresh.Callback)
    check(mgr:GetTop() == owner and #speech == 1 and speech[1] == "Updated owner",
        "a surviving owner is announced after its callback updates the view")

    local original, handoff = open("Handoff", function()
        check(not native.shown and #native.PopupControls == 0, "native close precedes the screen action")
        mgr:RemoveFromStack(owner:GetId())
        open("Replacement")
    end)
    speech = collectSpeech(function() handoff.Control:DoLeftClick() end)
    check(mgr:GetTop():GetLabel() == "Replacement" and not mgr:GetWidgetById(original:GetId()),
        "replacement stays open after old dialog cleanup")
    check(#speech == 2 and speech[1] == "Replacement", "handoff speaks the replacement directly")
    native:Close()
    check(mgr:GetTop() == world, "programmatic close removes the replacement")

    owner = mgr:CreateWidget("popup-owner", "Panel", { Label = "Owner" })
    mgr:Push(owner, PopupPriority.Low)
    local removal, confirm = open("Confirm", function() mgr:RemoveFromStack(owner:GetId()) end)
    speech = collectSpeech(confirm.Callback)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World" and not mgr:GetWidgetById(removal:GetId()),
        "native confirm command announces only the surviving view")

    local _, rejected = open("Rejected", function() error("native action failed") end)
    local ok, err = pcall(rejected.Callback)
    check(not ok and err:find("native action failed", 1, true) and mgr:GetTop() == world,
        "callback error propagates after dialog cleanup")

    for _, actionName in ipairs({ "OnYes", "OnExitGame" }) do
        local pause = mgr:CreateWidget("CAIInGameTopOptionsMenu_Panel", "Panel", { Label = "Pause Menu" })
        mgr:Push(pause, PopupPriority.High)
        local noop = function() end
        local hide, exitRequested
        local function startExit() exitRequested = true end
        local env = setmetatable({
            include = noop, fixtureOwner = pause,
            CAIModSupport = { IsPiratesScenarioActive = noop, IsCivRoyaleScenarioActive = noop },
            PopupDialog = { KeepWidgetThroughButtonActions = noop },
            Events = { CloudGameQuit = { Add = noop, Remove = noop }, CloudGameKilled = { Add = noop, Remove = noop } },
            ContextPtr = { SetHideHandler = function(_, handler) hide = handler end, SetInputHandler = noop },
            OnYes = startExit, OnExitGame = startExit, OnCloudGameQuit = noop, OnCloudGameKilled = noop,
        }, { __index = _G })
        local path = "src/UI/inGame/InGameTopOptionsMenu_CAI.lua"
        local file = assert(io.open(path, "rb"))
        local source = file:read("a"); file:close()
        assert(load(source .. "\nm_Panel = fixtureOwner", "@" .. path, "t", env))()
        local _, exit = open("Exit", env[actionName])
        speech = collectSpeech(exit.Callback)
        check(exitRequested and mgr:GetTop() == world and #speech == 1 and speech[1] == "World",
            actionName .. " removes the pause menu before dismissing its dialog")
        hide()
        check(mgr:GetTop() == world, "later native hide leaves the surviving view in place")
    end

    native.AddButton = nativeAddButton
    local pause = mgr:CreateWidget("CAIInGameTopOptionsMenu_Panel", "Panel", { Label = "Pause Menu" })
    mgr:Push(pause, PopupPriority.High)
    local cloudExitCalls = 0
    local pauseEnv = setmetatable({
        include = function() end, fixtureOwner = pause,
        CAIModSupport = { IsPiratesScenarioActive = function() end, IsCivRoyaleScenarioActive = function() end },
        ContextPtr = { SetHideHandler = function() end, SetInputHandler = function() end },
        OnYes = function() end,
        DoPBCDelete = function() title = "Deleting"; native:Open() end,
        OnCloudGameQuit = function() end,
    }, { __index = _G })
    pauseEnv.OnCloudGameKilled = function(_, success)
        cloudExitCalls = cloudExitCalls + 1
        native:Close()
        if success then
            title = "Cloud game deleted"
            native:Open()
            pauseEnv.OnYes()
        end
    end
    Events.CloudGameKilled.Add(pauseEnv.OnCloudGameKilled)
    local pauseFile = assert(io.open("src/UI/inGame/InGameTopOptionsMenu_CAI.lua", "rb"))
    local pauseSource = pauseFile:read("a"); pauseFile:close()
    assert(load(pauseSource .. "\nm_Panel = fixtureOwner", "@InGameTopOptionsMenu_CAI.lua", "t", pauseEnv))()
    pauseEnv.DoPBCDelete()
    check(mgr:GetTop().TrapInput, "in-game cloud progress traps input")
    speech = collectSpeech(function() Events.CloudGameKilled(42, true) end)
    check(cloudExitCalls == 1 and #speech == 1 and speech[1] == "Cloud game deleted",
        "in-game cloud completion announces success once without the pause menu")
    native:Close()

    native.AddButton = nativeAddButton
    local noop = function() end
    local nativeExit
    local room = mgr:CreateWidget("CAIStagingRoom_Panel", "Panel", { Label = "Staging" })
    mgr:Push(room, PopupPriority.Low)
    local stageEnv = setmetatable({
        include = noop, ContextPtr = { ClearUpdate = noop },
        OnQuitGame_Start = function() open("Quitting") end,
        OnEndGame_Start = function() open("Deleting") end,
        OnCloudGameQuit = function(_, success)
            native:Close()
            if success then nativeExit() else open("Cloud operation failed") end
        end,
        OnHandleExitRequest = noop,
        testRoom = room,
    }, { __index = _G })
    stageEnv.OnCloudGameKilled = stageEnv.OnCloudGameQuit
    local path = "src/UI/frontEnd/Multiplayer/StagingRoom.lua"
    local file = assert(io.open(path, "rb"))
    local source = assert(file:read("a"):match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    file:close()
    assert(load(source .. "\nCAI_Panel = testRoom", "@" .. path, "t", stageEnv))()
    mgr.WidgetHelpers.RemoveLeaderPickerPanel = noop
    nativeExit = stageEnv.OnHandleExitRequest
    stageEnv.OnQuitGame_Start()
    check(mgr:GetTop().TrapInput, "cloud quit progress traps input while the request is pending")
    speech = collectSpeech(function() stageEnv.OnCloudGameQuit(42, false) end)
    check(#speech == 2 and speech[1] == "Cloud operation failed", "cloud failure hands focus directly to the error dialog")
    native:Close()
    stageEnv.OnEndGame_Start()
    speech = collectSpeech(function() stageEnv.OnCloudGameKilled(42, true) end)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World",
        "cloud delete completion skips the closing staging room")

    native.AddButton = nativeAddButton
    local lobby = mgr:CreateWidget("CAILobbyPanel", "Panel", { Label = "Lobby" })
    mgr:Push(lobby, PopupPriority.Low)
    local codeAccepted = true
    local lobbyEnv = setmetatable({
        include = noop, ContextPtr = { SetInputHandler = noop }, Initialize = noop,
        m_kPopupDialog = native, Network = { JoinGameByJoinCode = function() return codeAccepted, true end },
    }, { __index = _G })
    path = "src/UI/frontEnd/Multiplayer/Lobby.lua"
    file = assert(io.open(path, "rb"))
    source = assert(file:read("a"):match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    file:close()
    assert(load(source, "@" .. path, "t", lobbyEnv))()
    lobbyEnv.Initialize()
    local wait, join = open("Join code", function() lobbyEnv.OnJoinCodeCommit("example") end)
    speech = collectSpeech(join.Callback)
    check(mgr:GetTop() == wait and #speech == 0 and wait.TrapInput,
        "accepted join code keeps the dialog until Joining Room is ready")
    local joining = mgr:CreateWidget("joining-test", "Panel", { Label = "Joining Room" })
    speech = collectSpeech(function()
        mgr:Push(joining, PopupPriority.Current)
        LuaEvents.CAI_JoiningRoomReady()
    end)
    check(mgr:GetTop() == joining and #speech == 1 and speech[1] == "Joining Room" and not mgr:GetWidgetById(wait:GetId()),
        "accepted join code hands focus directly to Joining Room")
    mgr:RemoveFromStack(joining:GetId())
    codeAccepted = false
    local function showJoinFailure() open("Join failed") end
    LuaEvents.MultiplayerPopup.Add(showJoinFailure)
    open("Join code")
    speech = collectSpeech(function() lobbyEnv.OnJoinCodeCommit("example") end)
    check(#speech == 2 and speech[1] == "Join failed", "an immediately rejected join code skips the lobby")
    LuaEvents.MultiplayerPopup.Remove(showJoinFailure)
    native:Close()
    mgr:RemoveFromStack(lobby:GetId())

    native.AddButton = nativeAddButton
    local function onPopupOpen(id, callback)
        title = id
        native:AddButton("Yes", callback, native.COMMAND_CONFIRM)
        native:AddButton("No", noop, native.COMMAND_CANCEL)
        native:Open()
    end
    LuaEvents.OnRaisePopupInGame.Add(onPopupOpen)
    local env = setmetatable({
        include = noop, OnPopupOpen = onPopupOpen, IsTutorialRunning = function() return false end,
        ContextPtr = { SetInputHandler = noop, SetShutdown = noop },
    }, { __index = _G })
    local file = assert(io.open("src/UI/inGame/InGamePopup_CAI.lua", "rb"))
    local source = file:read("a"); file:close()
    assert(load(source, "@src/UI/inGame/InGamePopup_CAI.lua", "t", env))()
    local placementId = "CAIWorldInputDistrictPlacementMode"
    local placement = mgr:CreateWidget(placementId, "Panel", { Label = "Placement" })
    mgr:Push(placement, PopupPriority.Low)
    LuaEvents.OnRaisePopupInGame("PlaceDistrictAt_X1_Y1", noop)
    speech = collectSpeech(native.PopupControls[2].Callback)
    check(mgr:GetTop() == placement and #speech == 1 and speech[1] == "Placement",
        "declining a district confirmation returns to placement")

    LuaEvents.OnRaisePopupInGame("PlaceDistrictAt_X1_Y1", noop)
    local placementDialog = mgr:GetTop()
    speech = collectSpeech(native.PopupControls[1].Callback)
    check(mgr:GetTop() == placementDialog and #speech == 0 and mgr:HandleInput(Harness.Key(Keys.VK_RETURN)),
        "accepted district confirmation waits for delayed placement teardown without accepting more input")
    speech = collectSpeech(function()
        mgr:RemoveFromStack(placementId)
        LuaEvents.CAI_PlacementWidgetRemoved(placementId)
    end)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World",
        "placement teardown takes focus directly to the world view")

    placement = mgr:CreateWidget("CAIWorldInputBuildingPlacementMode", "Panel", { Label = "Wonder Placement" })
    mgr:Push(placement, PopupPriority.Low)
    LuaEvents.OnRaisePopupInGame("PlaceWonderAt_X1_Y1", noop)
    placementDialog = mgr:GetTop()
    speech = collectSpeech(native.PopupControls[1].Callback)
    check(mgr:GetTop() == placementDialog and #speech == 0,
        "accepted wonder confirmation waits for delayed placement teardown")
    speech = collectSpeech(function()
        mgr:RemoveFromStack(placement:GetId())
        LuaEvents.CAI_PlacementWidgetRemoved(placement:GetId())
    end)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World",
        "delayed wonder placement announces the world without re-reading placement")

    placement = mgr:CreateWidget("CAIWorldInputBuildingPlacementMode", "Panel", { Label = "Wonder Placement" })
    mgr:Push(placement, PopupPriority.Low)
    LuaEvents.OnRaisePopupInGame("PlaceWonderAt_X1_Y1", function()
        mgr:RemoveFromStack(placement:GetId())
        LuaEvents.CAI_PlacementWidgetRemoved(placement:GetId())
    end)
    speech = collectSpeech(native.PopupControls[1].Callback)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World",
        "synchronous wonder placement removes its dialog immediately after the action")

    -- Exercise the real WorldInput teardown and update with a delayed mode event.
    local modeId = 1
    local context = setmetatable({
        mgr = mgr, m_caiGameViewWidget = world, InterfaceModeTypes = {},
        UI = { GetInterfaceMode = function() return modeId end, PlaySound = noop },
        CAICursor = { InvalidateCityScope = noop }, interfaceModes = { Build = noop },
        FinishSelectionAction = noop, worldBuilderInput = { Update = noop },
        MovementActions_CAI = { UpdatePendingMovementResult = noop }, UnitMoveLog_CAI = { Update = noop },
        RevealAnnouncements_CAI = { UpdateVisibility = noop }, CheckInput = noop,
    }, { __index = _G })
    file = assert(io.open("src/UI/inGame/WorldInput_CAI.lua", "rb"))
    source = file:read("a"):gsub("\r\n", "\n"); file:close()
    local changed, update = assert(load(
        source:match("local function ReleaseModeConfirmation.-local function OnInterfaceChanged.-\nend") ..
        "\n" .. source:match("local function OnUpdate%(%).-\nend") ..
        "\nreturn OnInterfaceChanged, OnUpdate", "targeting exit", "t", context))()
    local function target()
        modeId = 1
        local mode = mgr:CreateWidget("CAIWorldInputTargetingMode", "InterfaceMode", { Label = "Targeting" })
        mode.ModeId = modeId
        context.m_caiCurrentInterfaceWidget = mode
        mgr:Push(mode)
        return mode
    end
    local function accept() modeId = 0 end
    local function finish()
        local lines = collectSpeech(function() changed(1, 0) end)
        check(mgr:GetTop() == world and #lines == 1 and lines[1] == "World", "only map focus after confirmation")
    end
    for _, id in ipairs({ "ConfirmWMDStrike", "ConfirmICBMStrike" }) do
        local mode = target()
        LuaEvents.OnRaisePopupInGame(id, accept)
        native.PopupControls[2].Callback()
        check(mgr:GetTop() == mode, "cancel restores targeting")
        LuaEvents.OnRaisePopupInGame(id, noop)
        native.PopupControls[1].Callback()
        update()
        check(mgr:GetTop() == mode, "unchanged native mode releases rejected confirmation")
        LuaEvents.OnRaisePopupInGame(id, accept)
        speech = collectSpeech(native.PopupControls[1].Callback)
        update()
        check(#speech == 0 and mgr:GetTop() == mode.PendingConfirmation, "confirmation waits for mode removal")
        finish()
    end

    local yes
    context.include, context.IsExpansion1Active, context.IsExpansion2Active = noop, noop, noop
    context.ContextPtr = { SetShowHandler = noop, SetHideHandler = noop, SetInputHandler = noop, IsHidden = noop }
    context.CAIControl = { IsVisible = noop }
    context.Controls = { Targets = { GetChildren = function() return {} end } }
    context.Controls.Yes = { GetText = function() return "Yes" end, GetToolTipString = noop,
        IsDisabled = noop, IsHidden = noop, DoLeftClick = function() yes(); context.OnClose() end }
    context.Controls.No = context.Controls.Yes
    context.OnClose = noop
    context.OnShow = function(_, _, _, callback) yes = callback end
    file = assert(io.open("src/UI/inGame/DeclareWarPopup_CAI.lua", "rb"))
    assert(load(file:read("a"), "declare war", "t", context))(); file:close()
    local mode = target()
    context.OnShow(0, {}, 0, accept)
    context.OnClose()
    check(mgr:GetTop() == mode and modeId == 1, "dismissal leaves targeting active")
    context.OnShow(0, {}, 0, accept)
    speech = collectSpeech(function() mgr:GetTop()._defaultActionChild:Emit("activate") end)
    check(#speech == 0 and mgr:GetTop() == mode.PendingConfirmation, "war confirmation waits for mode removal")
    finish()
    target()
    context.OnShow(0, {}, 0, function() accept(); changed(1, 0) end)
    speech = collectSpeech(function() mgr:GetTop()._defaultActionChild:Emit("activate") end)
    check(mgr:GetTop() == world and #speech == 1 and speech[1] == "World", "synchronous war confirmation restores map once")
end

for _, screen in ipairs({ "PantheonChooser", "EspionageChooser" }) do
    local mgr = Harness.CreateManager({ [screen] = true })
    local world = mgr:CreateWidget("handoff-world", "Panel", { Label = "World" })
    mgr:Push(world, 98)
    local prefix = screen == "PantheonChooser" and "CAIPantheon" or "CAIEspionageChooser"
    local owner = mgr:CreateWidget(prefix .. "_Panel", "Panel", { Label = "Chooser" })
    mgr:Push(owner, 99)
    local controls = { RegisterCallback = function(self, _, fn) self.action = fn end }
    local noop = function() end
    local env = setmetatable({
        ContextPtr = { SetInputHandler = noop, SetShutdown = noop, IsHidden = function() return false end },
        Controls = { ConfirmPantheonButton = controls, ConfirmButton = controls,
            CancelButton = { RegisterCallback = noop }, CloseButton = { RegisterCallback = noop } },
        Close = noop,
        fixtureOwner = owner,
        fixtureDialog = mgr:CreateWidget("handoff-confirmation", "Panel", { Label = "Confirmation" }),
    }, { __index = _G })
    local stage, travel, travelRequests, travelAvailable = "destination", false, 0, true
    if screen == "PantheonChooser" then
        local religion = mgr:CreateWidget("religion-result", "Panel", { Label = "Religion" })
        local tree = mgr:CreateWidget("religion-result-tree", "Tree", { Label = "Beliefs" })
        religion:AddChild(tree)
        local path = "src/UI/inGame/ReligionScreen_CAI.lua"
        local file = assert(io.open(path, "rb"))
        local source = file:read("a"):gsub("\r\n", "\n"); file:close()
        local rebuildSource = assert(source:match("(local function CAI_RebuildTree%(%)\n.-\nend)"))
        local rebuildReligion = assert(load(rebuildSource .. "\nreturn CAI_RebuildTree", "@" .. path, "t", {
            mgr = mgr, m_ui = { panel = religion, tree = tree }, ContextPtr = env.ContextPtr, ipairs = ipairs,
            CAI_UpdatePlayerData = noop, GetFoundedReligions = function() return {} end, RebuildSetupPanel = noop,
            CreateMyReligionRow = function()
                return mgr:CreateWidget("my-religion-row", "TreeItem", { Label = "My Religion" })
            end,
        }))()
        env.fixtureDialog:AddChild(mgr:CreateWidget("pantheon-confirm-test", "Button", { Label = "Confirm Pantheon" }))
        env.ConfirmPantheon = function()
            env.Close()
            rebuildReligion()
            mgr:Push(religion, PopupPriority.Low)
        end
    else
        env.Controls.MissionPanel = { IsHidden = function() return stage == "destination" end }
        env.Controls.DestinationPanel = { IsHidden = function() return stage ~= "destination" end }
        env.Controls.DestinationChooserButtons = { IsHidden = function() return stage ~= "preview" end }
        env.fixtureDestination = mgr:CreateWidget("spy-destination", "Button", { Label = "Destination" })
        env.fixtureMission = mgr:CreateWidget("spy-mission", "Button", { Label = "Mission" })
        owner:AddChildren({ env.fixtureDestination, env.fixtureMission })
        env.fixtureSpy = {}
        env.UnitOperationTypes = { PARAM_X = 1, PARAM_Y = 2, SPY_TRAVEL_NEW_CITY = 3 }
        env.Map = { GetPlot = function() return {} end }
        env.UnitManager = { CanStartOperation = function() return travelAvailable end }
        env.Refresh = noop
        env.OnSelectDestination = function()
            stage = "preview"
            env.Refresh()
        end
        env.TeleportToSelectedCity = function()
            if travelAvailable then travelRequests = travelRequests + 1 end
        end
        env.OnConfirmPlacement = function()
            if travel then
                env.TeleportToSelectedCity()
            else
                stage = "mission"
                env.Refresh()
            end
        end
    end
    local path = "src/UI/inGame/" .. screen .. "_CAI.lua"
    local file = assert(io.open(path, "rb"))
    local source = file:read("a"); file:close()
    local fixture = "\nm_panel = fixtureOwner\n"
    if screen == "EspionageChooser" then
        fixture = fixture .. [[
RebuildWidgets = function() end
m_caiSpy, m_destTree, m_missionList = fixtureSpy, fixtureDestination, fixtureMission
fixtureDestination:SetHiddenPredicate(function() return not m_caiIsDestinationMode end)
fixtureMission:SetHiddenPredicate(function() return m_caiIsDestinationMode end)
]]
    end
    local setDialog = assert(load(source .. fixture .. "return function(dialog) m_dialog = dialog end", "@" .. path, "t", env))()
    if screen == "EspionageChooser" then
        mgr:SetFocus(env.fixtureDestination)
        local before = #Harness.Speech
        env.OnSelectDestination({ GetX = function() return 1 end, GetY = function() return 2 end })
        check(#Harness.Speech == before and mgr:GetFocusedWidget() == env.fixtureDestination,
            "native mission preview keeps destination focus until placement is confirmed")
    end
    setDialog(env.fixtureDialog)
    mgr:Push(env.fixtureDialog, PopupPriority.Current)
    local before = #Harness.Speech
    controls.action()
    local heard = table.concat(Harness.Speech, " ", before + 1)
    if screen == "PantheonChooser" then
        check(heard == "Religion Beliefs My Religion" and mgr:GetTop():GetId() == "religion-result",
            "pantheon confirm moves directly to Religion")
    else
        check(heard:find("Mission", 1, true) and not heard:find("Destination", 1, true)
            and mgr:GetFocusedWidget():GetId() == "spy-mission", "same-city assignment announces the refreshed mission view")
        travel = true
        travelAvailable = false
        local unavailableDialog = mgr:CreateWidget("unavailable-travel", "Panel", { Label = "Confirmation" })
        setDialog(unavailableDialog)
        mgr:Push(unavailableDialog, PopupPriority.Current)
        controls.action()
        check(travelRequests == 0 and mgr:GetTop() == owner, "unavailable spy travel returns to the chooser")

        travelAvailable = true
        local travelDialog = mgr:CreateWidget("travel-confirmation", "Panel", { Label = "Confirmation" })
        setDialog(travelDialog)
        mgr:Push(travelDialog, PopupPriority.Current)
        before = #Harness.Speech
        controls.action()
        controls.action()
        check(travelRequests == 1 and mgr:GetTop() == travelDialog and #Harness.Speech == before,
            "accepted spy travel keeps its confirmation until the chooser closes")
        env.Close()
        check(table.concat(Harness.Speech, " ", before + 1) == "World" and mgr:GetTop() == world,
            "spy travel announces the surviving world view")
    end
end
local function coverWithExit(mgr, env, panel)
    local before = #Harness.Speech
    local focus = mgr:GetFocusedWidget()
    env.OnHide()
    local exit = mgr:CreateWidget("exit-test", "Panel", { Label = "Exit to Desktop" })
    mgr:Push(exit, PopupPriority.Current)
    check(mgr:GetTop() == exit and mgr:GetWidgetById(panel:GetId()) == panel, "exit covers the original panel")
    mgr:RemoveFromStack(exit:GetId())
    env.OnShow()
    check(mgr:GetTop() == panel and mgr:GetFocusedWidget() == focus, "cancel restores the same control")
    check(not table.concat(Harness.Speech, " ", before + 1):find("Main Menu"), "no intervening main menu speech")
end

for _, screen in ipairs({"shared/LoadGameMenu", "shared/SaveGameMenu", "shared/Options", "frontEnd/Mods"}) do
    local mgr = Harness.CreateManager()
    local menu = mgr:CreateWidget("exit-menu", "Panel", { Label = "Main Menu" })
    mgr:Push(menu, PopupPriority.Low)
    local panel = mgr:CreateWidget("covered", "Panel", { Label = screen })
    panel:AddChild(mgr:CreateWidget("first", "Button", { Label = "First" }))
    local selected = mgr:CreateWidget("selected", "Button", { Label = "Selected" })
    panel:AddChild(selected)
    local noop = function() end
    local hides, shows = 0, 0
    local env = setmetatable({
        include = noop, Initialize = noop, OnCancel = noop, HandleExitRequest = noop,
        OnShow = function() shows = shows + 1 end, OnHide = function() hides = hides + 1 end,
        OnFileListQueryResults = noop, IsInGame = function() return false end,
        GameConfiguration = { GetGameState = function() return 0 end }, GameStateTypes = { GAMESTATE_PREGAME = 0 },
        ContextPtr = { SetUpdate = noop, SetInputHandler = noop },
        Controls = { FileName = { DropFocus = noop } }, Input = { GetActionId = noop },
        UITutorialManager = { AddControlToAlwaysReceiveInput = noop, RemoveControlToAlwaysReceiveInput = noop },
        PopupDialog = { KeepWidgetThroughButtonActions = noop },
    }, { __index = _G })
    env.ContextPtr.SetHideHandler = function(_, fn) env.OnHide = fn end
    env.OnBack = function() env.OnHide() end
    env.OnJoiningRoom_Showing = noop
    env.SaveFileTypes = { GAME_CONFIGURATION = 1 }
    env.ContextPtr.IsVisible = function() return true end
    env.OnLoadComplete = function(_, _, _, kind)
        if kind == 1 then env.OnHide() end
    end
    local path = "src/UI/" .. screen .. ".lua"
    local file = assert(io.open(path, "rb"))
    local source = assert(file:read("a"):match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    file:close()
    local isFiles = screen:find("GameMenu")
    if isFiles then
        assert(loadfile("src/UI/shared/LoadSaveHelpers_CAI.lua", "t", env))()
        source = source .. "\nBuildPanel = function() CAI_Panel = fixturePanel end"
    elseif screen == "shared/Options" then
        source = source .. "\noptionsRoot = fixturePanel; rootPushed = true"
    else
        source = source .. "\nCAI_Panel = fixturePanel; Initialize()"
    end
    env.fixturePanel = panel
    assert(load(source, "@" .. path, "t", env))()
    if isFiles then
        env.OnShow()
        env.OnHide()
        env.OnFileListQueryResults({}, 1)
        check(mgr:GetTop() == menu, "late file results cannot take focus while covered")
        env.OnShow()
        check(mgr:GetTop() == panel and shows == 1 and hides == 0, "resume keeps the file query and panel")
    else
        mgr:Push(panel, PopupPriority.Current)
    end
    mgr:SetFocus(selected)
    coverWithExit(mgr, env, panel)
    if isFiles then
        env.OnBack()
        check(hides == 1 and shows == 1, "file menu closes its native session once")
    elseif screen == "shared/Options" then
        env.OnCancel()
    else
        env.HandleExitRequest()
    end
    check(mgr:GetTop() == menu, screen .. " releases focus on actual close")
    if isFiles then
        local function reopen()
            env.fixturePanel = mgr:CreateWidget("reopened", "Panel", { Label = screen })
            env.OnShow()
            env.OnFileListQueryResults({}, 2)
            check(mgr:GetTop() == env.fixturePanel, "reopening creates a fresh file panel")
        end
        if screen == "shared/LoadGameMenu" then
            reopen()
            env.OnLoadComplete(nil, nil, nil, 2)
            env.OnHide()
            check(mgr:GetTop() == env.fixturePanel, "unrelated load does not close a covered menu")
            env.OnJoiningRoom_Showing()
            check(mgr:GetTop() == menu and hides == 2, "joining closes even a covered load menu")
            reopen()
            env.OnLoadComplete(nil, nil, nil, 1)
            check(mgr:GetTop() == menu and hides == 3, "configuration load closes its menu")
        end
        env.GameConfiguration.GetGameState = function() return 1 end
        reopen()
        env.OnHide()
        check(mgr:GetTop() == menu, "in-game hide still removes the file panel")
    end
end

do
    local mgr = Harness.CreateManager()
    local menu = mgr:CreateWidget("scenario-test-menu", "Panel", { Label = "Main Menu" })
    local setup = mgr:CreateWidget("CAIScenarioSetup_Panel", "Panel", { Label = "Scenario Setup" })
    mgr:Push(menu, PopupPriority.Low)
    mgr:Push(setup, PopupPriority.Current)
    mgr.WidgetHelpers = { RemoveLeaderPickerPanel = function() end }
    local starts = 0
    local noop = function() end
    local env = setmetatable({
        include = noop,
        Initialize = noop, OnHide = noop, OnBackButton = noop,
        ContextPtr = { SetInputHandler = noop },
        OnStartButton = function() starts = starts + 1 end,
    }, { __index = _G })
    local path = "src/UI/frontEnd/ScenarioSetup.lua"
    local file = assert(io.open(path, "rb"))
    local source = assert(file:read("a"):match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    file:close()
    local setPanel = assert(load(source .. "\nreturn function(panel) CAI_Panel = panel end", "@" .. path, "t", env))()
    setPanel(setup)
    env.Initialize()
    env.OnStartButton()
    env.OnStartButton()
    check(starts == 1 and mgr:GetTop() == setup, "scenario Start launches once while native setup is still visible")
    LuaEvents.MainMenu_LaunchError()
    coverWithExit(mgr, env, setup)
    env.OnBackButton()
    env.OnHide()
    check(CAI:GetUIManager() == mgr and mgr:GetTop() == menu, "an aborted launch permits ordinary focus restoration")

    setup = mgr:CreateWidget("CAIScenarioSetup_Panel", "Panel", { Label = "Scenario Setup" })
    mgr:Push(setup, PopupPriority.Current)
    setPanel(setup)
    env.OnStartButton()
    local before = #Harness.Speech
    env.OnHide()
    check(starts == 2 and CAI:GetUIManager() == nil, "hiding a launched scenario shuts down the frontend manager")
    check(#Harness.Speech == before, "scenario launch does not announce Main Menu or a wait widget")

    local menuPath = "src/UI/frontEnd/MainMenu.lua"
    file = assert(io.open(menuPath, "rb"))
    local menuSource = file:read("a"):gsub("\r\n", "\n"); file:close()
    local warningSource = assert(menuSource:match("(local languageWarningShown.-)\n%-%- Vanilla highlight reuse"))
    local labels = {
        LOC_SINGLE_PLAYER = "Single Player", LOC_MAIN_MENU_OPTIONS = "Game Options",
        LOC_MAIN_MENU_ADDITIONAL_CONTENT = "Additional Content", LOC_MAIN_MENU_EXIT_TO_DESKTOP = "Exit to Desktop",
    }
    local language, hidden = "en_US", false
    local menuManager = mgr:New()
    CAI.UIManager = menuManager
    Harness.Run("src/UI/uiManager/helpers/CAIWidgetHelpers_DialogBuilder.lua")
    CAIWidgetHelpers_DialogBuilder.Install(menuManager)
    local warningEnv = setmetatable({
        mgr = menuManager,
        Locale = {
            GetCurrentLanguage = function() return { Type = language } end,
            Lookup = function(tag) return labels[tag] or tag end,
        },
        CAISettings = {
            ReadConfigBool = function() return hidden end,
            WriteConfigBool = function(_, _, value) hidden = value end,
        },
    }, { __index = _G })
    local newMenu = assert(load(warningSource .. " return ShowLanguageWarning", "@" .. menuPath, "t", warningEnv))
    local show = newMenu()
    show()
    check(not menuManager:GetTop(), "original English needs no warning")
    labels.LOC_SINGLE_PLAYER = "Hra jednoho hráče"
    labels.LOC_MAIN_MENU_OPTIONS = nil
    show()
    check(not menuManager:GetTop(), "one edit and one missing tag are insufficient")
    labels.LOC_MAIN_MENU_OPTIONS = "Možnosti hry"
    language = "cs_CZ"
    show()
    check(not menuManager:GetTop(), "registered display languages skip the warning")
    language = "en_US"
    show()
    local warning = assert(menuManager:GetTop())
    show()
    check(menuManager:GetTop() == warning, "menu rebuild keeps the same warning")
    menuManager:GetWidgetById("CAIHideLanguageWarning", true):Toggle()
    check(menuManager:HandleInput(Harness.Key(Keys.VK_ESCAPE)), "Escape dismisses the warning")
    show()
    check(not hidden and not menuManager:GetTop(), "dismissal skips this menu without saving")
    newMenu()()
    menuManager:GetWidgetById("CAILanguageOK", true):Emit("activate")
    check(not hidden and not menuManager:GetTop(), "unchecked OK closes without saving")
    newMenu()()
    menuManager:GetWidgetById("CAIHideLanguageWarning", true):Toggle()
    menuManager:GetWidgetById("CAILanguageOK", true):Emit("activate")
    newMenu()()
    check(hidden and not menuManager:GetTop(), "checked OK suppresses future warnings")

    local shutdownSource = assert(menuSource:match("(OnShutdown = WrapFunc%(OnShutdown, function%(orig, %.%.%.%)\n.-\nend%))"))
    local menuEnv = setmetatable({ mgr = mgr, OnShutdown = noop }, { __index = _G })
    assert(load(shutdownSource, "@" .. menuPath, "t", menuEnv))()
    local loadingManager = mgr:New()
    CAI.UIManager = loadingManager
    menuEnv.OnShutdown()
    check(CAI:GetUIManager() == loadingManager, "late Main Menu shutdown leaves the loading manager active")
end

for leader = 1, 2 do
    local mgr = Harness.CreateManager()
    local menu = mgr:CreateWidget("tutorial-menu", "Panel", { Label = "Main Menu" })
    mgr:Push(menu, PopupPriority.Low)
    local clicked, started, backs = {}, {}, 0
    local function button(index)
        return { RegisterCallback = function(_, _, callback) clicked[index] = callback end }
    end
    local env = setmetatable({
        include = function() end, Mouse = { eLClick = 1 },
        Controls = { Leader1Start = button(1), Leader2Start = button(2) },
        OnLeader1 = function() table.insert(started, 1) end,
        OnLeader2 = function() table.insert(started, 2) end,
        OnHide = function() end,
        OnBackButton = function() backs = backs + 1 end,
    }, { __index = _G })
    local path = "src/UI/frontEnd/TutorialSetup.lua"
    local file = assert(io.open(path, "rb"))
    local source = assert(file:read("a"):match("%-%-#Accessibility integration(.-)%-%-#End of accessibility integration"))
    file:close()
    clicked[1] = env.OnLeader1
    local setDialog = assert(load(source .. "\nreturn function(panel) CAI_Dialog = panel end", "@" .. path, "t", env))()
    clicked[2] = env.OnLeader2
    local function showSetup()
        local setup = mgr:CreateWidget("tutorial-setup", "Panel", { Label = "Tutorial Setup" })
        setDialog(setup)
        mgr:Push(setup, PopupPriority.Current)
    end
    showSetup()
    coverWithExit(mgr, env, mgr:GetTop())
    clicked[leader]()
    LuaEvents.MainMenu_LaunchError()
    env.OnBackButton()
    env.OnHide()
    check(backs == 1 and CAI:GetUIManager() == mgr and mgr:GetTop() == menu, "failed tutorial launch allows Back")
    showSetup()
    clicked[leader]()
    clicked[3 - leader]()
    env.OnBackButton()
    check(#started == 2 and started[2] == leader and backs == 1, "tutorial launches selected leader only once")
    local before = #Harness.Speech
    env.OnHide()
    check(CAI:GetUIManager() == nil and #Harness.Speech == before, "tutorial shuts down without speaking Main Menu")
end

print("UI layering: " .. count .. " assertions passed")
