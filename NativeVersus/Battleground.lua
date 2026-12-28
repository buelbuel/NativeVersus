local _,V=...
local M={}
V.Match=M
local history,session,current,finished
local panel,sessionOnly,page
local pageSize=8
local fields={"killingBlows","deaths","honorableKills","honorGained","damageDone","healingDone"}
local function readable(t)
    return V.plain(t,"table") and not (issecrettable and issecrettable(t)) and t
end
local function number(n)
    n=V.plain(n,"number")
    if n and n>=0 and n<math.huge then return n end
end
local function text(s)
    s=V.plain(s,"string")
    if s and s~="" then return s end
end
local function duration(n)
    if not n then return "—" end
    return ("%d:%02d"):format(math.floor(n/60),n%60)
end
local function stat(n)
    return n and BreakUpLargeNumbers(n) or "—"
end

-- Preserve the widget's display order. Left/right are not necessarily
-- friendly/enemy, and points must never be used to infer a winner.
local function objectiveBars()
    local api=C_UIWidgetManager
    local types=Enum and Enum.UIWidgetVisualizationType
    if not api or not types or not Enum.WidgetShownState then return end
    local set=number(V.call(api.GetTopCenterWidgetSetID))
    local widgets=set and readable(V.call(api.GetAllWidgetsBySetID,set))
    if not widgets then return end
    local lines={}
    for _,widget in ipairs(widgets) do
        if readable(widget) then
            local kind,id=number(widget.widgetType),number(widget.widgetID)
            local bars=kind==types.DoubleStatusBar
            local read=bars and api.GetDoubleStatusBarWidgetVisualizationInfo
                or kind==types.DoubleIconAndText and api.GetDoubleIconAndTextWidgetVisualizationInfo
            local data=id and read and readable(V.call(read,id))
            if data and number(data.shownState)==Enum.WidgetShownState.Shown then
                local left,right,label
                if bars then
                    left,right=number(data.leftBarValue),number(data.rightBarValue)
                    label=text(data.text)
                else
                    left,right=text(data.leftText),text(data.rightText)
                    label=text(data.label)
                end
                if left and right then
                    lines[#lines+1]=(label or "Left / right").."   "..left.."  /  "..right
                end
            end
        end
    end
    if #lines>0 then return table.concat(lines,"   ·   ") end
end

local function personal()
    local guid=V.read(UnitGUID,"string","player")
    local score=guid and C_PvP and readable(V.call(C_PvP.GetScoreInfoByPlayerGuid,guid))
    if not score then return end
    local result={}
    for _,key in ipairs(fields) do result[key]=number(score[key]) end
    local stats=readable(score.stats)
    if stats then
        local lines={}
        for _,entry in ipairs(stats) do
            if readable(entry) then
                local name=text(entry.name)
                if name then lines[#lines+1]=name.." "..stat(number(entry.pvpStatValue)) end
            end
        end
        if #lines>0 then result.objectives=table.concat(lines," · ") end
    end
    return result
end

function M:init()
    if type(NativeVersusHistory)~="table" then NativeVersusHistory={} end
    history,session=NativeVersusHistory,{}
    for i=#history,1,-1 do
        local row=history[i]
        if i>100 or not readable(row) or not number(row.at) or not text(row.map) or not text(row.result) then
            table.remove(history,i)
        end
    end
end

function M:begin()
    current={map=text(V.call(GetRealZoneText)) or "Battleground"}
    finished=nil
end
function M:leave()
    current,finished=nil,nil
end
function M:label()
    if V.preview then return "Left / right   1 / 2   ·   You: Flags returned 1" end
    if not current then return "Objectives unavailable" end
    local lines={}
    if finished then lines[#lines+1]=finished.result end
    if current.bars then lines[#lines+1]=current.bars end
    if current.objectives then lines[#lines+1]="You: "..current.objectives end
    if #lines==0 then return "Objectives unavailable" end
    return table.concat(lines,"   ·   ")
end
function M:update(score)
    if not current then return end
    if score then
        current.team=number(V.call(GetBattlefieldArenaFaction)) or current.team
        current.map=text(V.call(GetRealZoneText)) or current.map
        local info=personal()
        current.objectives=info and info.objectives
        if finished then
            finished.map=current.map
            if info then
                for k,value in pairs(info) do finished[k]=value end
            end
            if finished.result=="Unknown" then
                local winner=current.winner or (C_PvP and number(V.call(C_PvP.GetActiveMatchWinner)))
                local side=current.team
                if winner==2 then finished.result="Draw"
                elseif winner and (side==0 or side==1) then
                    if winner==side then finished.result="Win"
                    elseif winner==1-side then finished.result="Loss" end
                end
            end
        end
    end
    if V.db.objectives then
        current.bars=objectiveBars()
        V.UI.objectiveText:SetText(self:label())
    end
    if score and finished and panel and panel:IsShown() then self:display() end
end

function M:complete(winner,seconds)
    if not current or finished or not V.db.recordMatches then return end
    if C_Commentator and V.read(C_Commentator.IsSpectating,"boolean") then return end
    winner=number(winner) or (C_PvP and number(V.call(C_PvP.GetActiveMatchWinner)))
    seconds=number(seconds) or (C_PvP and number(V.call(C_PvP.GetActiveMatchDuration)))
    current.winner=winner
    local now=time()
    local prior=history[1]
    if prior and prior.map==current.map and prior.seconds==seconds and math.abs(now-prior.at)<10 then return end
    finished={at=now,map=current.map,result="Unknown",seconds=seconds}
    table.insert(history,1,finished)
    table.insert(session,1,finished)
    if #history>100 then table.remove(history) end
    self:update(true)
end

local function label(parent,x,y,w,font)
    local f=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    f:SetPoint("TOPLEFT",x,y)
    f:SetWidth(w)
    f:SetWordWrap(false)
    f:SetJustifyH("LEFT")
    return f
end
local function button(parent,title,x,width,click)
    local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
    b:SetSize(width,24)
    b:SetPoint("BOTTOMLEFT",x,16)
    b:SetText(title)
    b:SetScript("OnClick",click)
    return b
end
local columns={{"Ended",20,94},{"Battleground",118,183},{"Result",305,66},{"Time",375,58},{"KB / D",438,66},{"HK",510,52},{"Honor",568,80}}
local function createPanel()
    local f=CreateFrame("Frame","NativeVersusHistoryFrame",UIParent,"PortraitFrameFlatTemplate")
    f:SetBackgroundColor(PANEL_BACKGROUND_COLOR)
    f.flat=CreateFrame("Frame",nil,f,"BackdropTemplate")
    f.flat:SetFrameLevel(f:GetFrameLevel())
    f.flat:SetAllPoints()
    f.flat:SetBackdrop(V.flat)
    local top=f.flat:CreateTexture(nil,"ARTWORK")
    f.headerFill=top
    top:SetPoint("TOPLEFT",1,-1)
    top:SetPoint("TOPRIGHT",-1,-1)
    top:SetHeight(25)
    top:SetColorTexture(unpack(V.modern.header))
    f.flatLabels={}
    local function themeLabel(text,color)
        f.flatLabels[text]={color=color,native={text:GetTextColor()}}
    end
    themeLabel(f:GetTitleText(), V.modern.text)
    f:SetSize(672,410)
    f:SetPoint("CENTER")
    f:SetClampedToScreen(true)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",f.StartMoving)
    f:SetScript("OnDragStop",f.StopMovingOrSizing)
    f.CloseButton:SetScript("OnClick",function() f:Hide() end)
    f:SetPortraitToAsset("Interface\\Icons\\Ability_DualWield")
    tinsert(UISpecialFrames,f:GetName())
    f.summary=label(f,20,-45,630,"GameFontNormal")
    themeLabel(f.summary,V.modern.text)
    for _,c in ipairs(columns) do
        local heading=label(f,c[2],-80,c[3],"GameFontNormalSmall")
        heading:SetText(c[1])
        themeLabel(heading,V.modern.muted)
    end
    f.rows={}
    for i=1,pageSize do
        local row=CreateFrame("Frame",nil,f)
        row:SetPoint("TOPLEFT",0,-99-(i-1)*32)
        row:SetSize(652,31)
        row:EnableMouse(true)
        local stripe=row:CreateTexture(nil,"BACKGROUND")
        stripe:SetPoint("TOPLEFT",16,0)
        stripe:SetPoint("BOTTOMRIGHT")
        stripe:SetColorTexture(1,1,1,i%2==1 and .04 or 0)
        row.stripe=stripe
        row.cells={}
        for j,c in ipairs(columns) do row.cells[j]=label(row,c[2],-9,c[3]) end
        row:SetScript("OnEnter",function(self)
            local a=self.match
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(a.map)
            GameTooltip:AddLine(date("%d %b %Y %H:%M",a.at).." · "..a.result)
            GameTooltip:AddDoubleLine("Damage",stat(a.damageDone))
            GameTooltip:AddDoubleLine("Healing",stat(a.healingDone))
            GameTooltip:AddLine(a.objectives or "Personal objectives unavailable",1,1,1,true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave",function() GameTooltip:Hide() end)
        f.rows[i]=row
    end
    f.empty=label(f,20,-132,620)
    f.empty:SetText("No completed battlegrounds recorded.")
    f.switch=button(f,"",18,150,function() M:open(not sessionOnly) end)
    f.prev=button(f,"Previous",388,90,function() page=page-1;M:display() end)
    f.next=button(f,"Next",562,90,function() page=page+1;M:display() end)
    f.page=label(f,495,-376,65)
    local close=f.CloseButton
    f.closePoint={close:GetPoint()}
    f.closeW,f.closeH=close:GetSize()
    f.art={}
    f.controlSkins={}
    for _,b in ipairs({f.switch,f.prev,f.next,close}) do
        for _,region in ipairs({b:GetRegions()}) do
            if region:IsObjectType("Texture") then f.art[region]=region:GetAlpha() end
        end
        local fill=b:CreateTexture(nil,"BACKGROUND")
        fill:SetAllPoints()
        local normal,disabled,highlight=b:GetNormalFontObject(),b:GetDisabledFontObject(),b:GetHighlightFontObject()
        local hover,pressed=false,false
        local function paint(_,theme)
            theme=theme or f.theme
            if theme=="native" then return end
            if not b:IsEnabled() then fill:SetColorTexture(1,1,1,.018)
            elseif pressed then fill:SetColorTexture(0,0,0,.26)
            elseif hover then fill:SetColorTexture(1,1,1,.105)
            elseif b==close or theme=="minimal" then fill:SetColorTexture(0,0,0,0)
            else fill:SetColorTexture(unpack(V.modern.control)) end
            if b==close and f.mark then f.mark:SetTextColor(unpack(hover and V.modern.text or V.modern.muted)) end
        end
        b:HookScript("OnEnter",function() hover=true;paint() end)
        b:HookScript("OnLeave",function() hover,pressed=false,false;paint() end)
        b:HookScript("OnMouseDown",function() pressed=true;paint() end)
        b:HookScript("OnMouseUp",function() pressed=false;paint() end)
        b:HookScript("OnEnable",paint)
        b:HookScript("OnDisable",paint)
        f.controlSkins[#f.controlSkins+1]=function(flat,theme)
            fill:SetShown(flat)
            if normal then b:SetNormalFontObject(flat and GameFontHighlightSmall or normal) end
            if disabled then b:SetDisabledFontObject(flat and GameFontDisableSmall or disabled) end
            if highlight then b:SetHighlightFontObject(flat and GameFontHighlightSmall or highlight) end
            paint(nil,theme)
        end
    end
    f.mark=close:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    f.mark:SetPoint("CENTER")
    f.mark:SetText("×")
    return f
end
function M:style(theme)
    if not panel or panel.theme==theme then return end
    panel.theme=nil
    local flat=theme~="native"
    panel.headerFill:SetShown(theme=="modern")
    if theme=="minimal" then
        panel.flat:SetBackdropColor(.086,.09,.098,.86)
        panel.flat:SetBackdropBorderColor(0,0,0,0)
    else
        panel.flat:SetBackdropColor(unpack(V.modern.surface))
        panel.flat:SetBackdropBorderColor(unpack(V.modern.border))
    end
    panel.flat:SetShown(flat)
    panel.Bg:SetShown(not flat)
    panel.NineSlice:SetShown(not flat)
    panel.PortraitContainer:SetShown(not flat)
    panel:SetTitleOffsets(flat and 16 or 35,-35)
    for texture,alpha in pairs(panel.art) do texture:SetAlpha(flat and 0 or alpha) end
    for text,colors in pairs(panel.flatLabels) do
        text:SetTextColor(unpack(flat and colors.color or colors.native))
    end
    for i,row in ipairs(panel.rows) do
        row.stripe:SetColorTexture(1,1,1,flat and (i%2==1 and .033 or .008) or (i%2==1 and .04 or 0))
    end
    for _,apply in ipairs(panel.controlSkins) do apply(flat,theme) end
    local close=panel.CloseButton
    panel.mark:SetShown(flat)
    close:ClearAllPoints()
    if flat then
        close:SetSize(20,20)
        close:SetPoint("TOPRIGHT",-5,-3)
    else
        close:SetSize(panel.closeW,panel.closeH)
        close:SetPoint(unpack(panel.closePoint))
    end
    panel.theme=theme
end
function M:display()
    self:style(V.theme or "native")
    local rows=sessionOnly and session or history
    local wins,losses,draws,honor,known=0,0,0,0,0
    for _,a in ipairs(rows) do
        if a.result=="Win" then wins=wins+1 elseif a.result=="Loss" then losses=losses+1
        elseif a.result=="Draw" then draws=draws+1 end
        if a.honorGained then honor,known=honor+a.honorGained,known+1 end
    end
    panel:SetTitle(sessionOnly and "NativeVersus · This session" or "NativeVersus · Match history")
    panel.summary:SetText(("%d matches    %d W    %d L    %d D    %d unknown    ·    Honor %s (%d/%d)"):format(
        #rows,wins,losses,draws,#rows-wins-losses-draws,stat(known>0 and honor or nil),known,#rows))
    panel.switch:SetText(sessionOnly and "Match history" or "This session")
    panel.empty:SetShown(#rows==0)
    local pages=math.max(1,math.ceil(#rows/pageSize))
    page=math.max(1,math.min(page,pages))
    panel.prev:SetEnabled(page>1)
    panel.next:SetEnabled(page<pages)
    panel.page:SetText(page.." / "..pages)
    for i,row in ipairs(panel.rows) do
        local a=rows[(page-1)*pageSize+i]
        row.match=a
        row:SetShown(a~=nil)
        if a then
            local values={date("%d.%m %H:%M",a.at),a.map,a.result,duration(a.seconds),
                stat(a.killingBlows).." / "..stat(a.deaths),stat(a.honorableKills),stat(a.honorGained)}
            for j,cell in ipairs(row.cells) do cell:SetText(values[j]) end
        end
    end
end
function M:open(onlySession)
    if InCombatLockdown() then return end
    sessionOnly,page=onlySession,1
    panel=panel or createPanel()
    panel:SetScale(math.min(1,(UIParent:GetWidth()-20)/672,(UIParent:GetHeight()-20)/410))
    self:display()
    panel:Show()
    panel:Raise()
end
