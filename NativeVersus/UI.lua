local _, V = ...
local U = { rows = {}, offset = 0 }
V.UI = U
local R = V.Registry
local texture = "Interface\\TargetingFrame\\UI-StatusBar"
local classes = {"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
local function label(parent, font)
    return parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end
local function hasAtlas(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
end
local function smooth(tex)
    tex:SetSnapToPixelGrid(false)
    tex:SetTexelSnappingBias(0)
    return tex
end
local function art(parent, layer, atlas)
    local t = smooth(parent:CreateTexture(nil,layer))
    if hasAtlas(atlas) then t:SetAtlas(atlas)
    else t:SetColorTexture(1,1,1,atlas=="RaidFrame-TargetFrame" and .2 or 1) end
    return t
end
local function styleBar(status,atlas)
    status:SetStatusBarTexture(texture)
    local fill=smooth(status:GetStatusBarTexture())
    if hasAtlas(atlas) then fill:SetAtlas(atlas) end
    fill:SetDrawLayer("BORDER")
    fill:SetHorizTile(true)
    fill:SetVertTile(true)
end
local function bar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetMinMaxValues(0, 1)
    return b
end
local function setUnitBar(bar, unit, valueAPI, maxAPI)
    local maximum = V.plain(maxAPI(unit), "number")
    local value = V.plain(valueAPI(unit), "number")
    if not maximum or maximum <= 0 or not value then return false end
    bar:SetMinMaxValues(0, maximum)
    bar:SetValue(value)
    return true
end
local function updateBar(bar, enabled, unit, previewValue, valueAPI, maxAPI)
    local shown = false
    if enabled then
        if unit then
            local ok, result = pcall(setUnitBar, bar, unit, valueAPI, maxAPI)
            shown = ok and result == true
        elseif previewValue ~= nil then
            bar:SetMinMaxValues(0, 1)
            bar:SetValue(previewValue)
            shown = true
        end
    end
    bar:SetShown(shown)
    return shown
end
local function healthText(font, unit, mode)
    if mode=="perc" then
        local pct=V.read(UnitHealthPercent,"number",unit,true,CurveConstants.ScaleTo100)
        if pct then font:SetFormattedText("%.0f%%",pct) end
    elseif mode=="health" then
        font:SetText(V.read(UnitHealth,"number",unit) or "")
    elseif mode=="losthealth" then
        local hp,max=V.read(UnitHealth,"number",unit),V.read(UnitHealthMax,"number",unit)
        if hp and max and max>hp then font:SetFormattedText(LOST_HEALTH,max-hp) end
    end
end
local function createRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    local base = row:CreateTexture(nil,"BACKGROUND")
    row.base=base
    base:SetAllPoints()
    base:SetColorTexture(.025,.025,.025,1)
    row.bg = art(row,"BORDER","raidframe-hp-bg-white")
    row.bg:SetPoint("TOPLEFT",1,-1)
    row.bg:SetPoint("BOTTOMRIGHT",-1,1)
    row.health = bar(row)
    row.health:SetPoint("TOPLEFT",1,-1)
    row.health:SetPoint("BOTTOMRIGHT",-1,1)
    row.power = bar(row)
    row.power:SetPoint("BOTTOMLEFT",1,1)
    row.power:SetPoint("BOTTOMRIGHT",-1,1)
    row.power:SetHeight(6)
    row.power:SetFrameLevel(row.health:GetFrameLevel()+1)
    row.power:SetStatusBarColor(.2,.55,.95)
    row.overlay = CreateFrame("Frame", nil, row)
    row.overlay:SetAllPoints()
    row.overlay:SetFrameLevel(row.health:GetFrameLevel()+2)
    row.icon = row.overlay:CreateTexture(nil,"ARTWORK")
    row.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    row.icon:SetSize(13,13)
    row.icon:SetPoint("TOPLEFT",3,-3)
    row.role = row.overlay:CreateTexture(nil,"ARTWORK",nil,1)
    row.role:SetSize(17,17)
    row.role:SetPoint("TOPLEFT",3,-2)
    row.role:Hide()
    row.name = label(row.overlay)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.info = label(row.overlay,"GameFontDisable")
    row.baseFontSize = select(2,row.info:GetFont())
    row.marker = label(row.overlay)
    row.marker:SetPoint("BOTTOMLEFT",3,4)
    row.target = art(row.overlay,"OVERLAY","RaidFrame-TargetFrame")
    row.target:SetAllPoints()
    row.focus = art(row.overlay,"OVERLAY","RaidFrame-TargetFrame")
    row.focus:SetAllPoints()
    row.focus:SetVertexColor(.55,.8,1)
    row.indicator=row.overlay:CreateTexture(nil,"OVERLAY")
    row.indicator:SetPoint("TOPLEFT")
    row.indicator:SetPoint("BOTTOMLEFT")
    row.indicator:SetWidth(2)
    row.indicator:Hide()
    row:SetScript("OnEnter",function(self)
        local d = self.data
        if not d then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(d.name or "Unknown name")
        GameTooltip:AddLine(d.plate and "Visible nameplate" or d.localSeen and "Observed via target, focus or mouseover" or d.tracked and "Observed via teammate" or "Not currently detected",1,1,1)
        if not self.healthAvailable and V.db.health and not d.dead then GameTooltip:AddLine("Health unavailable",.7,.7,.7) end
        if V.db.range then
            if d.range == true then GameTooltip:AddLine("Reference spell in range",.45,1,.6)
            elseif d.range == false then GameTooltip:AddLine("Reference spell out of range",1,.75,.35)
            elseif V.db.spell == 0 and not V.preview then GameTooltip:AddLine("Choose a reference spell in /nv options",.7,.7,.7)
            else GameTooltip:AddLine("Spell range unknown",.7,.7,.7) end
        end
        if V.db.focusFire and d.targets then GameTooltip:AddLine("Observed friendly targets: "..d.targets) end
        if V.db.pressure and d.pressure then GameTooltip:AddLine("Targets you (observed)",1,.4,.4) end
        if d.focus then GameTooltip:AddLine("Current focus") end
        if V.db.roles and (d.healer or d.observedHealer) then GameTooltip:AddLine("Healer (reported role)",.45,1,.6) end
        if V.db.flags and d.flag then GameTooltip:AddLine("Flag carrier (observed aura)",1,.85,.25) end
        if self.clickName then GameTooltip:AddLine("Left-click: Target | Right-click: Focus",.8,.8,.8)
        elseif not V.preview then GameTooltip:AddLine("Targeting unavailable for this row",.7,.7,.7) end
        GameTooltip:AddLine("Detection does not imply distance or line of sight",.7,.7,.7,true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return row
end
-- Prepare exact-name actions only outside combat. Never bind a recycled
-- nameplate token, and never replace the secure click handler.
local function bindClick(row, p)
    local name = p and p.name
    if V.preview or not name or R.byName[name] ~= p
        or name:find("[%c%[%];]") then name = nil end
    if not name and not row.click then return end
    if not row.click then
        local button = CreateFrame("Button", nil, row, "SecureActionButtonTemplate")
        button:SetAllPoints(row)
        button:SetFrameLevel(row.overlay:GetFrameLevel()+1)
        button:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonDown", "RightButtonUp")
        button:SetScript("OnEnter", function() row:GetScript("OnEnter")(row) end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.click = button
        U.secureRows = true
    end
    if name ~= row.clickName then
        row.click:SetAttribute("type1", name and "macro" or nil)
        row.click:SetAttribute("macrotext1", name and ("/targetexact " .. name) or nil)
        row.click:SetAttribute("type2", name and "macro" or nil)
        row.click:SetAttribute("macrotext2", name and ("/focus " .. name) or nil)
        row.clickName = name
    end
    row.click:SetShown(name ~= nil)
end
-- The same eight raid-border textures used by Blizzard's raid container.
-- One frame per visual column, not one tooltip border per player.
local function createColumn(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetFrameLevel(parent:GetFrameLevel())
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.025,.025,.025,.96)
    local function piece(file,w,h)
        local t=smooth(f:CreateTexture(nil,"ARTWORK"))
        t:SetTexture("Interface\\RaidFrame\\RaidBorder-"..file)
        t:SetSize(w,h)
        return t
    end
    local tl=piece("UpperLeft",16,16);tl:SetPoint("TOPLEFT",-2,0)
    local tr=piece("UpperRight",16,16);tr:SetPoint("TOPRIGHT")
    local bl=piece("BottomLeft",16,16);bl:SetPoint("BOTTOMLEFT",-2,0)
    local br=piece("BottomRight",16,16);br:SetPoint("BOTTOMRIGHT")
    local top=piece("UpperMiddle",1,8)
    top:SetPoint("TOPLEFT",tl,"TOPRIGHT",0,.5);top:SetPoint("TOPRIGHT",tr,"TOPLEFT",0,.5);top:SetHorizTile(true)
    local bottom=piece("BottomMiddle",1,8)
    bottom:SetPoint("BOTTOMLEFT",bl,"BOTTOMRIGHT",0,-2);bottom:SetPoint("BOTTOMRIGHT",br,"BOTTOMLEFT",0,-2);bottom:SetHorizTile(true)
    local left=piece("Left",8,1)
    left:SetPoint("TOPLEFT",tl,"BOTTOMLEFT",-.5,0);left:SetPoint("BOTTOMLEFT",bl,"TOPLEFT",-.5,0);left:SetVertTile(true)
    local right=piece("Right",8,1)
    right:SetPoint("TOPRIGHT",tr,"BOTTOMRIGHT",1,0);right:SetPoint("BOTTOMRIGHT",br,"TOPRIGHT",1,0);right:SetVertTile(true)
    f:Hide()
    return f
end
function U:create()
    local f = CreateFrame("Frame","NativeVersusFrame",UIParent)
    self.frame = f
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,delta)
        if U.secureRows and InCombatLockdown() then return end
        U.offset = math.max(0,math.min(U.maxOffset or 0,U.offset-delta))
        U:render()
    end)
    local header = CreateFrame("Frame",nil,f)
    header:SetPoint("TOPLEFT",8,-7)
    header:SetPoint("TOPRIGHT",-8,-7)
    header:SetHeight(18)
    local panel=CreateFrame("Frame",nil,f,"BackdropTemplate")
    panel:SetFrameLevel(f:GetFrameLevel())
    panel:SetPoint("TOPLEFT",5,-3)
    panel:SetPoint("TOPRIGHT",-5,-3)
    self.nativeHeader={bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=8,
        insets={left=2,right=2,top=2,bottom=2}}
    self.headerPanel=panel
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function()
        if not V.db.locked and not InCombatLockdown() then f:StartMoving() end
    end)
    header:SetScript("OnDragStop",function()
        f:StopMovingOrSizing()
        local a,_,b,x,y = f:GetPoint()
        V.db.anchor = {a,b,x,y}
    end)
    self.title = label(header,"GameFontNormalSmall")
    self.title:SetPoint("LEFT",5,0)
    self.title:SetText("Enemies")
    self.map = label(header)
    self.map:SetPoint("RIGHT",-5,0)
    self.map:SetPoint("LEFT",self.title,"RIGHT",8,0)
    self.map:SetJustifyH("RIGHT")

    self.comp = {}
    for t = 1,2 do
        local line = CreateFrame("Frame",nil,f)
        line:SetPoint("TOPLEFT",10,-25-(t-1)*15)
        line:SetPoint("TOPRIGHT",-10,-25-(t-1)*15)
        line:SetHeight(15)
        line.prefix = label(line)
        line.prefix:SetPoint("LEFT")
        line.prefix:SetText(t==1 and "Ally" or "Enemy")
        line.cells = {}
        for i,class in ipairs(classes) do
            local c = CreateFrame("Frame",nil,line)
            c.icon = c:CreateTexture(nil,"ARTWORK")
            c.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
            c.icon:SetSize(12,12)
            c.icon:SetPoint("LEFT")
            if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] then c.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[class])) end
            c.count = label(c)
            c.count:SetPoint("LEFT",c.icon,"RIGHT",1,0)
            line.cells[i] = c
        end
        self.comp[t] = line
    end
    local line=CreateFrame("Frame",nil,f)
    line:SetPoint("BOTTOMLEFT",9,23)
    line:SetPoint("BOTTOMRIGHT",-9,23)
    line:SetHeight(16)
    line:EnableMouse(true)
    line:SetScript("OnEnter",function(owner)
        GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
        GameTooltip:SetText("Battleground objectives")
        GameTooltip:AddLine(V.Match:label(),1,1,1,true)
        GameTooltip:Show()
    end)
    line:SetScript("OnLeave",function() GameTooltip:Hide() end)
    self.objectiveFill=line:CreateTexture(nil,"BACKGROUND")
    self.objectiveFill:SetAllPoints()
    self.objectiveFill:SetColorTexture(unpack(V.modern.surface))
    self.objectiveLine=line
    self.objectiveText=label(line,"GameFontNormalSmall")
    self.objectiveText:SetAllPoints()
    self.objectiveText:SetWordWrap(false)
    self.footer = label(f,"GameFontDisableSmall")
    self.footer:SetPoint("BOTTOMLEFT",9,7)
    self.columns={}
    for i=1,40 do self.rows[i]=createRow(f) end
    f:Hide()
    self:layout()
