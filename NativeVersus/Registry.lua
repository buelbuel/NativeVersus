local _, V = ...
local R = {}
V.Registry = R
function R:reset()
    self.rows, self.byName, self.byGUID, self.knownGUID = {}, {}, {}, {}
    self.friendly, self.enemy, self.unknown = {}, {}, 0
    self.friendCount, self.enemyCount = 0, 0
end
R:reset()
local function addCount(counts, class)
    class = class or "UNKNOWN"
    counts[class] = (counts[class] or 0) + 1
end
local function countsChanged(a,b)
    for class,n in pairs(a) do if b[class]~=n then return true end end
    for class,n in pairs(b) do if a[class]~=n then return true end end
    return false
end
function R:replace(scores, team, sort)
    local friendly,enemy,unknown=self.friendly,self.enemy,self.unknown
    local old, rows, names, guids = {}, {}, {}, {}
    self.friendly, self.enemy, self.unknown = {}, {}, 0
    self.friendCount, self.enemyCount = 0, 0
    for i, row in ipairs(self.rows) do old[row.key] = i end
    local counts, guidCounts, enemyNames = {}, {}, {}
    for _, s in ipairs(scores) do
        if s.name then counts[s.name] = (counts[s.name] or 0) + 1 end
        if s.guid then guidCounts[s.guid] = (guidCounts[s.guid] or 0) + 1 end
    end
    for _, s in ipairs(scores) do
        if s.team == team then
            self.friendCount = self.friendCount + 1
            addCount(self.friendly, s.class)
        elseif (s.team == 0 or s.team == 1) and (team == 0 or team == 1) then
            self.enemyCount = self.enemyCount + 1
            addCount(self.enemy, s.class)
            local uniqueName = s.name and counts[s.name] == 1
            if s.guid and guidCounts[s.guid] ~= 1 then s.guid = nil end
            if uniqueName and s.guid then self.knownGUID[s.name] = s.guid end
            if uniqueName then
                enemyNames[s.name] = true
                s.guid = s.guid or self.knownGUID[s.name]
            end
            if uniqueName or s.guid then
                -- Full names remain the stable key if GUID visibility changes.
                s.key = uniqueName and ("name:" .. s.name) or ("guid:" .. s.guid)
                rows[#rows + 1] = s
                if uniqueName then names[s.name] = s end
                if s.guid then guids[s.guid] = s end
            else
                self.unknown = self.unknown + 1
            end
        else
            self.unknown = self.unknown + 1
        end
    end
    for name in pairs(self.knownGUID) do
        if not enemyNames[name] then self.knownGUID[name] = nil end
    end
    table.sort(rows, function(a, b)
        -- Keep established order across combat updates; new entries append.
        if sort == "stable" then
            local x, y = old[a.key] or math.huge, old[b.key] or math.huge
            if x ~= y then return x < y end
        elseif sort == "class" and a.class ~= b.class then
            return (a.class or "") < (b.class or "")
        end
        if sort == "name" or sort == "class" then
            if a.name ~= b.name then return (a.name or "") < (b.name or "") end
        end
        return a.index < b.index
    end)
    -- A score notification often only changes kills or honor. Keep the
    -- live token index and secure bindings for an identical roster.
    local same = #rows == #self.rows
    for i, row in ipairs(rows) do
        local prior = self.rows[i]
        if not prior or prior.key ~= row.key or prior.guid ~= row.guid or prior.name ~= row.name
            or prior.class ~= row.class or prior.healer ~= row.healer then
            same = false
            break
        end
    end
    if not same then self.rows, self.byName, self.byGUID = rows, names, guids end
    local header=unknown~=self.unknown or countsChanged(friendly,self.friendly) or countsChanged(enemy,self.enemy)
    return not same,header
end
function R:find(guid, name)
    local byGUID = guid and self.byGUID[guid]
    local byName = name and self.byName[name]
    if byGUID then
        if byName and byName ~= byGUID then return nil end
        return byGUID
    end
    if byName and guid and byName.guid and guid ~= byName.guid then return nil end
    return byName
end
