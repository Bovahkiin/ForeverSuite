# WoW Forever quality-of-life comparison

The [WowUp Hub for WoW Forever](https://wowup.io/addons?game=forever)
lists the addons below among its most downloaded projects. These notes
compare feature ideas with ForeverSuite. They do not assign release dates.

## Added to ForeverSuite

| Reference | New option | Cost controls |
| --- | --- | --- |
| [Better Vendor Price](https://wowup.io/addons/3) | **Leveling & QoL → Show vendor prices by stack in Bags** compares a unit, the current stack and a full stack. | Uses the bag row on hover. Skips missing prices, unsellable items and non-stackable gear. |
| [TellMeWhen conditions](https://www.curseforge.com/wow/addons/tellmewhen) | **Buffs → Show reminders in** allows Always, Group or Raid. The overview remains available in every mode. | The default keeps previous behavior. Roster changes within the same mode do not rescan auras. |
| [Questie](https://www.curseforge.com/wow/addons/questie) | **Quests → Share quest progress with my party** adds objective counts to quest title tooltips when both sides agree. | Outside combat and raids only. On-demand requests, short-lived replies, and no persistent player history. |
| [RatingBuster](https://wowup.io/addons/54151) | **Gear Advisor → Show rating changes in item tooltips** compares crit, hit and haste using the selected equipment slots. | Reuses the item scores. Uses the [client conversion](https://wowaddons.gg/forever-api/PlayerScript) at the current rating and after the swap. Falls back to raw points. |
| [Decursive](https://www.wowace.com/projects/decursive) | **Unit Frames → Party dispel markers** shows one letter for a readable debuff type the player has a spell for. | Updates affected party members only, stops aura events in raids and never casts. |

See [in-game checks](../IN_GAME_TEST.md) and the [interface comparison](UI_COMPARISON.md).
