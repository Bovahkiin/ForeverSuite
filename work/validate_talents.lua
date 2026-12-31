-- Validates every Talent Advisor catalog and guide build. Run from the repository root.
-- Exits with status 1 when a problem is found, so it can be a CI step.
local classes = { "WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID" }
local presets = { Strength=true, Agility=true, Caster=true, Healer=true, Tank=true }   -- Gear Advisor scales
local goals = { Leveling=true, Dungeons=true, Raids=true, PvP=true, PvE=true }
local urlPattern = "^https://www%.icy%-veins%.com/wow%-forever/[%w%-%/]+$"              -- same shape the addon accepts
local totalNodes, totalBuilds, problems, versions = 0, 0, {}, {}
local function bad(class, what) problems[#problems+1] = class .. ": " .. what end
print(string.format("%-8s %6s %6s  %s", "class", "nodes", "builds", "points per build (min-max)"))
for _, class in ipairs(classes) do
  local FS = { TalentCatalogLoaders = {} }
  assert(loadfile((os.getenv("FS2_CATALOG") or "work/Overhaul/Interface/AddOns/ForeverSuite/Modules/TalentAdvisor/Data") .. "/" .. class .. ".lua"))("ForeverSuite", FS)
  local c = FS.TalentCatalogLoaders[class](); versions[c.version] = true
  if c.class ~= class then bad(class, "catalog.class is " .. tostring(c.class)) end
  local n, codes, nodeCount = c.nodes, {}, 0
  for id, node in pairs(n) do
    nodeCount = nodeCount + 1
    if node.id ~= id then bad(class, "node key/id mismatch " .. id) end
    if type(node.name) ~= "string" or node.name == "" or node.name:find("[|%c]") then bad(class, "bad name on node " .. id) end
    if type(node.max) ~= "number" or node.max < 1 then bad(class, "bad max on " .. tostring(node.name)) end
    if type(node.gate) ~= "number" or type(node.pre) ~= "number" or type(node.preRank) ~= "number" then bad(class, "gate/pre/preRank not numeric on " .. tostring(node.name)) end
    if node.pre ~= 0 then
      local p = n[node.pre]
      if not p then bad(class, node.name .. " requires missing node " .. node.pre)
      elseif node.preRank < 1 or node.preRank > p.max then bad(class, node.name .. " preRank " .. node.preRank .. " exceeds " .. p.name .. " max " .. p.max)
      elseif p.group ~= node.group then bad(class, node.name .. " prerequisite is in another tree") end
    end
    if node.group < 1 or node.group > #c.groups then bad(class, "group out of range on " .. node.name) end
    if type(node.spells) ~= "table" or #node.spells < 1 then bad(class, "no spell ids on " .. node.name) end
    if type(node.icon) ~= "number" then bad(class, "icon not numeric on " .. node.name) end
    codes[node.code] = (codes[node.code] or 0) + 1
  end
  for code, k in pairs(codes) do if k > 1 then bad(class, "duplicate node code " .. code) end end
  totalNodes = totalNodes + nodeCount
  local lo, hi, ids, names = 99, 0, {}, {}
  if type(c.builds) ~= "table" or #c.builds == 0 then bad(class, "no guide builds found") end
  for _, b in ipairs(c.builds) do
    totalBuilds = totalBuilds + 1
    if ids[b.id] then bad(class, "duplicate build id " .. b.id) end; ids[b.id] = true
    if names[b.name] then bad(class, "duplicate build name " .. b.name) end; names[b.name] = true
    if b.class ~= class or b.version ~= c.version or b.origin ~= "guide" then bad(class, b.id .. ": class/version/origin mismatch") end
    if not goals[b.goal] then bad(class, b.id .. ": goal " .. tostring(b.goal)) end
    if not presets[b.scale] then bad(class, b.id .. ": stat scale " .. tostring(b.scale) .. " is not a Gear Advisor preset") end
    if type(b.source) ~= "string" or not b.source:match(urlPattern) then bad(class, b.id .. ": source URL would be rejected when saving or sharing: " .. tostring(b.source)) end
    if type(b.author) ~= "string" or b.author == "" then bad(class, b.id .. ": no author recorded") end
    if b.checked ~= c.checked then bad(class, b.id .. ": checked date " .. tostring(b.checked) .. " differs from catalog " .. tostring(c.checked)) end
    if type(b.order) ~= "table" or #b.order < 1 or #b.order > 51 then bad(class, b.id .. ": order length " .. tostring(b.order and #b.order)) else
      lo, hi = math.min(lo, #b.order), math.max(hi, #b.order)
      local ranks = {}
      for i, id in ipairs(b.order) do
        local node = n[id]
        if not node then bad(class, b.id .. ": point " .. i .. " is not a talent of this class") break end
        if (ranks[id] or 0) >= node.max then bad(class, b.id .. ": point " .. i .. " exceeds max rank of " .. node.name) break end
        local spent = 0; for nid, r in pairs(ranks) do if n[nid].group == node.group then spent = spent + r end end
        if spent < node.gate then bad(class, b.id .. ": point " .. i .. " (" .. node.name .. ") needs " .. node.gate .. " points in its tree, has " .. spent) break end
        if node.pre ~= 0 and (ranks[node.pre] or 0) < node.preRank then bad(class, b.id .. ": point " .. i .. " (" .. node.name .. ") prerequisite not met") break end
        ranks[id] = (ranks[id] or 0) + 1
      end
    end
    for id in pairs(b.optional or {}) do if not n[id] then bad(class, b.id .. ": flexible choice is not a talent") end end
  end
  print(string.format("%-8s %6d %6d  %d-%d", class, nodeCount, #c.builds, lo, hi))
end
local vs = {}; for v in pairs(versions) do vs[#vs+1] = v end
if #vs ~= 1 then bad("ALL", "catalog versions disagree across classes: " .. table.concat(vs, ",")) end
print(string.format("\nTOTAL nodes=%d builds=%d | catalog versions in use: %s", totalNodes, totalBuilds, table.concat(vs, ",")))
print(#problems == 0 and "NO DATA PROBLEMS FOUND" or (#problems .. " PROBLEM(S):"))
for i = 1, math.min(#problems, 25) do print("  - " .. problems[i]) end
os.exit(#problems == 0 and 0 or 1)
