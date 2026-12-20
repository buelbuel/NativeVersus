local _,V=...
local S={}
V.Settings=S
local function run(command) SlashCmdList.NATIVEVERSUS(command) end

function S:create()
    local category,layout=Settings.RegisterVerticalLayoutCategory("NativeVersus")
    self.category=category
    local function Header(title)
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(title))
    end
    local function Control(key,title,description,low,high,step,choices)
        local default=V.defaults[key]
        local kind=type(default)
        local varType=kind=="boolean" and Settings.VarType.Boolean
            or kind=="number" and Settings.VarType.Number or Settings.VarType.String
        local proxy=Settings.RegisterProxySetting(category,"NativeVersus_"..key,varType,title,default,
            function() return V.db[key] end,
            function(value) V.setOption(key,value) end)
        if choices then
            Settings.CreateDropdown(category,proxy,function()
                local list=Settings.CreateControlTextContainer()
                for _,item in ipairs(choices) do list:Add(item[1],item[2]) end
                return list:GetData()
            end,description)
        elseif kind=="boolean" then
            Settings.CreateCheckbox(category,proxy,description)
        else
            Settings.CreateSlider(category,proxy,Settings.CreateSliderOptions(low,high,step),description)
        end
    end
    local function Button(title,text,command,description)
        layout:AddInitializer(CreateSettingsButtonInitializer(title,text,function() run(command) end,description,false))
    end
    Header("General")
    Control("enabled","Enable NativeVersus","Show enemy frames in battlegrounds.")
    Control("locked","Lock position","Prevent dragging the roster header.")
    Control("composition","Team composition","Show both teams' class counts.")
    Control("sort","Sort enemies","Roster positions remain fixed in combat.",nil,nil,nil,
        {{"scoreboard","Scoreboard"},{"class","Class"},{"name","Name"}})
    Header("Appearance")
    Control("frameWidth","Frame width","Width of each enemy frame.",104,200,2)
    Control("frameHeight","Frame height","Height of each enemy frame.",32,64,2)
    Control("rowsPerColumn","Rows per column","Visual columns, not actual enemy raid subgroups.",3,10,1)
    Control("rowGap","Frame spacing","Space between consecutive enemy frames within a column.",0,8,1)
    Control("scale","Scale","Scale the whole roster.",.6,1.5,.1)
    Control("inactiveOpacity","Inactive opacity","Opacity of enemies not currently observed.",30,100,5)
    Control("health","Health bars","Show health when the game exposes it.")
    Control("power","Power bars","Show available power using the native resource texture.")
    Control("icons","Class icons","Show the class next to the name.")
    Header("PvP indicators")
    Control("roles","Healer indicators","Show confirmed healer roles.")
    Control("flags","Flag carrier indicators","Show observed Warsong Gulch flag auras.")
    Control("focusFire","Friendly target count","Number of observed allies targeting an enemy.")
    Control("pressure","Incoming targeting","Highlight enemies observed targeting you.")
    Control("range","Spell range indicator","Strongly fade and label confirmed out-of-range enemies. Set a known offensive reference spell using /nv set spell <ID>. Unreadable range is not treated as out of range.")
    Header("Preview")
    Button("Preview 10 players","Preview","preview 10","Preview a ten-player roster.")
    Button("Preview 15 players","Preview","preview 15","Preview a fifteen-player roster.")
    Button("Preview 40 players","Preview","preview 40","Preview a forty-player roster.")
    Button("Close preview","Close","preview off","Close the example roster.")
    Button("Reset position","Reset","reset","Restore the default anchor.")
    Control("diagnostics","Runtime diagnostics","Collect optional API availability counters.")
    Settings.RegisterAddOnCategory(category)
end
function S:open()
    if self.category then Settings.OpenToCategory(self.category:GetID()) end
end
