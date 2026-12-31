local B,E,C=FS.Beginner,FS.Extensions,FS.Compatibility
local index,each,read=E.SettingsIndex,FS.EachModule,C.WindowOption
local full=E:SettingsIndex()
local expected,owners={},{}
for _,row in ipairs(full) do
    expected[row.owner]=expected[row.owner] or {}
    table.insert(expected[row.owner],row)
    owners[row.owner]=true
end
for name in FS:EachModule() do owners[name]=true end
assert(expected.Typography and expected.Workbench and expected.Bags)
local function compare(rows,original,name)
    assert(#rows==#original,name)
    for i,r in ipairs(rows) do
        local old=original[i]
        assert(r.owner==name and r.id==old.id and r.key==old.key and r.text==old.text and r.label==old.label,r.id)
        if r.key~="" then assert(r.ref==old.ref and r.option.key==old.option.key,r.id) end
    end
end

local total,scoped,calls=0,0,0
for name in pairs(owners) do
    -- Simulate the former full-index path for the same card and profile.
    E.SettingsIndex=function() return full end
    local old=B:Options(name)
    E.SettingsIndex=index
    FS.EachModule=function() error("Walked all modules to open "..name) end
    C.WindowOption=function(self,owner,...)
        assert(owner==name,"Read "..owner.." for "..name)
        return read(self,owner,...)
    end
    local rows=E:SettingsIndex(name)
    compare(rows,expected[name] or {},name)
    E.SettingsIndex=function(self,owner)
        assert(owner==name,"Missing module scope")
        calls=calls+1
        return index(self,owner)
    end
    local before=calls
    compare(B:Options(name),old,name)
    assert(calls==before+1)
    E.SettingsIndex,FS.EachModule,C.WindowOption=index,each,read
    total,scoped=total+#full,scoped+#rows
end
assert(scoped==#full and scoped<total and #E:SettingsIndex("UnknownModule")==0)
local key=FS.modules.Bags.key
local previous=FS.db[key]
local replacement={}
for k,v in pairs(previous) do replacement[k]=v end
FS.db[key]=replacement
local options=B:Options("Bags")
assert(#options>0 and options[1].ref==replacement)
FS.db[key]=previous
assert(#E:SettingsIndex()==#full)
print("PASS: module settings match the full index in order and value without reading other modules or retaining old profiles")
