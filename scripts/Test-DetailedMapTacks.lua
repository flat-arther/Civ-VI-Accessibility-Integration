-- Loads the Detailed Map Tacks override as DMT's own yield calculator does: in a
-- context without caiUtils, where no CAI global exists.
local checks = 0
local function check(value, message) checks = checks + 1; assert(value, message) end
local f = assert(io.open("src/UI/inGame/dmt_mappinsubjectmanager.lua", "rb"))
local source = f:read("a"); f:close()
-- The game's Lua accepts type annotations; plain Lua does not.
source = source:gsub("([%a_][%w_]*):(%a+)(%s*[,)=])", function(name, kind, rest)
    local known = kind == "string" or kind == "number" or kind == "table" or kind == "boolean"
    return known and name .. rest or nil
end)

local function load_in(exposed, active)
    local env = setmetatable({
        ExposedMembers = exposed,
        CAIModSupport = { IsDetailedMapTacksActive = function() return active end },
        include = function() end,
    }, { __index = function(_, key)
        assert(key ~= "CAI", "the file relies on a CAI global")
        return _ENV[key]
    end })
    assert(load(source, "@dmt_mappinsubjectmanager.lua", "t", env))()
    return env
end

local shared = { existing = true }
local cai = { Info = shared }
local env = load_in({ CAI = cai }, true)
check(cai.Info == shared and shared.existing, "shared info keeps its identity and content")
check(type(shared.GetMapPinSubject) == "function", "lookup is published")
env.LoadMapPinSubjectTable = function(player, key)
    return { ["3_4"] = { YieldToolTip = player .. " " .. key } }
end
local ok, subject = pcall(shared.GetMapPinSubject, 2, 3, 4)
check(ok and subject and subject.YieldToolTip:find("^2 "), "lookup reads the subject of its owner: " .. tostring(subject))

local empty = {}
load_in({ CAI = empty }, true)
check(type(empty.Info.GetMapPinSubject) == "function", "info is created when nobody has yet")
check(load_in({}, true).GetMapPinSubject ~= nil, "DMT still loads without the native table")
local off = {}
load_in({ CAI = off }, false)
check(off.Info == nil, "nothing is published without Detailed Map Tacks")
-- Exercise the production mode, input registration and isolated calculator bridge.
local H = dofile("scripts/test-support/WidgetHarness.lua")
local mgr = H.CreateManager({ MapPinListPanel=true, inGameHelpers_CAI=true,
    CAIMapTackMove=true, hexCoordUtils_CAI=true, CAIModSupport=true })
local x, player, broadcasts, writes = 1, 0, 0, 0
local function plot(px)
    return { GetX=function() return px end, GetY=function() return 0 end, GetIndex=function() return px end }
end
Map = { GetPlot=plot }
CAI.Cursor = { GetCoords=function() return x, 0 end, GetPlotId=function() return x end }
CAI.Info = { IsPlotVisible=function(id) return id ~= 9 end }
Game = { GetLocalPlayer=function() return player end }
GameConfiguration = { IsWorldBuilderEditor=function() return false end }
UI = { GetInterfaceMode=function() return 1 end, PlaySound=function() end }
InterfaceModeTypes = { SELECTION=1 }
ContextPtr = { SetInputHandler=function() end, SetShutdown=function() end }
CAIModSupport = { IsDetailedMapTacksActive=function() return true end }
Network = { BroadcastPlayerInfo=function() broadcasts=broadcasts+1 end }
LuaEvents.CAICursorMoveTo.Add(function(id) x=id end)
local function pin(id, px, name)
    return { id=id, x=px, name=name, icon="icon"..id, visibility=id,
        GetID=function(self) return self.id end, GetHexX=function(self) return self.x end,
        GetHexY=function() return 0 end, GetName=function(self) return self.name end,
        GetIconName=function(self) return self.icon end, GetVisibility=function(self) return self.visibility end,
        SetName=function(self,v) self.name=v end, SetIconName=function(self,v) self.icon=v end,
        SetVisibility=function(self,v) self.visibility=v end }
end
local pins = {pin(1,1,"Campus"), pin(2,2,"Hub"), pin(3,3,"Neighbor")}
local values = { CAI_MAP_PIN_BOOKMARK_SLOT_1=1, CAI_MAP_PIN_BOOKMARK_SLOT_2=2 }
PlayerConfigurations = { [0]={
    GetMapPins=function() return pins end, GetMapPinID=function(_,id) return pins[id] end,
    GetMapPin=function(_,px)
        for _,p in pairs(pins) do if p.x==px then return p end end
        pins[4]=pin(4,px,"new")
        return pins[4]
    end,
    DeleteMapPin=function(_,id) pins[id]=nil end,
    GetValue=function(_,key) if values[key] then return values[key] end end,
    SetValue=function(_,key,v) writes=writes+1; values[key]=v end,
} }
local calc = load_in(ExposedMembers, true)
calc.CreateMapPinSubject=function(p) return {Key=p.name,Type="DISTRICT"} end
calc.serialize=function(t) return t end
local fail = false
calc.UpdatePinYields=function(owner,items)
    if fail then error("calculator unavailable") end
    for _,item in ipairs(items) do
        local adjacent = calc.GetMapPinSubject(owner, item.X==1 and 2 or 1, 0)
        item.YieldToolTip = adjacent and adjacent.Key or "empty"
        calc.UpdateMapPinSubject(owner,item.X,item.Y,item)
    end
    calc.BroadcastMapPinSubjects()
