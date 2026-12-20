local _, V = ...
local U = { rows = {}, offset = 0 }
V.UI = U
local R = V.Registry
local texture = "Interface\\TargetingFrame\\UI-StatusBar"
local classes = {"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
local function label(parent, font)
    return parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
end
local function bar(parent)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(texture)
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
local function showHealthText(font, unit, previewValue, suffix)
    if unit and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        local ok = pcall(function()
            font:SetFormattedText("%.0f%% %s", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100), suffix)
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
        font:SetFormattedText("%.0f%% %s", percent * 100, suffix)
    else
        font:SetText("-- " .. suffix)
    end
end
local function createRow(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(true)
    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(.06,.06,.06,.7)
    row.health = bar(row)
    row.health:SetPoint("TOPLEFT", 19, -1)
    row.health:SetPoint("BOTTOMRIGHT", -1, 1)
    row.power = bar(row)
    row.power:SetPoint("BOTTOMLEFT", 19, 1)
    row.power:SetPoint("BOTTOMRIGHT", -1, 1)
    row.power:SetHeight(2)
    row.power:SetFrameLevel(row.health:GetFrameLevel()+1)
    row.power:SetStatusBarColor(.2,.55,.95)
    row.overlay = CreateFrame("Frame", nil, row)
    row.overlay:SetAllPoints()
    row.overlay:SetFrameLevel(row.health:GetFrameLevel()+2)
    row.icon = row.overlay:CreateTexture(nil,"ARTWORK")
    row.icon:SetTexture("Interface\\GLUES\\CHARACTERCREATE\\UI-CHARACTERCREATE-CLASSES")
    row.icon:SetSize(16,16)
    row.icon:SetPoint("LEFT",2,0)
    row.name = label(row.overlay)
    row.name:SetPoint("LEFT",21,0)
    row.name:SetJustifyH("LEFT")
    row.info = label(row.overlay)
    row.info:SetPoint("RIGHT",-5,0)
    row.name:SetPoint("RIGHT",row.info,"LEFT",-5,0)
    row.target = row.overlay:CreateTexture(nil,"OVERLAY")
    row.target:SetColorTexture(.95,.75,.2,1)
    row.target:SetWidth(2)
    row.target:SetPoint("TOPLEFT")
    row.target:SetPoint("BOTTOMLEFT")
    row:SetScript("OnEnter",function(self)
        local d = self.data
        if not d then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText(d.name or "Unknown name")
        GameTooltip:AddLine(d.plate and "Visible nameplate" or d.localSeen and "Observed via target, focus or mouseover" or d.tracked and "Observed via teammate" or "Not currently detected",1,1,1)
        if d.range ~= nil then GameTooltip:AddLine(d.range and "Reference spell in range" or "Reference spell out of range") end
        if d.targets then GameTooltip:AddLine("Observed friendly targets: "..d.targets) end
        if d.pressure then GameTooltip:AddLine("Targets you (observed)",1,.4,.4) end
        if d.focus then GameTooltip:AddLine("Current focus") end
        if self.clickName then GameTooltip:AddLine("Left-click to target",.8,.8,.8)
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
        button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
        button:SetScript("OnEnter", function() row:GetScript("OnEnter")(row) end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row.click = button
        U.secureRows = true
    end
    if name ~= row.clickName then
        row.click:SetAttribute("type1", name and "macro" or nil)
        row.click:SetAttribute("macrotext1", name and ("/targetexact " .. name) or nil)
        row.clickName = name
    end
    row.click:SetShown(name ~= nil)
end
function U:create()
    local f = CreateFrame("Frame","NativeVersusFrame",UIParent,"BackdropTemplate")
    self.frame = f
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,
        insets={left=3,right=3,top=3,bottom=3}})
    f:SetBackdropColor(.04,.04,.04,.93)
    f:SetBackdropBorderColor(.5,.5,.5,1)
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
    header:SetHeight(21)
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
    self.title = label(header,"GameFontNormal")
    self.title:SetPoint("LEFT")
    self.title:SetText("NativeVersus")
    self.map = label(header)
    self.map:SetPoint("RIGHT")
    self.map:SetPoint("LEFT",self.title,"RIGHT",8,0)
    self.map:SetJustifyH("RIGHT")
    self.summary = label(f)
    self.summary:SetPoint("TOPLEFT",9,-31)
    self.summary:SetPoint("RIGHT",-9,0)
    self.summary:SetJustifyH("LEFT")
    self.comp = {}
    for t = 1,2 do
        local line = CreateFrame("Frame",nil,f)
        line:SetPoint("TOPLEFT",9,-46-(t-1)*17)
        line:SetPoint("TOPRIGHT",-9,-46-(t-1)*17)
        line:SetHeight(16)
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
    self.footer = label(f)
    self.footer:SetPoint("BOTTOMLEFT",9,7)
    for i=1,40 do self.rows[i]=createRow(f) end
    f:Hide()
    self:layout()
end
function U:layout()
    local f,d = self.frame,V.db
    f:SetScale(d.scale)
    f:SetWidth(d.width)
    f:ClearAllPoints()
    local a = d.anchor
    if type(a)=="table" and type(a[1])=="string" and type(a[2])=="string" and type(a[3])=="number" and type(a[4])=="number" then
        f:SetPoint(a[1],UIParent,a[2],a[3],a[4])
    else f:SetPoint("CENTER",UIParent,"CENTER",310,0) end
    for _,line in ipairs(self.comp) do
        for i,c in ipairs(line.cells) do
            c:SetSize((d.width-65)/9,16)
            c:ClearAllPoints()
            c:SetPoint("LEFT",43+(i-1)*(d.width-65)/9,0)
        end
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
    local detected,plates=0,0
    for _,p in ipairs(rows) do
        if p.localSeen then detected=detected+1 end
        if p.plate then plates=plates+1 end
    end
    self.map:SetText(V.preview and "Preview" or (V.read(GetRealZoneText,"string") or "Battleground"))
    self.summary:SetText(("Ally %d | Enemy %d | Seen %d | Plates %d"):format(source.friendCount,source.enemyCount,detected,plates))
    local top = d.composition and 83 or 48
    for t,line in ipairs(self.comp) do
        line:SetShown(d.composition)
        local counts = t==1 and source.friendly or source.enemy
        for i,c in ipairs(line.cells) do
            local n = counts[classes[i]] or 0
            c.count:SetText(n)
            c:SetAlpha(n>0 and 1 or .35)
        end
    end
    if not frozen then
        self.maxOffset = math.max(0,#rows-d.maxRows)
        self.offset=math.min(self.offset,self.maxOffset)
        local visible=math.max(1,math.min(d.maxRows,#rows))
        local height=top+visible*d.rowHeight+23
        if f:GetHeight()~=height then f:SetHeight(height) end
    end
    for i,row in ipairs(self.rows) do
        local p
        if frozen then
            local identity = row.identity
            if identity then p = byKey[identity.key] or identity end
        else
            p = i<=d.maxRows and rows[i+self.offset] or nil
            row.identity = p and {key=p.key, name=p.name, class=p.class} or nil
            if not InCombatLockdown() then bindClick(row, p) end
        end
        row.data=p
        if p then
            if not frozen and (row.layoutTop~=top or row.layoutHeight~=d.rowHeight) then
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT",f,"TOPLEFT",8,-top-(i-1)*d.rowHeight)
                row:SetPoint("TOPRIGHT",f,"TOPRIGHT",-8,-top-(i-1)*d.rowHeight)
                row:SetHeight(d.rowHeight-1)
                row.layoutTop,row.layoutHeight=top,d.rowHeight
            end
            local r,g,b=V.color(p.class)
            local live=p.localSeen or p.tracked
            row.name:SetText(p.name or "Unknown name")
            if live then row.name:SetTextColor(1,1,1) else row.name:SetTextColor(r,g,b) end
            row.icon:SetShown(d.icons)
            if CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[p.class or ""] then
                row.icon:SetTexCoord(unpack(CLASS_ICON_TCOORDS[p.class]))
            else row.icon:Hide() end
            if not frozen and row.layoutIcons~=d.icons then
                row.name:ClearAllPoints()
                row.name:SetPoint("LEFT",row.overlay,"LEFT",d.icons and 21 or 5,0)
                row.name:SetPoint("RIGHT",row.info,"LEFT",-5,0)
                row.layoutIcons=d.icons
            end
            -- A token may have been reassigned since the last roster refresh.
            -- Recheck its readable identity before handing values to the widgets.
            local unit = p.unit
            if unit and V.Providers:matchUnit(unit) ~= p then unit = nil end
            local healthShown = updateBar(row.health, d.health, unit, p.hp, UnitHealth, UnitHealthMax)
            if healthShown then row.health:SetStatusBarColor(r,g,b,.65) end
            if unit and d.health then V.note(healthShown and "health displayed" or "health unavailable") end
            updateBar(row.power, d.power, unit, p.power, UnitPower, UnitPowerMax)
            local info = ""
            if d.range and p.range~=nil then info=info..(p.range and " IN" or " OUT") end
            if d.focusFire and p.targets then info=info.." ["..p.targets.."]" end
            if d.pressure and p.pressure then info=info.." !" end
            if p.focus then info=info.." F" end
            if p.plate then info=info.." P" elseif p.tracked and not p.localSeen then info=info.." T" end
            info = info:match("^%s*(.*)$")
            if p.dead then row.info:SetText("DEAD " .. info)
            elseif d.health then showHealthText(row.info, unit, p.hp, info)
            else row.info:SetText(info) end
            row.info:SetTextColor(p.pressure and d.pressure and 1 or .85,p.pressure and d.pressure and .4 or .85,.85)
            row.target:SetShown(p.target==true)
            row:SetAlpha(p.plate and (p.range==false and .9 or 1) or p.localSeen and 1 or live and .9 or .78)
            if not frozen then row:Show() end
        elseif not frozen then row:Hide() end
    end
    if frozen then self.footer:SetText("Roster locked during combat")
    elseif #rows==0 then self.footer:SetText("Waiting for readable scoreboard...")
    else
        self.footer:SetText(("%d-%d / %d%s%s"):format(self.offset+1,math.min(self.offset+d.maxRows,#rows),#rows,
            source.unknown>0 and (" | "..source.unknown.." unresolved") or "",
            not V.preview and not V.scoreFresh and " | roster unconfirmed" or ""))
    end
    if not frozen then f:Show() end
end
