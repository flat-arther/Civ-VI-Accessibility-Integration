local H = dofile("scripts/test-support/WidgetHarness.lua")

for _, xp2 in ipairs({ false, true }) do
    local mgr = H.CreateManager({ CAIGameState = true, WorldCrisisPopup = true })
    Game = { GetLocalPlayer = function() return 0 end }
    CAIGameState = { GetKnownPlayerName = function(id) return "Player " .. id end }
    local show, hide, input, clicked, data
    ContextPtr = {
        SetShowHandler = function(_, fn) show = fn end,
        SetHideHandler = function(_, fn) hide = fn end,
        SetInputHandler = function(_, fn) input = fn end,
        IsHidden = function() return false end,
    }
    Controls = {}
    for _, name in ipairs({ "JoinButton", "RejectButton", "OKButton" }) do
        Controls[name] = { DoLeftClick = function()
            assert(not clicked)
            clicked = name
            Close()
        end }
    end
    Close = function() hide(true) end
    OnInputHandler = function() return true end
    local shows, fetches = 0, 0
    OnShow, ShowEmergency, FetchData = nil, nil, nil
    local receive
    if xp2 then
        OnShow = function() shows = shows + 1 end
        ShowEmergency = function(value) assert(value == data) end
        receive = function() ShowEmergency(data) end
    else
        FetchData = function(kind)
            assert(kind == 42)
            fetches = fetches + 1
            return data
        end
        -- The game registers this callback before CAI installs its hooks.
        receive = function()
            local result = FetchData(42)
            assert(result == data)
            if result then show() end
        end
    end
    H.Run("src/UI/inGame/WorldCrisisPopup_CAI.lua")
    if not xp2 then receive(); assert(not mgr:GetTop()) end
    for i, expected in ipairs({ "JoinButton", "RejectButton", "OKButton" }) do
        clicked = nil
        data = {
            titleString = "Emergency " .. i, inputRequired = i < 3,
            participantPlayers = { 1 }, crisisTargetTitle = "Target",
            crisisDetails = { { align = "left", string = "Goal" } },
            rewardsDetails = { { align = "solo", string = "Reward" } },
        }
        receive()
        if xp2 then show() end -- delayed queue
        local dialog = assert(mgr:GetTop())
        assert(dialog:GetLabel() == data.titleString)
        assert(dialog:GetContent()[3]:GetLabel() == "Goal")
        assert(dialog:GetContent()[4]:GetLabel() == "Reward")
        local buttons = dialog:GetActionButtons()
        assert(#buttons == (i < 3 and 2 or 1))
        if i == 2 then input(H.Key(Keys.VK_END, { Message = KeyEvents.KeyDown })) end
        input(H.Key(Keys.VK_RETURN, { Message = KeyEvents.KeyDown }))
        assert(input(H.Key(Keys.VK_RETURN)))
        assert(clicked == expected and not mgr:GetTop())
        show()
        assert(not mgr:GetTop(), "closed popup retained stale data")
    end
    assert(xp2 and shows == 6 or not xp2 and fetches == 4)
end
print("World Crisis popup passed for both expansions")
