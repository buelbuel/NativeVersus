local _, V = ...
V.defaults = { enabled = true, locked = false, scale = 1, width = 300,
    rowHeight = 22, maxRows = 15, health = true, power = false, icons = true,
    composition = true, pressure = true, focusFire = true, range = true, spell = 0,
    sort = "scoreboard", diagnostics = false, roles = true, flags = true,
    rowGap = 1, inactiveOpacity = 78 }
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
    V.db.width = math.max(240, math.min(540, V.db.width))
    V.db.rowHeight = math.max(18, math.min(36, V.db.rowHeight))
    V.db.maxRows = math.floor(math.max(5, math.min(40, V.db.maxRows)))
    V.db.scale = math.max(.6, math.min(1.5, V.db.scale))
    V.db.rowGap = math.floor(math.max(0, math.min(8, V.db.rowGap)))
    V.db.inactiveOpacity = math.floor(math.max(30, math.min(100, V.db.inactiveOpacity)))
end
function V.color(class)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class or ""]
    if c then return c.r, c.g, c.b end
    return .8, .8, .8
end
