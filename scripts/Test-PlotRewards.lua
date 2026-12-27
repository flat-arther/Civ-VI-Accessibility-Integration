-- Execute the real UI replacement and gameplay bridge with engine-boundary mocks.
local checks = 0
local function check(value, label)
    checks = checks + 1
    assert(value, label)
end
local function event()
    local handlers = {}
    return {
        Add = function(fn) handlers[#handlers + 1] = fn end,
        fire = function(...) for _, fn in ipairs(handlers) do fn(...) end end,
    }
end
local function read(path)
    local file = assert(io.open(path, 'rb'))
    local value = file:read('a'); file:close(); return value
end
local function localized(text, ...)
    local args = { ... }
    return (text:gsub('{(%d+)_[%w_]+}', function(index) return tostring(args[tonumber(index)]) end))
end
local localeRows = {}
for tag, value in read('src/Text/en_US/cai_text_ui.xml'):gmatch('<Row Tag="([^"]+)"[^>]*>%s*<Text>(.-)</Text>%s*</Row>') do
    localeRows[tag] = value
end
local native = {
    LOC_WORLD_GOLD_INCREASE_FLOATER = '[COLOR_FLOAT_GOLD]+{1_Num} [ICON_Gold][ENDCOLOR]',
    LOC_WORLD_FAITH_INCREASE_FLOATER = '+{1_Num} [ICON_Faith]',
    LOC_WORLD_SCIENCE_INCREASE_FLOATER = '[COLOR_FLOAT_SCIENCE]+{1_Num} [ICON_Science][ENDCOLOR]',
    LOC_WORLD_CULTURE_INCREASE_FLOATER = '[COLOR_FLOAT_CULTURE]+{1_Num} [ICON_Culture][ENDCOLOR]',
    LOC_WORLD_PRODUCTION_INCREASE_FLOATER = '[COLOR_FLOAT_PRODUCTION]+{1_Num} [ICON_Production][ENDCOLOR]',
    LOC_WORLD_UNIT_DAMAGE_DECREASE_FLOATER = '[COLOR_GREEN]+{1_Num}[ENDCOLOR]',
    LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER = '[COLOR_LIGHTBLUE]+{1_Num}XP[ENDCOLOR]',
    LOC_WORLD_UNIT_EXPERIENCE_INCREASE_LEVEL_FLOATER = '[COLOR_LIGHTBLUE]+{1_Num}XP[NEWLINE]*PROMOTION AVAILABLE*[ENDCOLOR]',
    LOC_GOODYHUT_MILITARY_GRANT_UPGRADE_DESCRIPTION = '[COLOR_FLOAT_MILITARY]Your unit has been upgraded.[ENDCOLOR]',
    LOC_GOODYHUT_MILITARY_RESOURCES_DESCRIPTION = '[COLOR_FLOAT_MILITARY]+{1_Num} [ICON_{2_Icon}] {3_Resources}[ENDCOLOR]',
    LOC_DIPLOPANEL_UNMET_PLAYER = 'Unmet civilization',
}
native.LOC_GOODYHUT_SMALL_GOLD_DESCRIPTION = native.LOC_WORLD_GOLD_INCREASE_FLOATER
local description = 'LOC_GOODYHUT_SMALL_GOLD_DESCRIPTION'
local units, now, localID, turn, visible, revealed, unitVisible, met, clans
local speech, update, vanillaCount
local bridge
local traces, traceEnabled
local targetOwner, targetVisible, numbered
local function setup()
    units, now, localID, turn = {}, 0, 0, 20
    visible, revealed, unitVisible, met, clans = true, true, true, true, false
    speech, vanillaCount = {}, 0
    traces, traceEnabled = {}, true
    CAILogging = { ShouldLog=function() return traceEnabled end }
    targetOwner, targetVisible, numbered = 2, true, false
    CAI = {}
    function CAI:GetPillageRewards() return self.PillageRewards end
    function CAI:GetUnitNumbers() return {
        Get=function() return numbered and 2 or nil end,
        CountKnownOfType=function() return 2 end,
    } end
    MilitaryFormationTypes = { CORPS_FORMATION=1, ARMY_FORMATION=2 }
    CAIText = { NormalizeFormattedText=function(text) return (text:gsub('%s+', ' ')) end }
    ExposedMembers = { CAI = CAI }
    Automation = { GetTime = function() return now end }
    GetMonotonicTime = function() return Automation.GetTime() end
    Game = { GetLocalPlayer = function() return localID end, GetCurrentGameTurn = function() return turn end }
    GameConfiguration = { GetValue = function(key) assert(key == 'GAMEMODE_BARBARIAN_CLANS'); return clans end }
    PlayerTypes = { NONE = -1 }; RevealedState = { VISIBLE = 2, REVEALED = 1 }
    EventSubTypes = { DAMAGE = 9 }
    Map = { GetPlotIndex = function(x,y) return y * 100 + x end,
        GetPlotByIndex = function(index) return { GetX = function() return index % 100 end,
            GetY = function() return math.floor(index / 100) end,
            GetImprovementOwner=function() return targetOwner end,
            GetOwner=function() return targetOwner end } end }
    PlayersVisibility = setmetatable({}, { __index = function() return {
        IsVisible = function(_,x) return visible and (x~=5 or targetVisible) end, IsRevealed = function() return revealed end,
        IsUnitVisible = function() return unitVisible end } end })
    Players = setmetatable({}, { __index = function(_, id) return {
        GetDiplomacy = function() return { HasMet = function() return met end } end,
        GetUnits = function() return { FindID = function(_, unitID) return units[id .. ':' .. unitID] end } end } end })
    PlayerConfigurations = {}
    for id, name in pairs({[0]='England',[1]='Norway',[2]='France'}) do
        PlayerConfigurations[id] = { GetCivilizationShortDescription=function() return name end,
            GetCivilizationTypeID=function() return id end }
    end
    UnitManager = { GetUnit = function(playerID, unitID) return units[playerID .. ':' .. unitID] end }
    DB = { MakeHash = function(text) return text end }
    GameInfo = {
        GoodyHutSubTypes = function()
            local done = false
            return function() if not done then done = true; return { SubTypeGoodyHut = 'REWARD', Description = description } end end
        end,
        Improvements = { [1] = { ImprovementType = 'IMPROVEMENT_BARBARIAN_CAMP', Name='Outpost' },
            [2] = { ImprovementType='IMPROVEMENT_MINE', Name='Mine' } },
        Buildings = { [3]={Name='Library'} }, Districts = { [4]={Name='Campus'} },
        Civilizations = { [0]={Adjective='LOC_ENGLISH'},[1]={Adjective='LOC_NORWEGIAN'},[2]={Adjective='LOC_FRENCH'} },
        Units = { [1]={Name='Scout',Domain='DOMAIN_LAND'}, [2]={Name='Privateer',Domain='DOMAIN_SEA'},
            [3]={Name='Horseman',Domain='DOMAIN_LAND'} },
        UnitCommands = { UNITCOMMAND_TREAT_WITH_CLAN_RAID = { Hash = 88 } },
    }
    Locale = { Lookup = function(key, ...)
        local adjectives={ LOC_ENGLISH='English',LOC_NORWEGIAN='Norwegian',LOC_FRENCH='French' }
        if adjectives[key] then return adjectives[key] end
        if key == 'LOC_GOODYHUT_SURVIVORS_GRANT_UNIT_DESCRIPTION' then
            local count, unit = ...
            return 'You are granted ' .. count .. ' ' .. unit .. (count == 1 and ' unit.' or ' units.')
        end
        -- The engine returns an empty string when a template lacks an argument.
        if key == 'LOC_GOODYHUT_MILITARY_RESOURCES_DESCRIPTION' and select('#', ...) < 3 then return '' end
        return localized(localeRows[key] or native[key] or key, ...)
    end }
    Events = {}
    for _, name in ipairs({'WorldTextMessage','GoodyHutReward','ImprovementActivated','UnitCommandStarted','UnitEnteredBarbarianCamp','LocalPlayerChanged','TurnBegin'}) do Events[name] = event() end
    GameEvents = { OnPillage = event() }
    LuaEvents = { CAIAppendToMessageBuffer = function(text, category, location)
        speech[#speech + 1] = { text = text, category = category, location = location }
    end }
    ContextPtr = { SetUpdate = function(_, fn) update = fn end }
    LogWarn = function() end; LogMessage = function(line) traces[#traces+1]=line end
    include = function(name)
        if name == 'CAIModSupport' then dofile('src/UI/shared/CAIModSupport.lua') end
        if name == 'inGameHelpers_CAI' then
            local source=read('src/UI/inGame/inGameHelpers_CAI.lua')
            local first=assert(source:find('function GetPlayerOwnershipPrefix',1,true))
            local last=assert(source:find('function FormatOwnedCityDisplayName',first,true))
            assert(load(source:sub(first,last-1),'shared name formatters'))()
        end
        if name == 'WorldViewPlotMessages' then Events.WorldTextMessage.Add(function() vanillaCount = vanillaCount + 1 end) end
    end
    dofile('src/Gameplay/CAIPillageRewards.lua')
    bridge = CAI.PillageRewards
    dofile('src/UI/inGame/WorldViewPlotMessages_CAI.lua')
end
local function unit(owner, id, x, y, name)
    local unitType=name=='Privateer' and 2 or name=='Horseman' and 3 or 1
    local value = { GetX = function() return x end, GetY = function() return y end, GetName = function() return name or 'Scout' end,
        GetOwner=function() return owner end, GetID=function() return id end,
        GetUnitType=function() return unitType end, GetMilitaryFormation=function() return 0 end }
    units[owner .. ':' .. id] = value
    return value
end
local function tick(time) now = time; update(0.1) end
local function text(value, x, y, visibility, audience, messageType)
    Events.WorldTextMessage.fire(messageType or 0, 0, x or 3, y or 4, value or Locale.Lookup('LOC_WORLD_GOLD_INCREASE_FLOATER', 40), visibility or 2, audience or -1)
end
local function goody(owner, id) Events.GoodyHutReward.fire(owner or 0, id or 5, 'TYPE', 'REWARD') end
local function camp(owner, id) Events.ImprovementActivated.fire(3,4,owner or 0,id or 5,1,-1,0,0) end

for _, reverse in ipairs({false,true}) do
    setup(); description = 'LOC_GOODYHUT_SMALL_GOLD_DESCRIPTION'; unit(0,5,3,4)
    if reverse then text(); tick(0.1); goody() else goody(); text() end
    tick(0.5); check(#speech == 0, 'wait for competing actors')
    tick(1.11); check(#speech == 1, 'both stream orders')
    check(speech[1].text == 'English Scout explored a tribal village. ' .. Locale.Lookup('LOC_WORLD_GOLD_INCREASE_FLOATER',40), 'native reward and actor context')
    check(speech[1].location.x == 3 and speech[1].location.y == 4, 'history coordinates')
    check(vanillaCount == 1, 'native display listener retained')
    tick(1.4); check(#speech == 1, 'no repeated speech')
end
setup(); unit(1,5,3,4); goody(1); text(); tick(1.1)
check(speech[1].text:find('Norwegian Scout',1,true), 'foreign unit owner and name')
setup(); unit(1,5,3,4); unitVisible=false; goody(1); text(); tick(1.1)
check(speech[1].text:find('Norway explored',1,true), 'hidden unit uses civilization only')
setup(); unit(1,5,3,4); unitVisible=false; goody(1); text(); unitVisible=true; tick(1.1)
check(not speech[1].text:find('Scout',1,true),'later visibility cannot disclose an unidentified reward actor')
setup(); unit(1,5,3,4); met=false; goody(1); text(); tick(1.1)
check(not speech[1].text:find('Norway',1,true), 'unmet civilization identity hidden')
for _, scenario in ipairs({'hidden','unrevealed','audience','no-local','revealed-foreign'}) do
    setup(); unit(1,5,3,4); goody(1)
    if scenario=='hidden' then visible=false end
    if scenario=='unrevealed' then revealed=false end
    if scenario=='no-local' then localID=-1 end
    if scenario=='revealed-foreign' then visible=false end
    text(nil,nil,nil,(scenario=='unrevealed' or scenario=='revealed-foreign') and 1 or 2,scenario=='audience' and 7 or -1)
    tick(1.1); check(#speech==0,scenario .. ' suppressed')
end
setup(); unit(0,5,3,4); text(); tick(1.1); goody(); tick(2.2)
check(#speech==0,'expired text cannot match a later actor')
setup(); unit(0,5,3,4); unit(1,6,3,4); goody(); text(); tick(0.5); goody(1,6); tick(1.1)
check(#speech==0,'late competing actor prevents attribution')
setup(); unit(0,5,3,4); unit(1,6,8,9); goody(); goody(1,6); text(); text(nil,8,9); tick(1.1)
check(#speech==2,'independent plots match independently')
setup(); unit(0,5,3,4); camp(); text(); text(Locale.Lookup('LOC_WORLD_FAITH_INCREASE_FLOATER',20)); tick(1.1)
check(#speech==2,'multiple rewards from one action')
check(speech[1].text:find('40',1,true) and speech[2].text:find('20',1,true),'reward order preserved')
setup(); unit(0,5,3,4); camp(); text(); Events.LocalPlayerChanged.fire(1,0); tick(1.1)
check(#speech==0,'player switch clears pending messages')
setup(); unit(0,5,3,4); camp(); text(); Events.TurnBegin.fire(); tick(1.1)
check(#speech==0,'turn boundary clears pending messages')
setup(); unit(0,5,3,4); camp(); text('[COLOR_RED]20[ENDCOLOR]',nil,nil,nil,nil,9); text('Unrelated city text'); tick(1.1)
check(#speech==0,'damage and unrelated floating text excluded')
setup(); localID=-1; camp(); text(); tick(1.1)
check(#speech==0,'observer action is ignored safely')
setup(); unit(0,5,3,4); camp(); text(Locale.Lookup('LOC_WORLD_UNIT_DAMAGE_DECREASE_FLOATER',25),nil,nil,nil,nil,9); tick(1.1)
check(speech[1].text:find('25 health restored.',1,true),'numeric healing has reward context')
setup(); unit(0,5,3,4); clans=true; Events.UnitCommandStarted.fire(0,5,88,0,0); text(); tick(1.1)
check(speech[1].text:find('raided a barbarian clan',1,true),'local clan raid')
setup(); unit(0,5,3,4); Events.UnitCommandStarted.fire(0,5,88,0,0); text(); tick(1.1)
check(#speech==0,'clan command ignored without mode')
setup(); unit(0,5,3,4,'Privateer'); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(nil,5,4); tick(0.1); tick(1.1)
check(speech[1].text:find('English Privateer pillaged French Mine',1,true),'coastal target position and owner')
check(bridge.Records[1].sourceX==3 and bridge.Records[1].x==5,'bridge retains source and target')
setup(); unit(0,5,3,4,'Privateer'); GameEvents.OnPillage.fire(0,5,1,-1,-1,405); camp(); text(); tick(0.1); tick(1.1)
check(#speech==1 and speech[1].text:find('cleared a barbarian outpost',1,true),'camp and pillage signals coalesce')
setup(); unit(0,5,3,4); description='LOC_GOODYHUT_MILITARY_GRANT_UPGRADE_DESCRIPTION'; goody(); text(Locale.Lookup(description)); tick(1.1)
check(speech[1].text:find('Your unit has been upgraded.',1,true),'own village wording preserved')
setup(); unit(1,5,3,4); goody(1); text(Locale.Lookup(description)); tick(1.1)
check(speech[1].text:find('The unit was upgraded.',1,true) and not speech[1].text:find('Your unit',1,true),'foreign first-person wording replaced')
for _, amount in ipairs({1,3}) do
    setup(); unit(1,5,3,4); description='LOC_GOODYHUT_SURVIVORS_GRANT_UNIT_DESCRIPTION'; goody(1)
    text(Locale.Lookup(description,amount,'Builder')); tick(1.1)
    check(speech[1].text:find('Units granted: '..amount..' Builder.',1,true),'plural reward retains count and name')
end
for owner, actor in pairs({[0]='English',[1]='Norwegian'}) do
    setup(); unit(owner,5,3,4); description='LOC_GOODYHUT_MILITARY_RESOURCES_DESCRIPTION'; goody(owner)
    local reward=Locale.Lookup(description,20,'RESOURCE_HORSES','Horses')
    text(reward); tick(1.1)
    check(#speech==1 and speech[1].text==actor..' Scout explored a tribal village. '..reward,'strategic resource village reward '..actor)
end
setup(); unit(1,5,3,4); description='LOC_MOD_REWARD'; native[description]='Your secret bonus.'; goody(1); text(Locale.Lookup(description)); tick(1.1)
check(#speech==0,'unknown foreign first-person descriptions withheld')
setup(); unit(0,5,3,4); description='LOC_GOODYHUT_SMALL_GOLD_DESCRIPTION'; goody(); text(); text(); tick(1.1)
check(#speech==2,'identical native messages are not collapsed into one')
setup(); unit(0,5,3,4); goody(); text(); tick(0.1); goody(); tick(1.1)
check(#speech==0,'rapid repeated actions remain ambiguous')
setup(); unit(0,5,3,4); camp(); text(Locale.Lookup('LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER',10)); tick(1.1)
check(#speech==1 and speech[1].text:find('10 experience gained.',1,true),'camp experience has explicit reward wording')
setup(); unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1); tick(1.1)
check(#speech==1,'coastal source position also matches')
setup(); numbered=true; unit(0,5,3,4,'Horseman'); GameEvents.OnPillage.fire(0,5,2,-1,-1,405)
text(Locale.Lookup('LOC_WORLD_GOLD_INCREASE_FLOATER',180)); tick(0.1); tick(1.1)
check(speech[1].text=='English Horseman 2 pillaged French Mine. '..Locale.Lookup('LOC_WORLD_GOLD_INCREASE_FLOATER',180),'numbered shared actor formatter and owned improvement')
setup(); numbered=true; unit(1,5,3,4); goody(1); text(); tick(1.1)
check(speech[1].text:find('Norwegian Scout 2 explored',1,true),'foreign village actor uses shared numbering too')
setup(); numbered=true; unit(0,5,3,4,'Dawn Riders'); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1); tick(1.1)
check(speech[1].text:find('English Dawn Riders pillaged',1,true) and not speech[1].text:find('Riders 2',1,true),'shared formatter preserves custom-name numbering rules')
for _, kind in ipairs({'building','district'}) do
    setup(); unit(0,5,3,4,'Horseman')
    GameEvents.OnPillage.fire(0,5,-1,kind=='building' and 3 or -1,4,405); text(); tick(0.1); tick(1.1)
    local target=kind=='building' and 'Library' or 'Campus'
    check(speech[1].text:find('pillaged French '..target,1,true),'exact '..kind..' target, building before district')
end
setup(); targetOwner=-1; unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1); tick(1.1)
check(speech[1].text:find('pillaged Mine.',1,true),'unowned improvement has no invented owner')
setup(); targetOwner=0; unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1); tick(1.1)
check(speech[1].text:find('pillaged English Mine.',1,true),'local target uses same adjective format')
setup(); unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); targetOwner=0; text(); tick(0.1); tick(1.1)
check(speech[1].text:find('pillaged French Mine.',1,true),'event owner survives later ownership changes')
setup(); met=false; unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1); tick(1.1)
check(speech[1].text:find('Unmet civilization Mine',1,true) and not speech[1].text:find('French',1,true),'unmet target owner stays unnamed')
for _, scenario in ipairs({'hidden','later-visible','later-hidden'}) do
    setup(); unit(0,5,3,4)
    targetVisible=scenario=='later-hidden'
    GameEvents.OnPillage.fire(0,5,2,-1,-1,405); text(); tick(0.1)
    if scenario=='later-visible' then targetVisible=true end
    if scenario=='later-hidden' then targetVisible=false end
    tick(1.1)
    check(#speech==1 and not speech[1].text:find('Mine',1,true),'target visibility fallback '..scenario)
end
setup(); unit(0,5,3,4); GameEvents.OnPillage.fire(0,5,900,-1,-1,405); text(); tick(0.1); tick(1.1)
check(speech[1].text:find('English Scout pillaged.',1,true),'unrecognized target keeps generic action without guessing')
setup(); unit(0,5,3,4); camp(); text()
for i=1,65 do Events.ImprovementActivated.fire(3,4,0,100+i,1,-1,0,0) end
tick(1.1); check(#speech==0,'action overflow withholds attribution')
-- The matcher follows localization, including a different argument order.
setup(); unit(1,5,3,4); description='LOC_GOODYHUT_SURVIVORS_GRANT_UNIT_DESCRIPTION'
local priorLookup=Locale.Lookup
Locale.Lookup=function(key,...)
    if key==description then local n,u=...; return u .. ' : ' .. n .. ' obtenus.' end
    return priorLookup(key,...)
end
goody(1); text(Locale.Lookup(description,3,'Bâtisseur')); tick(1.1)
check(speech[1].text:find('Units granted: 3 Bâtisseur.',1,true),'localized placeholder reordering')
setup(); unit(0,5,3,4); description='LOC_GOODYHUT_SMALL_GOLD_DESCRIPTION'; goody(); text(); units['0:5']=nil; tick(1.1)
check(speech[1].text:find('England explored',1,true),'removed unit uses owner fallback')
setup(); unit(0,5,3,4); goody(); text(); visible=false; tick(1.1)
check(#speech==0,'visibility rechecked before speech')
setup(); unit(0,5,3,4); camp(); text()
for i=1,65 do GameEvents.OnPillage.fire(0,5,2,-1,-1,403) end
tick(0.1); tick(1.1); check(#speech==0,'bridge overflow discards pending attribution')
setup(); clans=true; numbered=true; unit(0,5,3,4); camp()
text(Locale.Lookup('LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER',59)); tick(1.1)
check(#speech==0,'clan dispersal has no XP matching path')
setup(); unit(0,5,3,4); camp()
text(Locale.Lookup('LOC_WORLD_UNIT_EXPERIENCE_INCREASE_LEVEL_FLOATER',59)); tick(1.1)
check(speech[1].text:find('59 experience gained. Promotion available.',1,true),'promotion information retained')
local nativeXP=native.LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER
native.LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER='{1_Num}'
setup(); unit(0,5,3,4); camp(); text('59'); tick(1.1)
check(speech[1].text=='English Scout cleared a barbarian outpost. 59 experience gained.','ordinary camp amount-only native XP template still receives reward context')
setup(); clans=true; unit(0,5,3,4); camp(); text('59'); tick(1.1)
check(#speech==0,'clan dispersal ignores amount-only XP templates too')
setup(); clans=true; unit(0,5,3,4); camp(); text('unrelated'); tick(1.1)
check(#speech==0,'amount-only native template cannot match arbitrary text')
native.LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER=nativeXP
setup(); clans=true; unit(0,5,3,4); camp(); GameEvents.OnPillage.fire(0,5,1,-1,-1,405)
text(Locale.Lookup('LOC_WORLD_UNIT_EXPERIENCE_INCREASE_FLOATER',59))
text(Locale.Lookup('LOC_WORLD_FAITH_INCREASE_FLOATER',20)); tick(0.1); tick(1.1)
check(#speech==1 and speech[1].text:find('dispersed a barbarian clan outpost',1,true)
    and speech[1].text:find('[ICON_Faith]',1,true),'coalesced coastal clan dispersal keeps faith bonuses and excludes XP')
setup(); unit(0,5,3,4); camp(); text('59'); tick(1.1)
check(#speech==0,'bare reported number is not guessed to be XP, healing or gold')
check(table.concat(traces,'\n'):find('RewardTrace match: 3; 4; 59; 0',1,true),'trace retains unsupported number and match count')
setup(); unit(0,5,3,4); camp(); text(); tick(1.1)
check(table.concat(traces,'\n'):find('English Scout cleared a barbarian outpost.',1,true),'trace retains complete contextual announcement')
check(traces[1]:find('ACTOR cleared a barbarian outpost. REWARD',1,true),'startup trace verifies native localization result')
setup(); traceEnabled=false; local traceCount=#traces; unit(0,5,3,4); camp(); text(); tick(1.1)
check(#traces==traceCount and #speech==1,'disabled diagnostics preserve announcements without logging')
setup(); Events.UnitEnteredBarbarianCamp.fire(0,5); text(); tick(1.1)
check(#speech==0 and table.concat(traces,'\n'):find('RewardTrace camp-entry: 0; 5',1,true),'unverified camp-entry coverage is logged without inferring a clear')
-- Exercise the actual history ingress: a number can arrive from other producers.
setup()
local worldInput=read('src/UI/inGame/WorldInput_CAI.lua')
local ingressFirst=assert(worldInput:find('local function OnCAIAppendToMessageBuffer(',1,true))
local ingressLast=assert(worldInput:find('local function OnCAITutorialWorldAnchorChanged',ingressFirst,true))
local ingress=assert(load(worldInput:sub(ingressFirst,ingressLast-1)..'\nreturn OnCAIAppendToMessageBuffer'))()
local appended
MessageBuffer={GetActive=function() return {Append=function(_,value) appended=value end} end}
MESSAGE_BUFFER_SPEECH_SETTINGS={}
Speak=function() end
ProcessText=function(value) return (value:gsub('%[[^%]]+%]','')) end
ingress('[COLOR_LIGHTBLUE]59[ENDCOLOR]','gossip')
check(appended=='[COLOR_LIGHTBLUE]59[ENDCOLOR]','history ingress preserves the producer text')
check(table.concat(traces,'\n'):find('MessageBufferTrace numeric: category=gossip;',1,true),'numeric history trace identifies the producer category')
local priorCount=#traces
ingress('English Scout dispersed a barbarian clan outpost. 59 experience gained.','notification')
check(#traces==priorCount,'full contextual history entries do not create numeric diagnostics')
for _, locale in ipairs({'en_US','fr_FR','es_ES','pt_BR','pl_PL','zh_Hans_CN'}) do
    local source=read('src/Text/'..locale..'/cai_text_ui.xml')
    local n=0
    for value in source:gmatch('<Row Tag="LOC_CAI_REWARD_[^"]+"[^>]*><Text>(.-)</Text></Row>') do
        n=n+1; check(not value:find('?',1,true),'translation encoding '..locale)
    end
    check(n==14,'complete reward translations '..locale)
end
print('Plot rewards: '..checks..' assertions passed')
