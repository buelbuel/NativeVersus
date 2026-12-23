local _,V=...
local S={}
V.Settings=S
local function run(command) SlashCmdList.NATIVEVERSUS(command) end

-- Enumerate only when Settings asks for the menu. A saved manual ID
-- remains selectable even when the spellbook is temporarily unavailable.
local function Spells()
    local choices,seen={},{}
    local book=C_SpellBook
    local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local count=book and bank and C_Spell and V.read(book.GetNumSpellBookSkillLines,"number")
    for line=1,count or 0 do
        local info=V.read(book.GetSpellBookSkillLineInfo,"table",line)
        if info and issecrettable and issecrettable(info) then info=nil end
        local offset=info and V.plain(info.itemIndexOffset,"number")
        local size=info and V.plain(info.numSpellBookItems,"number")
        if offset and size then
            for slot=offset+1,offset+size do
                local item=V.read(book.GetSpellBookItemInfo,"table",slot,bank)
                if item and issecrettable and issecrettable(item) then item=nil end
                local id=item and V.plain(item.spellID,"number")
                local name=item and V.plain(item.name,"string")
                if id and id>0 and name and name~="" and not seen[id]
                    and V.plain(item.isPassive,"boolean")==false
                    and V.plain(item.isOffSpec,"boolean")==false
                    and V.read(book.IsSpellKnown,"boolean",id,bank)
                    and V.read(C_Spell.IsSpellHarmful,"boolean",id)
                    and V.read(C_Spell.SpellHasRange,"boolean",id) then
                    seen[id]=true
                    choices[#choices+1]={id,name.." ("..id..")"}
                end
            end
        end
    end
    local saved=V.db.spell
    if saved>0 and not seen[saved] then
        local name=C_Spell and V.read(C_Spell.GetSpellName,"string",saved)
        choices[#choices+1]={saved,(name or "Saved spell").." ("..saved..")"}
    end
    table.sort(choices,function(a,b) return a[2]<b[2] end)
    table.insert(choices,1,{0,"None"})
    return choices
end

function S:create()
    local category,layout=Settings.RegisterVerticalLayoutCategory("NativeVersus")
    self.category=category
    self.controls={}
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
        self.controls[key]=proxy
        if choices then
            Settings.CreateDropdown(category,proxy,function()
                local list=Settings.CreateControlTextContainer()
                local options=type(choices)=="function" and choices() or choices
                for _,item in ipairs(options) do list:Add(item[1],item[2]) end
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
    Control("appearance","Appearance","Style the roster, objectives and history.",nil,nil,nil,
        {{"native","Native"},{"modern","Modern"}})
    Control("raidSize","Match raid frame size","Use the friendly raid dimensions from Edit Mode. Disable to use the width and height below.")
    Control("compact","Compact mode","Use 72 × 36 rows with no gaps and hide team composition. Your custom dimensions are preserved.")
    Control("frameWidth","Frame width","Width of each enemy frame.",72,200,2)
    Control("frameHeight","Frame height","Height of each enemy frame.",36,64,2)
    Control("rowsPerColumn","Rows per column","Visual columns, not actual enemy raid subgroups.",3,10,1)
    Control("rowGap","Frame spacing","Space between consecutive enemy frames within a column.",0,8,1)
    Control("scale","Scale","Scale the whole roster.",.6,1.5,.1)
    Control("inactiveOpacity","Inactive opacity","Opacity of enemies not currently observed.",20,40,5)
    Control("health","Health bars","Show health when the game exposes it.")
    Control("power","Power bars","Show available power using the native resource texture.")
    Control("icons","Class icons","Show the class next to the name.")
    Header("PvP indicators")
    Control("roles","Healer indicators","Show confirmed healer roles.")
    Control("flags","Flag carrier indicators","Show observed Warsong Gulch flag auras.")
    Control("focusFire","Friendly target count","Show the number of allies in the tooltip who are targeting an enemy.")
    Control("pressure","Incoming targeting","Show targeting activity in the tooltip.")
    Control("range","Spell range indicator","Fade confirmed out-of-range enemies. Unreadable range is not treated as out of range.")
    Control("spell","Reference spell","Choose a known offensive spell with a range check. None leaves range unknown. You can also use /nv set spell <ID>.",nil,nil,nil,Spells)
    Header("Battlegrounds")
    Control("objectives","Battleground objectives","Show available team scores and your objective statistics below the roster.")
    Control("recordMatches","Record completed matches","Keep the last 100 completed battlegrounds on this character. Disabling recording keeps existing history.")
    Button("Match history","Open","history","Review this character's completed matches.")
    Button("This session","Open","session","Review matches since login or UI reload.")
    Header("Preview")
    Button("Preview 10 players","Preview","preview 10","Preview a ten-player roster.")
    Button("Preview 15 players","Preview","preview 15","Preview a fifteen-player roster.")
    Button("Preview 40 players","Preview","preview 40","Preview a forty-player roster.")
    Button("Close preview","Close","preview off","Close the example roster.")
    Control("diagnostics","Runtime diagnostics","Collect optional API availability counters.")
    Header("Reset")
    Button("Reset settings","Reset","defaults","Restore roster options and clear the reference spell. Keeps the roster position.")
    Button("Reset position","Reset","reset","Restore the default anchor.")
    Settings.RegisterAddOnCategory(category)
end
function S:open()
    if self.category then Settings.OpenToCategory(self.category:GetID()) end
end