end
Events.LoadGameViewStateDone()
BuildMapTacLabel=function(p) return p.name end
H.Run("src/UI/inGame/inGameHelpers_CAI.lua",function(body)
    return body:sub(assert(body:find("function BuildMapTacLabelWithDMT",1,true)),
        assert(body:find("function GetVisibleMapTacsAtPlot",1,true))-1)
end)
calc.deserialize=function(t) return t end
H.Run("src/UI/inGame/CAIMapTackMove.lua")
H.Run("src/UI/inGame/MapPinListPanel_CAI.lua")
local world=mgr:CreateWidget("world","GameView",{Label="World"})
mgr:Push(world)
local function start()
    Events.InputActionStarted("CAIMoveMapTac")
    check(mgr:GetTop().Type=="InterfaceMode","Shift+M opens mode")
    return mgr:GetTop()
end
local function hover(px)
    x=px
    return mgr:GetTop().PreviewMapTack(plot(px))
end
-- Run the production map-tack speech and primary action in isolation.
local function fragment(file, first, after)
    local handle=assert(io.open("src/UI/inGame/"..file.."_CAI.lua","rb"))
    local body=handle:read("a")
    handle:close()
    local a=assert(body:find(first,1,true))
    return body:sub(a,assert(body:find(after,a,true))-1)
end
local readTacks=assert(load("return {"..fragment("PlotToolTip","mapTac = function","end,").."end}"))().mapTac
local primary=assert(load("return function(mgr,CAICursor) return {"..
    fragment("WorldInput","[ACTION_INTERFACE_PRIMARY] = {","[ACTION_INTERFACE_SECONDARY] = {")..
    "} end",nil,"t",setmetatable({ACTION_INTERFACE_PRIMARY=1},{__index=_G})))()(mgr,CAI.Cursor)[1].Action
local allowed=false
IsCAITutorialPlotSelectionAllowed=function() return allowed end
GetVisibleMapTacsAtPlot=function()
    return {{PlayerID=0, Label="old"}, {PlayerID=1, LabelWithOwner="shared"}}
end
Locale.Lookup=function(tag,value)
    if tag=="LOC_CAI_PLOT_MAP_TACS" then return "Map tacks: "..value end
    return tag
end
check(readTacks({IsVisible=true},plot(x))=="Map tacks: old[NEWLINE]shared","normal map keeps header")
local mode=start()
check(mode:GetLabel()=="LOC_CAI_MOVE_MAP_TAC_MODE","mode title has no tack details")
x=4
check(readTacks({IsVisible=true},plot(x))=="Campus[NEWLINE]empty[NEWLINE]shared","preview replaces only local speech")
check(readTacks({IsVisible=false},plot(x))==nil,"no hidden plot speech")
check(primary() and not pins[4] and broadcasts==0,"tutorial restriction prevents commit")
allowed=true
check(hover(2)=="LOC_CAI_MAP_TAC_SWAP[NEWLINE]Campus[NEWLINE]Hub[NEWLINE]Hub[NEWLINE]Campus",
    "both endpoints are swapped before either yield calculation")
check(hover(4)=="Campus[NEWLINE]empty","moving away removes source and forgets swap")
check(not pins[4] and pins[2].name=="Hub" and broadcasts==0 and writes==0,"preview has no persistent effects")
check(mgr:HandleInput(H.Key(Keys.VK_ESCAPE)) and mgr:GetTop()==world and x==1,"Escape restores cursor")
mode=start()
hover(2)
pins[2].name="Market"
pins[1].visibility=7
check(primary(),"primary action consumes Enter")
check(pins[2].name=="Campus" and pins[1].name=="Market" and pins[1].icon=="icon2" and pins[2].visibility==7,"swap live properties")
check(values.CAI_MAP_PIN_BOOKMARK_SLOT_1==2 and values.CAI_MAP_PIN_BOOKMARK_SLOT_2==1,"swap bookmarks")
check(broadcasts==1 and values.DMT_MapPinSubjects["3_0"].YieldToolTip=="Market","refresh plan once")
mode=start()
hover(4)
fail=true
mode.CommitMapTack()
check(not pins[4] and pins[2].name=="Campus" and broadcasts==1,"failed calculation rolls back allocation")
fail=false
check(calc.GetMapPinSubject(0,2,0).Key=="Campus","failed calculation restores live lookup")
hover(9)
mode.CommitMapTack()
check(not pins[4] and broadcasts==1,"unrevealed target rejected")
pins[4]=pin(4,4,"Temporary")
hover(4)
pins[4]=nil
mode.CommitMapTack()
check(not pins[2] and pins[4].name=="Campus" and values.CAI_MAP_PIN_BOOKMARK_SLOT_1==4,"move with bookmark")
check(broadcasts==2 and not values.DMT_MapPinSubjects["2_0"] and values.DMT_MapPinSubjects["4_0"].Id==4,"published destination ID")
mode=start()
hover(5)
pins[5]=pin(5,5,"New")
mode.CommitMapTack()
check(pins[4].name=="New" and pins[5].name=="Campus","new destination tack swaps on Enter")
mode=start()
hover(3)
Events.LocalPlayerChanged()
check(mgr:GetTop()==world and broadcasts==3,"player change cancels")
print("Detailed Map Tacks checks passed: " .. checks)
