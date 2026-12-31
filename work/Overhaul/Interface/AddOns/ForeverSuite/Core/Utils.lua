local _, FS = ...
-- Diagnostics must remain safe if an API or a plugin throws a non-string
-- error. Never invoke a foreign __tostring or store a restricted value.
function FS:ErrorText(value)
    if issecretvalue and issecretvalue(value) then return "Restricted error" end
    if type(value)~="string" then return "Unknown error ("..type(value)..")" end
    return (value:sub(1,240):gsub("[|%c]"," "))
end

function FS:Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cffaa91ffForeverSuite 2.0 Beta|r   " .. tostring(message))
    end
end

-- Profile snapshots and undo contain plain, acyclic settings tables.
local function copy(value)
    if type(value)~="table" then return value end
    local result={}
    for k,v in pairs(value) do result[k]=copy(v) end
    return result
end
local function equal(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" then return false end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
FS.CopySettings,FS.SameSettings=copy,equal

function FS:ApplyDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then target[key] = {} end
            self:ApplyDefaults(target[key], value)
        elseif type(target[key]) ~= type(value) then
            target[key] = value
        end
    end
end
