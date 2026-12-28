local name,V = ...
local R,P,U = V.Registry,V.Providers,V.UI
local frame = CreateFrame("Frame")
local activeEvents = {"UPDATE_BATTLEFIELD_SCORE","PLAYER_JOINED_PVP_MATCH","PVP_MATCH_ACTIVE","PVP_MATCH_COMPLETE",
    "NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED",
    "UPDATE_MOUSEOVER_UNIT","UNIT_TARGET","GROUP_ROSTER_UPDATE","UNIT_HEALTH","UNIT_MAXHEALTH",
    "UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_AURA","UNIT_FLAGS","UNIT_NAME_UPDATE",
    "PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_REGEN_DISABLED","BATTLEGROUND_OBJECTIVES_UPDATE","BATTLEGROUND_POINTS_UPDATE",
    "UPDATE_UI_WIDGET","UPDATE_ALL_UI_WIDGETS"}
local tick,ticker,scorePending,layoutPending
local nextScore,nextPoll,objectivePending
local function register(event)
    local ok = pcall(frame.RegisterEvent,frame,event)
    if not ok then V.note("event unavailable: "..event) end
end
local function updateScore()
    scorePending,objectivePending=false,false
    V.Match:update(true)
    local fresh,changed,header=P:scoreboard()
    if changed then
        P:resetUnits()
        P:markAll()
    end
    layoutPending=layoutPending or changed or header or fresh~=V.scoreFresh
    V.scoreFresh=fresh
end
local function request()
    if type(RequestBattlefieldScoreData)=="function" then V.call(RequestBattlefieldScoreData) end
end
local function enter()
    if V.active then return end
    V.active=true
    V.preview=false
    R:reset()
    U.offset=0
    for _,e in ipairs(activeEvents) do register(e) end
    V.Match:begin()
    P:seedPlates()
    updateScore()
    request()
    nextScore,nextPoll=GetTime()+5,GetTime()+.25
    ticker=C_Timer.NewTicker(.1,tick)
end
local function leave()
    if not V.active then return end
    V.active=false
    V.Match:leave()
    objectivePending=false
    ticker:Cancel()
    ticker=nil
    V.scoreFresh=false
    for _,e in ipairs(activeEvents) do frame:UnregisterEvent(e) end
    P.plates={}
    P:resetUnits()
    scorePending,layoutPending=false,false
    R:reset()
    U.offset=0
    U:render()
end
local function context()
    local _,kind=IsInInstance()
    if V.db.enabled and V.plain(kind,"string")=="pvp" then enter() else leave() end
    if V.active then
        P:markAll()
        P:flush(true)
        layoutPending=false
    else U:render() end
end
tick=function()
    if not V.active then return end
    local now=GetTime()
    if now>=nextScore then
        nextScore=now+5
        request()
        P:seedPlates()
        P:markAll()
        scorePending=true
    end
    if scorePending then updateScore()
    elseif objectivePending then
        objectivePending=false
        V.Match:update(false)
    end
    if now>=nextPoll then
        nextPoll=now+.25
        P:checkMouseover()
        P:pollRange()
    end
    P:flush(layoutPending)
    layoutPending=false
