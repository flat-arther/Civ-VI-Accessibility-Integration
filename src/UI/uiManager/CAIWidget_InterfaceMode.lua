-- CAIWidget_InterfaceMode.lua
-- Container representing a specific vanilla interface mode. Swaps input
-- context to World on focus enter (so vanilla mode input routes correctly)
-- and back to Shell on focus leave.

---@class InterfaceModeWidget : ContainerWidget
---@field PendingConfirmation? DialogWidget
InterfaceModeWidget = setmetatable({}, { __index = ContainerWidget })
InterfaceModeWidget.__index = InterfaceModeWidget

-- Native controls have closed. Keep only their inert dialog above the mode
-- until WorldInput processes the corresponding interface change.
function InterfaceModeWidget:HoldConfirmation(dialog)
    if not dialog or not self.Manager or self.Manager:GetTop() ~= dialog then return false end
    dialog:ClearChildren()
    dialog:SetDefaultActionWidget(nil)
    dialog.TrapInput = true
    self.PendingConfirmation = dialog
    return true
end

---@param mgr UIScreenManager
---@param id string
---@param props? table
---@return InterfaceModeWidget
function InterfaceModeWidget.Create(mgr, id, props)
    local w = ContainerWidget.New(InterfaceModeWidget)
    w.Id = id
    w.Type = "InterfaceMode"
    w.Role = "InterfaceMode"
    w.SpeechSettings = { Role = false }
    w.Manager = mgr

    w:On("focus_enter", function() mgr:SetInputContext(InputContext.World) end)
    w:On("focus_leave", function() mgr:SetInputContext(InputContext.Shell) end)

    CAIWidgetRegistry.ApplyProps(w, props)
    return w
end

CAIWidgetRegistry.Register("InterfaceMode", InterfaceModeWidget.Create)
