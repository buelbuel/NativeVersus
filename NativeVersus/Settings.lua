local _,V=...
local S={controls={}}
V.Settings=S
local options={
    {"enabled","Enable NativeVersus"},{"locked","Lock roster position"},
    {"health","Health bars"},{"power","Power bars"},{"icons","Class icons"},
    {"composition","Team composition"},{"range","Spell range indicator"},
    {"focusFire","Observed friendly target counts"},{"pressure","Incoming targeting"},
    {"roles","Healer indicators"},{"flags","Flag carrier indicators"},
    {"diagnostics","Runtime diagnostics"}
}
local function run(command) SlashCmdList.NATIVEVERSUS(command) end
function S:refresh()
    for key,control in pairs(self.controls) do
        if type(V.db[key])=="number" then control:SetText(tostring(V.db[key]))
        else control:SetChecked(V.db[key]) end
    end
end
function S:create()
    if not Settings or not Settings.RegisterCanvasLayoutCategory then return end
    local panel=CreateFrame("Frame")
    self.panel=panel
    local title=panel:CreateFontString(nil,"ARTWORK","GameFontNormalLarge")
    title:SetPoint("TOPLEFT",16,-16)
    title:SetText("NativeVersus")
    for i,option in ipairs(options) do
        local key,label=option[1],option[2]
        local check=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate")
        check:SetPoint("TOPLEFT",16+math.floor((i-1)/7)*230,-42-((i-1)%7)*27)
        local text=check:CreateFontString(nil,"ARTWORK","GameFontHighlight")
        text:SetPoint("LEFT",check,"RIGHT",3,0)
        text:SetText(label)
        check:SetScript("OnClick",function(self)
            local on=self:GetChecked() and "on" or "off"
            if key=="enabled" then run(on=="on" and "enable" or "disable")
            elseif key=="locked" then run(on=="on" and "lock" or "unlock")
            elseif key=="diagnostics" then run("diagnostics "..on)
            else run("set "..key.." "..on) end
            S:refresh()
        end)
        self.controls[key]=check
    end
    local function numeric(key, name, x, y)
        local text=panel:CreateFontString(nil,"ARTWORK","GameFontNormal")
        text:SetPoint("TOPLEFT",x,y)
        text:SetText(name)
        local edit=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
        edit:SetPoint("TOPLEFT",x+4,y-22)
        edit:SetSize(85,26)
        edit:SetAutoFocus(false)
        edit:SetNumeric(true)
        edit:SetScript("OnEnterPressed",function(self)
            run("set "..key.." "..self:GetText())
            self:ClearFocus()
            S:refresh()
        end)
        edit:SetScript("OnEscapePressed",function(self) self:ClearFocus();S:refresh() end)
        self.controls[key]=edit
    end
    numeric("frameWidth","Frame width",16,-243)
    numeric("frameHeight","Frame height",146,-243)
    numeric("rowsPerColumn","Rows per column",276,-243)
    numeric("spell","Reference spell ID (0 = off)",16,-300)
    local function button(text,x,y,command)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetSize(94,24)
        b:SetPoint("TOPLEFT",x,y)
        b:SetText(text)
        b:SetScript("OnClick",function() run(command);S:refresh() end)
    end
    button("Preview 10",16,-361,"preview 10")
    button("Preview 15",116,-361,"preview 15")
    button("Preview 40",216,-361,"preview 40")
    button("Stop preview",316,-361,"preview off")
    button("Reset position",16,-393,"reset")
    button("Diagnostics",116,-393,"diagnostics show")
    local hint=panel:CreateFontString(nil,"ARTWORK","GameFontDisableSmall")
    hint:SetPoint("TOPLEFT",16,-428)
    hint:SetWidth(390)
    hint:SetJustifyH("LEFT")
    hint:SetText("Use /nv for scale, row gap, inactive opacity and sorting. Columns are visual groups, not actual enemy raid subgroups.")
    panel:SetScript("OnShow",function() S:refresh() end)
    self.category=Settings.RegisterCanvasLayoutCategory(panel,"NativeVersus")
    Settings.RegisterAddOnCategory(self.category)
end
function S:open()
    if self.category and Settings.OpenToCategory then Settings.OpenToCategory(self.category:GetID())
    else print("NativeVersus: Use /nv for settings.") end
end
