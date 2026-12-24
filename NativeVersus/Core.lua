local _, V = ...
-- NativeSuite Modern tokens; keep in sync with docs/ui-style.md.
V.modern = {
    surface = {22/255, 23/255, 25/255, 1},
    border = {8/255, 9/255, 11/255, 1},
    header = {32/255, 34/255, 38/255, 1},
    control = {38/255, 40/255, 45/255, 1},
    input = {16/255, 17/255, 20/255, 1},
    text = {230/255, 232/255, 235/255, 1},
    muted = {169/255, 173/255, 179/255, 1},
    accent = {212/255, 184/255, 120/255, 1},
    focus = {166/255, 217/255, 217/255, 1},
}
V.flat = { bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1 }
V.defaults = { appearance = "native", raidSize = true, compact = false, enabled = true, locked = false, scale = 1, frameWidth = 72,
    frameHeight = 36, rowsPerColumn = 5, health = true, power = false, icons = false,
    objectives = true, recordMatches = true, composition = true, pressure = true, focusFire = true, range = true, spell = 0,
    sort = "scoreboard", diagnostics = false, roles = true, flags = true,
    rowGap = 0, inactiveOpacity = 30 }
V.stats = {}
function V.note(key)
    if V.db and V.db.diagnostics then
        V.stats[key] = (V.stats[key] or 0) + 1
    end
end
function V.plain(value, kind)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == kind then return value end
end
function V.call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then V.note("API rejected"); return nil end
    return a, b
end
function V.read(fn, kind, ...)
    return V.plain(V.call(fn, ...), kind)
end
local separator = Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
function V.fullName(name)
    name = V.plain(name, "string")
    if not name then return end
    local i,j = name:find(separator,1,true)
    if not i then i,j = name:find("[%s%-]+") end
    if i and i>1 and j<#name then
        return name:sub(1,i-1)..separator..name:sub(j+1)
    end
end
function V.unitName(unit)
    local first, last = V.call(UnitName, unit)
    local restricted = issecretvalue(first) or issecretvalue(last)
    first, last = V.plain(first, "string"), V.plain(last, "string")
    local full = V.fullName(first)
    if not full and first and last and first ~= "" and last ~= "" then
        full = first .. separator .. last
    end
    return full, restricted
end
function V.initDB()
    if type(NativeVersusDB) ~= "table" then NativeVersusDB = {} end
    V.db = NativeVersusDB
    for k, value in pairs(V.defaults) do
        if type(V.db[k]) ~= type(value) then V.db[k] = value end
    end
    if V.db.appearance ~= "modern" then V.db.appearance = "native" end
    if V.db.spell<0 or V.db.spell>2147483647 or V.db.spell%1~=0 then V.db.spell=0 end
    V.db.frameWidth = math.floor(math.max(72, math.min(200, V.db.frameWidth)))
    V.db.frameHeight = math.floor(math.max(36, math.min(64, V.db.frameHeight)))
    V.db.rowsPerColumn = math.floor(math.max(3, math.min(10, V.db.rowsPerColumn)))
    V.db.scale = math.max(.6, math.min(1.5, V.db.scale))
    V.db.rowGap = math.floor(math.max(0, math.min(8, V.db.rowGap)))
    V.db.inactiveOpacity = math.floor(math.max(20, math.min(40, V.db.inactiveOpacity)))
end
function V.color(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
    if c then return c.r, c.g, c.b end
    return .8, .8, .8
end
