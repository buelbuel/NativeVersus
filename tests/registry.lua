-- Run from repository root: lua tests/registry.lua
local V={}
assert(loadfile("NativeVersus/Registry.lua"))("NativeVersus",V)
local R=V.Registry
local function row(index,name,guid,team,class)
    return {index=index,name=name,guid=guid,team=team,class=class or "PRIEST"}
end
local function snapshot(guid)
    return {row(1,"Friend One","F",0),row(2,"Enemy One",guid,1),row(3,"Enemy Two","E2",1)}
end
R:replace(snapshot("E1"),0,"scoreboard")
assert(R.friendCount==1 and R.enemyCount==2)
assert(#R.rows==2 and R:find("E1","Enemy One")==R.rows[1])
assert(R:find("E2","Enemy One")==nil)
assert(R:find("other","Enemy One")==nil)
assert(R:find(nil,"Enemy")==nil)
R:replace(snapshot(nil),0,"stable")
assert(R:find("E1",nil)==R.rows[1])
R.rows[1].hp=.5
R.rows[1].localSeen=true
R:clearLive()
assert(R.rows[1].hp==nil and R.rows[1].localSeen==nil)
R:replace({row(1,"Friend One","F",0),row(2,"Enemy Two","E2",1),row(3,"Enemy One","E1",1),row(4,"New Enemy","E3",1)},0,"stable")
assert(R.rows[1].name=="Enemy One" and R.rows[3].name=="New Enemy")
R:replace({row(1,"Friend One","F",0),row(2,"Enemy Two","E2",1)},0,"stable")
assert(#R.rows==1 and R:find("E1",nil)==nil)
R:replace({row(1,"Friend One","F",0),row(2,"Duplicate Name",nil,1),row(3,"Duplicate Name",nil,1)},0,"stable")
assert(#R.rows==0 and R.unknown==2 and R:find(nil,"Duplicate Name")==nil)
R:replace({row(1,"Friend One","F",0),row(2,"Duplicate Name","E1",1),row(3,"Duplicate Name","E2",1)},0,"stable")
assert(#R.rows==2 and R:find(nil,"Duplicate Name")==nil and R:find("E1",nil)~=R:find("E2",nil))
R:reset()
assert(#R.rows==0 and R.enemyCount==0 and next(R.knownGUID)==nil)
print("NativeVersus registry: all assertions passed")
