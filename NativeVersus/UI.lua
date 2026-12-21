local _, V = ...
local U = { rows = {}, offset = 0 }
V.UI = U
local R = V.Registry
local texture = "Interface\\TargetingFrame\\UI-StatusBar"
local classes = {"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
local function label(parent, font)
    return parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end
-- Use the same native texture handling as NativeInterface.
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
    else t:SetColorTexture(1,1,1,1) end
    return t
end
local function styleBar(status,atlas,modern)
    status:SetStatusBarTexture(modern and "Interface\\Buttons\\WHITE8X8" or texture)
    local fill=smooth(status:GetStatusBarTexture())
    if not modern and hasAtlas(atlas) then fill:SetAtlas(atlas) end
    fill:SetDrawLayer("BORDER")
    fill:SetHorizTile(not modern)
    fill:SetVertTile(not modern)
end
local function bar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetMinMaxValues(0, 1)
    return b
end
-- Only native presentation APIs receive secret health and power values.
-- Never compare, calculate with, cache, or sort by those values.
local function setUnitBar(bar, unit, valueAPI, maxAPI)
    local maximum = maxAPI(unit)
    local plainMax = V.plain(maximum, "number")
    if plainMax and plainMax <= 0 then return false end
    bar:SetMinMaxValues(0, maximum)
    bar:SetValue(valueAPI(unit))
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
local function showHealthText(font, unit, previewValue)
    if unit and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        local ok = pcall(function()
            font:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100))
        end)
        if ok then return end
    end
    local percent = previewValue
    if unit then
        local value = V.read(UnitHealth, "number", unit)
        local maximum = V.read(UnitHealthMax, "number", unit)
        if value and maximum and maximum > 0 then percent = value / maximum end
    end
    if percent ~= nil then
        font:SetFormattedText("%.0f%%", percent * 100)
    else
        font:SetText("—")
    end
