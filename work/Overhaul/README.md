# ForeverSuite 2.0

ForeverSuite 2.0 (FS2) is available for WoW Forever. See the [latest release](https://github.com/Bovahkiin/ForeverSuite/releases/latest), the [guides](GUIDE.md) and the [game windows](GAME_WINDOWS.md).

## Install and launch

1. Close WoW. If you're upgrading from an earlier version, make a backup first and read the [settings transfer guide](../../SETTINGS_TRANSFER.md).
2. Install all four folders from the same release in the WoW Forever `Interface/AddOns` directory.
3. Start the game and open **AddOns** on the character selection screen. Enable **ForeverSuite**, **ForeverSuite Gear Data**, **ForeverSuite Profession Data** and **ForeverSuite Guide Data**.
4. Log in. The first time you log in, the Control Center opens automatically as soon as you're out of combat. You can also open it with `/fs` or the minimap button.

## Start playing

Choose **Play now** on the welcome screen to start playing with your current profile, layout and modules. This postpones prompts for addon conflicts that FS2 has already detected until you log in again or reload the UI. You can review them right away under **Settings → Addon conflicts**. New conflicts can still trigger prompts. The tour and setup wizard remain available under **Settings**.

To see your next step as you play, choose **Leveling guide** or, from level 60, **Weekly guide**. Choose **Resume guide** to continue an active route. The compact step card opens directly on your screen. Choose **Open route planner** to see the full guide.

Essentials puts the most frequently used tools for your level on one screen. Choose **Pinned** for your favorites or **All tools** for the full library.

## Basic and Advanced modes

Open `/fs` and choose **Basic** or **Advanced** at the top. Your choice applies to all six Control Center pages. You can also switch modes while viewing the settings for a tool or module.

| Section | Basic (default) | Advanced |
|---|---|---|
| Overview | The compact home screen shows up to four favorites and four quick settings with explanations. | The full home screen shows all your favorites, six quick settings and session details. |
| Quick Links | **Layout presets**, **Guide planner**, **Quest log**, **Gear check** and **Online presets**. The planner resumes your active guide or picks one for your level. | **Layout Studio**, **Theme Editor**, **Raid assistant**, **Performance** and **Online presets**. Any preset code you paste stays in place when you switch modes. |
| Tool library | Essentials adapts to your level. Search covers all tools. | The full library opens with filters for Combat, Gear, World, Social and System. |
| Gear icon next to a tool | Common options such as the minimap trail and arrival notifications. | All options, including the arrival radius and sound channel. Where available, you can open the module directly. |
| Modules | Up to four options per module, an on/off switch and quick actions. | Full settings for all 26 modules, including automatic selling and repairs under **Vendor & Junk**. |
| Dashboard | The first three active widgets in the order set by your profile. | Edit widgets lets you add, hide, move and restore cards. |
| Profiles | Select a profile, save a copy under a new name or import a preset. | Profile management adds automatic switching, exports, guild profiles, Profile Center and backups. |
| Settings | Three switches and six buttons for the interface, layout, setup and help. | All settings, including **Text & Fonts**, favorites, maintenance and reset options. |

FS2 remembers your preferred mode across your account, even when you switch profiles. Your saved values and favorites stay intact. A search result can open advanced settings without changing your preference. If you've entered any amounts, click **Save advanced settings** before switching modes or profiles.

## Things to try

- Choose **Tool Library → Route Library → Gather routes**. Search for a material or zone, or use **Filter** to switch between Mining, Herbalism, Skinning and Fishing. Click a route to see its numbered stops on the map. The gold 1 marks the start. Hover over a stop to see its coordinates. Use **Full zone** and **Fit route** to switch between the entire zone and a close-up of the route. **Outline** means WoW couldn't load the map, so only the route is visible.
- Previewing a route leaves your current navigation unchanged. **Load route** adds the selected stops to your queue. **Start run** also starts navigation and tracks your loot. Find the results under **Gathering runs**. These routes don't use any of your personal route slots. Stops indicate areas to search. Terrain, resource locations and skill requirements may vary in game.
- From **Tool Library**, you can also open your character, bags, sales overview and game windows inside the Control Center. Click the X or **Back** to return to the list. At a banker, you can open the bank itself. Elsewhere, you'll see the bank settings. The usual game keybindings still open the standalone windows.
- When you enable the FS2 menu bar, the duplicate WoW menu bar at the bottom disappears. The clock stays where you placed it.

- Click the star in **Tool library** to pin a tool to **Overview** or unpin it. If you have more than four favorites, choose All pinned in **Basic** mode to see the full list.
- Open Gear Advisor, Talent Advisor, the route planner or a Workbench tool from the Control Center. The sidebar stays visible. **Back** returns you to the same place in the list. If you switch pages, an active route continues on the compact step card. Clicking the X on the planner closes the guide.
- On **Overview**, **Basic** mode lets you adjust the minimap button, quest tracker, waypoints and performance mode. **Advanced** adds **Gear scores**, **Loot in combat** and session details. Type `/fs quick` to see all six switches temporarily. Closing the window or switching pages leaves your preference unchanged.
- The **Performance mode** switch uses the last mode selected for this profile. The first time you turn it on, it uses **Adaptive**. Hover over the row for an explanation. Choose **Dynamic Performance** in the library or type `/fs dynamic` to select **Raid combat**, **All combat** or **Adaptive** and adjust the FPS threshold.
- Try typing `fps`, `dps`, `quest tracker` or `weeklies` in the search box. Press Enter to open **Global Search**. Choose **Settings** there to see all matching settings. You can also search for an option directly, such as `bags height`. Press Escape to clear the search box.
- Under **Modules**, you can turn each module on or off individually. Tabs group related options in the module settings. If a quick setting requires a disabled module, **Set up** opens the relevant page. You decide whether to enable the module.
- When FS2 loads or detects changes, it checks whether supported addons provide the same features. Outside combat, you can choose which addon to use for each character. **Choose later** postpones the prompt for that combination until you log in again or reload the UI. You can always change your choice under **Settings → Addon conflicts** or with `/fs conflicts`. You'll also find **Waypoints** and **Nameplates** there.
- Open the setup wizard with `/fs setup`. Under **Choose supported addons**, choose which addon handles each feature. Addons you've disabled manually don't count as conflicts. **Refresh** reloads the current list. **Confirm choice** adds the displayed change to your draft. Until you click **Apply & finish**, you can undo it with **Clear choice**. Skipped choices stay unchanged. If several choices require a UI reload, you'll get a single prompt.
- FS2 can pause its own modules for bags and banking, chat, action bars, unit frames and minimap buttons. If a choice enables or disables another addon, FS2 shows you which one and asks for separate confirmation. Then reload the UI to finish switching.
- For **OpenMap**, choose what the map key and FS2 shortcuts open. For **Forever Fishing**, you'll only see a prompt if both fast loot features are active. FS2 then lets Forever Fishing handle the catch. Changing Fast Loot in Forever Fishing affects **all characters** and requires separate confirmation.
- Choose **Use FS2** when two addons provide the same feature. Click **Review change** to see which settings will change and whether the change affects other characters or a shared profile. Once you confirm, FS2 disables the supported features in the other addon. **Restore** restores the supported settings for the original profile. **Refresh** reads the current settings again. If FS2 can't reliably identify the required setting, it makes no changes.
- **Better Vendor Price** has no separate switch for its tooltip. FS2 asks for separate permission to disable the entire addon for this character. For shared windows and keybindings, FS2 determines which window opens. The other addon's remaining features can stay active.
  - **Questie**, **Nexus Quest Tools** and **AllInOneForever** share the quest tracker setting. **shupaz ForeverQuestLog** has a separate setting for the quest log key. Map markers remain available.
  - **AHDB** and **Goldwright** share the auction house setting with Auctionator. **Forever Profession Trainer** shares the recipe window setting with Craft Journal.
  - **Better Vendor Price**, **RatingBuster**, **AHDB** and **AllInOneForever** can add stack prices, stat comparisons, auction prices and item counts on other characters to tooltips, respectively.
  - **HunterSuite** can handle the Auto Shot timer, **Vital Frame** the experience or reputation bar and **R-CombatMeter** the combat meter. If you choose R-CombatMeter, FS2 leaves the WoW meter alone. It can remain visible if you enabled it in WoW.
  - **AllInOneForever** has separate settings for bags, the personal bank and minimap buttons. For **Murgle** and **AllInOneForever**, FS2 also checks for fast looting, repairs, automatic selling, quest acceptance and quest turn-ins. Choose one addon for each action. Other addons use their own selling rules and spending limits. If you let another addon handle sales, FS2 also pauses automatic sales based on its own rules. You can still sell items manually.
- Type `/fs diag` to see active modules and tips for loaded addons that use the same windows or navigation arrows. This check leaves your settings unchanged.
- Open the [leveling guide](GUIDE.md) with `/fs guide`. Under **Automation**, choose what FS2 does for each character. Use `/fs step` for the compact step card, `/fs daily` for the daily list, `/fs weekly` for the weekly list and `/fs rep` for reputation.
- When you close your bags or another window with **Esc**, the compact guide stays on the same step. Press **Esc** again when only the guide is open to close it. Click the X to close it directly.
- If you use **Auctionator** or **Craft Journal**, click **WoW** in the FS2 window to switch to the game's window for one visit. To keep their buttons available, turn off **Use FS2 auction window** under *Auction House* or **Use FS2 crafting window** under *Professions*. FS2 prices and the profession book remain available.
- **OpenMap** retains control of the world map. Disabling *Map* disconnects FS2's map features. Extra menu options may remain visible until you type `/reload`. For **RestedXP**, choose your preferred arrow with `/fs waypoints`.
- Type `/fs nameplates` to choose **ForeverSuite 2.0**, **WoW (default)** or an installed addon such as **Platynator**. You'll see which nameplates are active now and which will appear after a reload. This choice applies to the current character.
- If you have no other nameplate addon, the switch under **Modules → Nameplates** immediately switches between FS2 and WoW. If Platynator is active, the switch opens the selection list first. Outside combat, choose **Apply and reload UI** to switch addons. If you postpone the reload, type `/reload` later. Your Platynator settings are preserved.
- [View all 72 new icons](Interface/AddOns/ForeverSuite/Assets/Eclipse/Icons). The models were rendered in advance in Blender. WoW uses only the PNG files. The favorites star turns gold when you pin a tool.
- See the [main menu, minimap and chat icons](Interface/AddOns/ForeverSuite/Assets/Menu). The buttons on the menu bar depend on the features your game client supports.
- Under **Action Bars**, use **Bar style** to switch between Minimal, Floating, Compact dock and Accent trim. Use **Appearance** to change the theme for the entire interface. The game client still controls whether cooldown numbers appear.
- **Layout Studio** shows the space reserved for cast bars. Choose **Party** to preview four party members. Click **Raid** repeatedly to preview groups of 10, 20 and 40 players. A shield, a plus sign and a sword indicate their roles.
- In **Nameplate Designer**, choose **Rank** to preview icons for elites, rares, rare elites and bosses. **Current target** shows how the marker looks when you select a target. Turn off the icons under **Text → Rank icons**.
- With **Colors → Theme**, the border, target marker and cast bar use the selected colors. FS2 converts the old default combination of Gray, Gold and Purple once. It preserves other saved color combinations. Class, resource and threat colors remain recognizable.
- Under **Map**, choose a round or square minimap. The border, zone bar and clock use the active theme. Routes and gathering nodes follow the selected map shape.
- In **Chat**, you can style the window, tabs, input bar and buttons separately. FS2 preserves your custom border color and background opacity. A colored underline marks the active tab.
- **Buffs → Style player buffs and debuffs** uses the existing game buttons. A colored border marks buffs. Debuffs also have a red minus sign. Temporary weapon enchants use the secondary theme color. A missing buff card appears only when a configured reminder applies.
- **Combat** gives the WoW damage meter windows new bars and buttons. Your own pinned row gets an extra highlight. The addon's combat report also shows each entry's rank and how it compares to the highest value. Hover over a row for full details.
- The **quest tracker** shows up to three cards per page. Use the mouse wheel to turn pages. Completed objectives, your active quest and distance each have a distinct indicator.
- The **XP bar** shows your level, XP and percentage. The second colored section shows your rested bonus up to the next level. Hover over the bar for XP per hour and estimated time to the next level. When there's no XP bar, your tracked reputation appears here if it has a progress range.
- In **Combat**, weapon timers appear while you're swinging the corresponding weapon. In **Layout Studio**, you can preview all three timers together, even with no weapons equipped.
- The **Loot Feed** shows quantities, quality and progress where available. Previews in the layout editor don't add anything to your loot history.
- In **Bags**, colored bottom borders indicate item quality. Choose **Vault** for categories with item counts. The top bar shows how much space you're using.
- At a banker, **Personal Bank** opens next to your bags. Click a tab to select it as the destination. Right-click a stack in your bag to deposit it or in the bank to withdraw it. The game client handles dragging and Shift-clicking to split stacks. Sorting and searching only change the view.
- Choose **Account** or **Personal** in the top bar to switch banks. **Buy tab** or **Buy bag slot** shows the price and opens WoW's purchase confirmation directly. The button appears when the game client offers another purchase. The default bank window stays hidden.
- Right-click a tab or select it and choose **Edit tab**. You can change the name and icon together or separately. For standard tabs, WoW saves the settings, including your existing deposit filters. **Saved in FS2** means the name and icon of a physical bag slot are stored locally. Personal bank slots are saved per character, while account bank slots are shared.
- If the bank uses physical bags, select a purchased slot and drag a bag to **Equip bag**. The first slot is fixed. You can pick up an empty bag or drag a replacement bag onto the button.
- In the account bank, **Deposit** and **Withdraw** appear if the client supports money transfers. Check the amount under **Review** and click **Confirm**.
- In the **Guild Bank**, each tab shows your permissions and how many more stacks you can withdraw. Search by name, type or item ID and filter by category. The 98 slots stay in their original positions. **Clear** resets both filters.
- Right-click a stack in your bag to deposit it in the selected tab. Right-click a stack in the guild bank to withdraw it. You can also drag stacks or Shift-click to split them. **Deposit materials** appears only on a suitable tab.
- Open **Item log** and **Money log** to search your guild's transactions. Under **Tab info**, you can read the description and edit it if you have permission. Save your changes before switching tabs.
- Use **Deposit** or **Withdraw** for money. Check the amount under **Review** and click **Confirm**. Under **Bank**, you can enable or disable the custom personal bank and guild bank windows separately.
- If you're the guild leader, **+ Buy tab** appears next to the tabs while WoW offers another tab for purchase. Check the guild name, price and remaining guild balance. Only **Confirm purchase** submits the purchase to WoW. You can buy another tab once the tab count updates.
- Right-click a tab or choose **Edit tab** if you have permission to change its name and icon. Enter a name of up to 16 characters and choose an icon. Scroll with the mouse wheel or search by category, item or icon ID. **Show selected** takes you back to your selection. Review the preview and click **Save changes**. **Cancel** closes the window without making changes.
- Open **Character** with your character key (default **C**), the FS2 main menu icon or the Control Center shortcut. All six pages share a dedicated FS2 window. Press **Esc** to close it. The window closes automatically in combat and can be reopened once combat ends. If you disable the module, WoW takes over again.
- **Character** shows your equipment, item levels and durability. Drag an item from your bags to an equipment slot. When both windows are open, FS2 temporarily places them side by side. Scroll with the mouse wheel under **Stats**, enter a search term under **Titles** or open **Pet** if you have an active pet.
- Under **Gear sets**, save your current equipment under a new name. Select a set and choose **Equip** or drag it to an action bar. Use **Edit** to change the name and icon. **Update gear** lists each slot you plan to replace. Only **Confirm replacement** overwrites the set with your current equipment. Slots without a plus sign are skipped when you equip the set.
- Search by name or group in **Reputation**, **Skills**, **PvP**, **Currency** and **Statistics**. Click a row for details, progress and available actions. You can track a reputation, pin a skill for this session or track currencies in your bags, among other actions. WoW determines which actions are available.
- Open **Dashboard** from **Overview** or with `/fs dashboard`. Use **Advanced → Edit widgets** to move the three cards you use most to the top. **Basic** skips disabled modules. Hiding a card keeps its module active.
- Open **Profiles** by clicking the profile name in the lower left. **Save copy** saves your current settings under a new name and activates the copy immediately. If you have at least two profiles, use **Choose** to cycle through the saved names and **Use profile** to switch.
- In **Profiles → Advanced**, use Auto-switch to set rules for activities and specializations. Your rules remain active in **Basic**. Automatic switching waits while you enter a profile name or review an import.
- Importing a profile preserves existing safeguards against selling items. To allow automatic selling, repairs or purchases, grant separate permission with **Blocked - click to allow**. These actions stay blocked if you only click **Select all**.
- The Online presets option is available in both modes. Use **Preview**, choose which sections to import and click **Apply**. Switching between **Basic** and **Advanced** preserves your input and selections. Choose **Advanced** to prepare a Discord post for your own preset.
- Use **Layout Studio** to move your HUD elements. Choose **Settings** for the setup wizard and layout presets. Change the font under **Settings → Advanced → Text & Fonts**. Under **Themes**, choose Eclipse, Solstice, Verdigris, Polaris or Moonstone.
- During combat, check the readability of nameplates and unit frames and the position of your action bars. Try a lower resolution and a different UI scale as well.

## Game windows

See the [full list of new game windows](GAME_WINDOWS.md) for commands, windows that open at NPCs and controls that WoW handles. Where available, the **WoW** button in the upper right restores the original controls for this visit.

Use the menu bar buttons or your existing keybindings to open FS2 windows. You can also find and pin them in **Tool library**. Drag the title bar to move a window. FS2 remembers its position and adjusts the scale to fit your screen. Press **Esc** to close the window. These windows close when combat starts. Reopen them after combat ends.

| Window | Command | Controls |
|---|---|---|
| Spellbook | `/fs spellbook` | Search by name or rank. Choose **Highest ranks** to hide lower ranks. Select a spell and click **Cast**, or drag its icon to an action bar. Use **Spell tools** for cooldowns and reminders. On the **Pet** tab, right-click to toggle autocast where available. |
| Talents | `/fs talenttree` | View your class's three talent trees. Select a talent, check its requirements and choose **Add rank** or **Refund**. Review your changes before clicking **Apply changes** and confirming. Use **Undo all** to discard pending changes. Closing the window leaves changes unapplied. A second specialization appears once you've unlocked it. |
| Professions | `/fs professions` | Select a profession and open the corresponding skill. Use the recipe tab to check ingredients, set quantities and craft items. Check the target item before enchanting or disenchanting. The button to unlearn a profession opens WoW's confirmation dialog. |
| Collections | `/fs collections` | Select a mount or pet, preview its model and summon it. Use **Unwrap** to open new additions. Under **Appearances**, choose an equipment slot first. Toys, heirlooms and other options appear depending on your client and collection. |
| Guild | `/fs roster` | Search for members and open **Guild info**, **Activity** or **Ranks**. Your permissions determine whether you can manage members, officer notes, the guild message and rank permissions. As guild leader, you can also manage tab access and daily limits under **Ranks → Bank permissions**. Check the name and the proposed change before confirming. The chat button opens the chat input box. |

`/fs talents` and `/fs guild` still open Talent Advisor and Guild Tools, respectively. Use **Settings → FS2 game windows** to enable or disable the replacement windows. If a feature is disabled, its shortcuts open the corresponding settings. Guild and Professions also require their respective modules to be enabled. When you craft, FS2 displays recipes and controls in its own window. The required WoW crafting session stays active in the background.

## Saved settings and layouts

ForeverSuite reuses the settings storage from 1.0.30. If you used a separate test version, follow the [manual transfer instructions](../../SETTINGS_TRANSFER.md). Check your active game layout in Layout Presets and restore your previous layout in Edit Mode if necessary.

## Files

- `ForeverSuite-2.0.0-forever.zip` contains the four addon folders. To install manually, extract this archive into `_forever_\Interface\AddOns`.
- `Stable/Interface/AddOns` contains the same files, ready to use in game.
- `Interface/AddOns` contains the source files used for the build. Use this directory only for addon development. Its folder names match those in the stable release.
- The [addon assets](Interface/AddOns/ForeverSuite/Assets) include the logo and wordmark. The static fonts were created from [Cinzel](https://github.com/google/fonts/tree/main/ofl/cinzel) and [Manrope](https://github.com/google/fonts/tree/main/ofl/manrope). Both licenses are included alongside the fonts in the addon.

## WoW icons

The spellbook, talent trees and buff and debuff overview use WoW icons. Talent Advisor, cast bars, cooldowns and nameplates also prioritize the icon for the active effect or selected spell. If WoW restricts access to an icon, its slot may stay empty or show WoW's question mark.

Open the macro editor with `/fs macros`. Use **Choose icon** to select a built-in WoW icon. Select the question mark to let WoW choose the icon. Hover over an icon to see its name or file ID when available. **Show selected** takes you back to your selection.

The addon uses local WoW textures. It doesn't download images from the internet.

## Talent Advisor in the talent tree

Choose a build with `/fs talents` and open the talent tree with `/fs talenttree`. Yellow marks the next point, green means you've reached the target rank, blue marks the remaining planned talents and purple indicates a flexible choice. **P3** means the build assigns three points to that talent. Your current rank appears below the icon.

For an inactive specialization or when you have unconfirmed changes, you'll only see the plan. If you've already spent points outside the build, the yellow recommendation won't appear. Use **Talent Advisor → Show build highlights in game Talents** to turn the highlights on or off. Choosing a build doesn't spend any talent points.

## Log out or exit the game

Choose **Escape → Log out / Exit game**. In the WoW menu, choose **Log Out** to return to character selection or **Exit Game** to quit. Once you close that menu, Escape opens the FS2 menu again. If WoW reports a blocked action, type `/fs errors` to see the available details for this session. Check them before reloading the UI.

## Rebuild

In this directory, run `python -B build.py`, `python -B check_package.py`, `python -B check_center.py`, `python -B check_eclipse.py` and `python -B check_hud.py` in that order. The tests use the standalone Lua 5.1 simulator in this directory. You can also run all checks from the project root with `work\Test-Addon.cmd --no-pause`. These scripts leave your game installation unchanged.
