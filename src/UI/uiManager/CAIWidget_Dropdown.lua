-- CAIWidget_Dropdown.lua
-- A dropdown whose options live in a child List of MenuItems. Closed by
-- default: arrow keys bubble; Enter or Space is consumed and opens the
-- dropdown. Opening unhides the inner list and focuses the menu item that
-- matches the committed selection. The list's label mirrors the dropdown
-- label so re-entry announces context; its position-in-parent is suppressed
-- (it is the dropdown's only meaningful child). Activating a menu item
-- commits the value, fires value_changed, and closes. Escape closes without
-- changing the value. Losing focus closes silently.
--
-- Screens that mirror a vanilla PullDown listen for "opened" / "closed"
-- to call PullDown:SetOpen(true/false) on the matching vanilla control.
-- Note: DO NOT ACTUALLY DO THIS. The vanilla pulldown traps input, blocking anything aside from escape

---@class DropdownOption
---@field label string
---@field value any

---@class DropdownWidget : ContainerWidget
---@field _options DropdownOption[]
---@field _selectedIndex integer
---@field _value any
---@field _valueSetter? fun(w:DropdownWidget, value:any)
---@field _isOpen boolean
---@field _list ListWidget
DropdownWidget = setmetatable({}, { __index = ContainerWidget })
DropdownWidget.__index = DropdownWidget

local function ClampIndex(self, idx)
    local n = #self._options
    if n == 0 then return 0 end
    if idx < 1 then idx = 1 end
    if idx > n then idx = n end
    return idx
end

local function RebuildList(self)
    self._list:ClearChildren()
    local mgr = self.Manager
    for i, opt in ipairs(self._options) do
        local props = {
            Label = function() return opt.label end,
            FocusKey = (self.FocusKey or self.Id) .. ":option:" .. tostring(i),
        }
        if opt.tooltip then
            props.Tooltip = function()
                return (type(opt.tooltip) == "function" and (opt.tooltip() or "")) or
                    tostring(opt.tooltip)
            end
        end
        local item = mgr:CreateWidget(self.Id .. "_Item" .. i, "MenuItem", props)
        item._dropdownIndex = i
        item:On("activate", function(menuItem)
            if not self:IsDisabled() then self:Commit(menuItem._dropdownIndex) end
        end)
        if opt.extraEvents then
            for ev, handler in pairs(opt.extraEvents) do
                item:On(ev, handler)
            end
        end
        if opt.disabledPredicate then
            item:SetDisabledPredicate(opt.disabledPredicate)
        end
        if opt.hiddenPredicate then
            item:SetHiddenPredicate(opt.hiddenPredicate)
        end
        self._list:AddChild(item)
    end
end

---@param mgr UIScreenManager
---@param id string
---@param props? table
---@return DropdownWidget
function DropdownWidget.Create(mgr, id, props)
    local w = ContainerWidget.New(DropdownWidget)
    w.Id = id
    w.Type = "Dropdown"
    w.Role = "Dropdown"
    w.Manager = mgr
    w._options = {}
    w._selectedIndex = 0
    w._value = nil
    w._isOpen = false

    -- Focus speech on the dropdown itself reads the committed option.
    w:SetValueGetter(function(self)
        local opt = self._options[self._selectedIndex]
        return opt and opt.label or ""
    end)

    -- Inner list. Mirrors the dropdown's label so opening announces context
    -- ("Difficulty, list, Easy, 1 of 3"). Position is suppressed: as the
    -- dropdown's only navigable child its "1 of 1" carries no information.
    w._list = mgr:CreateWidget(id .. "_List", "List", {
        Label = function() return w:GetLabel() end,
    })
    w._list.SpeechSettings = { Position = false }
    w._list:SetHiddenPredicate(function() return not w._isOpen end)
    w._list.TrapInput = true
    UIWidget.AddChild(w, w._list)

    w:AddInputBindings({
        {
            Key = Keys.VK_RETURN,
            Activation = true,
            Description = "LOC_CAI_KB_OPEN_DROPDOWN",
            Action = function(self)
                if self._isOpen then return false end
                self:Open()
                return true
            end,
        },
        {
            Key = Keys.VK_SPACE,
            Activation = true,
            Description = "LOC_CAI_KB_OPEN_DROPDOWN",
            Action = function(self)
                if self._isOpen then return false end
                self:Open()
                return true
            end,
        },
    })

    w._list:AddInputBinding({
        Key = Keys.VK_ESCAPE,
        Description = "LOC_CAI_KB_CLOSE_DROPDOWN",
        Action = function(self)
            if not self.Parent._isOpen then return false end
            self.Parent:Close()
            return true
        end,
    })

    -- focus_leave on the dropdown itself fires when focus exits the entire
    -- subtree (descent into _list keeps the dropdown in the path). Close
    -- silently so vanilla teardown is the caller's responsibility on that
    -- path; an explicit Close() from screen code still emits "closed".
    w:On("focus_leave", function(self)
        if self._isOpen then self:Close(true) end
    end)

    CAIWidgetRegistry.ApplyProps(w, props)
    return w
end

---Open the list. Unhides _list (via the hidden predicate flipping), focuses
---the menu item that matches the committed selection, and emits "opened".
function DropdownWidget:Open()
    if self._isOpen then return end
    if #self._options == 0 then return end
    self._isOpen = true
    self:Emit("opened")
    local target = self._list.Children[self._selectedIndex] or self._list.Children[1]
    if target then self.Manager:SetFocus(target) end
end

---Close the list. Re-hides it, returns focus to the dropdown, and emits
---"closed" unless silent. Silent is used by focus_leave so the dropdown
---doesn't yank focus back when the user has already navigated elsewhere.
---@param silent? boolean
function DropdownWidget:Close(silent)
    if not self._isOpen then return end
    self._isOpen = false
    if not silent then
        self.Manager:SetFocus(self)
        self:Emit("closed")
    end
end

---@return boolean
function DropdownWidget:IsOpen() return self._isOpen end

---Open while the manager is preparing focus for a descendant without emitting
---an opened event or moving focus to the committed selection.
function DropdownWidget:OpenForDescendantFocus()
    if #self._options > 0 then self._isOpen = true end
end

--#region Value surface (mirrors ValueWidget without inheriting from it)

---@param fn fun(w:DropdownWidget, value:any)
function DropdownWidget:SetValueSetter(fn) self._valueSetter = fn end

---@param value any
---@param silent? boolean
function DropdownWidget:SetValue(value, silent)
    self._value = value
    if silent then return end
    if self._valueSetter then self._valueSetter(self, value) end
    self:Emit("value_changed", value)
end

---@return any
function DropdownWidget:GetRawValue() return self._value end

--#endregion

---@param options DropdownOption[]
function DropdownWidget:SetOptions(options)
    self._options = options or {}
    if self._selectedIndex > #self._options then
        self._selectedIndex = 0
        self._value = nil
    else
        local opt = self._options[self._selectedIndex]
        self._value = opt and opt.value or nil
    end
    RebuildList(self)
end

---Commit a selection by index (called from MenuItem activate or programmatically).
---Fires value_changed and closes the dropdown so the user lands back on it
---with the new value.
---@param index integer
---@param silent? boolean
function DropdownWidget:Commit(index, silent)
    index = ClampIndex(self, index)
    if index == 0 then return end

    local mgr = self.Manager
    local focusKey = self.FocusKey
    local previousRestoreOverride = mgr and mgr.FocusRestoreKeyOverride or nil

    self._selectedIndex = index
    -- Commit must update live state before closing so the closed control reads
    -- the new value. If the setter synchronously rebuilds this dropdown, make
    -- capture/restore target its stable outer key rather than the focused
    -- option; passive refreshes still restore to option keys normally.
    if mgr and focusKey then mgr.FocusRestoreKeyOverride = focusKey end
    self:SetValue(self._options[index].value, silent)
    if mgr then mgr.FocusRestoreKeyOverride = previousRestoreOverride end

    -- Some screens like hostGame can rebuild/destroy this dropdown during SetValue().
    -- their RestoreFocus is silent, so speak once here, only for this user action.
    if not self.Manager or not self.Children then
        if not silent and mgr then
            local focused = mgr:GetFocusedWidget()

            if focusKey and (not focused or focused.FocusKey ~= focusKey) then
                local replacement = mgr:FindByFocusKey(mgr:GetTop(), focusKey)
                if replacement then
                    mgr:SetFocus(replacement, { announce = false })
                end
            end

            mgr:Refocus()
        end
        return
    end

    if self._isOpen then
        self:Close()
    end
end

---@param index integer
---@param silent? boolean
function DropdownWidget:SetSelectedIndex(index, silent)
    index = ClampIndex(self, index)
    if index == 0 then return end
    self._selectedIndex = index
    self:SetValue(self._options[index].value, silent)
end

---Clear the selection so the dropdown reads as unset (mirrors a vanilla PullDown
---set to index 0). The value getter returns "" while _selectedIndex is 0.
---@param silent? boolean
function DropdownWidget:ClearSelection(silent)
    self._selectedIndex = 0
    self:SetValue(nil, silent)
end

---@return integer
function DropdownWidget:GetSelectedIndex() return self._selectedIndex end

CAIWidgetRegistry.Register("Dropdown", DropdownWidget.Create)