end
local function createRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    local base = row:CreateTexture(nil,"BACKGROUND")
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
    row.power:SetHeight(5)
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
    row.role:SetSize(15,15)
    row.role:SetPoint("TOPLEFT",2,-2)
    row.role:Hide()
    row.name = label(row.overlay)
    row.name:SetPoint("TOPLEFT",19,-4)
    row.name:SetPoint("TOPRIGHT",-4,-4)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.name:SetShadowColor(0,0,0,1)
    row.name:SetShadowOffset(1,-1)
    row.info = label(row.overlay)
    row.info:SetPoint("CENTER",0,-6)
    row.info:SetShadowColor(0,0,0,1)
    row.info:SetShadowOffset(1,-1)
    row.marker = label(row.overlay)
    row.marker:SetPoint("BOTTOMLEFT",3,4)
    row.count = label(row.overlay, "GameFontNormalSmall")
    row.count:SetWidth(15)
    row.count:SetPoint("BOTTOMRIGHT",-3,4)
    row.count:SetJustifyH("CENTER")
    row.count:SetShadowColor(0,0,0,1)
    row.count:SetShadowOffset(1,-1)
    row.target = art(row.overlay,"OVERLAY","RaidFrame-TargetFrame")
    if hasAtlas("RaidFrame-TargetFrame") then row.target:SetAllPoints()
    else
        row.target:SetVertexColor(.98,.77,.20)
        row.target:SetHeight(2)
        row.target:SetPoint("TOPLEFT")
        row.target:SetPoint("TOPRIGHT")
    end
    row.target:SetIgnoreParentAlpha(true)
    row.target:SetVertexColor(1,.82,.22,1)
    -- Only the selected enemy receives a full outline. Focus and pressure
    -- use small distinct corner/edge markers rather than competing frames.
    row.focus = row.overlay:CreateTexture(nil,"OVERLAY",nil,3)
    row.focus:SetColorTexture(.25,.78,1,1)
    row.focus:SetSize(5,5)
    row.focus:SetPoint("TOPRIGHT",-2,-2)
    row.pressure = row.overlay:CreateTexture(nil,"OVERLAY",nil,3)
    row.pressure:SetColorTexture(1,.20,.16,1)
    row.pressure:SetHeight(2)
    row.pressure:SetPoint("BOTTOMLEFT",1,1)
    row.pressure:SetPoint("BOTTOMRIGHT",-1,1)
    row.target:Hide()
    row.focus:Hide()
    row.pressure:Hide()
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
        if d.targets then GameTooltip:AddLine("Observed friendly targets: "..d.targets) end
        if d.pressure then GameTooltip:AddLine("Targets you (observed)",1,.4,.4) end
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
    panel:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=8,
        insets={left=2,right=2,top=2,bottom=2}})
    panel:SetBackdropColor(.045,.045,.045,.96)
    panel:SetBackdropBorderColor(.65,.60,.50,1)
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
function U:layout()
    local f,d = self.frame,V.db
    local modern=d.appearance=="modern"
    if self.modern~=modern then
        self.modern=modern
        local panel=self.headerPanel
        if modern then
            panel:SetBackdropColor(.035,.07,.10,.98)
            panel:SetBackdropBorderColor(.28,.64,.78,1)
        else
            panel:SetBackdropColor(.045,.045,.045,.96)
            panel:SetBackdropBorderColor(.65,.60,.50,1)
        end
        for _,row in ipairs(self.rows) do
            styleBar(row.health,"RaidFrame-Hp-Fill",modern)
            styleBar(row.power,"_RaidFrame-Resource-Fill",modern)
            if modern or not hasAtlas("raidframe-hp-bg-white") then row.bg:SetColorTexture(1,1,1,1)
            else row.bg:SetAtlas("raidframe-hp-bg-white") end
        end
    end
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
    local outOfRange=d.range and p.range==false and not p.dead
    local inRange=d.range and p.range==true and not p.dead
    row.name:SetText(p.name or "Unknown name")
    if p.dead then row.name:SetTextColor(.65,.65,.65)
    elseif outOfRange then row.name:SetTextColor(.77,.77,.77)
    elseif live or inRange then row.name:SetTextColor(1,1,1)
    else row.name:SetTextColor(.65,.65,.65) end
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
    local hasIcon = d.icons or showRole
    if row.layoutIcons~=hasIcon then
        row.name:ClearAllPoints()
        row.name:SetPoint("TOPLEFT",row.overlay,"TOPLEFT",hasIcon and 19 or 4,-4)
        row.name:SetPoint("TOPRIGHT",row.overlay,"TOPRIGHT",-4,-4)
        row.layoutIcons=hasIcon
    end
    local markers = healer and not showRole and "|cff62dc86+|r" or ""
    if d.flags and p.flag then markers = markers .. "|TInterface\\Icons\\INV_BannerPVP_01:11:11|t" end
    row.marker:SetText(markers)
    local count = d.focusFire and not p.dead and p.targets or nil
    row.count:SetText(count and tostring(count) or "")
    if count and count >= 3 then row.count:SetTextColor(1,.48,.25) else row.count:SetTextColor(.95,.95,.95) end
    -- A token may have been reassigned since the last roster refresh.
    -- Recheck its readable identity before handing values to the widgets.
    local unit = p.unit
    if unit and V.Providers:matchUnit(unit) ~= p then unit = nil end
    local healthShown = updateBar(row.health, d.health and not p.dead, unit, p.hp, UnitHealth, UnitHealthMax)
    row.healthAvailable = healthShown
    if healthShown then
        row.health:SetStatusBarColor(r,g,b,1)
        row.bg:SetVertexColor(.13,.13,.13,1)
    elseif p.dead then
        row.bg:SetVertexColor(.10,.10,.10,1)
    else
        row.bg:SetVertexColor(.055+r*.055,.055+g*.055,.055+b*.055,1)
    end
    if unit and d.health then V.note(healthShown and "health displayed" or "health unavailable") end
    local powerShown = updateBar(row.power, d.power and not p.dead, unit, p.power, UnitPower, UnitPowerMax)
    if powerShown then
        local powerToken
        if unit then local _, token = V.call(UnitPowerType, unit); powerToken = V.plain(token,"string") end
        local color = PowerBarColor and PowerBarColor[powerToken or "MANA"]
        if color then row.power:SetStatusBarColor(color.r,color.g,color.b) end
    end
    if row.powerLayout~=d.power and not frozen then
        row.health:SetPoint("BOTTOMRIGHT",-1,d.power and 7 or 1)
        row.powerLayout=d.power
    end
    -- Use a readable status label instead of relying on opacity alone.
    if p.dead then
        row.info:SetText("Dead")
        row.info:SetTextColor(.75,.75,.75)
    elseif outOfRange then
        row.info:SetText("Out of range")
        row.info:SetTextColor(1,.75,.35)
    elseif not live and not inRange then
        row.info:SetText("Not seen")
        row.info:SetTextColor(.68,.68,.68)
    elseif d.health and healthShown then
        showHealthText(row.info, unit, p.hp)
        row.info:SetTextColor(1,1,1)
    else
        row.info:SetText("")
    end
    row.target:SetShown(p.target==true)
    row.focus:SetShown(p.focus==true)
    row.pressure:SetShown(d.pressure and p.pressure==true)
    -- Fade bars independently, keeping labels and targeting indicators legible.
    local opacity=outOfRange and .32 or (live or inRange) and 1 or d.inactiveOpacity/100
    row.bg:SetAlpha(opacity)
    row.health:SetAlpha(opacity)
    row.power:SetAlpha(opacity)
    row.overlay:SetAlpha(1)
    row.icon:SetDesaturated(outOfRange or (not live and not inRange) or p.dead==true)
    row.role:SetDesaturated(outOfRange or (not live and not inRange) or p.dead==true)
    row.icon:SetAlpha(outOfRange and .65 or (live or inRange) and 1 or d.inactiveOpacity/100)
    row.role:SetAlpha(outOfRange and .65 or (live or inRange) and 1 or d.inactiveOpacity/100)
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
        if p.localSeen then detected=detected+1 end
    end
    self.visibleRows={}
    self.detected=detected
    self.map:SetText(V.preview and "Preview" or (V.read(GetRealZoneText,"string") or "Battleground"))
    self.title:SetText(("Enemies %d  ·  %d seen"):format(source.enemyCount,detected))
    local composition=d.composition and not d.compact
    local frameWidth=d.compact and 104 or d.frameWidth
    local frameHeight=d.compact and 32 or d.frameHeight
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
        columnGap = self.modern and 4 or math.max(10,rowGap+6)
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
            if not group then group=createColumn(f);self.columns[col]=group end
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
                group:SetShown(not self.modern)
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
                    row.layoutX,row.layoutY,row.layoutW,row.layoutH=x,y,frameWidth,frameHeight
                end
            end
            self.visibleRows[p]=row
            paint(row,p,d,frozen)
            if not frozen then row:Show() end
        elseif not frozen then row:Hide() end
    end
    if frozen then self.footer:SetText("Roster locked during combat")
    elseif #rows==0 then self.footer:SetText("Waiting for readable scoreboard...")
    else
        self.footer:SetText(source.unknown>0 and (source.unknown.." unresolved")
            or not V.preview and not V.scoreFresh and "Roster unconfirmed"
            or #rows>40 and ("%d–%d / %d"):format(self.offset+1,math.min(self.offset+40,#rows),#rows) or "")
    end
    if not frozen then f:Show() end
end
