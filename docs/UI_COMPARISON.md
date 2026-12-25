# ForeverSuite, ElvUI and EllesmereUI

All six ideas below have a ForeverSuite implementation. The additional combat indicators, aura priority and automatic raid sizing are optional. Existing profiles keep their original defaults.

| Area | Inspiration | Where to try it in ForeverSuite |
| --- | --- | --- |
| Interrupts | [EllesmereUI nameplates](https://ellesmereui.com/) | Enable **Cooldowns → Show a ready interrupt on the target cast**. A spell icon appears next to the enemy target's cast or channel on the unit frame and nameplate. It requires readable cast timing, an interruptible cast, a learned ability, a usable spell and a clear cooldown. Supported abilities include Kick, Counterspell, Pummel, Shield Bash, Earth Shock and Spell Lock. The icon cannot guarantee range or line of sight. |
| Aura priority | [ElvUI Classic filters](https://github.com/tukui-org/ElvUI/wiki/filters-classic) | Open **Nameplate Designer → Aura filters**. Choose buffs or debuffs, then one of six orders for Important, Mine and Dispel. Important uses the list in **Workbench → Important casts**. Dispel covers removable friendly debuffs or stealable enemy buffs. **Only matching effects** excludes unlisted effects when priority is enabled. The first matching rule wins. The designer uses sample data. |
| Frame relationships | [EllesmereUI editing tools](https://www.curseforge.com/wow/addons/ellesmereui) | Left-click a frame in **Layout Studio**, then right-click a reference. **Match width** scales the selected frame once, within 60–140%. **Link below reference** keeps the two HUD frames centered with a fixed vertical gap. Left or right click **Gap** to adjust it. Drag the child to detach, or press **Unlink frame**. **Save** commits links to the profile. A new layout preset clears them. |
| Cooldown strip | [EllesmereUI cooldown manager](https://ellesmereui.com/) | Select a tracked spell in **Cooldowns** and click **HUD** to pin it. Click again to remove it. Pinning turns the strip on. Hide the strip in settings to retain the selection. Up to six learned spells appear in pin order while cooling down. The strip skips global cooldowns and unreadable durations, and stops its timer when empty. |
| Text presets | [ElvUI custom texts](https://github.com/tukui-org/ElvUI/wiki/custom-texts) | Cycle **Health text** and **Power text** in **Unit Frames** to see a sample. Both offer default, percent and short values. Missing health is blank at full health. Unavailable calculations are omitted. |
| Raid sizes | [EllesmereUI raid frames](https://ellesmereui.com/) | Click **Raid** repeatedly in Layout Studio to preview 40, 10 and 20 players. **Unit Frames → Fit raid to group size** adjusts the live header in five-column rows. Roster changes during combat defer resizing until combat ends. All 40 unit watches remain available. |

## Compatibility and performance

[WoW Forever aura access](https://wowaddons.gg/forever-api/C_Secrets) can change during play. The ordered filter skips restricted entries, checks at most 40 entries per affected plate and retains at most eight ranked icons. With priority off, the existing display limit bounds the scan. [Spell cooldowns](https://wowaddons.gg/forever-api/C_Spell) are checked on updates and expiry. No feature casts a spell for the player.

Linked frames use separate screen positions. Circular links are refused. On a fitted layout, a link that cannot fit safely uses the fitted position until space is available. The [in-game checklist](../IN_GAME_TEST.md) covers combat behavior, readability and frame timing.

## Implemented separately

[WoW Forever swing events](https://wowaddons.gg/forever-api/C_SwingTimer) supply attack duration and hand. ForeverSuite now combines these events with the equipped item type. Static samples in the editor and preset previews do not create attacks. The [WowUp comparison](WOWUP_QOL.md) describes the additional quest, gear and party tools.
