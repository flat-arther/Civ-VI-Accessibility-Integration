-- CAIUIScreenManager.lua
-- Entry point for the CAI UI manager: stack, focus path, input dispatch, speech.
-- Focus is authoritative on the manager (CurrentPath); containers only cache a
-- _lastFocusedChild hint for restoring focus when re-entered.

include("caiUtils")
include("InputSupport")
include("audioManager_CAI")
include("CAIWidgetHelpers_Navigation")
include("CAIWidgetHelpers_Search")
include("CAIWidgetHelpers_Tree")
include("CAIWidgetHelpers_EditBox")
include("CAIWidgetHelpers_DialogBuilder")
include("CAIWidgetHelpers_LeaderPicker")
include("CAIWidgetHelpers_PediaLookup")
include("CAIWidgetHelpers_Settings")
include("CAIWidgetHelpers_InputHelp")
include("CAIWidgetHelpers_FocusedWidgetReader")
include("CAIWidget_Base")
include("CAIWidget_Container")
include("CAIWidget_Value")
include("CAIWidgetRegistry")
include("CAIWidget_Button")
include("CAIWidget_MenuItem")
include("CAIWidget_StaticText")
include("CAIWidget_Panel")
include("CAIWidget_Dialog")
include("CAIWidget_List")
include("CAIWidget_HorizontalList")
include("CAIWidget_SubMenu")
include("CAIWidget_Dropdown")
include("CAIWidget_Tree")
include("CAIWidget_TreeItem")
include("CAIWidget_Checkbox")
include("CAIWidget_Slider")
include("CAIWidget_EditBox")
include("CAIWidget_Tab")
include("CAIWidget_TabPage")
include("CAIWidget_TabControl")
include("CAIWidget_Grid")
include("CAIWidget_Graph")
include("CAIWidget_DataTable")
include("CAIWidget_GameView")
include("CAIWidget_InterfaceMode")
include("CAIWidget_SearchPanel")
include("CAIUITutorialManager")
include("CAIUITutorialCatalog")

---@class UIScreenManager
---@field Stack UIWidget[]
---@field CurrentPath UIWidget[]
---@field EnterKeyIsDown boolean Whether this manager has observed an unmatched Enter key-down.
---@field EnterKeyDownOwner? UIWidget Focused leaf that received the current Enter key-down.
---@field CharInputBarrierTime? number Mac: GetMonotonicTime() of the last root push or edit start; queued characters typed before it are dropped.
---@field FocusRestoreKeyOverride? string Temporary logical target used while a widget action synchronously rebuilds its subtree.
---@field TypeToFindTarget? UIWidget Container that owns the persistent type-to-find session.
---@field SearchAnchor? UIWidget Focused widget captured when the current type-to-find query began; used to bias results toward the current tree depth.
---@field CAISettings table<string, any>
---@field TutorialManager? CAIUITutorialManager
---@field TutorialCatalog? CAIUITutorialCatalog
---@field WidgetHelpers table<string, function> Manager-bound quick widget helpers (dialog builders, etc.) installed by helper modules at init time.
UIScreenManager = {
    CAISettings = {
        speakLabel = true,
        speakRole = true,
        speakValue = true,
        speakPosition = true,
        speakState = true,
        speakTooltip = true,
        TypeToFindIncludeTooltips = true,
        TypeToFindResultNavigation = true,
        SearchTimeout = 1.0,
        ValidateWidgetIds = false,
    },
}

---@return UIScreenManager
function UIScreenManager:New()
    local mgr = setmetatable({}, { __index = UIScreenManager })
    mgr.Stack = {}
    mgr.CurrentPath = {}
    mgr.NextStackOrder = 0
    mgr.NextWidgetId = 0
    mgr.WidgetHelpers = {}
    mgr.AppRegainedFocusTime = 0
    mgr.SearchBufferExpireTime = nil
    mgr.TypeToFindTarget = nil
    mgr.SearchAnchor = nil
    mgr.FocusRestoreKeyOverride = nil
    mgr.EnterKeyIsDown = false
    mgr.EnterKeyDownOwner = nil
    mgr.CharInputBarrierTime = nil
    mgr._suspendClosers = {}
    mgr._suspendCloserSeq = 0
    return mgr
end

---@param prefix? string
---@return string
function UIScreenManager:GenerateWidgetId(prefix)
    self.NextWidgetId = (self.NextWidgetId or 0) + 1
    prefix = prefix or "CAIWidget"
    return string.format("%s%04d", prefix, self.NextWidgetId)
end

---Construct a widget through the registry. Type must be registered.
---@param id string
---@param type string
---@param props? table
---@return UIWidget|nil
function UIScreenManager:CreateWidget(id, type, props)
    if not id or id == "" then
        LogError("CreateWidget missing id for type " .. tostring(type))
        return nil
    end
    local ctor = CAIWidgetRegistry.GetCtor(type)
    if not ctor then
        LogError("CreateWidget unknown type " .. tostring(type))
        return nil
    end
    local widget = ctor(self, id, props)
    if widget then
        widget:On("navigation_wrap", function(source, direction)
            self:HandleNavigationWrap(source, direction)
        end)
    end
    return widget
end

---@param source? table
---@param direction? integer
function UIScreenManager:HandleNavigationWrap(source, direction)
    local audio = self:GetAudioManager()
    if audio then
        audio:SetSoundVolume("UI_MENU_WRAP", 0.5)
        audio:Play("UI_MENU_WRAP")
    end
end

---@param w UIWidget|nil
---@return string
function UIScreenManager:DescribeWidget(w)
    if w == nil then
        return "nil"
    end

    local id = w.GetId and w:GetId() or w.Id or "?"
    local role = w.Role or w.Type or "Unknown"
    local priority = w.__priority ~= nil and tostring(w.__priority) or "nil"
    local order = w.__stackOrder ~= nil and tostring(w.__stackOrder) or "nil"

    return "id=" .. tostring(id)
        .. ", role=" .. tostring(role)
        .. ", priority=" .. tostring(priority)
        .. ", order=" .. tostring(order)
