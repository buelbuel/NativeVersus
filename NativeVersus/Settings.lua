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
        if key=="spell" then control:SetText(tostring(V.db[key]))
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
    local spellLabel=panel:CreateFontString(nil,"ARTWORK","GameFontNormal")
    spellLabel:SetPoint("TOPLEFT",16,-243)
    spellLabel:SetText("Reference spell ID (0 = disabled)")
    local edit=CreateFrame("EditBox",nil,panel,"InputBoxTemplate")
    edit:SetPoint("TOPLEFT",20,-266)
    edit:SetSize(125,26)
    edit:SetAutoFocus(false)
    edit:SetNumeric(true)
    edit:SetScript("OnEnterPressed",function(self)
        run("set spell "..self:GetText())
        self:ClearFocus()
        S:refresh()
    end)
    edit:SetScript("OnEscapePressed",function(self) self:ClearFocus();S:refresh() end)
    self.controls.spell=edit
    local function button(text,x,y,command)
        local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate")
        b:SetSize(115,24)
        b:SetPoint("TOPLEFT",x,y)
        b:SetText(text)
        b:SetScript("OnClick",function() run(command);S:refresh() end)
    end
    button("Preview 10",16,-310,"preview 10")
    button("Preview 40",137,-310,"preview 40")
    button("Stop preview",258,-310,"preview off")
    button("Reset position",16,-342,"reset")
    button("Diagnostics",137,-342,"diagnostics show")
    local hint=panel:CreateFontString(nil,"ARTWORK","GameFontDisableSmall")
    hint:SetPoint("TOPLEFT",16,-377)
    hint:SetWidth(390)
    hint:SetJustifyH("LEFT")
    hint:SetText("Use /nv for width, scale, row height, row gap, inactive opacity, visible rows and sorting. Role and flag indicators require readable game data.")
    panel:SetScript("OnShow",function() S:refresh() end)
    self.category=Settings.RegisterCanvasLayoutCategory(panel,"NativeVersus")
    Settings.RegisterAddOnCategory(self.category)
end
function S:open()
    if self.category and Settings.OpenToCategory then Settings.OpenToCategory(self.category:GetID())
    else print("NativeVersus: Use /nv for settings.") end
end
