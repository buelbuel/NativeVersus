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
    local changed,header = R:replace(scores, team, sort)
    V.note("scoreboard readable")
    return true,changed,header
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
    local exists=V.call(UnitExists,unit)
    if issecretvalue(exists) then return nil,"restricted" end
    if not exists then return end
    local player=V.call(UnitIsPlayer,unit)
    if issecretvalue(player) then return nil,"restricted" end
    if not player then return end
    -- The scoreboard establishes enemy membership. Attackability is not required
    -- because dead, immune, or otherwise non-attackable players still belong to it.
    local raw = V.call(UnitGUID, unit)
    local guid = V.plain(raw, "string")
    if guid == "" then guid = nil end
    local name, hidden = V.unitName(unit)
    local row = R:find(guid, name)
    if row then return row, guid and R.byGUID[guid] and "guid" or "name" end
    if hidden or issecretvalue(raw) then return nil, "restricted" end
    return nil, (name or guid) and "unmatched" or "missing"
end
local priority={target=1,focus=2,mouseover=3}
local function rank(unit)
    return priority[unit] or (P.plates[unit] and 4 or 5)
end
local function observe(row,unit)
    local localSource=priority[unit] or P.plates[unit]
    local friendlyTarget=V.db.focusFire and (unit=="target" or not localSource)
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

-- A token can change owners, and several tokens can observe one enemy.
-- Rebuild the union of the old and new owners once per event batch.
local owners,dirty,changed,group={},{},{},{}
local detected=0
local retry={}
function P:resetUnits()
    wipe(owners);wipe(dirty);wipe(retry);wipe(changed);wipe(group)
    detected=0
end
function P:mark(unit)
    if priority[unit] or self.plates[unit] or group[unit] or owners[unit] then dirty[unit]=true end
end
function P:markGroup()
    for unit in pairs(group) do dirty[unit]=true end
    wipe(group)
    local raid=IsInRaid()
    local n=V.read(raid and GetNumGroupMembers or GetNumSubgroupMembers,"number") or 0
    for i=1,math.min(n,raid and 40 or 4) do
        local member=(raid and "raid" or "party")..i
        if not raid or V.read(UnitIsUnit,"boolean",member,"player")~=true then
            local unit=member.."target"
            group[unit],dirty[unit]=true,true
        end
    end
end
function P:markAll()
    for unit in pairs(priority) do dirty[unit]=true end
    for unit in pairs(self.plates) do
        dirty[unit]=true
    end
    self:markGroup()
end
local function before(a,b)
    local x,y=rank(a),rank(b)
    return x<y or x==y and a<b
end
function P:flush(full)
    if not full and not next(dirty) then return end
    for unit in pairs(dirty) do
        local old=owners[unit]
        local current
        if priority[unit] or self.plates[unit] or group[unit] then current=self:matchUnit(unit) end
        if old and old~=current then
            changed[old]=true
            for i,token in ipairs(old.tokens) do
                if token==unit then table.remove(old.tokens,i);break end
            end
        end
        if current then
            changed[current]=true
            if old~=current then
                local tokens=current.tokens or {}
                current.tokens=tokens
                tokens[#tokens+1]=unit
                table.sort(tokens,before)
            end
        end
        owners[unit]=current
    end
    for row in pairs(changed) do
        if row.localSeen or row.tracked then detected=detected-1 end
        row.localSeen,row.tracked,row.unit,row.dead=nil,nil,nil,nil
        row.range,row.target,row.focus,row.pressure,row.targets,row.plate=nil,nil,nil,nil,nil,nil
        row.flag,row.observedHealer=nil,nil
        for _,unit in ipairs(row.tokens) do
            -- Tokens in this batch already passed the identity check above.
            if dirty[unit] or self:matchUnit(unit)==row then
                observe(row,unit)
            else
                retry[unit]=true
            end
        end
        if row.localSeen or row.tracked then detected=detected+1 end
    end
    wipe(dirty)
    dirty,retry=retry,dirty
    if full then V.UI:render()
    elseif next(changed) then V.UI:updateRows(changed,detected) end
    wipe(changed)
end

-- Range can change with movement without a unit event. Poll only matched
-- enemies and repaint only when the readable result changes.
function P:pollRange()
    if not V.db.range or V.db.spell<=0 or not C_Spell then return end
    for unit,row in pairs(owners) do
        if row.unit==unit and not row.dead then
            local range
            for _,token in ipairs(row.tokens) do
                if self:matchUnit(token)~=row then
                    dirty[token]=true
                    break
                end
                range=V.read(C_Spell.IsSpellInRange,"boolean",V.db.spell,token)
                if range~=nil then break end
            end
            if range~=row.range then dirty[unit]=true end
        end
    end
end
function P:checkMouseover()
    if owners.mouseover and V.read(UnitExists,"boolean","mouseover")~=true then dirty.mouseover=true end
end

-- Snapshot counts avoid counting frequent health events as distinct observations.
function P:report(say)
    local dead=V.read(UnitIsDeadOrGhost,"boolean","player")
    local names,guids,seen,inRange,out=0,0,0,0,0
    for _,row in ipairs(R.rows) do
        if row.name then names=names+1 end
        if row.guid then guids=guids+1 end
        if row.unit then seen=seen+1 end
        if row.range==true then inRange=inRange+1 elseif row.range==false then out=out+1 end
    end
    say(("Player %s, combat %s | enemies %d, full names %d, known GUIDs %d, seen %d"):format(
        dead==nil and "unknown" or dead and "dead" or "alive",InCombatLockdown() and "yes" or "no",R.enemyCount,names,guids,seen))
    local counts={guid=0,name=0,restricted=0,missing=0,unmatched=0}
    local function scan(tokens)
        local observed,matched=0,0
        for unit in pairs(tokens) do
            local row,reason=self:matchUnit(unit)
            if reason then
                counts[reason]=counts[reason]+1
                observed=observed+1
                if row then matched=matched+1 end
            end
        end
        return matched.."/"..observed
    end
    say(("Matched/observed tokens | target %s focus %s mouse %s plates %s group %s"):format(
        scan({target=true}),scan({focus=true}),scan({mouseover=true}),scan(self.plates),scan(group)))
    say(("GUID %d, name %d, restricted %d, unavailable %d, unmatched (includes allies) %d"):format(
        counts.guid,counts.name,counts.restricted,counts.missing,counts.unmatched))
    say(("Plate events +%d/-%d | spell %s, in %d, out %d | API rejections %d"):format(
        V.stats["event: NAME_PLATE_UNIT_ADDED"] or 0,V.stats["event: NAME_PLATE_UNIT_REMOVED"] or 0,
        V.db.range and V.db.spell or "off",inRange,out,V.stats["API rejected"] or 0))
end
