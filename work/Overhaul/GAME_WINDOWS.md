# Game windows in ForeverSuite 2.0

FS2 adds **27 new custom windows** in the style of the Control Center. You can open thirteen directly. The other fourteen appear when you interact with the game. Eleven additional windows use the game client's own controls. Which windows you see depends on your WoW version, active modules and character permissions.

## Controls

- Open **Settings → FS2 game windows** to turn replacement windows on or off. Where available, click **WoW** in the upper right to use the original window for this visit. FS2 opens again on your next visit.
- Use **Tool library** to find and open a tool. Click the star to add a shortcut to **Overview**. Use **Modules** to manage the underlying features. **Dashboard** shows your chosen widgets. Use `/fs dashboard` to open it directly.
- **Performance mode** on Overview toggles the last mode you used for your profile. FS2 uses **Adaptive** the first time. The toggle is off by default. Choose **Dynamic Performance** or use `/fs dynamic` to change the mode or FPS threshold.
- FS2 leaves protected windows untouched during combat. Reopen any closed window after combat ends. FS2 can only activate features your client provides.

## Windows you can open directly

| Window | Command | What you can do in FS2 |
|---|---|---|
| World map | `/fs worldmap` | Zoom, pan, explore regions, view quest locations and save destinations. If OpenMap manages the map, the shortcut in the Control Center opens the map settings. Outside the Control Center, OpenMap takes priority. |
| Quest log | `/fs questlog` | Read objectives, track and share quests, show them on the map and confirm before abandoning a quest. |
| Contacts | `/fs contacts` | Manage friends and notes, send whispers and invitations, and view your ignore list and Who results. |
| Chat channels | `/fs channels` | Find channels and members, join or leave channels and draft a private message. Use WoW for voice channels, passwords and moderation. |
| Achievements | `/fs achievements` | Review criteria, progress, completed achievements and available Legacy challenges. |
| Adventure Guide | `/fs journal` | Search dungeons, raids, bosses and loot. FS2 uses the bundled gear catalog when needed. |
| Group Finder | `/fs groups` | Find activities, select roles, list a group and respond to players. |
| Battlegrounds | `/fs pvp` | View or manage battlegrounds, queues, participation and scores where available. |
| Calendar | `/fs calendar` | Browse months and events and respond to invitations. Create new events through **WoW**. |
| Macros | `/fs macros` | Find, edit and save account-wide and character-specific macros. **Choose icon** shows WoW spells and items. Select the question mark for an automatic icon, for example with `#showtooltip`. Editing only the text preserves your selected icon. |
| Clock | `/fs clock` | You can also click the HUD clock. Choose local or server time, use the stopwatch or timer, or set a one-time alarm. The FS2 timer and alarm keep running after you close the window and stop when you log out or reload. The WoW alarm is separate. |
| Addon manager | `/fs addonlist` | Check dependencies and confirm changes for the current character. Client components and ForeverSuite are read-only. You choose separately whether to reload. |
| Game menu | `/fs gamemenu` | Open the Control Center, Layout Studio, settings, key bindings, macros and addon manager. **Log out / Exit game** opens the WoW menu for this visit. Click **Log Out** or **Exit Game** there. |

## Windows that open when you interact with the game

| Window | What you can do in FS2 |
|---|---|
| Mailbox | Read, reply to, return and delete mail. Collect and send attachments. WoW handles protected steps when you send money or use cash on delivery. |
| Merchant | Check prices, quantities and stock. Buy, sell, buy back and repair items. Some payment methods require WoW's own controls. |
| Auction House | Search, bid, buy out, preview an auction and its deposit, post auctions and cancel listings. Your client must provide the supported auction functions. |
| Conversations | Choose topics and select available quests or quests in progress. |
| Quest dialogue | Read objectives, accept quests and select and confirm a reward. |
| Loot | Manually select loot and quest items when the loot window appears. |
| Trainer | Filter available skills, review costs and learn skills. |
| Flight master | Compare destinations, connections and fares before confirming a flight. |
| Stable master | View pets and stable slots, swap pets and buy an extra slot if the stable allows it. |
| Gems | Find and drag gems, preview the change and undo or confirm it. WoW handles protected item binding. |
| Inspect | Compare a player's gear with your own items and try on available items. |
| Reading | Read pages of books and letters. The client displays content with special formatting. |
| Guild registrar | Check the price and name, buy a guild charter or submit a signed charter. |
| Guild charter | Review signatures, ask a selected player to sign or sign the charter yourself. FS2 uses WoW if your reputation is at risk or the information is unclear. |

The mailbox, merchant, auction house and gem windows share screen space with FS2 bags when both are open. When you close one, the windows return to their own positions and scales.

## What the game client handles

The client keeps all buttons and input fields for **player trading, the Legacy tree, the dressing room, transmogrification, the Black Market, guild tabards, guild renaming, item upgrades, other item services, recipe inspection and chat settings**. Where permitted, FS2 adds its own border, title bar and background. It skips protected windows. For example, [WoW's player trading code](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/TradeFrame.lua) protects the money field.

WoW handles graphics and sound settings, support, the shop, account and security screens and the client's final confirmations. See the [user guide](README.md) for the existing FS2 windows for bags, banks, your character, spells, talents, professions, collections and your guild.

## Testing

The tests run the packaged addon in a Lua 5.1 simulator. They cover opening and closing windows, switching to and from the client, confirmations, price and target changes, combat and different screen sizes. The simulation made no real purchases, sent no messages or invitations and changed no accounts. Permissions, server responses and protected actions still need to be verified in WoW.
