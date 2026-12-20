local _, FS = ...

FS.locales.enUS = {
    -- Core & startup
    LOADED = "v%s successfully loaded. Type /fs to manage your modules.",
    MINIMAP = "Show minimap button",
    WELCOME = "Show welcome message",
    RESET = "Reset settings",
    TOOLTIP = "Left click: settings. Right click: shortcuts. Drag: move around minimap.",
    RESET_DONE = "Settings reset.",

    -- Shared action labels (also mirrored in FS.Text)
    TEXT_TOOLS = "More tools",
    TEXT_APPLY = "Apply",
    TEXT_PREVIEW = "Preview",
    TEXT_CANCEL = "Cancel",
    TEXT_CLEAR = "Clear",
    TEXT_BACK = "Back to Control Center",
    TEXT_CLOSE = "Close",
    TEXT_PREVIOUS = "Previous",
    TEXT_NEXT = "Next",
    TEXT_ENABLED = "Enabled",
    TEXT_DISABLED = "Disabled",
    TEXT_UNAVAILABLE = "Unavailable in this client",
    TEXT_LEAVE_COMBAT = "Leave combat before changing these settings.",

    -- Control Center chrome & navigation
    CC_MADE_BY = "Made by DeluxiZ",
    CC_SECTIONS = "SECTIONS",
    CC_QUICK_LINKS = "QUICK LINKS",
    CC_TAB_TOOLS = "Tools",
    CC_TAB_SETTINGS = "Settings",
    CC_TAB_MODULES = "Modules",
    CC_TAB_PROFILES = "Profiles",
    CC_SEARCH_HINT = "Search tools and settings",
    CC_ALL_MODULES = "All modules",
    CC_EMPTY_MODULES = "No modules found. Clear the filters or try a different word.",
    CC_GENERAL_SETTINGS = "GENERAL SETTINGS",
    CC_GENERAL_HELP = "Manage the appearance and layout of your interface. Use the Setup shortcut in the sidebar to run setup again.",
    CC_TEXT_AND_FONTS = "Text & Fonts",
    CC_SETUP = "Setup",
    CC_APPEARANCE = "Appearance",
    CC_FIND_SETTING = "Find a setting",
    CC_UNDO = "Undo last setting",
    CC_OTHER_ADDONS = "Other addons",
    CC_HELP_LAYOUT = "Help with layout",
    CC_QUICK_TOUR = "Quick Tour",
    CC_FAVORITE_SETTINGS = "Favorite settings",
    CC_NEXT_STEPS = "Next steps",
    CC_WHATS_INCLUDED = "What's Included?",
    CC_CHARACTER_OVERVIEW = "Character Overview",
    CC_LAYOUT_PRESETS = "Layout Presets",
    CC_DISABLE_ALL = "Disable all modules",
    CC_RELOAD_UI = "Reload UI",
    CC_PATCH_LOG = "Patch Log",
    CC_CREDITS = "Credits",
    CC_MOVE_FRAMES = "Move Frames",
}

-- Register a partial or complete locale table with automatic fallback to enUS.
function FS:RegisterLocale(tag, strings)
    if type(tag) ~= "string" or type(strings) ~= "table" then return end
    if tag ~= "enUS" then
        setmetatable(strings, { __index = self.locales.enUS })
    end
    self.locales[tag] = strings
    return strings
end

-- Safe translation helper with optional string.format arguments.
function FS:Tr(key, ...)
    local text = (self.L and self.L[key]) or (self.locales.enUS and self.locales.enUS[key]) or tostring(key)
    if select("#", ...) > 0 then
        local ok, formatted = pcall(string.format, text, ...)
        if ok then return formatted end
    end
    return text
end

FS.L = FS.locales.enUS
