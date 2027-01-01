# ForeverSuite 1.0.30 roadmap

All twenty milestones and the single-line version notice are implemented locally. The [in-game checks](IN_GAME_TEST.md#1030-development-checks) remain open. Existing profiles keep their current behavior until players opt in. New HUD elements should only appear when relevant. Check memory use and combat performance for every feature.

## Implemented locally, awaiting game checks

- [ ] **Smart Visibility** — Set visibility per HUD element and profile for combat, mouseover, groups and targets. Preserve module settings and Layout Studio previews.
- [ ] **Dynamic Performance Mode** — Reduce background work during raid combat or sustained low FPS. Restore normal update rates automatically and leave combat feedback responsive.
- [ ] **Layout Studio 2.0** — Add magnetic alignment, improve grid snapping, move multiple frames together, undo and redo changes and enter precise coordinates.
- [ ] **Gear Advisor 2.0** — Build personal best-in-slot lists, account for stat caps and set bonuses and compare complete equipment sets.
- [ ] **Smart Farming** — Connect wishlist items to bosses, instance entrances, lockouts, other upgrades, run counts and gold earned. Offer navigation from the same view.
- [ ] **Version notice** — Include a newer stable release from local WowUp data in the existing welcome line. Check login and reload with and without manager data.
- [ ] **Raid & Dungeon Assistant** — Check `/fs assistant` and the optional local entry summary for relevant quests, missing tracked buffs, durability, potential upgrades and wishlist drops.
- [ ] **Smart Nameplates** — Check role-based threat colors, important casts, the execute threshold and selective fading under `/fs plates`.
- [ ] **Death Recap** — Verify the fatal hit and the optional ten-second sample in `/fs recap` with and without restricted values.
- [ ] **Inventory Intelligence** — Check duplicates, stack space, equipment observations and material estimates in `/fs inventory`.
- [ ] **Alt Manager** — Check saved gold, rested XP, professions, personal bank stock, gear and expiring lockouts across characters in `/fs alts`.
- [ ] **Talent Advisor 2.0** — Compare two builds side by side in `/fs compare` and check why a point is recommended.
- [ ] **Smart Tooltips** — Enable saved alt quantities, crafting examples and open wishlist matches separately in `/fs tooltips`.
- [ ] **Dungeon Progress Tracker** — Check per-character runs, boss kills, reported completions and remaining wishlist drops in `/fs dungeons`.
- [ ] **Quick Settings** — Check six profile controls on the Tools page with `/fs quick`.
- [ ] **Global Search** — Use `/fs search` to find settings, modules, items, talents and saved presets. Check category filters and navigation.
- [ ] **Notification Center** — Check grouped history, repeat counts, search and alert settings with `/fs notifications`.
- [ ] **AFK Mode** — Verify the clock, location and return controls with `/fs afk`. Check automatic entry and dismissal with `/fs afk settings`.
- [ ] **Profile Backup Manager** — Check manual and automatic restore points, upgrade protection, comparison, restore and deletion in `/fs backups`.
- [ ] **Theme Editor** — Preview colors, window opacity, background, border and typography in `/fs theme`. Apply, switch profiles and restore the previous appearance.
- [ ] **Module Memory Inspector** — Check data scans, cache counts and shared heap changes with `/fs memory`. Verify unavailable readings and combat behavior.

## Previous cycle

The maintainer confirmed the existing [in-game checks](IN_GAME_TEST.md)
for Layout Studio, automatic profiles, Combat History, Performance
Monitoring, Gear Advisor, Loot Feed, Quest Tracker, Control Center,
Statistics Dashboard and Guild Tools.

The closing work added [guild profile exchange and community themes](README.md#community-themes),
the [versioned plugin API](docs/PLUGIN_API.md) and a
[module locale catalog](work/Overhaul/Interface/AddOns/ForeverSuite/Localization/Modules.lua). These additions have
offline coverage. The earlier in-game confirmation applies to the features
that were available at the time.

## References

- [WowUp quality-of-life comparison](docs/WOWUP_QOL.md)
- [Archived 0.8.0 delivery overview](docs/archive/ROADMAP-0.8.0.md)
