-- CAIWidget_Dialog.lua
-- ContainerWidget for modal popups. Tab/Shift+Tab and Up/Down cycle the
-- dialog's rows (content rows + the action button row, in that order).
-- Home jumps to the first content control; End jumps to the last action.
-- SetButtons() auto-creates a Transparent horizontal button row appended as
-- the last child; Left/Right and Up/Down inside the row all cycle the buttons
-- until the row edge, where Up/Down bubble to dialog-row navigation.
-- Enter on the dialog fires the designated default action button's activate.

---@class DialogWidget : ContainerWidget
---@field _defaultActionChild? UIWidget
---@field _buttonRow? ContainerWidget
DialogWidget = setmetatable({}, { __index = ContainerWidget })
DialogWidget.__index = DialogWidget

---@param mgr UIScreenManager
---@param id string
---@param props? table
---@return DialogWidget
function DialogWidget.Create(mgr, id, props)
    local w = ContainerWidget.New(DialogWidget)
    w.Id = id
    w.Type = "Dialog"
    w.Role = "Dialog"
    w.Manager = mgr
    w:AddInputBindings({
        { Key = Keys.VK_TAB,  MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_NEXT_CONTROL",     Action = function(self) return self:NavigateNext() end },
        { Key = Keys.VK_TAB,  MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_PREVIOUS_CONTROL", IsShift = true,                                        Action = function(
            self) return self:NavigatePrev() end },
        { Key = Keys.VK_DOWN, MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_NEXT_CONTROL",     Action = function(self) return self:NavigateNext() end },
        { Key = Keys.VK_UP,   MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_PREVIOUS_CONTROL", Action = function(self) return self:NavigatePrev() end },
        { Key = Keys.VK_HOME, MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_FIRST_CONTROL",    Action = function(self) return self:NavigateToFirst() end },
        { Key = Keys.VK_END,  MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_LAST_CONTROL",     Action = function(self) return self:NavigateToLast() end },
        {
            Key = Keys.VK_RETURN,
            Activation = true,
            Description = "LOC_CAI_KB_DEFAULT_ACTION",
            Action = function(self)
                local target = self._defaultActionChild
                if target and not target:IsHidden() and not target:IsDisabled() then
                    target:Emit("activate")
                    return true
                end
                return false
            end,
        },
    })
    CAIWidgetRegistry.ApplyProps(w, props)
    return w
end

---@param child UIWidget|nil
function DialogWidget:SetDefaultActionWidget(child)
    self._defaultActionChild = child
end

---Create (or replace) the action button row and append it as the dialog's
---last child. The row is Transparent so focus speech announces the button
---directly, not the row container.
---@param buttons ButtonWidget[]
---@param defaultIndex? integer 1-based; clamped to row size
---@return ContainerWidget rowWidget
function DialogWidget:SetButtons(buttons, defaultIndex)
    if self._buttonRow then
        self._buttonRow:Destroy()
        self._buttonRow = nil
    end
    local mgr = self.Manager
    local row = mgr:CreateWidget(mgr:GenerateWidgetId("CAIDlgButtons"), "Panel", {
        WrapAround = false,
        Transparent = true,
    })
    row:AddInputBindings({
        { Key = Keys.VK_LEFT,  MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_PREVIOUS_BUTTON", Action = function(self) return self:NavigatePrev() end },
        { Key = Keys.VK_RIGHT, MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_NEXT_BUTTON",     Action = function(self) return self:NavigateNext() end },
        { Key = Keys.VK_UP,    MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_PREVIOUS_BUTTON", Action = function(self) return self:NavigatePrev() end },
        { Key = Keys.VK_DOWN,  MSG = KeyEvents.KeyDown, Description = "LOC_CAI_KB_NEXT_BUTTON",     Action = function(self) return self:NavigateNext() end },
    })
    if buttons then row:AddChildren(buttons) end
    self:AddChild(row)
    self._buttonRow = row

    if buttons and #buttons > 0 then
        local idx = defaultIndex or 1
        if idx < 1 then idx = 1 end
        if idx > #buttons then idx = #buttons end
        self:SetDefaultActionWidget(buttons[idx])
    end
    return row
end

---Returns the action buttons in the button row, or an empty array if none.
---@return UIWidget[]
function DialogWidget:GetActionButtons()
    if not self._buttonRow or not self._buttonRow.Children then return {} end
    local out = {}
    for i, c in ipairs(self._buttonRow.Children) do out[i] = c end
    return out
end

---Returns the dialog's content rows (all children except the button row).
---@return UIWidget[]
function DialogWidget:GetContent()
    local out = {}
    if not self.Children then return out end
    for _, c in ipairs(self.Children) do
        if c ~= self._buttonRow then out[#out + 1] = c end
    end
    return out
end

CAIWidgetRegistry.Register("Dialog", DialogWidget.Create)
