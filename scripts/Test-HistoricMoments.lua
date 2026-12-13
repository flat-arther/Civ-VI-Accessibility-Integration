-- Reproduce a clan-clear Historic Moment through the real screen and widgets.
local H = dofile('scripts/test-support/WidgetHarness.lua')
local mgr = H.CreateManager({ HistoricMoments = true })
local checks, nativeOpens, nativeCloses = 0, 0, 0
local function check(value, label) checks=checks+1; assert(value,label) end
local moments = {{ ID=59, Type=12, GameEra=0, Turn=35, EraScore=3,
    InstanceDescription='The danger on the doorstep has been defeated!' }}
Game = { GetLocalPlayer=function() return 0 end,
    GetHistoryManager=function() return { GetAllMomentsData=function() return moments end } end }
GameInfo = { Eras={[0]={Name='Ancient Era'}},
    Moments={[12]={Name='Barbarian camp destroyed', Description='A hostile barbarian camp was destroyed by a unit.', InterestLevel=2}} }
Controls = { ModalScreenTitle={GetText=function() return 'HISTORY OF THE ENGLISH EMPIRE' end},
    EmptyTimelineMessage={GetText=function() return 'No moments' end} }
Calendar={MakeYearStr=function() return '2640 BC' end}
ContextPtr={SetInputHandler=function() end,SetShowHandler=function() end}
OnShow=function() end
GetPopupPriority=function() return 500 end
DisplayTimeline=function() nativeOpens=nativeOpens+1 end
ShowNewTimelineMoment=function() DisplayTimeline() end
Close=function() nativeCloses=nativeCloses+1 end
Locale.Lookup=function(tag,...)
    local value=...
    if tag=='LOC_CAI_TIMELINE_TURN' then return 'Turn '..value end
    if tag=='LOC_CAI_TIMELINE_ERA_SCORE' then return '+'..value..' Era Score' end
    if tag=='LOC_CAI_TIMELINE_COUNT' then return value..' moments' end
    return tag
end
H.Run('src/UI/inGame/HistoricMoments_CAI.lua')
ShowNewTimelineMoment({momentID=59})
check(nativeOpens==1,'native timeline opening preserved')
check(mgr:GetTop():GetId()=='CAITimeline_Panel','timeline panel pushed')
check(mgr:GetFocusedWidget().FocusKey=='timeline:moment:59','moment ID remains a focus key')
local lines={}
for _, line in ipairs(H.Speech) do
    check(tostring(line)~='59','internal moment ID must never be spoken')
    lines[#lines+1]=tostring(line)
end
local spoken=table.concat(lines,'\n')
check(spoken:find('HISTORY OF THE ENGLISH EMPIRE',1,true),'panel title still announced')
check(spoken:find('A hostile barbarian camp was destroyed',1,true),'actual moment description still announced')
check(spoken:find('+3 Era Score',1,true),'actual score still announced')
check(spoken:find('2640 BC',1,true),'actual date still announced')
Close()
check(nativeCloses==1 and mgr:GetTop()==nil,'native close and accessibility teardown preserved')
H.Speech={}
moments={}
DisplayTimeline()
check(mgr:GetFocusedWidget().FocusKey=='timeline:empty','ordinary empty history still opens')
for _, line in ipairs(H.Speech) do check(tostring(line)~='-1','missing moment ID is not spoken') end
Close()
print('Historic Moments: '..checks..' assertions passed')
