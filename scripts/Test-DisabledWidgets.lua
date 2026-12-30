local H = dofile('scripts/test-support/WidgetHarness.lua')
local mgr = H.CreateManager()
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end
-- Diplomacy keeps unavailable submenus readable in the actions list.
do
    local list = mgr:CreateWidget('actions', 'List', {})
    local first = mgr:CreateWidget('first', 'Button', {})
    local disabled = true
    local sub = mgr:CreateWidget('casus', 'SubMenu', {
        DisabledPredicate = function() return disabled end,
    })
    local war = mgr:CreateWidget('war', 'Button', {})
    local last = mgr:CreateWidget('last', 'Button', {})
    sub:AddChild(war)
    list:AddChild(first)
    list:AddChild(sub)
    list:AddChild(last)
    mgr:Push(list, 100)
    local function down(key)
        mgr:HandleInput(H.Key(key, { Message = KeyEvents.KeyDown }))
    end
    for _, key in ipairs({Keys.VK_UP, Keys.VK_DOWN, Keys.VK_HOME, Keys.VK_END, Keys.VK_PRIOR, Keys.VK_NEXT}) do
        mgr:SetFocus(first)
        down(Keys.VK_DOWN)
        check(mgr:GetFocusedWidget() == sub, 'disabled submenu remains reachable')
        down(key)
        local backward = key == Keys.VK_UP or key == Keys.VK_HOME or key == Keys.VK_PRIOR
        check(mgr:GetFocusedWidget() == (backward and first or last), key .. ' leaves disabled submenu')
    end
    mgr:SetFocus(sub)
    down(Keys.VK_RIGHT)
    down(Keys.VK_RETURN)
    mgr:HandleInput(H.Key(Keys.VK_RETURN))
    check(not sub.IsExpanded and mgr:GetFocusedWidget() == sub, 'disabled submenu blocks entry')
    disabled = false
    down(Keys.VK_RIGHT)
    check(mgr:GetFocusedWidget() == war, 'enabled submenu opens')
    down(Keys.VK_LEFT)
    check(mgr:GetFocusedWidget() == sub, 'Left returns to submenu')
    mgr:RemoveFromStack(list.Id)
end

local disabled = true
local function unavailable() return disabled end
local function press(key, options)
    options = options or {}
    options.Message = KeyEvents.KeyDown
    mgr:HandleInput(H.Key(key, options))
    options.Message = KeyEvents.KeyUp
    mgr:HandleInput(H.Key(key, options))
end

local list = mgr:CreateWidget('controls', 'List', { DisabledPredicate = unavailable })
local function add(kind)
    local w = mgr:CreateWidget('test_' .. kind, kind, { DisabledPredicate = unavailable })
    list:AddChild(w)
    return w
end
local button = add('Button')
local slider = add('Slider')
local edit = add('EditBox')
local dropdown = add('Dropdown')
local checkbox = add('Checkbox')
local activated, inspected = 0, 0
local function activate() activated = activated + 1; return true end
button:On('activate', activate)
button:AddInputBinding({ Key = Keys.VK_RETURN, IsShift = true, Action = function()
    inspected = inspected + 1
    return true
end })
button:AddInputBinding({ Key = Keys.Q, Activation = true, Action = activate })
list:AddInputBinding({ Key = Keys.Q, Action = activate })
mgr:Push(list, 100)
press(Keys.VK_RETURN, { Shift = true })
check(inspected == 1, 'disabled button allows modified Enter for details')
press(Keys.VK_RETURN)
press(Keys.VK_SPACE)
press(Keys.Q)
button:Emit('activate')
check(activated == 0, 'disabled actions are consumed without parent fallback')
press(Keys.VK_DOWN)
check(mgr:GetFocusedWidget() == slider, 'disabled list still navigates')
slider:SetValue(50, true)
press(Keys.VK_RIGHT)
press(Keys.VK_END)
check(slider:GetRawValue() == 50 and mgr:GetFocusedWidget() == checkbox, 'disabled slider yields End to list')
local before = checkbox:GetRawValue()
press(Keys.VK_SPACE)
check(checkbox:GetRawValue() == before, 'disabled checkbox cannot toggle')
press(Keys.VK_UP)
press(Keys.VK_RETURN)
check(mgr:GetFocusedWidget() == dropdown and not dropdown:IsOpen(), 'disabled dropdown stays closed')
press(Keys.VK_UP)
edit:SetText('abc', true)
edit:BeginEdit(true)
edit:On('value_changed', activate)
press(Keys.VK_LEFT)
check(edit._cursor == 2, 'disabled active field allows cursor motion')
press(Keys.VK_BACK)
press(Keys.VK_DELETE)
press(Keys.V, { Control = true })
edit:OnCharInput('x')
press(Keys.VK_RETURN)
check(edit._buffer == 'abc' and activated == 0, 'disabled field blocks edits and commit')
press(Keys.VK_HOME)
check(mgr:GetFocusedWidget() == button, 'disabled field yields Home to list')
disabled = false
press(Keys.VK_RETURN)
press(Keys.Q)
check(activated == 2, 'live re-enable restores both activation paths')
mgr:RemoveFromStack(list.Id)

disabled = true
local grid = mgr:CreateWidget('grid', 'DataTable', {})
grid:SetColumns({
    { key = 'action', header = 'Action', getCell = tostring, isDisabled = unavailable, onActivate = activate },
    { key = 'name', header = 'Name', getCell = tostring },
})
grid:SetRowsProvider(function() return { 'one' } end)
grid:SetRowKeyGetter(tostring)
grid:SetRowLabelGetter(tostring)
grid:On('row_activate', activate)
grid:Rebuild()
mgr:Push(grid, 100)
local row = grid.Children[2]
mgr:SetFocus(row.Children[1])
press(Keys.VK_RETURN)
check(activated == 2, 'disabled cell cannot fall through to row activation')
press(Keys.VK_RIGHT)
check(mgr:GetFocusedWidget() == row.Children[2], 'disabled cell permits column navigation')
press(Keys.VK_RETURN)
check(activated == 3, 'enabled sibling still activates the row')
mgr:RemoveFromStack(grid.Id)

print('Disabled widgets: ' .. checks .. ' assertions passed')