end

--#region Stack

function UIScreenManager:SortStack()
    table.sort(self.Stack, function(a, b)
        local ap = a and a.__priority or PopupPriority.Low
        local bp = b and b.__priority or PopupPriority.Low
        if ap ~= bp then return ap < bp end
        -- At equal priority, sticky-top widgets float above non-sticky ones so
        -- a widget pushed first (e.g. a vanilla modal popup) can still sit atop
        -- a same-priority panel pushed later.
        local asticky = a and a.__stickyTop and 1 or 0
        local bsticky = b and b.__stickyTop and 1 or 0
        if asticky ~= bsticky then return asticky < bsticky end
        local ao = a and a.__stackOrder or 0
        local bo = b and b.__stackOrder or 0
        return ao < bo
    end)
end

---Push a widget root onto the stack. Optional opts:
---  priority: PopupPriority override for stack sort.
---  focus:    UIWidget or string FocusKey to focus once mounted (when the pushed
---            widget becomes the new top). Avoids screens reaching into
---            FocusedChild to pre-position focus.
--- ignoreFocus: boolean, if true focus is not updated (used by screens that push a widget but don't expect you to interact with it currently).
--- announce:  boolean, if true the new focus path is spoken (default true).
--- stickyTop: boolean, if true this widget floats above same-priority non-sticky
---            widgets regardless of push order (mirrors a vanilla modal popup
---            layered above an ordinary panel).
--- below:     widget id (string). If a widget with that id is on the stack at the
---            same priority, this widget is placed directly below it instead of on
---            top. Scoped ordering against one specific widget without affecting any
---            other same-priority root (unlike stickyTop). Adjusts only stackOrder,
---            so the sort stays a valid total order.
---@param w UIWidget
---@param opts? { priority?: PopupPriority, focus?: UIWidget|string, ignoreFocus?: boolean, announce?: boolean, stickyTop?: boolean, below?: string }
function UIScreenManager:Push(w, opts)
    if not w then return end
    opts = opts or {}
    if type(opts) == "number" then opts = { priority = opts } end -- legacy convenience
    local oldTop = self:GetTop()
    local oldPriority = oldTop and oldTop.__priority
    self.NextStackOrder = (self.NextStackOrder or 0) + 1
    w.__priority = opts.priority or w.__priority or oldPriority or PopupPriority.Low
    w.__stackOrder = self.NextStackOrder
    if opts.stickyTop ~= nil then w.__stickyTop = opts.stickyTop end
    table.insert(self.Stack, w)
    self:SortStack()
    -- Scoped ordering: drop directly below one specific same-priority widget.
    -- Only stackOrder is touched, so the comparator remains a valid total order.
    if opts.below then
        for _, other in ipairs(self.Stack) do
            if other ~= w and other.__priority == w.__priority
                and other.GetId and other:GetId() == opts.below then
                w.__stackOrder = (other.__stackOrder or 0) - 0.5
                self:SortStack()
                break
            end
        end
    end
    local newTop = self:GetTop()
    LogMessage("UI manager Push " .. self:DescribeWidget(w)
        .. ", stackSize=" .. tostring(#self.Stack)
        .. ", newTop=" .. self:DescribeWidget(newTop))
    self:MarkCharInputBarrier()

    -- Ignore updating focus if ops.ignoreFocus is true. This is used by screens that want to push a widget but not expect you to interact with it currently. Normally priority would take care of this, but some screens push on async events and so priority is not effective.
    if opts.ignoreFocus then
        if self.TutorialCatalog then self.TutorialCatalog:OnRootPushed(w) end
        return
    end
    -- Resolve opts.focus up-front. When we have a specific target we set
    -- focus straight to it so the full path [root, ..., target] speaks in a
    -- single announcement; otherwise fall back to the default root entry.
    local target = opts.focus
    if type(target) == "string" then target = self:FindByFocusKey(w, target) end
    local willFocusTarget = target ~= nil and newTop == w

    if willFocusTarget then
        self:SetFocus(target)
    elseif newTop ~= oldTop or not self.CurrentPath or self.CurrentPath[1] ~= newTop then
        local announce = opts.announce
        if announce == nil then announce = true end
        self:UpdateRootFocus(announce)
    end
    if self.TutorialCatalog then self.TutorialCatalog:OnRootPushed(w) end
end

---@param announce? boolean
function UIScreenManager:UpdateRootFocus(announce)
    if #self.Stack == 0 then
        self.CurrentPath = {}
        self:CancelEnterKeyOwnership()
        return
    end

    local top = self:GetTop()
    if not top then return end

    local tutorialManager = self:GetTutorialManager()

    -- A popup above the tutorial owner has closed. The owner is top again,
    -- so restore focus to the active tutorial rather than its underlying root.
    if tutorialManager
        and tutorialManager:IsActiveForCurrentTop() then
        local active = tutorialManager.Active
        local target = active and (active.Dialog or active.Host)

        if target then
            self:SetFocus(target, {
                announce = announce ~= false,
            })
        end

        return
    end

    if self.CurrentPath[1] == top then
        return
    end

    self:SetFocus(top, {
        announce = announce ~= false,
    })

    if tutorialManager then
        tutorialManager:OnRouteChanged()
    end
end

---@return UIWidget|nil
function UIScreenManager:Pop()
    if #self.Stack == 0 then return nil end
    local w = table.remove(self.Stack, #self.Stack)
    local description = self:DescribeWidget(w)
    if w then
        w.__priority = nil
        w.__stackOrder = nil
        w.__stickyTop = nil
        w:Destroy()
    end
    self:UpdateRootFocus()
    LogMessage("UI manager Pop " .. description
        .. ", stackSize=" .. tostring(#self.Stack)
        .. ", newTop=" .. self:DescribeWidget(self:GetTop()))
    return w
end

---@param id string
---@param announce? boolean defaults true; pass false when a synchronous parent refresh will choose and announce the final return focus
---@return UIWidget|nil
function UIScreenManager:RemoveFromStack(id, announce)
    -- Context shutdown order is not deterministic. Once the context that owns
    -- the manager has shut down, other UI contexts may still run their hide
    -- handlers against a stale local reference.
    -- ExposedMembers itself can be nil in a foreign context whose shutdown runs
    -- after the manager's owning context has already torn down.
    if ExposedMembers == nil or CAI:GetUIManager() ~= self then return nil end
    if not id or id == "" then return nil end
    for i = #self.Stack, 1, -1 do
        local w = self.Stack[i]
        if w:GetId() == id then
            table.remove(self.Stack, i)
            local description = self:DescribeWidget(w)
            w.__priority = nil
            w.__stackOrder = nil
            w.__stickyTop = nil
            w:Destroy()
            self:UpdateRootFocus(announce)
            LogMessage("UI manager RemoveFromStack " .. description
                .. ", stackSize=" .. tostring(#self.Stack)
                .. ", newTop=" .. self:DescribeWidget(self:GetTop()))
            return w
        end
    end
    LogWarn("UI manager RemoveFromStack could not find id=" .. tostring(id))
    return nil
end

---@return UIWidget|nil
function UIScreenManager:GetTop() return self.Stack[#self.Stack] end

---Ask dismissible roots above a priority to cancel through their owner.
---Roots without a dismiss listener (mandatory native surfaces) remain intact.
---@param priority number
function UIScreenManager:DismissAbovePriority(priority)
    local roots = {}
    for i = #self.Stack, 1, -1 do
        local root = self.Stack[i]
        if root.__priority > priority then roots[#roots + 1] = root end
    end
    for _, root in ipairs(roots) do
        if self:GetWidgetById(root:GetId()) == root then root:Emit("dismiss") end
    end
end

function UIScreenManager:IsEmpty() return #self.Stack == 0 end

--#region Mod suspend/resume

---@return boolean -- true when the accessibility mod is active (not suspended)
function UIScreenManager:IsCAIActive()
    return CAI.Active ~= false
end

---Set the active/suspended state, persist it, announce the change (the
---confirmation bypasses the speech guard), then broadcast CAIStatusChanged so
---every context can reconcile its own overrides. No-ops when already in state.
---@param active boolean
function UIScreenManager:SetCAIActive(active)
    active = active and true or false
    if self:IsCAIActive() == active then return end

    CAI.Active = active
    SaveCAISuspendedFlag(not active)

    -- Toggle confirmation is the one line that must speak while suspended.
    Speak(Locale.Lookup(active and "LOC_CAI_MOD_RESUMED" or "LOC_CAI_MOD_SUSPENDED"), true, nil, true)

    -- Tear down CAI-only overlays before broadcasting, so other contexts'
    -- listeners reconcile against an already-clean stack. On resume, re-establish
    -- the input context from current focus, since it was left untouched while
    -- suspended and may have drifted from what CAI expects.
    if not active then
        self:CloseSuspendModals()
    else
        self:SyncInputContext()
    end

    LogMessage("CAI mod " .. (active and "resumed" or "suspended"))
    LuaEvents.CAIStatusChanged(active)
end

function UIScreenManager:ToggleCAIActive()
    self:SetCAIActive(not self:IsCAIActive())
end

---Central input-context setter. No-ops while the mod is suspended so CAI never
---touches the vanilla input context when inactive. All widgets and helpers route
---their context switches through here.
---@param context number -- InputContext.World / InputContext.Shell
function UIScreenManager:SetInputContext(context)
    if not self:IsCAIActive() then return end
    Input.SetActiveContext(context)
end

---Re-establish the vanilla input context from current focus: World when a
---GameView or InterfaceMode widget is in the focus path, Shell otherwise. Used
---on resume to sync the input context back up after the mod was suspended (while
---suspended CAI leaves the context untouched, so it can drift out of sync).
function UIScreenManager:SyncInputContext()
    local context = InputContext.Shell
    local path = self.CurrentPath or {}
    for i = 1, #path do
        local t = path[i].Type
        if t == "GameView" or t == "InterfaceMode" then
            context = InputContext.World
            break
        end
    end
    Input.SetActiveContext(context)
end

---Register a close callback for a CAI-only overlay that maps to no vanilla UI
---(settings, pedia lookup, input help, search, action menus). On suspend the
---manager invokes every registered closer so the game is left vanilla-clean.
---@param closer fun()
---@return integer token -- pass to UnregisterSuspendCloser
function UIScreenManager:RegisterSuspendCloser(closer)
    self._suspendCloserSeq = (self._suspendCloserSeq or 0) + 1
    local token = self._suspendCloserSeq
    self._suspendClosers[token] = closer
    return token
end

---@param token integer|nil
function UIScreenManager:UnregisterSuspendCloser(token)
    if token ~= nil then self._suspendClosers[token] = nil end
end

---Invoke and clear every registered suspend closer. Snapshot first so a
---closer's own UnregisterSuspendCloser call during teardown is harmless.
function UIScreenManager:CloseSuspendModals()
    local closers = self._suspendClosers or {}
    self._suspendClosers = {}
    for _, closer in pairs(closers) do
        closer()
    end
end

--#endregion

function UIScreenManager:Clear()
    LogMessage("UI manager Clear start, stackSize=" .. tostring(#self.Stack))
    self.CurrentPath = {}
    self:CancelEnterKeyOwnership()
    while #self.Stack > 0 do
        local root = table.remove(self.Stack)
        local description = self:DescribeWidget(root)
        if root then
            root.__priority = nil
            root.__stackOrder = nil
            root.__stickyTop = nil
            root:Destroy()
        end
        LogMessage("UI manager Clear removed " .. description)
    end
    self.Stack = {}
    LogMessage("UI manager Clear finished")
end

--#endregion

--#region Focus path

---@return UIWidget|nil
function UIScreenManager:GetFocusedWidget()
    local path = self.CurrentPath
    if not path or #path == 0 then return nil end
    return path[#path]
end

---Walk parent chain up from widget, then descend to a leaf. When direction is
---set the descent uses each container's GetEntryChild(direction) so forward
---navigation enters at first-visible and backward at last-visible (Windows
---tab-stop convention). Otherwise it uses GetDefaultChild for re-entry /
---programmatic focus.
---@param widget UIWidget
---@param direction? 1|-1
---@return UIWidget[]
function UIScreenManager.BuildFocusPath(widget, direction)
    local path = {}
    local node = widget
    while node do
        table.insert(path, 1, node)
        node = node.Parent
    end
    -- If the target sits inside collapsed expandable or closed dropdown
    -- ancestors, open them silently so the focus leaf is actually reachable
    -- and visible. The target itself keeps its own state.
    for i = 1, #path - 1 do
        local anc = path[i]
        if anc.IsExpanded == false and anc.Expand then
            anc:Expand(true)
        end
        if anc.Type == "Dropdown" and anc.IsOpen and not anc:IsOpen()
            and anc.OpenForDescendantFocus then
            anc:OpenForDescendantFocus()
        end
    end
    local leaf = path[#path]
    while leaf do
        local child
        if direction and leaf.GetEntryChild then
            child = leaf:GetEntryChild(direction)
        elseif leaf.GetDefaultChild then
            child = leaf:GetDefaultChild()
        else
            break
        end
        if not child or child:IsHidden() then break end
        table.insert(path, child)
        leaf = child
    end
    return path
end

---@param oldPath UIWidget[]
---@param newPath UIWidget[]
---@return integer
function UIScreenManager.FindDivergence(oldPath, newPath)
    local len = math.min(#oldPath, #newPath)
    local i = 1
    while i <= len and oldPath[i] == newPath[i] do i = i + 1 end
    if i > #newPath and #newPath > 0 then return #newPath end
    return i
end

---@param newPath UIWidget[]
---@return UIWidget[], integer
function UIScreenManager:ApplyFocus(newPath)
    local oldPath = self.CurrentPath or {}
    local diverge = self.FindDivergence(oldPath, newPath)

    -- Commit the new path BEFORE firing events. This makes IsFocused() and
    -- GetFocusedWidget() reflect the post-change state inside focus_enter /
    -- focus_leave handlers, matching the documented contract. Speech still
    -- runs after ApplyFocus returns (in SetFocusPath), so handlers can update
    -- vanilla state before TTS reads it. The old path is still available via
    -- the focus_leave event's extra arg for handlers that need it.
    self.CurrentPath = newPath
    self:CancelEnterKeyOwnershipOutsidePath(newPath)

    local searchTarget = self.TypeToFindTarget
    if searchTarget then
        local remainsInsideSearchTarget = false
        for _, widget in ipairs(newPath) do
            if widget == searchTarget then
                remainsInsideSearchTarget = true
                break
            end
        end
        if not remainsInsideSearchTarget then
            self:ClearSearchBuffer(false)
        end
    end

    for i = #oldPath, diverge, -1 do
        local w = oldPath[i]
        if w then w:Emit("focus_leave", oldPath, i) end
    end

    for i = diverge, #newPath do
        local w = newPath[i]
        if w then w:Emit("focus_enter", newPath, i) end
    end

    -- Cache focused-child hints on each parent. _lastFocusedKey takes priority
    -- because it survives rebuilds; _lastFocusedChild is the widget-ref fallback.
    for i = 1, #newPath - 1 do
        local parent = newPath[i]
        local child = newPath[i + 1]
        parent._lastFocusedChild = child
        parent._lastFocusedKey = child.FocusKey
    end

    -- Play one focus sound per focus change: the deepest newly-entered widget
    -- that has _focusSound wins. Avoids stacking sounds when a Panel, its
    -- List, and the focused row all set sounds.
    if UI and UI.PlaySound then
        for i = #newPath, diverge, -1 do
            local w = newPath[i]
            if w and w._focusSound then
                UI.PlaySound(w._focusSound)
                break
            end
        end
    end

    return newPath, diverge
end

---@param path UIWidget[]
---@param diverge integer
---@return string[]
function UIScreenManager:BuildAnnouncement(path, diverge)
    local out = {}
    local focused = self:GetFocusedWidget()
    for i = diverge, #path do
        local w = path[i]
        if w and not w.Transparent and w.BuildSpeech then
            local settings = w.SpeechSettings or {}
            local skip = settings.IgnoreWhenNotFocused and w ~= focused
            if not skip then
                local s = w:BuildSpeech()
                if s then out[#out + 1] = s end
            end
        end
    end
    return out
end

---Focus a widget. opts.direction (1 forward, -1 backward) controls how
---container descent picks its entry child — pass it from Tab/Shift+Tab /
---arrow nav so Shift+Tab into a row lands on its last button (Windows
---convention). Programmatic focus (RestoreFocus, Push focus) omits direction
---and uses the cached default. opts.announce defaults to true.
---@param widget UIWidget
---@param opts? boolean|{ direction?: 1|-1, announce?: boolean }
---@return boolean
function UIScreenManager:SetFocus(widget, opts)
    if type(opts) == "boolean" then opts = { announce = opts } end
    opts = opts or {}
    local tutorialManager = self:GetTutorialManager()

    if tutorialManager
        and tutorialManager:IsActiveForCurrentTop()
        and not tutorialManager:IsWidgetInsideActiveTutorial(widget) then
        tutorialManager:DeferFocus(widget, opts)
        return false
    end
    local path = self.BuildFocusPath(widget, opts.direction)
    return self:SetFocusPath(path, nil, opts.announce)
end

---@param path UIWidget[]|nil
---@param root? UIWidget
---@param announce? boolean
---@return boolean
function UIScreenManager:SetFocusPath(path, root, announce)
    if not path or #path == 0 then return false end
    if root == nil then root = self:GetTop() end
    if path[1] ~= root then return false end
    local newPath, diverge = self:ApplyFocus(path)
    if announce == nil then announce = true end
    if announce then
        -- Focus speech never interrupts: callers that need to interrupt (e.g.
        -- "Jumping to X" feedback before a ref-link jump) should Speak with
        -- interrupt=true themselves and let the focus lines queue behind.
        SpeakLines(self:BuildAnnouncement(newPath, diverge), false)
    end
    return true
end

---Re-speak the current focus leaf without re-firing focus_enter/leave. Use
---after a focused widget's data changes externally.
function UIScreenManager:Refocus()
    local path = self.CurrentPath
    if not path or #path == 0 then return end
    SpeakLines(self:BuildAnnouncement(path, #path), false)
end

--#endregion

--#region Input
---Resets the timer for app regained focus. Used to prevent input from leaking when focus lands on the window, causing you to accidentally escape screens or trigger input actions
function UIScreenManager:TouchAppRegainedFocusTimer() self.AppRegainedFocusTime = GetMonotonicTime() end

function UIScreenManager:CancelEnterKeyOwnership()
    self.EnterKeyIsDown = false
    self.EnterKeyDownOwner = nil
end

---@param path UIWidget[]
function UIScreenManager:CancelEnterKeyOwnershipOutsidePath(path)
    if not self.EnterKeyIsDown then return end
    local owner = self.EnterKeyDownOwner
    if owner ~= nil then
        for _, widget in ipairs(path) do
            if widget == owner then return end
        end
    end
    self:CancelEnterKeyOwnership()
end

local function PathOwnsEnterBinding(node, input)
    local isShift = input:IsShiftDown()
    local isControl = input:IsControlDown()
    local isAlt = input:IsAltDown()
    while node do
        if not node:IsHidden() then
            for _, binding in ipairs(node.InputMap or {}) do
                if binding.Action and binding.Key == Keys.VK_RETURN
                    and binding.IsShift == isShift
                    and binding.IsControl == isControl
                    and binding.IsAlt == isAlt then
                    return true
                end
            end
        end
        node = node.Parent
    end
    return false
end

---@param input InputStruct
---@return boolean
function UIScreenManager:HandleInput(input)
    local msg = input:GetMessageType()
    local key = input:GetKey()
    TrackCommandKey(input)

    -- Service the audio manager on every key-up as well as per frame.
    -- Front-end update callbacks stop while a popup (game setup, the leader
    -- picker) sits above their context, but key events still arrive; without
    -- this, device recovery and delayed sounds would wait until the popup
    -- closes. The Mac's typed-character queue is drained here for the same
    -- reason: by the key-up the key-down has been handled and its character
    -- queued, so the order matches Windows (key-down, then character). Runs
    -- before the suspended check so stale characters are consumed, not
    -- replayed on resume.
    if msg == KeyEvents.KeyUp then
        self:PollCharInput()
        self:UpdateAudioManager()
    end

    -- Suspended: the manager is inert. Only global bindings (the mod-toggle)
    -- are evaluated; everything else returns false so vanilla input proceeds.
    if not self:IsCAIActive() then
        local node = self:GetFocusedWidget()
        while node do
            if not node:IsHidden() and node.OnHandleInput then
                if node:OnHandleInput(input, true) then return true end
            end
            node = node.Parent
        end
        return false
    end

    if msg == KeyEvents.KeyUp then
        if key == Keys.VK_ESCAPE and self:ClearSearchBuffer(true) then
            return true
        end
        if key == Keys.VK_BACK then
            local node = self:GetFocusedWidget()
            while node do
                if not node:IsHidden() and node.OnSearchBackspace then
                    if node:OnSearchBackspace() then return true end
                end
                node = node.Parent
            end
        end
    end
    if self.AppRegainedFocusTime > 0 and (GetMonotonicTime() - self.AppRegainedFocusTime) <= 0.25 then return true end
    if CAI and CAI.IsImeComposing() then return true end
    local node = self:GetFocusedWidget()

    -- Civ VI can deliver one physical key event to multiple always-active UI
    -- contexts. Apply down/up ownership only when the focused widget path
    -- actually owns an Enter binding. World/interface-mode Enter actions are
    -- dispatched separately through InputActionTriggered and may reach this
    -- handler without a matching key-down; consuming those key-ups prevents
    -- their game action from firing.
    if key == Keys.VK_RETURN then
        local pathOwnsEnter = PathOwnsEnterBinding(node, input)
        if msg == KeyEvents.KeyDown then
            if pathOwnsEnter and not self.EnterKeyIsDown then
                self.EnterKeyIsDown = true
                self.EnterKeyDownOwner = node
            end
        elseif msg == KeyEvents.KeyUp then
            if self.EnterKeyIsDown then
                local ownsKeyUp = self.EnterKeyDownOwner == node
                self:CancelEnterKeyOwnership()
                if not ownsKeyUp then return true end
            elseif pathOwnsEnter then
                return true
            end
        end
    end

    while node do
        if not node:IsHidden() and node.OnHandleInput then
            if node:OnHandleInput(input) or node.TrapInput then
                return true
            end
        end
        node = node.Parent
    end
    return false
end

---Mac: record the moment a screen or text field takes focus. A queued
---character whose key went down before this moment was typed before the
---screen or field existed, most often the letter of the hotkey that opened it
---(M places a map tack and focuses its name field), and is dropped instead of
---being typed there. On Windows the character arrives at the focus that held
---it when typed, so there is nothing to record; the native queue and its
---timestamps do not exist there.
function UIScreenManager:MarkCharInputBarrier()
    if CAI == nil or CAI.PollCharInput == nil then return end
    self.CharInputBarrierTime = GetMonotonicTime()
end

---@param char string
---@param time? number Mac: GetMonotonicTime() reading at the character's key-down.
---@return boolean
function UIScreenManager:HandleCharInput(char, time)
    -- Suspended: char input is a no-op so vanilla text entry proceeds.
    if not self:IsCAIActive() then return false end
    if time ~= nil and self.CharInputBarrierTime ~= nil and time < self.CharInputBarrierTime then
        return true
    end
    local node = self:GetFocusedWidget()
    while node do
        if not node:IsHidden() and node.OnCharInput then
            if node:OnCharInput(char) then return true end
        end
        node = node.Parent
    end
    return false
end

--#endregion

--#region Focus keys + rebuild restoration

---Depth-first search rooted at `root` for a widget whose FocusKey matches.
---@param root UIWidget
---@param key string
---@return UIWidget|nil
function UIScreenManager:FindByFocusKey(root, key)
    if not root or not key then return nil end
    if root.FocusKey == key then return root end
    if root.Children then
        for _, child in ipairs(root.Children) do
            local m = self:FindByFocusKey(child, key)
            if m then return m end
        end
    end
    return nil
end

---Capture the currently focused widget's position under `root` so it can be
---restored after a rebuild. Returns nil if focus is not inside root. The
---capture is opaque — pass it to RestoreFocus.
---@param root UIWidget
---@return { key?: string, path: integer[] }|nil
function UIScreenManager:CaptureFocusKey(root)
    if not root then return nil end
    local focused = self:GetFocusedWidget()
    if not focused then return nil end
    local indices = {}
    local key = nil
    local node = focused
    while node and node ~= root do
        if not key and node.FocusKey then key = node.FocusKey end
        local parent = node.Parent
        if not parent then return nil end
        local idx = parent:GetChildIndex(node)
        if idx == 0 then return nil end
        table.insert(indices, 1, idx)
        node = parent
    end
    if node ~= root then return nil end
    if #indices == 0 then return nil end
    -- An action that must update live state before closing may synchronously
    -- rebuild its focused subtree. During that action, prefer its requested
    -- stable outer target over the descendant that initiated the action.
    local overrideKey = self.FocusRestoreKeyOverride
    if overrideKey and self:FindByFocusKey(root, overrideKey) then
        key = overrideKey
    end
    return { key = key, path = indices }
end

---Capture a return destination before attaching a transient child to a stack
---root. Unlike rebuild captures, this also records an inactive root's default
---descent and represents focus on the root itself. Tokens are opaque and bound
---to the original root; capturing never moves focus or opens ancestors.
---@param root UIWidget
---@return UIReturnFocusCapture|nil
function UIScreenManager:CaptureReturnFocus(root)
    if not root then return nil end
    local chain = {}
    local node = self:GetFocusedWidget()
    while node and node ~= root do
        table.insert(chain, 1, node)
        node = node.Parent
    end
    if node ~= root then
        chain = {}
        node = root
        while node.GetDefaultChild do
            local child = node:GetDefaultChild()
            if not child or child:IsHidden() then break end
            chain[#chain + 1] = child
            node = child
        end
    end
    local path = {}
    for _, child in ipairs(chain) do
        path[#path + 1] = { key = child.FocusKey, widget = child }
    end
    return { root = root, path = path }
end

---Return from a transient child after destroying it. Resolve stable keys among
---siblings first, then surviving object identities. Missing/hidden destinations
---fall back through the nearest surviving ancestor's normal default descent.
---Never steal focus from another stack root; explicit returns announce normally.
---@param root UIWidget
---@param capture UIReturnFocusCapture|nil
---@return boolean
function UIScreenManager:RestoreReturnFocus(root, capture)
    if not root or not capture or capture.root ~= root or self:GetTop() ~= root then return false end
    local node = root
    for _, entry in ipairs(capture.path) do
        local match
        for _, child in ipairs(node.Children or {}) do
            if entry.key and child.FocusKey == entry.key and not child:IsHidden() then
                match = child
                break
            end
        end
        if not match and entry.widget.Parent == node and not entry.widget:IsHidden() then
            match = entry.widget
        end
        node._lastFocusedKey = match and match.FocusKey or nil
        node._lastFocusedChild = match
        if not match then break end
        node = match
    end
    return self:SetFocus(node)
end

---Restore focus inside `root` from a capture token. Scoped to the rebuilt
---subtree: a nil capture means focus was not inside root at capture time, so
---this is a no-op (the caller's rebuild should not steal focus from elsewhere
---or plant initial focus). Resolution order when capture is non-nil:
---  1. Match by FocusKey via DFS.
---  2. Walk the captured index path, clamping and skipping hidden children.
---  3. Fall back to the first visible child of root (item under focus went away).
---@param root UIWidget
---@param capture { key?: string, path?: integer[] }|nil
---@return boolean
function UIScreenManager:RestoreFocus(root, capture)
    if not root then return false end
    if not capture then return false end
    if capture.key then
        local match = self:FindByFocusKey(root, capture.key)
        if match then
            -- FocusKey match means the rebuild replaced the widget object but
            -- the logical focus position is unchanged. Restore silently so a
            -- passive refresh doesn't re-speak or interrupt. (Checking the
            -- current focused leaf doesn't work here: ClearChildren has
            -- already pruned the old leaf via NotifyDestroy, so capture.key
            -- itself is the evidence the previous leaf carried that key.)
            return self:SetFocus(match, { announce = false })
        end
    end
    if capture.path then
        local Nav = CAIWidgetHelpers_Navigation
        local node = root
        for _, idx in ipairs(capture.path) do
            -- Don't descend through a node that is now collapsed (an expandable
            -- whose IsExpanded is false): the captured position pointed inside a
            -- subtree the rebuild left closed, so land on the collapsed node
            -- rather than silently re-opening it (which auto-entered submenus /
            -- tree items). The captured key, if any, already had first crack.
            if node ~= root and node.Expand and node.IsExpanded == false then break end
            local children = node.Children
            if not children or #children == 0 then break end
            local i = idx
            if i < 1 then i = 1 end
            if i > #children then i = #children end
            local child = children[i]
            if child:IsHidden() then
                child = Nav.FindVisible(node, i - 1, 1, true) or Nav.First(node)
            end
            if not child then break end
            node = child
        end
        if node and node ~= root then return self:SetFocus(node) end
    end
    local Nav = CAIWidgetHelpers_Navigation
    local first = Nav.First(root)
    if first then return self:SetFocus(first) end
    return false
end

---Seed the _lastFocusedKey / _lastFocusedChild cache from `root` down to the
---widget matching `key`, without moving global focus. Use this when the target
---subtree is not the current stack top (e.g. a rebuild happened while a modal
---capture widget was pushed). When the modal pops and focus naturally descends
---back into the subtree, GetDefaultChild will follow the seeded cache to the
---correct widget. Also expands collapsed TreeItem ancestors silently.
---@param root UIWidget
---@param key string
---@return boolean
function UIScreenManager:PrepareFocus(root, key)
    if not root or not key then return false end
    local match = self:FindByFocusKey(root, key)
    if not match then return false end
    local chain = {}
    local node = match
    while node and node ~= root do
        table.insert(chain, 1, node)
        node = node.Parent
    end
    if node ~= root then return false end
    local parent = root
    for _, child in ipairs(chain) do
        parent._lastFocusedChild = child
        parent._lastFocusedKey = child.FocusKey
        if parent.IsExpanded == false and parent.Expand then
            parent:Expand(true)
        end
        parent = child
    end
    return true
end

--#endregion

--#region Destroy pruning

---Called by UIWidget:Destroy. Truncates CurrentPath from the destroyed widget
---onward (silently — no focus_leave or speech) so input dispatch and later
---SetFocus calls don't dereference dead widgets. Screens that follow a rebuild
---with their own SetFocus are unaffected; screens that don't get a path that
---stops at the deepest surviving ancestor.
---@param w UIWidget
function UIScreenManager:NotifyDestroy(w)
    if self.TypeToFindTarget == w then
        self:ClearSearchBuffer(false)
    end
    local path = self.CurrentPath
    if not path or #path == 0 then return end
    for i = 1, #path do
        if path[i] == w then
            for k = #path, i, -1 do path[k] = nil end
            self:CancelEnterKeyOwnershipOutsidePath(path)
            return
        end
    end
end

--#endregion

--#region Type-to-find search buffer

function UIScreenManager:ExpireSearchBufferIfNeeded()
    local expireTime = self.SearchBufferExpireTime
    if expireTime ~= nil and GetMonotonicTime() >= expireTime then
        self.SearchBuffer = ""
        self.LastTypeTime = nil
        self.SearchBufferExpireTime = nil
        self.TypeToFindTarget = nil
        self.SearchAnchor = nil
        return true
    end
    return false
end

function UIScreenManager:TouchSearchBufferTimer()
    self:ExpireSearchBufferIfNeeded()
    local buffer = self.SearchBuffer or ""
    local timeout = CAISettings.GetNumber("SearchTimeout")

    if buffer == ""
        or timeout <= 0
        or (self.TypeToFindTarget and CAISettings.GetBool("TypeToFindResultNavigation")) then
        self.SearchBufferExpireTime = nil
        return
    end

    self.SearchBufferExpireTime = GetMonotonicTime() + timeout
end

---@param target UIWidget
function UIScreenManager:BeginTypeToFind(target)
    if self.TypeToFindTarget and self.TypeToFindTarget ~= target then
        self:ClearSearchBuffer(false)
    end
    self.TypeToFindTarget = target
    self.SearchBufferExpireTime = nil
end

function UIScreenManager:OnUpdate()
    self:ExpireSearchBufferIfNeeded()
    self:UpdateAudioManager()
    self:PollCharInput()
end

---@param announce? boolean
---@return boolean
function UIScreenManager:ClearSearchBuffer(announce)
    local buffer = self:GetSearchBuffer()
    local hadBuffer = buffer ~= ""

    self.SearchBuffer = ""
    self.LastTypeTime = nil
    self.SearchBufferExpireTime = nil
    self.TypeToFindTarget = nil
    self.SearchAnchor = nil

    if announce and hadBuffer then
        Speak(Locale.Lookup("LOC_CAI_SEARCH_CLEARED"))
    end

    return hadBuffer
end

---@return string
function UIScreenManager:RemoveSearchChar()
    local buffer = self:GetSearchBuffer()
    if buffer == "" then
        return ""
    end

    -- Remove one full UTF-8 character, not one byte. Scan back over trailing
    -- continuation bytes (0x80-0xBF) so multi-byte characters (e.g. CJK) are
    -- deleted whole instead of leaving a truncated, corrupt sequence.
    local i = #buffer
    while i > 1 do
        local b = string.byte(buffer, i)
        if b < 0x80 or b >= 0xC0 then break end
        i = i - 1
    end
    local nextBuffer = string.sub(buffer, 1, i - 1)

    if nextBuffer == "" then
        self.SearchBuffer = ""
        self.LastTypeTime = nil
        self.SearchBufferExpireTime = nil
        self.TypeToFindTarget = nil
        self.SearchAnchor = nil
        return ""
    end

    self.SearchBuffer = nextBuffer
    self.LastTypeTime = GetMonotonicTime()
    self:TouchSearchBufferTimer()
    return self.SearchBuffer
end

---@param c string
function UIScreenManager:AppendSearchChar(c)
    self:ExpireSearchBufferIfNeeded()
    -- Capture where focus was when this query began, so type-to-find can bias
    -- results toward the current tree depth. The anchor stays fixed for the
    -- whole query (even as focus moves through results) and is cleared when the
    -- buffer empties or expires.
    if (self.SearchBuffer or "") == "" then
        self.SearchAnchor = self:GetFocusedWidget()
    end
    local now = GetMonotonicTime()
    self.LastTypeTime = now
    -- ASCII-only fold: string.lower is locale-sensitive on bytes >= 0x80 and
    -- would corrupt multi-byte UTF-8 characters (e.g. CJK), which have no case.
    -- Same fold as the matched labels/query so the buffer stays comparable.
    self.SearchBuffer = (self.SearchBuffer or "") .. CAIWidgetHelpers_Search.FoldText(c)
    self:TouchSearchBufferTimer()
end

function UIScreenManager:GetSearchBuffer()
    self:ExpireSearchBufferIfNeeded()
    return self.SearchBuffer or ""
end

---Focused widget captured when the current query began, used to bias
---type-to-find results toward the current tree depth. Nil when no query is
---active (buffer empty/expired).
---@return UIWidget|nil
function UIScreenManager:GetSearchAnchor()
    self:ExpireSearchBufferIfNeeded()
    return self.SearchAnchor
end

--#endregion

--#region Lookup

---@param id string
---@param recurse? boolean
---@return UIWidget|nil
function UIScreenManager:GetWidgetById(id, recurse)
    if not id or id == "" then return nil end
    for i = #self.Stack, 1, -1 do
        local m = self:FindByIdInTree(self.Stack[i], id, recurse)
        if m then return m end
    end
    return nil
end

---@param root UIWidget
---@param id string
---@param recurse? boolean
---@return UIWidget|nil
function UIScreenManager:FindByIdInTree(root, id, recurse)
    if not root then return nil end
    if root.Id == id then return root end
    if recurse and root.Children then
        for _, child in ipairs(root.Children) do
            local m = self:FindByIdInTree(child, id, recurse)
            if m then return m end
        end
    end
    return nil
end

--#endregion

--#region Search

function UIScreenManager:OpenSearch(container)
    if not container then return end
    if self._searchPanel then
        self._searchPanel:Close(true)
    end
    local panel = self:CreateWidget(self:GenerateWidgetId("CAI_SearchPanel"), "SearchPanel")
    if not panel then return end
    self._searchPanel = panel
    local handler = container.GetSearchQueryHandler and container:GetSearchQueryHandler() or nil
    panel:SetQueryHandler(handler)
    local queryMode = container.GetSearchQueryMode and container:GetSearchQueryMode() or "terms"
    panel:SetQueryMode(queryMode)
    local historyCtx = container.GetSearchHistoryContext and container:GetSearchHistoryContext()
    panel:SetHistoryContext(historyCtx or container.Id or "default")
    panel:Open(container)
end

---@return SearchPanelWidget|nil
function UIScreenManager:GetSearchPanel()
    return self._searchPanel
end

--#endregion

--#region Lifecycle

function UIScreenManager:GetAudioManager()
    return self.AudioManager
end

---@return CAIUITutorialManager|nil
function UIScreenManager:GetTutorialManager()
    return self.TutorialManager
end

function UIScreenManager:InitializeTutorialManager()
    self.TutorialManager = CAIUITutorialManager:New(self)
    self.TutorialCatalog = CAIUITutorialCatalog:New(self)
    LogMessage("UI manager tutorial manager initialized")
end

function UIScreenManager:ShutdownTutorialManager()
    local tutorialMgr = self:GetTutorialManager()
    if tutorialMgr then tutorialMgr:Shutdown() end
    self.TutorialCatalog = nil
    self.TutorialManager = nil
    LogMessage("UI manager tutorial manager shut down")
end

function UIScreenManager:InitializeAudioManager()
    if self.AudioManager == nil then
        self.AudioManager = CAIAudioManager:New()
    end

    self.AudioManager:Initialize(self)
    CAI.AudioManager = self.AudioManager
    LogMessage("UI manager audio manager initialized")
end

-- On macOS the native layer cannot call into Lua, so typed characters are
-- queued natively and drained here, once per frame from the contexts that
-- own an update hook and on every key-up from HandleInput. On Windows
-- PollCharInput does not exist and the registered handler is called directly.
-- The cap bounds the work of one frame after a paste or a burst of typing;
-- the native queue holds 256 characters, so the rest arrive on the next
-- frames.
local CHAR_INPUT_PER_FRAME = 64
function UIScreenManager:PollCharInput()
    if CAI == nil or CAI.PollCharInput == nil then return end
    for _ = 1, CHAR_INPUT_PER_FRAME do
        local char, time = CAI.PollCharInput()
        if char == nil then break end
        self:HandleCharInput(char, time)
    end
end

function UIScreenManager:UpdateAudioManager()
    local audio = self:GetAudioManager()
    if audio ~= nil then
        audio:Update()
    end
end

function UIScreenManager:ShutdownAudioManager()
    local audio = self:GetAudioManager()
    if audio == nil then
        CAI.AudioManager = nil
        return
    end

    audio:Shutdown()
    self.AudioManager = nil
    CAI.AudioManager = nil
    LogMessage("UI manager audio manager shut down")
end

function UIScreenManager:Init()
    -- Seed the shared active flag from the persisted suspend setting so state
    -- survives restarts. Reseed every Init to stay consistent with the store.
    CAI.Active = not LoadCAISuspendedFlag()
    CAI.UIManager = self:New()
    local mgr = CAI:GetUIManager()
    mgr:InitializeAudioManager()
    if CAIWidgetHelpers_DialogBuilder and CAIWidgetHelpers_DialogBuilder.Install then
        CAIWidgetHelpers_DialogBuilder.Install(mgr)
    end
    if CAIWidgetHelpers_LeaderPicker and CAIWidgetHelpers_LeaderPicker.Install then
        CAIWidgetHelpers_LeaderPicker.Install(mgr)
    end
    mgr:InitializeTutorialManager()
    if CAI and CAI.RegisterGlobalCharInputHandler then
        CAI.RegisterGlobalCharInputHandler(function(char)
            return mgr:HandleCharInput(char)
        end)
    end
    LuaEvents.CAIUIManagerInitialized(mgr)
    LogMessage("UI manager initialized")
end

function UIScreenManager:ShutDown(unregCharInput, preserveAudio)
    if preserveAudio ~= true then
        self:ShutdownTutorialManager()
        self:ShutdownAudioManager()
    end
    if preserveAudio ~= true then
        CAI.UIManager = nil
    end
    if unregCharInput == nil then unregCharInput = true end
    if unregCharInput and CAI and CAI.UnregisterGlobalCharInputHandler then
        CAI.UnregisterGlobalCharInputHandler()
    end
    LogMessage("UI manager shut down")
end

UIScreenManager:Init()

--#endregion
