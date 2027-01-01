local _,FS=...
FS.patchNotes={
    {version="2.0.2",lines={
        "Follow Gear Planner scan progress. Global Search updates as item names become available.",
        "Search and sort bags with fewer inventory scans. Selling still checks current protection rules and locks.",
        "Quest navigation and raid frames now share repeated work. Health and power updates stay immediate.",
        "Save your current waypoint queue, replace it or cancel before switching to a different route.",
        "Check same-realm alt materials and the age of your stock records in profession plans.",
        "See confirmed daily and weekly turn-ins in Alt Tracker. Missing information stays marked as unknown.",
        "Use Join Discord at the bottom of the Control Center to copy the community invite.",
    }},
    {version="2.0.1",lines={
        "Gear Planner now recovers late item details after level changes, reopening the planner or re-enabling Gear Advisor.",
        "Find eight more gear items and 32 new item sources. Boss, vendor and trainer names are in English, with duplicate sources combined.",
        "Visit Tannysa in Stormwind for all four Herbalism ranks. Four other trainer locations have been updated.",
        "Chat filters no longer keep message text to detect duplicates. Support reports omit free-form details from blocked actions.",
        "Use Profiles > Import layout & settings for full exports and Online presets for shared HUD layouts.",
    }},
    {version="2.0.0",lines={
        "Welcome to ForeverSuite 2.0. Your existing settings remain available. Use Profiles to review your layout.",
        "Open /fs to explore the new Control Center. Pin tools from the Tool library, configure Modules and choose widgets on the Dashboard.",
        "Find new sculpted icons in the Control Center, main menu, minimap, chat, bag categories and weapon timers.",
        "Use Layout Studio to position your HUD. Choose a palette in Themes or make one in the Theme Editor.",
        "Open the new Character window with your usual key. Search titles, skills, factions, PvP, currency and statistics.",
        "Find the world map, quest log, contacts, achievements, adventure guide, calendar, groups, PvP, macros and clock in the Tool library.",
        "Use FS2 at the auction house, mailbox, vendor, trainer, stable or flight master. Review purchases and quest rewards before confirming.",
        "Open the game menu to manage addons for this character. The WoW button restores the original window for one visit.",
        "Use Settings > FS2 game windows to switch supported windows and interactions on or off.",
        "Automatic profile changes wait for bank sessions, crafting, talent edits and guild management to finish.",
        "Drag spells to your bars, review talent changes before applying them, and plan or craft recipes from your profession book.",
        "Preview collectibles and manage guild members, ranks, permissions and notes. Available actions depend on your character.",
        "Manage your personal, account and guild bank in FS2. Right-click a tab to edit its name and icon.",
        "Buy tabs, equip bank bags and manage account funds. WoW confirms personal and account bank purchases.",
    }},
    {version="1.0.30",lines={
        "Open /fs quick or /fs search to reach settings, tools, items, builds and presets. Review grouped alerts in /fs notifications.",
        "Layout Studio adds multi-select, alignment, precise positioning and undo. Use /fs visibility to show HUD elements only when needed.",
        "Try /fs theme for a live preview and /fs backups to compare or restore profiles. /fs afk opens a quiet clock.",
        "Plan gear sets and farming routes, compare talent builds and check your alts. Profession routes now reference 172 trainers.",
        "Use /fs assistant before a pull. Explore Smart Nameplates, Death Recap, Dungeon Progress and optional tooltip details.",
        "Unit frames skip repeated health and power writes. Open /fs dynamic for performance modes or /fs memory to inspect module activity.",
    }},
    {version="1.0.29",lines={
        "Layout Studio previews solo, party and 10, 20 or 40-player raids. Match frame widths, save spacing and check for overlaps.",
        "Switch profiles by activity and explore community presets on Discord. Guildmates can review and exchange layouts and themes.",
        "Weapon timers follow real main hand, off hand and ranged swings. Inactive bars disappear.",
        "Pin up to six active cooldowns and enable interrupt feedback on the current target. Choose aura priorities and unit text formats.",
        "Review encounter history, session statistics and performance. Explore Gear Advisor, Loot Feed, quest routing and guild tools in the Control Center.",
        "Gear Planner now covers 3,543 items and uses less temporary memory. Updated Protection Warrior leveling and raid builds.",
        "Optional party quest progress requires both players to opt in. New party dispel markers and automatic raid sizing are also available.",
    }},
    {version="1.0.28",lines={
        "Replaced the 11 older themes with 4 bespoke RGBA themes (Celestial Titan default, Void Forge, Emerald Dream and Die-Hard Minimalist) plus Legacy fallback, with single-border 9-slice framing, centered window crests, custom minimap rings, an embedded Control Center Theme Picker and automatic migration for saved profiles.",
        "Unified Player, Target/Enemy, Target of Target, Focus and Pet unit frames with class-colored health bars, name top-left, level top-right, total health and % bottom-left, Mana/Energy/Rage totals centered on the power bar, the custom ZZZ moon rested icon, and an in-combat crossed-swords badge on the player frame.",
        "Upgraded the Experience Bar to a larger framed top-center bar showing XP %, accumulated/needed XP and rested XP inside the bar, session XP/hr and estimated time-to-level on hover, and automatic watched Reputation display at max level.",
        "Overhauled Layout Preset previews, added a Mirror player / target button to Move Frames, added an optional themed Weapon Swing Timer in Combat settings, and prevented MinimapButtons from collecting ForeverSuite buttons.",
        "Refreshed Talent Advisor to the 2026-12-20 Icy Veins catalog (76 builds) with automatic Gear Advisor stat weight sync, and expanded Gathering helper into an on-demand 100+ route preset database with resource-specific node icons, connecting World Map route loops and a toggleable Minimap route & nodes overlay.",
    }},
    {version="1.0.27",lines={
        "Unified the Control Center: module settings, More options, Text & Fonts, Other addons, Search, Recovery, Character Overview, Patch Log and Credits now open inside the Control Center instead of separate popups, with duplicate titles cleaned up across the addon.",
        "Added inline Export and Import layout & settings inside Control Center Profiles with a live visual UI layout preview, Select all toggle and Type profile name input; exported strings also work in Setup's Import community preset.",
        "Raid frames now use the compact unit frame style with health percentage, compact value, thin power bar and tank, healer and DPS role icons.",
        "Added Reputation Tracker with standings filters, DataHub snapshots and alt snapshot browsing.",
        "Added Legacy Challenges (Achievement Tracker) with category/progress filters, criteria details and DataHub summaries.",
        "Added localisation foundation (FS:RegisterLocale, FS:Tr, automatic enUS fallback) and extracted Control Center strings.",
        "Improved map navigation, quest pin caching, background bag updates and UI navigation performance, and restored full Bags layout tests.",
    }},
    {version="1.0.26",lines={
        "Player frame shows a theme-styled rested icon, party frames show tank, healer and DPS role icons, and Deposit materials also works at the guild bank.",
        "Compact auction price cache (DataHub v2) stores one number per item with one scan timestamp to reduce memory and SavedVariables size.",
        "Control Center buttons, settings rows and module cards now respond reliably on the first click without double-triggering.",
        "Fixed combat action-blocked errors in key bindings, native frame mouse hooks and docked context windows.",
        "Fixed Auction House scan indexing, raid frame power text overlap, Loot Feed combat filter recovery, Gear Advisor comparison tooltips and Deposit materials safety.",
        "Hardened profile imports, read-only database protection, built-in client font usage and release packaging.",
    }},
    {version="1.0.25",lines={
        "New Control Center with a sidebar: Tools, Settings, Modules and Profiles each scroll, and search filters tools and modules together.",
        "Layout Presets has a more detailed preview and can apply the Edit Mode action bar layout.",
        "Applying a profile or nameplate setting asks you to confirm a reload, instead of failing with an action blocked error.",
        "Protected bag items show the reason in their tooltip, and /fs diag opens a window you can copy the report from.",
        "Talent Advisor is updated to the current WoW Forever talent catalog and guide builds.",
    }},
    {version="1.0.24",lines={
        "Move Frames can now move the damage meter and the chat window. Layout Studio has a button that opens the action bar layout in Edit Mode.",
        "The ForeverSuite coordinates are removed in favour of Blizzard's. Nameplate aura settings are removed, and /fs diag prints a support report.",
    }},
    {version="1.0.23",lines={
        "The cast bar under target and focus matches the frame width and shows the remaining cast time.",
        "A ZZZ icon shows on your player frame while you are resting in an inn or city.",
    }},
    {version="1.0.22",lines={
        "Target and focus frames are compact: a large percentage on the bar, the absolute value underneath, and the same health bar as your player frame.",
        "Party frames show the class icon next to the name. Bank visits open the Bags window with a Deposit materials button, and a Protect gear toggle is in the Bags toolbar.",
    }},
    {version="1.0.21",lines={
        "Opening a bank now keeps the original bank visible and opens Bags beside it.",
        "Use Deposit materials in Bags to move crafting materials to the open bank in bounded batches.",
        "Bank tab purchase guidance stays available, while tab purchases remain in the Blizzard bank window.",
    }},
    {version="1.0.20",lines={
        "The replacement bank now offers bank-slot purchases when supported by the client, with the cost shown and the game's confirmation required.",
        "Quartermaster shows Bags and Bank together; other layouts switch panes with the header buttons.",
    }},
    {version="1.0.19",lines={
        "Community presets can be previewed, selectively applied, backed up and kept in your local Profile Center library.",
        "Guided Setup now previews supported navigation and nameplate addon choices before applying your setup.",
    }},
    {version="1.0.18",lines={
        "Personal lists such as guild favorites, notes, wishlists and routes now stay with your character when you switch profiles.",
        "Importing a profile merges its personal lists into yours instead of replacing them. Use /fs restore lists to add back lists from the upgrade.",
    }},
}
function FS:ShowUpdateNotesOnLogin()
    local seen=self.db.patchLog
    if not seen.showOnLoad or seen.lastSeenVersion==self.version then return false end
    if not self:ShowPatchLog(false,true) then return false end
    seen.lastSeenVersion=self.version
    return true
end
