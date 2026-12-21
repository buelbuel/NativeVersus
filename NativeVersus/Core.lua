local _, V = ...
V.defaults = { appearance = "native", compact = false, enabled = true, locked = false, scale = 1, frameWidth = 112,
    frameHeight = 42, rowsPerColumn = 5, health = true, power = false, icons = true,
    objectives = true, recordMatches = true, composition = true, pressure = true, focusFire = true, range = true, spell = 0,
    sort = "scoreboard", diagnostics = false, roles = true, flags = true,
    rowGap = 1, inactiveOpacity = 85 }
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
function V.fullName(name)
    name = V.plain(name, "string")
    -- Forever names have a first name and surname. Never use a short name as identity.
    if name and name:match("^%S+[%s%-]+%S") then return name end
end
function V.unitName(unit)
    local first, last = V.call(UnitName, unit)
    first, last = V.plain(first, "string"), V.plain(last, "string")
    if V.fullName(first) then return first end
    if first and last and first ~= "" and last ~= "" then
        return first .. (V.plain(CHARACTERNAME_SURNAME_SEPARATOR, "string") or " ") .. last
    end
    return V.fullName(V.call(GetUnitName, unit, true))
end
function V.initDB()
    if type(NativeVersusDB) ~= "table" then NativeVersusDB = {} end
    V.db = NativeVersusDB
    for k, value in pairs(V.defaults) do
        if type(V.db[k]) ~= type(value) then V.db[k] = value end
    end
    if V.db.appearance~="modern" then V.db.appearance="native" end
    if V.db.spell<0 or V.db.spell>2147483647 or V.db.spell%1~=0 then V.db.spell=0 end
    V.db.frameWidth = math.floor(math.max(104, math.min(200, V.db.frameWidth)))
    V.db.frameHeight = math.floor(math.max(32, math.min(64, V.db.frameHeight)))
    V.db.rowsPerColumn = math.floor(math.max(3, math.min(10, V.db.rowsPerColumn)))
    V.db.scale = math.max(.6, math.min(1.5, V.db.scale))
    V.db.rowGap = math.floor(math.max(0, math.min(8, V.db.rowGap)))
    V.db.inactiveOpacity = math.floor(math.max(30, math.min(100, V.db.inactiveOpacity)))
end
function V.color(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
    if c then return c.r, c.g, c.b end
    return .8, .8, .8
end