end
local function PaintSelection(row,p,flat)
    row.target:SetShown(not flat and p.target==true)
    row.focus:SetShown(not flat and p.focus==true and not p.target)
    row.indicator:SetShown(flat and (p.target==true or p.focus==true))
    if flat and p.target then row.indicator:SetColorTexture(unpack(V.modern.accent))
    elseif flat and p.focus then row.indicator:SetColorTexture(unpack(V.modern.focus)) end
end

function V.ApplyAppearance(theme)
    U:style(theme)
    V.Match:style(theme)
end

function U:style(theme)
    local minimal=theme=="minimal"
    local flat=theme~="native"
    for _, column in ipairs(self.columns) do column:SetAlpha(flat and 0 or 1) end
    local panel=self.headerPanel
    panel:SetBackdrop(flat and V.flat or self.nativeHeader)
    if minimal then
        panel:SetBackdropColor(.086,.09,.098,.72)
        panel:SetBackdropBorderColor(0,0,0,0)
    elseif flat then
        panel:SetBackdropColor(unpack(V.modern.header))
        panel:SetBackdropBorderColor(unpack(V.modern.border))
    else
        panel:SetBackdropColor(.045,.045,.045,.96)
        panel:SetBackdropBorderColor(.65,.60,.50)
    end
    self.objectiveFill:SetShown(flat)
    self.objectiveFill:SetAlpha(minimal and .72 or 1)
    for _,text in ipairs({self.title,self.objectiveText}) do
        text:SetFontObject(flat and GameFontHighlightSmall or GameFontNormalSmall)
        if flat then text:SetTextColor(unpack(V.modern.text)) else text:SetTextColor(1,.82,0) end
    end
    for _,row in ipairs(self.rows) do
        if row.data then PaintSelection(row,row.data,flat) end
        row.base:SetShown(not minimal)
        row.bg:SetAlpha(minimal and .78 or 1)
        if flat then
            row.base:SetColorTexture(unpack(V.modern.border))
            row.bg:SetColorTexture(1,1,1,1)
            row.bg:SetVertexColor(unpack(V.modern.surface))
            row.health:SetStatusBarTexture(V.flat.bgFile)
            row.power:SetStatusBarTexture(V.flat.bgFile)
        else
            row.base:SetColorTexture(.025,.025,.025,1)
            row.bg:SetAtlas("raidframe-hp-bg-white")
            row.bg:SetVertexColor(.13,.13,.13)
            styleBar(row.health,"RaidFrame-Hp-Fill")
            styleBar(row.power,"_RaidFrame-Resource-Fill")
        end
    end
    self.flat=flat
