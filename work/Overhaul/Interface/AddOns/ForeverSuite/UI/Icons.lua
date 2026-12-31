local _, FS = ...

FS.menuAtlas = "Interface\\AddOns\\ForeverSuite\\Assets\\Menu\\FantasyAtlas.png"
local CELL, COLUMNS, ATLAS_WIDTH, ATLAS_HEIGHT = 36, 27, 1024, 512
local names = {
    "Character", "Professions", "Spells", "Talents", "Achievements", "Quests",
    "Guild", "Social", "Groups", "PVP", "Collections", "Guide", "Map", "Store",
    "Menu", "Help", "Legacy", "Housing", "Reputation", "Skills", "Currency",
    "Statistics", "Enemy", "Equipment", "Friendly", "Bags", "Vendor", "Gear",
    "UnitFrames", "ActionBars", "Nameplates", "Loot", "Buffs", "Cooldowns",
    "Combat", "AuctionHouse", "Chat", "QoL", "Bank", "Bindings", "Mail",
    "MinimapButtons", "GearAdvisor", "Pet",
    "Grid", "Star", "Potion", "Ammo", "Gem", "Junk", "Stock", "Keys", "Mounts", "Category",
}
local columns = {}
for index, name in ipairs(names) do
    columns[name] = index - 1
end
columns.TalentAdvisor=columns.Talents
columns.LootFeed=columns.Loot

-- Only ForeverSuite's decorative regions are registered here.
local icons = setmetatable({}, { __mode = "k" })

local function paint(texture, state, theme)
    -- Rows 0-4 contain the built-in finishes. The sixth is silver so community
    -- palettes can supply their exact color without another texture.
    local custom=type(theme)=="table" and theme or (state.preview==nil and FS.Themes.custom)
    if custom then theme=5 end
    if state.paintedTheme==theme and state.tint==custom then return end
    if custom then texture:SetVertexColor(unpack(custom.accent))
    elseif state.tint then texture:SetVertexColor(1,1,1,1) end
    state.tint=custom
    local x = state.index % COLUMNS * CELL
    local y = (theme * 2 + math.floor(state.index / COLUMNS)) * CELL
    texture:SetTexCoord(
        (x + .5) / ATLAS_WIDTH, (x + CELL - .5) / ATLAS_WIDTH,
        (y + .5) / ATLAS_HEIGHT, (y + CELL - .5) / ATLAS_HEIGHT
    )
    state.paintedTheme = theme
end

function FS:SetMenuIcon(texture, name, previewTheme)
    local index = columns[name] or columns.Menu
    local state = icons[texture]
    if not state then
        state = {}
        icons[texture] = state
        texture:SetTexture(FS.menuAtlas)
    end
    if state.index ~= index then
        state.index = index
        state.paintedTheme = nil
    end
    state.preview = previewTheme
    paint(texture, state, previewTheme or self.Themes:Current() or 0)
end

function FS:ClearMenuIcon(texture)
    if not icons[texture] then return end
    if icons[texture].tint then texture:SetVertexColor(1,1,1,1) end
    icons[texture] = nil
    texture:SetTexCoord(0, 1, 0, 1)
end

function FS:RefreshMenuIcons(theme)
    for texture, state in pairs(icons) do
        if not state.preview then
            paint(texture, state, theme or 0)
        end
    end
end
