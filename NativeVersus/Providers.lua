local _, V = ...
local P, R = {}, V.Registry
V.Providers = P
P.plates = {}
local function numberField(t, key) return V.plain(t[key], "number") end
local function textField(t, key) return V.plain(t[key], "string") end
local flagSpells = {23333, 23335}
local function flagCarrier(unit)
    if not C_UnitAuras or not C_UnitAuras.GetUnitAuraBySpellID then return end
    for _, spell in ipairs(flagSpells) do
        local aura = V.plain(V.call(C_UnitAuras.GetUnitAuraBySpellID, unit, spell), "table")
        if aura and numberField(aura, "spellId") == spell then return true end
    end
end
function P:scoreboard()
    local n = V.read(GetNumBattlefieldScores, "number")
    local team = V.read(GetBattlefieldArenaFaction, "number")
    if not n or (team ~= 0 and team ~= 1) or not C_PvP or not C_PvP.GetScoreInfo then
        V.note("scoreboard unavailable"); return false
    end
    local scores = {}
    local incomplete = false
    for i = 1, math.min(n, 200) do
        local s = V.plain(V.call(C_PvP.GetScoreInfo, i), "table")
        if s then
            local entry = { index = i, name = V.fullName(textField(s, "name")),
                guid = textField(s, "guid"), team = numberField(s, "faction"),
                class = textField(s, "classToken") }
            local role = numberField(s, "roleAssigned")
            if role ~= nil and Enum and Enum.LFGRole and role == Enum.LFGRole.Healer then
                entry.healer = true
            end
            if entry.guid == "" then entry.guid = nil end
            if entry.team ~= 0 and entry.team ~= 1 then incomplete = true end
            scores[#scores + 1] = entry
        else
            incomplete = true
        end
    end
    if incomplete then V.note("scoreboard partial"); return false end
    if n == 0 or #scores == 0 then V.note("scoreboard empty"); return false end
    if n > 200 then V.note("scoreboard capped"); return false end
    -- The native scoreboard may be filtered; never alter its selected faction.
    -- Do not replace a known roster with a one-team-only snapshot.
    local friendly, enemy = 0, 0
    for _, s in ipairs(scores) do
        if s.team == team then friendly = friendly + 1 else enemy = enemy + 1 end
    end
    if friendly == 0 or enemy == 0 then
        V.note("scoreboard one team"); return false
    end
    local sort = InCombatLockdown() and "stable" or V.db.sort
    R:replace(scores, team, sort)
    V.note("scoreboard readable")
    return true
end
function P:seedPlates()
    local frames = C_NamePlate and V.plain(V.call(C_NamePlate.GetNamePlates), "table")
    if not frames then V.note("nameplate seed unavailable"); return end
    -- Merge with event observations; restricted frame access must not erase them.
    for _, frame in ipairs(frames) do
        if not (issecretvalue and issecretvalue(frame)) and
            V.read(frame.IsForbidden, "boolean", frame) ~= true then
            local token = V.read(frame.GetUnit, "string", frame)
            if token and token:match("^nameplate%d+$") then self.plates[token] = true end
        end
    end
end
function P:matchUnit(unit)
    if V.read(UnitExists, "boolean", unit) ~= true
        or V.read(UnitIsPlayer, "boolean", unit) ~= true then return end
    -- The scoreboard establishes enemy membership. Attackability is not required
    -- because dead, immune, or otherwise non-attackable players still belong to it.
    local guid = V.read(UnitGUID, "string", unit)
    if guid == "" then guid = nil end
    return R:find(guid, V.unitName(unit))
end
function P:observe(unit, localSource, friendlyTarget)
    local row = self:matchUnit(unit)
    if not row then return end
    V.note("matched hostile unit")
    if localSource then row.localSeen = true else row.tracked = true end
    if unit:match("^nameplate%d+$") then row.plate = true end
    if unit == "target" then row.target = true end
    if unit == "focus" then row.focus = true end
    if friendlyTarget then row.targets = (row.targets or 0) + 1 end
    -- Keep only the readable unit token, never store restricted combat values.
    if not row.unit then
        row.unit = unit
        if V.db.flags then row.flag = flagCarrier(unit) end
        if V.db.roles then row.observedHealer = V.read(UnitGroupRolesAssigned, "string", unit) == "HEALER" end
    end
    if row.dead == nil then row.dead = V.read(UnitIsDeadOrGhost, "boolean", unit) end
    if row.range == nil and not row.dead and V.db.range and V.db.spell > 0 and C_Spell then
        row.range = V.read(C_Spell.IsSpellInRange, "boolean", V.db.spell, unit)
    end
    if V.db.pressure and V.read(UnitIsUnit, "boolean", unit .. "target", "player") == true then
        row.pressure = true
    end
end
function P:refreshUnits()
    R:clearLive()
    self:observe("target", true, V.db.focusFire)
    self:observe("focus", true, false)
    self:observe("mouseover", true, false)
    for unit in pairs(self.plates) do
        if V.read(UnitExists, "boolean", unit) == false then
            self.plates[unit] = nil
        else
            self:observe(unit, true, false)
        end
    end
    -- Group sources also support tracked presence when the count is hidden.
    if IsInRaid() then
        local n = V.read(GetNumGroupMembers, "number") or 0
        for i = 1, math.min(n, 40) do
            local u = "raid" .. i
            if V.read(UnitIsUnit, "boolean", u, "player") == false then
                self:observe(u .. "target", false, V.db.focusFire)
            end
        end
    else
        local n = V.read(GetNumSubgroupMembers, "number") or 0
        for i = 1, math.min(n, 4) do self:observe("party" .. i .. "target", false, V.db.focusFire) end
    end
end