end

function U:layout()
    local f,d = self.frame,V.db
    f:SetScale(d.scale)
    -- Grid dimensions are calculated from the visible roster in render().
    f:ClearAllPoints()
    local a = d.anchor
    if type(a)=="table" and type(a[1])=="string" and type(a[2])=="string" and type(a[3])=="number" and type(a[4])=="number" then
        f:SetPoint(a[1],UIParent,a[2],a[3],a[4])
    else f:SetPoint("CENTER",UIParent,"CENTER",310,0) end
end
local function paint(row,p,d,frozen)
    local r,g,b=V.color(p.class)
    local live=p.localSeen or p.tracked
    row.name:SetText(p.name or "Unknown name")
    row.icon:SetShown(d.icons)
    if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[p.class or ""] then
        row.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[p.class]))
    else row.icon:Hide() end
    local healer = d.roles and (p.healer or p.observedHealer)
    local roleAtlas = healer and GetMicroIconForRole and GetMicroIconForRole("HEALER")
    local showRole = roleAtlas and hasAtlas(roleAtlas)
    row.role:SetShown(not not showRole)
    if showRole then
        row.role:SetAtlas(roleAtlas)
        row.icon:Hide()
    end
    local inset = showRole and 20 or row.icon:IsShown() and 18 or 4
    if row.nameInset~=inset then
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT",row.overlay,"TOPLEFT",inset,-3)
        row.name:SetPoint("TOPRIGHT",row.overlay,"TOPRIGHT",-3,-3)
        row.nameInset=inset
    end
    local markers = healer and not showRole and "|cff62dc86+|r" or ""
    if d.flags and p.flag then markers = markers .. "|TInterface\\Icons\\INV_BannerPVP_01:11:11|t" end
    row.marker:SetText(markers)
    -- A token may have been reassigned since the last roster refresh.
    -- Recheck its readable identity before handing values to the widgets.
    local unit = p.unit
    if unit and V.Providers:matchUnit(unit) ~= p then unit = nil end
    local healthShown = updateBar(row.health, d.health and not p.dead, unit, p.hp, UnitHealth, UnitHealthMax)
    row.healthAvailable = healthShown
    row.health:SetStatusBarColor(r,g,b)
    if healthShown or p.dead then row.name:SetTextColor(1,1,1)
    else row.name:SetTextColor(r,g,b) end
    if unit and d.health then V.note(healthShown and "health displayed" or "health unavailable") end
    local powerShown = updateBar(row.power, d.power and not p.dead, unit, p.power, UnitPower, UnitPowerMax)
    if powerShown then
        local powerToken
        if unit then local _, token = V.call(UnitPowerType, unit); powerToken = V.plain(token,"string") end
        local color = PowerBarColor and PowerBarColor[powerToken or "MANA"]
        if color then row.power:SetStatusBarColor(color.r,color.g,color.b) end
    end
    if row.powerLayout~=d.power and not frozen then
        row.health:SetPoint("BOTTOMRIGHT",-1,d.power and 9 or 1)
        row.powerLayout=d.power
    end
    row.info:SetText("")
    if p.dead then
        row.info:SetText(DEAD)
    elseif healthShown then
        local mode=DefaultCompactUnitFrameOptions and DefaultCompactUnitFrameOptions.healthText
        if unit then pcall(healthText,row.info,unit,mode)
        elseif mode=="perc" then row.info:SetFormattedText("%.0f%%",p.hp*100) end
    end
    PaintSelection(row,p,U.flat)
    -- Only explicit spell results select the native in/out alphas.
    local alpha=1
    if not p.dead then
        if not live then alpha=d.inactiveOpacity/100
        elseif d.range and p.range==false then alpha=.5
        elseif d.range and p.range==nil then alpha=.8 end
    end
    row:SetAlpha(alpha)