end
frame:SetScript("OnEvent",function(_,event,arg,second)
    if event=="ADDON_LOADED" then
        if arg~=name then return end
        frame:UnregisterEvent(event)
        V.initDB()
        V.Match:init()
        U:create()
        V.Settings:create()
        register("PLAYER_ENTERING_WORLD")
        register("PLAYER_LEAVING_WORLD")
        register("PLAYER_REGEN_ENABLED")
        register("EDIT_MODE_LAYOUTS_UPDATED")
        context()
        return
    end
    if V.db and V.db.diagnostics then V.note("event: "..event) end
    if event=="PLAYER_ENTERING_WORLD" then leave();context()
    elseif event=="PLAYER_LEAVING_WORLD" then leave()
    elseif event=="EDIT_MODE_LAYOUTS_UPDATED" then
        if V.db.raidSize and not InCombatLockdown() then U:render() end
    elseif event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
        local token=V.plain(arg,"string")
        if token and token:match("^nameplate%d+$") then
            P.plates[token]=event=="NAME_PLATE_UNIT_ADDED" and true or nil
            P:mark(token)
        end
    elseif event=="PLAYER_REGEN_ENABLED" then
        if V.active then P:markAll();scorePending,layoutPending=true,true else U:render() end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_DEAD" or event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
        P:markAll()
    elseif event=="GROUP_ROSTER_UPDATE" then P:markGroup()
    elseif event=="PLAYER_TARGET_CHANGED" then P:mark("target")
    elseif event=="PLAYER_FOCUS_CHANGED" then P:mark("focus")
    elseif event=="UPDATE_MOUSEOVER_UNIT" then P:mark("mouseover")
    elseif event=="BATTLEGROUND_OBJECTIVES_UPDATE" or event=="BATTLEGROUND_POINTS_UPDATE"
        or event=="UPDATE_UI_WIDGET" or event=="UPDATE_ALL_UI_WIDGETS" then
        if V.db.objectives then objectivePending=true end
    elseif event=="PVP_MATCH_COMPLETE" then
        V.Match:complete(arg,second)
        scorePending=true
    elseif event=="UPDATE_BATTLEFIELD_SCORE" or event=="PLAYER_JOINED_PVP_MATCH" or event=="PVP_MATCH_ACTIVE" then
        scorePending=true
    else
        local unit=V.plain(arg,"string")
        if not unit then return end
        if event=="UNIT_TARGET" then
            P:mark(unit.."target")
            if not V.db.pressure then return end
        end
        if event=="UNIT_AURA" and not V.db.flags then return end
        if (event=="UNIT_POWER_UPDATE" or event=="UNIT_MAXPOWER" or event=="UNIT_DISPLAYPOWER") and not V.db.power then return end
        P:mark(unit)
    end
end)
register("ADDON_LOADED")
local function preview(n)
    local classes={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
    local names={"Iron Vale","Dawn Shield","Swift Arrow","Night Shade","Ael Thara","Storm Caller","Frost Weaver","Ash Walker","Moon Whisper"}
    local data={rows={},friendly={},enemy={},friendCount=n,enemyCount=n,unknown=0}
    for i=1,n do
        local j=(i-1)%9+1
        local class=classes[j]
        data.friendly[class]=(data.friendly[class] or 0)+1
        data.enemy[class]=(data.enemy[class] or 0)+1
        local seen=i%3~=0
        data.rows[i]={name=names[j]..(i>9 and " "..i or ""),class=class,
            localSeen=seen,plate=seen and i%4~=0,tracked=not seen and i%2==0,hp=seen and (i==5 and 0 or (100-i*7%85)/100) or nil,
            power=seen and .55 or nil,target=i==1,focus=i==2,
            pressure=i==4,targets=seen and i~=5 and i%4+1 or nil,dead=i==5,
            healer=i==2 or i==5,flag=i==7}
        if seen and i~=5 and i%7~=0 then data.rows[i].range=i%4~=0 end
    end
    V.previewData=data;V.preview=true;U.offset=0;U:render()
end
local function say(msg) print("|cffffd100NativeVersus:|r "..msg) end
local function applyAppearance()
    U:style()
    V.Match:style()
end
local function applyOptions()
    V.initDB()
    U:layout()
    if V.active then updateScore() end
    context()
end
function V.setOption(key,value)
    if InCombatLockdown() then say("Configuration unavailable during combat."); return end
    if type(value)~=type(V.defaults[key]) then return end
    if key=="appearance" and value~="native" and value~="modern" then return end
    if V.db[key]==value then return end
    V.db[key]=value
    if V.resetting then return end
    if key=="appearance" then
        applyAppearance()
    else applyOptions() end
end
local function settings()
    say("options, history, session, preview [10|15|40|off], enable, disable, lock, unlock, reset, defaults, diagnostics [on|off|show], set <key> <value>")
    say("Settings: appearance (native/modern), raidSize, compact, objectives, recordMatches, scale, frameWidth, frameHeight, rowsPerColumn (3-10), rowGap (0-8), inactiveOpacity (20-40), health, power, icons, composition, pressure, focusFire, roles, flags, range, spell (ID), sort (scoreboard/class/name)")
end
SLASH_NATIVEVERSUS1="/nv"
SLASH_NATIVEVERSUS2="/nativeversus"
SlashCmdList.NATIVEVERSUS=function(msg)
    if not V.db then return end
    local cmd,arg,rest=msg:match("^%s*(%S*)%s*(%S*)%s*(.-)%s*$")
    cmd=cmd:lower()
    if cmd=="diagnostics" then
        if arg=="on" then V.db.diagnostics=true;V.stats={};say("Diagnostics enabled.")
        elseif arg=="off" then V.db.diagnostics=false;say("Diagnostics disabled.")
        else
            if V.db.diagnostics then P:report(say) else say("Enable with /nv diagnostics on") end
        end
        return
    end
    if InCombatLockdown() then say("Configuration unavailable during combat.");return end
    if cmd=="options" then
        V.Settings:open()
    elseif cmd=="history" or cmd=="session" then V.Match:open(cmd=="session")
    elseif cmd=="preview" then
        if V.active then say("Preview is unavailable in a battleground.");return end
        if arg=="off" or (arg=="" and V.preview) then V.preview=false;U:render()
        else preview(math.max(1,math.min(40,math.floor(tonumber(arg) or 10)))) end
    elseif cmd=="enable" or cmd=="disable" then
        V.db.enabled=cmd=="enable"
        if not V.db.enabled then V.preview=false end
        context()
    elseif cmd=="lock" or cmd=="unlock" then V.db.locked=cmd=="lock";say(cmd)
    elseif cmd=="defaults" then
        V.resetting=true
        for _,setting in pairs(V.Settings.controls) do setting:SetValueToDefault() end
        V.resetting=nil
        applyAppearance()
        applyOptions()
    elseif cmd=="reset" then V.db.anchor=nil;U:layout();U:render()
    elseif cmd=="set" and V.defaults[arg]~=nil then
        local default=V.defaults[arg]
        local value
        if type(default)=="boolean" then
            if rest=="on" then value=true elseif rest=="off" then value=false end
        elseif type(default)=="number" then value=tonumber(rest)
        elseif arg=="appearance" and (rest=="native" or rest=="modern") then value=rest
        elseif arg=="sort" and (rest=="scoreboard" or rest=="class" or rest=="name") then value=rest end
        if value==nil then say("Invalid setting value.");return end
        V.Settings.controls[arg]:SetValue(value)
    else settings() end
end

-- Blizzard's addon compartment is available outside battlegrounds, too.
function NativeVersus_OpenOptions()
    SlashCmdList.NATIVEVERSUS("options")
end