end

-- Live observations never move frames or change secure bindings.
function U:updateRows(changed,detected)
    if not self.frame:IsShown() or not self.visibleRows or V.preview then return end
    if self.detected~=detected then
        self.detected=detected
        self.title:SetText(("Enemies %d  ·  %d seen"):format(R.enemyCount,detected))
    end
    for p in pairs(changed) do
        local row=self.visibleRows[p]
        if row then paint(row,p,V.db,true) end
    end
end

function U:render()
    local d,f = V.db,self.frame
    local frozen = self.secureRows and InCombatLockdown()
    if not d.enabled or (not V.active and not V.preview) then
        if not frozen then f:Hide() end
        return
    end
    if frozen and not f:IsShown() then return end
    local source = V.preview and V.previewData or R
    local rows = source.rows
    local byKey
    if frozen then
        byKey = {}
        for _, p in ipairs(rows) do if p.key then byKey[p.key] = p end end
    end
    local detected=0
    for _,p in ipairs(rows) do
        if p.localSeen or p.tracked then detected=detected+1 end
    end
    self.visibleRows={}
    self.detected=detected
    self.map:SetText(V.preview and "Preview" or (V.read(GetRealZoneText,"string") or "Battleground"))
    self.title:SetText(("Enemies %d  ·  %d seen"):format(source.enemyCount,detected))
    local composition=d.composition and not d.compact
    local frameWidth,frameHeight=d.frameWidth,d.frameHeight
    if d.compact or d.raidSize then
        frameWidth,frameHeight=72,36
        if not d.compact and not frozen then
            local manager=EditModeManagerFrame
            local raid=CompactRaidGroupTypeEnum.Raid
            frameWidth=V.read(manager.GetRaidFrameWidth,"number",manager,raid,72) or 72
            frameHeight=V.read(manager.GetRaidFrameHeight,"number",manager,raid,36) or 36
        end
    end
    local rowGap=d.compact and 0 or d.rowGap
    local top = composition and 62 or 30
    if not frozen then self.headerPanel:SetHeight(top-10) end
    for t,line in ipairs(self.comp) do
        line:SetShown(composition)
        line.prefix:SetText(t==1 and ("Ally "..source.friendCount) or ("Enemy "..source.enemyCount))
        local counts = t==1 and source.friendly or source.enemy
        for i,c in ipairs(line.cells) do
            local n = counts[classes[i]] or 0
            c.count:SetText(n)
            c:SetAlpha(n>0 and 1 or .35)
        end
    end
    local gridLeft, columnGap, gridWidth
    if not frozen then
        self.maxOffset = math.max(0,#rows-40)
        self.offset = math.min(self.offset,self.maxOffset)
        local visible = math.max(1,math.min(40,#rows-self.offset))
        local columns = math.ceil(visible/d.rowsPerColumn)
        local lanes = math.min(visible,d.rowsPerColumn)
        columnGap = rowGap+6
        gridWidth = columns*frameWidth+(columns-1)*columnGap
        local width = math.max(310,gridWidth+16)
        gridLeft = math.floor((width-gridWidth)/2)
        local height = top+lanes*frameHeight+(lanes-1)*rowGap+23+(d.objectives and 18 or 0)
        self.objectiveLine:SetShown(d.objectives)
        if d.objectives then self.objectiveText:SetText(V.Match:label()) end
        if f:GetWidth()~=width then
            f:SetWidth(width)
            for _,line in ipairs(self.comp) do
                for i,c in ipairs(line.cells) do
                    c:SetSize((width-83)/9,15)
                    c:ClearAllPoints()
                    c:SetPoint("LEFT",62+(i-1)*(width-83)/9,0)
                end
            end
        end
        if f:GetHeight()~=height then f:SetHeight(height) end
        for col=1,columns do
            local group=self.columns[col]
            if not group then
                group=createColumn(f)
                group:SetAlpha(self.flat and 0 or 1)
                self.columns[col]=group
            end
            local count=math.min(d.rowsPerColumn,#rows-self.offset-(col-1)*d.rowsPerColumn)
            if count>0 then
                local x=gridLeft+(col-1)*(frameWidth+columnGap)
                local h=count*frameHeight+(count-1)*rowGap
                if group.x~=x or group.top~=top or group.w~=frameWidth or group.h~=h then
                    group:ClearAllPoints()
                    group:SetPoint("TOPLEFT",f,"TOPLEFT",x-3,-top+3)
                    group:SetSize(frameWidth+6,h+6)
                    group.x,group.top,group.w,group.h=x,top,frameWidth,h
                end
                group:Show()
            else group:Hide() end
        end
        for col=columns+1,#self.columns do self.columns[col]:Hide() end
    end
    for i,row in ipairs(self.rows) do
        local p
        if frozen then
            local identity = row.identity
            if identity then p = byKey[identity.key] or identity end
        else
            p = rows[i+self.offset]
            row.identity = p and {key=p.key, name=p.name, class=p.class} or nil
            if not InCombatLockdown() then bindClick(row, p) end
        end
        row.data=p
        if p then
            if not frozen then
                local x = gridLeft+math.floor((i-1)/d.rowsPerColumn)*(frameWidth+columnGap)
                local y = -top-((i-1)%d.rowsPerColumn)*(frameHeight+rowGap)
                if row.layoutX~=x or row.layoutY~=y or row.layoutW~=frameWidth or row.layoutH~=frameHeight then
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
                    row:SetSize(frameWidth,frameHeight)
                    local size=row.baseFontSize*math.min(frameWidth/72,frameHeight/36)
                    row.info:SetFontHeight(size)
                    row.info:SetHeight(size)
                    row.info:SetPoint("BOTTOMLEFT",3,frameHeight/3-2)
                    row.info:SetPoint("BOTTOMRIGHT",-3,frameHeight/3-2)
                    row.layoutX,row.layoutY,row.layoutW,row.layoutH=x,y,frameWidth,frameHeight
                end
            end
            self.visibleRows[p]=row
            paint(row,p,d,frozen)
            if not frozen then row:Show() end
        elseif not frozen then row:Hide() end
    end
    if frozen then self.footer:SetText("")
    elseif #rows==0 then self.footer:SetText("Waiting for readable scoreboard...")
    else
        self.footer:SetText(source.unknown>0 and (source.unknown.." unresolved")
            or not V.preview and not V.scoreFresh and "Roster unconfirmed"
            or #rows>40 and ("%d–%d / %d"):format(self.offset+1,math.min(self.offset+40,#rows),#rows) or "")
    end
    if not frozen then f:Show() end
end
