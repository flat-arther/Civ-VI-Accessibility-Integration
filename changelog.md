## [Unreleased]

### Added

- Added announcements when other players end or resume their turns. You can turn them off under Events > Announce multiplayer turns.

- Added Shift+M to move a tack with Detailed Map Tacks. Shift+M announces only "Move map tac mode". Move the cursor to hear a preview without the "Map tacks" header. Hovering over another of your tacks previews both sides of a swap. Enter uses the current tacks on both tiles and Escape cancels.
- Added Spanish audio descriptions to opening, tutorial, victory and defeat cinematics when the spoken language is Spanish.
- Added a sortable Levied column at the end of the Ctrl+U and Better Report Screen unit tables. List views and individual unit maintenance entries announce the countdown after the name. Selecting a levied unit or reading its map details also announces the originating city-state when available.

### Fixed

- Fixed the multiplayer waiting message repeating when the list of players changes. It now plays only the first time you end your turn each round. Press Shift+Space to hear the current list.

- Fixed disabled controls trapping focus or blocking information shortcuts. You can move past Casus Belli in diplomacy and use Shift+Enter to read Civilopedia entries for revealed technologies and civics that are unavailable.
- Fixed B repeating the same river direction twice. When one cursor step follows the river either way, B now says "upstream and downstream both South-East" or the corresponding direction.
- Fixed map cursor speech so levied units still announce their promotion level.
- Fixed the World Congress introduction, event popups and the expansion introduction staying in front of the map when their button was clicked with the mouse.

## [2.0.2] - 2026-12-28

### Fixed

- Fixed missing announcements when a tribal village grants strategic resources, such as Horses.
- Fixed combat results that announced a city as captured whenever its health reached zero, including after ranged attacks and when barbarians attacked a capital.
- Fixed an error at every game load that stopped Detailed Map Tacks from calculating yields.
- Fixed the mod checking for newly revealed tiles in every frame while other players took their turns.
- Fixed an error in the spy destination and mission panel at every key the mod does not use there.

## [2.0.1] - 2026-12-18

### Fixed

- Fixed silent emergency invitations in Rise and Fall. You can now review the emergency and choose Join or Reject from Ctrl+W or at turn end.
- Restored World Rankings in Rise and Fall and fixed an error when leaving the game.
- Restored expansion tutorial prompts for events that occur outside your turn.
- Fixed the Windows installer rejecting version 2.0.0 and selecting the macOS download when it appeared first.

## [2.0.0] - 2026-12-17

### Added

- Added English audio descriptions to opening, tutorial, victory and defeat cinematics. Again, thanks Rashad
- The mod is now fully localized.
- Added a Czech localization.
- Added a main menu warning when an unofficial translation appears to replace English text. It explains how to select a matching display language for the mod and includes a “Do not show this again” checkbox.
- Added emblem and background color descriptions to player color choices in Advanced Setup and the multiplayer lobby.
- Added a city management tutorial covering the World Scanner, buying and swapping tiles, locking citizens and assigning specialists.
- You can now request pause in a multiplayer game (control shift P by default). The online pause dialog shows who paused and lets you request or cancel your own pause. Can't believe I kept forgetting about this one. 
- Nuclear strikes have combat summaries naming the target and reporting casualties, population losses, pillaged districts and improvements by name, and fallout. I kept forgetting this one too
- Reward announcements identify the civilization and numbered unit receiving matched tribal village, barbarian outpost and pillage rewards, including local clan raids. Pillage messages also name the visible target and its owner. Matched experience rewards explicitly say how much experience was gained and retain promotion availability.
- Coastal raid interface information announces the target's pillage reward type.

### Changed

- Reorganized the release ZIP so you can copy `Mods` and `Text` together into your Civilization VI user folder. `Base` still goes in the game installation folder.
- Civilopedia now remembers your reading position for each visit. Alt+Left and Alt+Right return to the last focused item in the article.
- Replaced repeated screen titles with labels that describe each control. For example, the pause menu now announces Actions for its list. The Production panel says "Manage production for" followed by the city name. The City Details tree and Options lists and tree no longer repeat their parent titles.
- Removed redundant role announcements for the game view and interface modes. You still hear their labels.
- Message buffer entries introduce locations with "at" or its equivalent in every supported language.
- The World Scanner now lists national parks as named zones under Improvements.
- Reveal announcements now include newly spotted barbarian outposts, even on previously explored tiles.

### Fixed

- Fixed reveal announcements remembering unseen camps and villages when loading a save or forgetting them when they slipped out of sight before speech began.
- Fixed missing reveal announcements when ending a turn immediately after moving.
- Fixed delayed “Gone” announcements when revisiting a tribal village or barbarian camp cleared in sight.
- Fixed movement previews that overstated the cost of entering or leaving a city center by road.
- Fixed Alt+F4 in the front end so the exit confirmation interrupts speech without reading the main menu first. Cancelling returns focus to the previous control in Options, Mods, Tutorial, Scenarios, Load Game and Save Game.
- Fixed focus briefly returning to Main Menu when starting a tutorial.
- Fixed quick save and quick load bypassing the tutorial restrictions. F5 and F6 now announce that the action is unavailable.
- Confirming a WMD strike now returns focus directly to the map, including when the game asks you to declare war.
- Fixed city and unit actions that briefly returned focus to the map before opening an interface. The action list now closes underneath the new interface.
- Fixed a repeated pantheon name on the Religion screen. You now hear the Great Prophet instructions before your pantheon name and effect. Your row keeps the My Pantheon label after you found a religion.
- Opening a Historic Moment no longer reads its internal numeric ID before the history panel.
- Confirming an exit from the pause menu, Confirming a trade route, choosing a pantheon, or assigning a spy skips speech for the screen that closes. The same applies to several government, diplomacy, and multiplayer confirmations.
- Picking a spy destination announces placement confirmation without falsely announcing mission selection. 
- Joining a multiplayer game keeps Please Wait active until the Staging Room is ready. Confirming a district or wonder skips reading the placement controls again.
- Starting a scenario goes from setup to loading without reading the main menu in between.
- Play by Cloud join, quit, and delete dialogs keep focus through their transitions instead of briefly reading the lobby or Staging Room.
- Closing Settings or scanner category management restores usable focus when the original item has been rebuilt or removed.
- Map tack labels remain available if Detailed Map Tacks fails to supply its extra information.
- Creating a Play By Cloud game from a save restores accessibility while retaining the save's other content, and waits for loading to finish before opening the player lobby.
- Lobby player lists keep current controls and preserve navigation when map size or player slots change.
- The B geography readout says "Rivers:" once before listing river names, edges, and flow, instead of repeating "River(s):" for each river.

## [1.6.0] - 2026-09-30

### Added

- In the imbed spy screen, added dropdowns for sorting and filtering destinations
- Added support for the real era tracker mod. Open the UI from the launch-bar (shift + tab)
- Geography scanner rivers and B's geography information now say whether a river leads to coast or lake when its destination is known.
- With Gathering Storm active, B's River readouts include flow direction summaries, from the upstream cursor direction to the downstream direction.
- Added a Gameplay setting to list river edges upstream to downstream or clockwise in geography information, default B. It is on by default
- Builder improvement, harvest, feature removal and planting actions, and national park creation now state their charge cost at the start of the action tooltip.
- Added UI settings to enter a tree item with one Right press and leave and collapse it with one Left press, and to control whether expanded tree items read their item count. Simplified navigation is off by default; item counts are on by default.

### Changed

- Targeting modes now say whether the cursor tile is a valid target immediately after Fog while moving across the map.
- Trade route destinations now identify capital cities after the city name.
- Spy destinations are grouped by your cities, other civilizations, and city-states, with missions under each city.
- City-center district readouts now include the city name.
- The city-management scanner's Yields category includes purchasable tiles
- The tile readout now names the feature first, says "Hill" or "Mountain" as a separate word, and leaves out the terrain when the feature already implies it. For example, "Grassland (Hills), Woods" is now "Woods, Hill, Grassland", "Grassland, Marsh" is now "Marsh", and a natural wonder is named on its own. Waypoint and target labels follow the same wording.
- Unexplored tiles are now called "Unexplored" instead of "Uncharted Territory".

### Fixed

- Selecting a notification in the Notification Center activates that selected item, even when several notifications share one stack. This should fix the problem with multiplayer notifications, where selecting a diplomacy notification always opens the first one
- Enter on an invalid target now says "Invalid target" and keeps the targeting or placement mode open, including ranged attacks.
- Selecting a capital city now says the city name followed by “Capital” instead of running the words together.
- With Detailed Map Tacks, shared tacks from other players in multiplayer read their yield details and placement warnings in the tile readout and scanner.
- With Extended Policy Cards, the government policy picker and viewer now use Name, Type, and Impact columns matching Better Reports, omit repeated table/tree titles and policy labels, and read impact alongside policy names in tree view. The picker is properly labeled
- Modded units that can transfer to another city now show the city destination list.

## [1.5.2] - 2026-09-25

### Fixed

- Restored Geography speech after the downstream river readout caused an error.

- Heroes now open the city destination list when using Transfer to Another City.

## [1.5.1] - 2026-09-24

### Fixed

- Creating a Play By Cloud game from a save now restores CAI when the loaded game reaches the staging room.
- Loading a game configuration, importing a tiled map, or loading a multiplayer save now keeps menu accessibility available in setup or the staging room.
- Directional quick movement now says "Not enough movement" when the adjacent tile cannot be reached this turn, without queueing a move.

## [1.5.0] - 2026-09-22

### Added

- The wonder built and natural wonder discovered popups now read a description of the wonder movie when you press `F2`: what the movie shows as the wonder is built or the landscape comes into view, with its real features named. Every world wonder and natural wonder in the game has one, in all the mod's languages.
- Diplomacy leader labels now read the leader and civilization followed by the leader's current Happy, Neutral, or Unhappy mood. This is available in the diplomacy action and deal screens for AI leaders.
- Alt+ equals zooms in and Alt+ minus zooms out in 5% steps. With CAI active, games now start fully zoomed in at 100 percent after the loading screen closes, to ensure that all ambient sounds are heard
- While placing a district, cursor information now includes adjacency bonus changes for neighboring districts, after the new district's own bonuses.
- Added a mod setting under Gameplay to automatically display technology and civic completion and boost popups in network multiplayer. It is off by default.
- Added full accessibility to the world builder. Includes mod tutorials for screens and general usage
- In the Climate Screen's Event History, a disaster that caused damage or changed fertility can now be expanded to view the specifics. Under it you will find the improvements, districts, and buildings that were pillaged or destroyed, features and resources that were removed, units that were killed or damaged, the tiles whose yields changed and by how much, and the cities that lost population. Press Enter on the disaster itself to move the map cursor to its starting tile, or on an affected entry to move to that tile. Storms and fires update changes on each turn as they move. Only works for revealed storms
- Added key bindings for empire status keys that read the outer yield or stat breakdown, normally found in the reports screen. In addition, Shift+Y reads the sources contributing to the current era score. note that these are overall breakdowns. You can open the reports screen for details on individual sources
- H reads the number of your cities with warnings. Shift+H lists each affected city and its housing, amenities, starvation, loyalty, power, and siege warnings.
- The world scanner's Geography category has a new Rivers and cliffs subcategory: revealed river-edge tiles and cliff-edge tiles, each merged into connected zones with their tile counts, kept in separate Rivers and Cliffs groups.
- The world scanner has a new Yields category, shown while managing a city's citizens and placed right after City management. It has a group for each yield type (food, production, gold, science, culture, and faith); each group lists the workable tiles that produce that yield, highest first, so a tile appears under every yield it makes. Each tile reads its yields, such as "3 production, 2 food".
- The world scanner has a new World Builder category, shown only while the World Builder is active. It has two subcategories: Starting positions lists each placed start, named by its assignment type and target, such as "Player: Rome", "Leader: Trajan", "Civilization: Rome", "Random Player", or "Random City-State", and grouped by that type; and Ownership lists owned tiles merged into zones per owner, like the political lens.
- Added a UI setting to focus the active tab instead of page contents when first entering a tab control. Note that some screens may still override this

### Changed

- The great work viewer's painting and sculpture descriptions have been rewritten from the real artworks. Each one is now three or four plain sentences that name the medium and tradition, then the scene, then the look, and no longer repeats the title or artist.
- The leader descriptions read with `F2` in the diplomacy and deal screens and from the leader picker have been rewritten from the full diplomacy scene instead of the small portrait. Each now opens with the leader's full name and titles, then describes the setting, the person, their dress and regalia, any props, the background, and the light in one detailed paragraph, naming the real place the scene shows where it is known.
- The great work viewer now also describes the shared writing and music backgrounds, the artifact images, the relic images, the Heroes and Legends symbols and epics, the Secret Societies relics, and the Monopolies and Corporations products.
- Opening, closing, or otherwise changing accessible screen layers no longer cuts off speech already in progress. Advisor popups still interrupt speech
- Research and civic screens now always open on their main available-items view
- The Civics Tree presents the current government and slotted policies summary as an expandable tree grouped by policy type.
- Move To in the unit action list is disabled while movement mode is already active, with an explanatory tooltip.
- Unit needs orders is now announced even when automatic turn-blocker announcements are disabled. Ctrl+Space now reports when there are no other ready units to select instead of staying silent.
- Opening Civilopedia normally now focuses the sections tree even on the first open. Opening a specific article still focuses its body.
- The city banner's 2 shortcut now reads your city's production yield before its current production item.
- Units with no movement remaining can still use Move To (Alt M by default) or from the unit action list to queue a move for a later turn.
- Pressing Escape in the multiplayer staging room now asks for confirmation before leaving.
- Appointing a governor or joining a Secret Society from the Governors screen asks for confirmation before spending a governor title.
- Great People transfers now open a city destination list. Choosing a city performs the transfer directly, without opening a map-targeting interface or adding destinations to the world scanner.
- Units without charges are now described as having no charges instead of saying that charges are unsupported.
- Removed the history list widget from the civilopedia, it was redundant. You can still use alt left and alt right to navigate history
- City names are treated as zones, instead of repeating each time you move the cursor.
- National parks are no longer zones. They are instead repeated every time the cursor moves. This should make it easier to trace their shape
- In the world scanner's City management category, each tile now reads its yields after its status, such as "Worked, 3 food, 2 production".
- District placement targets are sorted by their displayed bonuses, highest first, including housing for Preserves and Neighborhoods. Equal bonuses use distance.
- In the Espionage Overview's Operatives tab, your active spies are now grouped by civ: your own civilization first, then one category per foreign civilization, and a single City-States category at the bottom. Each category gives its name and how many operatives you have there; expand it to find the cities, and expand a city to reach the spies working in it.
- The Production panel's treeview is now split into more categories. On the Production tab, districts and buildings each have their own category instead of sharing one, and a Needs Repair category at the top gathers every pillaged district and building.
- When a unit cannot reach its destination this turn, the movement announcement now tells you whether it moved as far as it could and stopped short, or could not move at all and simply has its journey queued. A unit that did not move now says "Movement queued" with the turns until arrival, instead of "Stopped short".
- The movement preview says "Next turn" when a unit would arrive on the following turn, instead of "1 turn".

### Fixed

- Fixed factual errors in the great work descriptions, such as Andrei Rublev's icons being called Byzantine and details invented from thumbnails.
- After opening a specific Civilopedia article, Shift+Tab from its body now properly lands on that article in the sections tree, instead of focusing the first section.
- Fixed an issue with units vanishing while in combat animations
- Coastal lowlands are no longer announced twice when moving the cursor with the Settler lens active.
- City-centre yields are no longer read twice or incorrectly announced as specialist yields by W and citizen-management cursor speech.
- Unit movement categories set to None no longer add messages to the message buffer.
- Movement previews now report next-turn arrival when a unit has already entered an enemy zone of control and would normally arrive this turn, instead of treating its leftover movement as usable.
- In observer mode (EG after losing in red death) Units, cities, districts, improvements, wonders, and other owned objects properly appear as neutral for the observer.
- Saves can now be deleted from the Load Game menu with the Delete key.
- Checking governer title count (O by default) right after earning a title and before opening the governers panel now reports the live value, instead of always saying 0
- Fixed a bug with moving and swapping great-works, where the picker did not show all valid slots. This lead to issues such as not being able to swap works in the palace with others that did not match their types,, or directly moving works in to empty slots
- After moving a unit onto a tribal village, discovering a natural wonder, or moving into or out of the water, the movement announcement waits for the game's movement update and reports the unit's actual remaining movement, instead of a stale value.
- In the city overview panel's Citizens and growth summary, the food per turn figure is now the net food after consumption instead of the raw food yield.

## [1.4.1] - 2026-08-30

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Fixed main menu options visually showing their text twice, overlapping, as you focused different menu items.
- Fixed visually duplicated text on the loading screen.
- Fixed the sighted install so that it no longer causes lua errors and file mismatches in multiplayer games
- On a sighted install, screen and menu shortcuts now behave exactly as in the base game instead of being redirected by the mod
- While the accessibility layer is turned off, the options key-bindings list now shows the base game's key bindings again instead of hiding them

## [1.4.0] - 2026-08-27

### Added

- When founding a religion, the icon picker now names each religion followed by its symbol description. Custom religions are numbered and named by their symbol, such as "Custom Religion 1, Crab", so you can tell them apart.
- In the diplomacy and deal screens, press `F2` to hear a description of a leader's appearance.
- The great work viewer now reads a description of what each painting or sculpture depicts.
- The diplomacy ribbon (`f4`) now has a table view and sorting. Switch views with `Alt 1 and 2` or the switch view button. The world congress button sits outside the leader list / table.
- Added a launch bar list. Press `Shift plus Tab` to open a single list of the game's screens and choose one to open. Screens needing your attention come first
- In the Red Death scenario, your faction's global ability appears in the launch bar list. Its tooltip reads the description, readiness, and charges, and choosing it activates the ability.
- When the tutorial advisor tells you to open a screen, it now mentions the launch bar first and gives the direct shortcut as an alternative.
- Added three more world scanner slots, for five in total. The new slots (3, 4, and 5) are unbound by default, so you can assign your own keys to them in options key bindings.

### Changed

- The world scanner's natural disasters list, under geography, now includes every revealed volcano, not just erupting ones. Each is read as "Volcano", its name if it has one, and its status: inactive, active, or erupting.
- Disasters are now grouped by type in the natural disasters scanner subcategory
- Removed the top panel's yield list shortcut (`Ctrl plus Y`), which was redundant with `F2` already opening the reports screen on the yields tab.
- Choosing a leader in game setup, scenario setup, and the multiplayer staging room is now a button that opens a leader panel, containing a list and a sort dropdown. You can sort by leader or civilization name. Press `F2` on any leader to hear a description of their appearance.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Fixed keyboard input on the Secret Society popup, which could stop working if another popup appeared underneath it.
- Optimized typeahead to respond faster as you type each character. noticeable in large trees.
- Typeahead now matches names with accents when you type the plain letters, so typing `chateau` finds Château, and typing an accented letter also matches its plain form.
- Typeahead no longer hides matches farther from where you started typing. Every match now appears, with the nearest ones offered first.

## [1.3.0] - 2026-08-25

### Added

- The leader screen now has a table view of every leader you have met, so you can compare them side by side. Each row is a leader with sortable columns for relationship, access level, government, agendas, gossip (new-item count), foreign relationships, agreements, and, when the relevant modes are active, alliance, grievances (change per turn, against you, and against them), secret society, and emergencies (participating with you, and targeting you). The gossip and grievance cells are buttons: press `Enter` on a gossip button to open the full gossip log with a filter to narrow it to one kind of gossip, or `Enter` on any grievance button to open the full grievance log. Your own leader sits right before the table. Switch between the table and the older tree view with the button at the bottom, or with `Alt plus 1` for the table and `Alt plus 2` for the tree
- The diplomacy screen's relationship section properly lists your active agreements with that leader (delegations, embassies, defensive pacts, open borders, research agreements, and joint wars).
- You can now filter gossip in the diplomacy screen, similar to the way you can in reports. The dropdown appears in the gossip log in table view, and in the main panel when in treeview
- The diplomacy screen now shows turns in gossip entries, similar to the gossip tab in reports
- Added support for the Quick Deals mod. Its popup is opened with `Ctrl plus D`
- In the city status tab of reports, added usable and required power to both table and list views when gathering storm is active. Usable power reads the city's power status and the sources that supply it, and required power reads what is drawing power
- Added support for the Better Report Screen mod. 
- Added support for the Extended Policy Cards mod. When it is active, each policy reads a summary of its actual effect (such as the yields it grants) after its slot in the description, and the policy picker and policy viewer become a panel you can switch between a table (with name, slot, and effect columns, shown by default) and the usual tree, with a sort option in tree view. The effect column and sort can order policies by highest or lowest effect. Switch views with the button or with `Alt plus 1` for table and `Alt plus 2` for tree.
- Added Spanish localization. Thanks CodedByGoose for the contribution
- In the world scanner, a landmass or ocean now says "fully revealed" once you have charted every tile of it. Fully mapped Pirates and Red Death regions say the same.
- The world scanner's Geography category has a new Natural disasters section (Gathering Storm) listing the storms, droughts, and erupting volcanoes you can currently see

### Changed

- Updated prism to the latest version. This should hopefully fix bugs related to UTF8 processing
- On the loading screen, each of your unique abilities says whether it is a civilization ability or a leader ability before its description.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Yield icons written in capital letters (such as the production or gold symbol) now read out their name instead of being dropped, so descriptions that use them are no longer cut short.
- The Surveyor no longer reports a wildly wrong resource count (such as tens of thousands of crabs) for tiles revealed through a teammate's vision.

## [1.2.0] - 2026-08-19

### Added

- Added support for the Better Balanced Game mod (version 7.4.6). Note that better balanced game expanded also works, as it is a content mod only
- You can now suspend and resume the accessibility mod during play with `Ctrl plus Shift plus F12`, which is useful for passing the keyboard between players in hotseat games. While suspended, speech, accessibility navigation, and the map cursor go quiet and the game behaves as it does without the mod; pressing the keys again resumes it. The mod tells you each time you suspend or resume, and remembers the setting between sessions.
- Added full Polish localization
- When you have more than one unit of the same type, each now reads with a number (for example "Warrior 1", "Warrior 2") so they can be told apart. Numbers are assigned when a unit is first seen and stay with that unit; if a unit is lost, its number becomes available for the next unit of that type. A unit that is the only one of its type reads with no number, and units you have given a custom name keep that name. This applies to your own units and to other players' units.
- The city status report open action can be triggered with `Ctrl plus Backslash`. Requires key bindings reset. Does not overrite your existing bindings
- Added mod settings to allow or prevent unit and city cycling from wrapping. Check under the gameplay section
- Added spoken feedback for when you can't cycle cities or units
- In the reports screen city status tab, pressing `Ctrl plus Enter` on a city (in either the list or the table view) selects that city and opens its production panel
- On the graphs tab of the victory screen and the hall of fame game details, a "Group by value" checkbox lets you switch the replay data between grouping by turn (the default, showing the values that changed inside each turn) and grouping by value (showing, inside each value, the turns where it changed). The choice is remembered and shared between both screens.

### Changed

- Cycling units in the world now follows the same order as the units panel ( default ctrl u). `Comma` and `Period` still step through ready units and `Shift plus Comma` / `Shift plus Period` through all units, but they now move in the panel's sort order instead of the game's default order. You can disable this under the gameplay section in mod settings.
- The units panel now sorts by distance (nearest first) by default, and remembers your chosen sort after you close it.
- Cycling cities in the world (`left bracket` and `right bracket`) follows the city status sort in the reports screen. 
- The city status report now opens in its natural order (founding) by default and remembers your chosen sort after you close it.
- In the city status report table, the production column is now the last column. `Shift plus end`, or left from the name column will land you on it
- When using typeahead, matches closest to where you are come first. For example, if you are inside a group and type a word, a matching item in that group is chosen before a match elsewhere in the tree. The search only reaches farther out when nothing nearby matches.
- While managing a city's tiles, moving the cursor now reads that tile's yields and specialist yields right after the tile's management info, so you no longer have to press the yield key (w) on each tile.
- In the production panel, a district or wonder's bonuses and unlocks are now read in full within its tooltip instead of being collapsed groups you had to expand, and the tooltip no longer trims the list to a few entries. You can use the widget section reader to explore them one by one
- In the research chooser, tech tree, civics tree, civics chooser, and the technology and civic completed popup, each unlock now reads its name and type, followed by its base production cost (for things you build), full description, and stats, read the same way as items in the production panel, instead of only a short summary line. This matches how vanilla shows them

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- In a leader conversation, all of the reply choices are now properly listed, each with its label, including replies that are unavailable (which read as unavailable along with the reason). Previously some replies could be missing or read without a name, and after a reply the "Goodbye" button could read as unavailable, forcing you to press Escape to leave the conversation.
- The mod now works on the Epic Games Store version of Civilization VI. The installer places the mod in the correct folder, and the main menu, loading screen, game setup screens (single-player, scenario, tutorial, and host-a-multiplayer-game), lobby, and hall of fame screens should no longer fail to load. If you are an epic user and you encounter an issue with one of these screens, please report it.
- In the research and civics choosers, when you have just finished a research or civic and are being asked to pick the next one, the completed item now reads as "Just completed" instead of appearing in the queue with a turn count

## [1.1.1] - 2026-08-13

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- With the Better Trade Screen mod enabled, selecting a city in the trade unit's change-origin panel now moves the trade unit to that city instead of doing nothing.

## [1.1.0] - 2026-08-13

### Added

- Added a table view for world rankings
- Added support for the following mods: Better trade screen, Detailed map tacs, yet, not another maps pack. Better balanced map was already supported
- Added a full French translation. All accessibility text, screen tutorials, spoken key names, and command descriptions now appear in French when the game is set to French.
- Added a full Brazilian Portuguese translation. All accessibility text, screen tutorials, spoken key names, and command descriptions now appear in Portuguese when the game is set to Portuguese (Brazil).
- Added localization for Chinese (Simplified) thanks to Woody52169 for the contribution
- The world scanner now has two quick-access slots. Press `Ctrl plus Minus` or `Ctrl plus Equals` to bind the subcategory you are currently on to a slot. After that, press `Minus` or `Equals` to step to the next item in that subcategory, or add `Shift` to step to the previous one. Slot items are listed nearest first, ignoring the usual grouping, and bound slots are remembered between sessions. Both custom and builtin categories are supported
- The world scanner jump command can now also be triggered with `0` on the number row, in addition to `Home`. 
- Added support for languages that use an input method editor for typing complex characters
- switched to using Prism instead of Tolk for better screen reader support
- The Key Bindings options page now has a "Reset key bindings to default" button below the list of bindings. It asks for confirmation, explains that the change takes effect after a game restart, and restores all default key bindings.
- The tile actions list on your missile silos now offers Nuclear Strike and Thermonuclear Strike actions, one for each type of bomb you have stockpiled and can currently launch from that silo.

### Changed

- The Reports City Status tab now reports each city's current production. In the table it appears in the production column's cell tooltip, and in the list view it is read first in each city's details.
- The Reports City Status table now has a separate Governor column, instead of appending the governor to each city's name.
- The City Status sort menu IN treeview MODE offers every option shown in the table, each with both an ascending and a descending option.
- The City-States table now has a separate Bonuses column, split out from the Envoys column. You can sort city-states by how many of their bonuses you currently have active.
- Changed World Rankings team numbering so that it matches the staging room and diplomacy ribbon, starting from Team 1 instead of Team 0.
- The city selection info now reports amenities, and its building count is always spoken regardless of which expansion is active. Bound to `Shift plus 6` by default
- The city banner loyalty summary (default binding `5`) also reports amenities for your own cities, and in the base game it reads amenities instead of announcing that no information is available.
- In the City-States table, pressing `Enter` on a city-state now views that city-state on the map, the same as the Look At button.
- In tables, moving past the first or last column with the Left and Right arrows now wraps around to the other end instead of stopping

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Fixed an issue with espionage choosers opening on top of espionage popups, steeling focus and causing errors
- The Surveyor's enemy units reading (`Shift plus D`) now includes hostile religious units, matching how the world scanner's enemies category lists them.
- In the Governor assignment chooser, a city with no governor no longer incorrectly announces that a governor is established there.
- In the Reports Yields tab, made it so that a city with an empty production queue reads "Nothing being produced" instead of "producing Nothing being produced".
- In tables such as the City-States overview, confirming an action while outside the table keeps you on the same column you were on, instead of jumping back to the first column.
- Fixed a bug with mod tutorials that caused the game to stop speaking if an advisor dialog appeared at the same time
- Fixed builders being able to form escort formations during the on-rails tutorial before the settler formation step
- Fixed a bug in the tutorial where opening the tile interaction list during the civic or tech tree steps prevented the game from receiving input, there by locking you out of completing the tutorial entirely
- Fixed Chinese and other non-Latin text being announced with stray replacement characters, most noticeably in long descriptions such as Great Person biographies
- Fixed typeahead search rejecting Chinese and other non-Latin characters, and Backspace no longer garbles multi-byte characters.
- Fixed editing text fields with Chinese and other non-Latin characters: arrow keys, Delete, and Backspace now move and delete a whole character at a time instead of splitting it, and each character is announced correctly
- Fixed the City-States envoy count showing the wrong number of envoys needed for suzerain, which could read "6 of 6" while you were not yet the suzerain; it now shows the count you must actually reach to take suzerain
- The era change popup once again announces the new era and whether you have entered a golden, dark, or heroic age
- Fixed a runtime error that could occur when closing the notifications list or the chat panel

## [1.0.1] - 2026-08-04

### Added

- Added an installer

## [1.0.0] - 2026-08-03

### Added

- Dialogs support Home and End to jump to the first and last control.
- Tables support Shift+Home and Shift+End to jump to the first and last column of the current row.
- Technology and Civics Trees include a Graph view for navigating prerequisite relationships directly. Right follows unlocked items, Left follows prerequisites, and Up or Down cycles between alternative branches. A View dropdown or Alt+1, Alt+2, and Alt+3 switches between Grid, Graph, and Tree views while preserving the current selection. Each screen remembers its selected view.
- The following screens now default to sortable comparison tables while retaining their existing alternative views, selectable with Alt+1 and Alt+2:
  - Great People — compares civilization progress toward recruiting each available Great Person.
  - Heroes — compares hero statistics, abilities, and commands.
  - Global Resources — compares known civilizations' resource totals.
  - Governors — compares governor status, promotions, and vanilla statistics.
  - Units List — compares unit status, movement, combat statistics, promotions, and nearby enemies.
  - City Status — compares city population, growth, defense, loyalty, yields, and other important statistics.
- Unit summaries now report the number of visible adjacent enemy units. The same information is available with Shift+0.

### Changed

- Widget positions are announced only within navigable containers such as lists, trees, tables, graphs, tab strips, submenus, and grids. Graphs announce position relative to the available Up/Down alternatives, while grids report row and column coordinates.
- The former Tooltip Section Reader has been expanded into the Focused Widget Reader, allowing it to read more than just tooltips.
- Sorted table headers and companion sort dropdowns now announce the actual sort order (for example, A to Z, Nearest First, or Strongest First) instead of simply Ascending or Descending.
- Units with queued movement now report Moving instead of Busy in the Unit Panel.
- Unit summaries now include available combat statistics. Abilities have been removed from summaries but remain available with Shift+7 or Alt slash when a unit is selected.
- City Status entries now include all city yields in their tooltips and can be sorted by distance or any available yield.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Fixed a bug where the diplomacy screen could prematurely exit tutorial dialogs by moving focus to the conversation list.
- Fixed the Recall with Faith button on the Heroes screen.
- Fixed ascending table sorting producing inconsistent row order.

## [0.9.1] - 2026-08-02

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Completing ordinary district or wonder placement no longer leaves the accessible Production Panel open after the visual panel closes.

## [0.9.0] - 2026-08-01

### Added

- Tables and grids now support type-ahead. Grids search all cells, while tables search row labels and preserve the current column; standard result cycling, Up/Down navigation, Backspace, Escape, and grid tooltip matching behavior applies.
- Added support for the in-game tutorial. Tutorial screen-control callouts are spoken when their instruction appears and saved in a dedicated Tutorial category in the message buffer. The World Scanner shows the current world-located tutorial callout by its header and removes it when that instruction ends. Note that such callouts only appear in mods that utilize the tutorial system, and may not necessarily appear in a normal game.
- Added an event-driven accessibility tutorial system. Unseen tutorials can open inside the current screen, include a Show mod tutorials checkbox, and are remembered after Continue is pressed. Mod Settings can enable tutorials or reset all tutorial progress without closing Settings. These are mostly meant to explain the layout and input bindings of certain screens
- The Main Menu now introduces the accessibility interface, list, tree, table, and grid navigation, activation, type-ahead, tooltip reading, Input Help, and Mod Settings the first time it opens.
- Added detailed tutorials for complex in-game screens, Hall of Fame, and Additional Content. They describe each screen's actual control order, alternate table, grid, and tree views, contextual actions, and available bindings. Production includes separate queue guidance, while World Congress explains resolution voting, special-session voting, and submitting a proposal at the relevant stages.
- The Civilopedia begins with a new Accessibility Mod section before Basic Concepts. It contains an introduction, a key bindings reference, a search and type-ahead guide, a Screen Tutorials group with every catalog tutorial, and a detailed UI Widgets group organized into Leaf, Value, and Container widget articles. Included widgets have their own titled chapters. The section also contains gameplay articals.
- Added support for the Credits screen with package selection, a treeview for manual reading, and automatic narration synchronized with the visual credits roll. The automatic roll is paused while the treeview is focused. You can also press space to manually pause and unpause it while not focusing the treeview
- Added support  for the mods screen. Allows browsing and toggling installed mods, inspecting mod details, managing mod groups and compatibility warnings, and managing Steam Workshop subscriptions. Note that for subscriptions, the only actions allowed are updating, by pressing enter on a mod that has a pending update, or unsubscribing by pressing delete. Viewing or browsing the workshop uses the steam overlay, which is not accessible.
- Added Pirates scenario support, including relic loadouts and discoveries, Crew Morale in the T readout, ship crew values, scenario unit actions and targeting, Infamy score categories, treasure and infamous-pirate map information, relic sensor signals, Tavern and Sack status, and accessible Main Menu and in-game How to Play pages.
- Added Red Death scenario support, including faction unit actions, turn and global-ability status, Ctrl+W global-ability activation, safe-zone and Red Death cursor speech, scenario map objects in plot information and World Scanner, Grieving Gift targeting, eliminated-player chat and diplomacy state, accessible front-end and in-game tutorials, and observer controls.

### Changed

- The navigation cursor now announces when a directional move reaches the edge of the map.
- District and wonder placement no longer restrict the navigation cursor to the selected city's area or move it to the city center. Existing placement-target navigation and information remain available.
- World Scanner region entries now state how many tiles have been explored. Unexplored regions state their unexplored count, while Pirates and Red Death regions compare explored tiles with the officially shown full region. Geography uses differing explored sizes to distinguish matching names before adding a direction.
- Technology, Civics, Governor Promotions, and Unit Promotions now identify their spatial layouts as grids instead of tables. Record-oriented views such as City-States remain tables and can expose sortable headers.
- City-States defaults to a sortable overview table containing the complete comparison. Envoy cells include every bonus breakdown, Active Quests cells include each quest description, and one Foreign Relationships column combines all met non-player relationships. Tree view offers natural order and both explicitly described directions for every current table column and shares its selected sort with the table. A button or Alt+2 switches to the original expandable tree view, Alt+1 returns to the table, and the selected view is remembered.
- Hall of Fame graphs now organize recorded data by player, then turns containing changes, then the individual values that changed. Repeated values are omitted until they change again.
- In-game chat properly appears in the Online key-binding category.
- End-game results graph data is organized by player and turn. Expanding a player shows only turns containing recorded data, and expanding a turn shows every available replay value for that turn.
- The Tourism lens World Scanner now represents each tourism banner once, grouped by its visible High, Medium, or Low strength. Entries state the tourism value, strength, and international tourists, while cursor tile information reads the same. The interface info binding (space by default) on a tourism tile reads the entire breakdown.
- Government lens World Scanner results are grouped by government type while retaining separate civilization and city territory entries.
- The Multiplayer menu now exposes only the Civ Royale and Pirates tutorials instead of the match making play buttons, and each tutorial ends with Close instead of Play, preventing scenario matchmaking from disabling the accessibility mod. If you want to play any of the two scenarios, manually start a game or join a lobby. This was done to prevent the game from having you join a lobby that does not allow the accessibility mod, due to the host not having it installed
- The tooltip for the great people hotkey now menntions the heroes tab appearing in Heroes & Legends mode

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- The Production Panel no longer remains open after the visual panel closes for City Management or another modal view. Cancelling district or wonder placement returns to the same production item.
- Returning from Hall of Fame game details now properly refreshes the accessible ruleset, tab, sort method, Overview, and History. Focus moves directly to Overview. This is a vanilla design choice, and it was previously causing desync issues
- Espionage mission dialogs remain accessible when advisor messages appear above them.
- Fixed the End Game panel not reopening when a player in observer mode reaches the final result screen.

## [0.8.0] - 2026-07-24

### Added

- Added scanner category management, open from under mod settings / world scanner. Categories can be toggled and reordered. Allows creating persistent custom categories from pre-built scanner sources and name filters. Note: filters function the same as scanner search queries, meaning that sub-strings and prefixes are accepted. You may choose to add terms to include or exclude.
- The World Scanner includes a Geography category for connected revealed landmasses and non-lake bodies of water. Landmass labels use revealed continent names; Gathering Storm water regions use official ocean or sea names. Directions relative to the home landmass are used to distinguish duplicates.
- The Surveyor can count revealed nearby land tiles by Breathtaking, Charming, Average, Uninviting, and Disgusting appeal using Ctrl+Shift+X or Ctrl+Shift+Numpad 2.
- Great Works and their work picker can be grouped by building or by city using a checkbox on the Great Works screen; building grouping is enabled by default.
- The Notification Panel has separate tabs for current notifications and message buffer history.
- Capturing another player's unit in multiplayer adds the capture message to message buffer.
- Unit-list rows let players jump the navigation cursor to a unit with Ctrl+Enter without selecting it.
- Added an Events setting to suppress visible combat-result announcements when none of the player's units, cities, or districts participate.
- Added a UI setting to choose whether Tree Home and End stay at the current depth or use the legacy full-tree behavior.
- Added a default-enabled UI setting that makes Up and Down cycle through type-to-find results and keeps the search active until focus leaves its list or tree or the search is cleared manually.
- Added a default-enabled UI setting that includes control tooltips in type-to-find. Tooltip-only matches follow label matches.
- Map tacs owned by the current player can be deleted after confirmation, either from the Map Pin List with Delete or at the navigation cursor with a rebindable action that also defaults to Delete.

### Changed

- World Scanner now groups connected unexplored regions, mountain ranges, and Continent, Political, Government, and Power lens areas into regions that target their nearest tile. Unexplored regions appear under Base terrain and include their tile count. Gathering Storm mountain ranges use their official names; other rulesets use generic names. Terrain also identifies every revealed tile with fresh-water access.
- Mod Settings opens within the current accessible screen and returns focus there when closed, instead of opening as a separate screen layer. This is mainly done to avoid input mis-haps, and you will likely not notice any change in functionality.
- Merged districts and constructed wonders into one scanner category.
- Surveyor terrain counts report hills as their underlying flat terrain plus Hills, report ordinary mountains only as Mountains, omit terrain details already implied by features such as oasis, marsh, floodplains, reef, volcano, and natural wonders, and include the number of tiles with fresh-water access.
- Climate event rows with a revealed map location include their direction from the navigation cursor. Activating one moves the cursor to the event without closing the Climate Screen.
- Great Works building instances include their direction from the navigation cursor. Activating one moves the cursor to its tile while keeping the Great Works screen open.
- Governments are presented as a flat list whose row labels identify the government tier, with concise government, bonus, heritage, prerequisite, and civic-progress information in each row's details. Newly available policies are identified in their row labels, and policy selection uses vanilla's card take/drop sounds.
- When the confirm policies button is disabled in the governments screen, its tooltip identifies every policy slot that still needs to be filled or explains that no policy changes have been made to confirm.
- Merged the yields and resources breakdown tree with the reports screen under Empire Economy and strategic resources. Empire Economy contains the complete yield, trade-route, favor, envoy, influence, and nuclear-stockpile breakdown. Strategic resource rows in the resources tab combine stockpile and per-turn flow with the existing named source details.
- Empire Economy contains all details about gold expenses. Cities lists Districts first and Buildings second, with each type expanding into its city instances; Units expands into its unit types.
- Concrete city, district, building, wonder, and unit rows in Reports include their location relative to the navigation cursor. Activating one closes Reports before moving the cursor to its tile.
- Empire Economy's collapsed summary includes Favor, Envoys, and trade-route usage when available. Science, Culture, Gold, Faith, and Tourism properly expand their city contributions into individual cities and each available city-level source breakdown. Gold deal income and costs expand into individual deals, and WMD maintenance expands by device type.
- World Rankings Overall victories expand into the complete ranked team and civilization list. Team rows expand into their members, and known-player details include victory progress, victory-specific tiebreak values, and additional status such as cultural dominance.
- Cultural World Rankings groups allied civilizations under team rows while leaving civilizations without teammates at the top level. Player details include domestic tourists and estimated turns to victory; expanding your civilization shows how many tourists each other civilization sends you, along with its tourism rate, lifetime tourism, and modifiers. The advisor text at the bottom also explains domestic and visiting tourists.
- World Rankings identifies the local civilization, local team, and multiplayer human names throughout its detailed victory tabs. Score advisor text contains the configured game-turn limit. Science milestones include Spaceport, technology, and project details, and Gathering Storm includes the final light-year requirement while withholding light-year progress until launch. Religion progress uses the full vanilla conversion wording.
- Mod sound effects follow the game's master volume setting.
- Religious units that can engage the player's religion in theological combat appear under enemy units even during diplomatic peace; same-religion units and Religious Alliance partners remain neutral.
- Civilopedia lookup now recognizes icon meanings, ignores parenthetical qualifiers in focused labels, and keeps only complete article-title matches instead of including partial-title suggestions. Seeriously, how do you get Francis from france!

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Civilopedia lookup recognizes article names after colon-prefixed labels, including technology and civic completion popups.
- Espionage mission dialogs no longer open and close repeatedly or briefly announce the placeholder mission title.
- The Climate Screen matches vanilla event visibility, identifies affected-city owners and CO2-contributing leaders, and announces recent polar-ice and sea-level updates.
- The Culture and civic summary (p by default) identifies anarchy and its remaining turns without incorrectly saying that governments are still locked behind Code of Laws.
- Government details no longer repeat base-game legacy descriptions, expose raw flat-bonus values, or announce disabled legacy-progression information in expansion games. Accumulated heritage identifies its complete effect, percentage, and source government, while expansion governments use their Major and Minor bonus labels.
- Monopolies and Corporations Products include their corporation and product benefit in Great Works details.
- Fixed a bug where Great Works gallery did not focus the entry's summary when manually pressing the previous next buttons
- Empire Economy summary and expanded Science, Culture, Gold, and Faith rates use consistent one-decimal rounding.
- Singular tree counts, unit counts, and nuclear-device counts use singular wording.
- Made type-to-find clear after activating or changing a widget, opening a dropdown, or expanding or collapsing a tree or submenu, so ordinary navigation resumes after interaction.
- World Scanner search opens immediately instead of rebuilding and indexing the world before accepting input. Submitted searches use ranked item-name matching
- Renaming a city from City Details waits for the game to apply the new name before returning focus, so the updated name is announced.
- The production panel queue now properly allows you to swap the item currently being produced with the first queued item, and vice versa. Delete on currently produced item removes it and moves up the first queued item

## [0.7.0] - 2026-07-18

### Added

- Added support for the previously missing map-tac visibility selector in multiplayer. Visibility changes take effect immediately so shareable tacs can be sent to chat, while cancelling restores changes that have not already been sent or confirmed.
- CAI now supports all official scenarios both single player or multiplayer, including their setup flows, rules, objectives, scoring, rankings, and event popups, except Pirates and Red Death. Support for those two is planned, though it may take a while
- Added World Scanner settings to control whether City management and Recommendations automatically receive scanner focus when they become available. Both settings are disabled by default.
- Added Cursor settings to independently control whether selecting a city or unit automatically moves the navigation cursor to its tile. Both settings are enabled by default.
- Added ten save-specific map-tac bookmarks. `Ctrl+Shift+1` through `Ctrl+Shift+0` assigns or replaces bookmarks at the navigation cursor, `Ctrl+1` through `Ctrl+0` jumps to them, and `Alt+1` through `Alt+0` reads their direction. All bookmark actions are rebindable. Bookmarks use the game's native map-tac system, which means you are able to share them over chat in multiplayer
- Civilopedia Ctrl+F now searches article titles and body text using the complete entered phrase and shows one extended excerpt in the tooltip. Article-title matches retain the game's relevance priority over body matches. Section, group, Chapter and stat headings are not included in the searchable text. Note: this feature invalidates search term exclusion for the civilopedia
- Added a UI setting to control whether search panels automatically focus their first result. It is enabled by default.

### Changed

- Current production now participates in Production Queue reordering: Shift+Down exchanges it with the first queued item, and Shift+Up on the first queued item moves that item into current production.
- Tree Home and End navigation now stays at the current depth, while Ctrl+Home and Ctrl+End move to the beginning and visible end of the full tree.
- Changed English hotkey names to speak punctuation keys as words, such as `Slash`, `Tilde`, and `Left bracket`, so screen readers do not need all-symbol verbosity to identify them.
- The Production panel now identifies the selected city, remembers that city when focus enters its city list, includes city yields in city-row details, and can sort cities by each yield.
- District placement, wonder placement, and city management now keep the navigation cursor on tiles assigned to the selected city and current purchasable, placeable, or swappable targets.
- In world rankings, custom-victory and Score tabs now follow the rows, order, values, details, and tooltips produced by the active scenario or mod instead of assuming the standard game layout. This was done to avoid having to handle every separat case manually, since these tabs are dynamic
- Research and civic chooser tooltips now identify the technologies or civics they lead to.
- Reading the selected city or unit summary using the key binding (tilde by default) speaks its direction from the navigation cursor first, followed by the summary.
- Control f to open the search panel executes on key-down, same as all other input bindings
- Documented the search panel and type ahead in the readme

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Fixed an issue with mod sounds no longer playing after the computer wakes from sleep
- Map-tac buttons in the chat history now move the navigation cursor to the tac, and chat entries for map tacs retain their location for message-buffer jumping.
- Selected-city yield information no longer repeats each yield name before its per-turn value.
- Natural wonder, city-state, and leader pickers in create game report and toggle checkbox state correctly.
- The City State Picker count slider now uses the available range and current count, instead of setting current to 0 and max range to 100.
- Fixed the label for the map selection filter dropdown
- Religion belief counts and locked slots now follow the active game's Religion Screen instead of always assuming four slots.
- Made tech and civic boost popups report 100% and say the item was completed when a boost finishes it, instead of reporting that progress fell to 0%.
- Policies can now be viewed, selected, replaced, and removed properly from the Government screen in the Black Death scenario.
- Diplomacy and deal screens remain navigable when an advisor message appears while they are open.
- Input help now identifies the Delete shortcut for removing an AI player in Advanced Setup and Scenario Setup.
- Create game now shows Map Type in the Basic view and opens the full map-selection screen from both Basic and Advanced views. Setup options expose their specific invalid-reason explanations, AI leader changes reset incompatible alternate colors, unavailable sections and choices stay hidden or disabled, and options removed by a configuration refresh no longer remain in the CAI list.
- Fixed unit and city ownership labels so that they use the civilization's defined adjective and fall back to its localized name when the adjective is missing, in order to account for raw localization tags in Outback Tycoon and other scenarios.
- Fixed the unit panel failing to load in scenarios that remove unit-operation definitions, including the Alexander scenario. This caused a bug where you couldn't cycle units, or read their info
- Fixed certain UI widgets trapping navigation input if they are disabled
- Fixed an issue with the search pannel, where typed character echo interrupted the search result speech
- Search panels no longer move focus when a search has no results. An empty search now displays `Type text to search` instead of `No results`.

## [0.6.0] - 2026-07-15

### Added

- `F6` quick load now asks for confirmation before loading the quick-save slot and announces when loading is unavailable. The action is rebindable in the Key bindings tab.
- `F5` quick save announces whether the game was saved or saving is currently unavailable. The action is rebindable in the Key bindings tab.
- Added UI-opening key bindings announcements for why a screen cannot open, including unmet city-states, missing Great Works, unavailable spy or trade-route capacity, tutorial restrictions, disabled game capabilities, and the World Congress starting era.
- Added Surveyor commands for counting nearby improvements (`Ctrl+Shift+A` / `Ctrl+Shift+Numpad 4`), districts (`Ctrl+Shift+Q` / `Ctrl+Shift+Numpad 7`), and tile ownership (`Ctrl+Shift+Z` / `Ctrl+Shift+Numpad 1`), as well as listing visible neutral units (`Ctrl+Shift+D` / `Ctrl+Shift+Numpad 6`). All of these are rebindable in the Key bindings tab in game options
- `Shift+Space` (rebindable) speaks the current Action Panel turn blocker or between-turn waiting message. New Events settings independently control automatic turn-blocker and between-turn announcements.
- Changing the cursor audio volume plays a cursor step sound as a preview. Only works in game. You can still change the volume from the main menu should you wish
- World Scanner settings now include a beacon volume slider that plays a centered beacon preview when adjusted. Preview sound only works in game

### Changed

- Choosing a World Congress resolution outcome now automatically commits the free first vote. Special-session proposals still require an explicit vote to be added. This closely matches vanilla flow
- In world congress, the order in which you fill in each resolution is no longer fixed. as long as you resolve all blockers, you will be able to click the next button.
- World Congress target choices are always available and remain selected when changing outcomes. The Next button's tooltip now identifies every resolution or special proposal that still needs an outcome, target, or vote.
- Relative direction text now says `Here` whenever the target is on the reference tile, including unit rows, map tacks, map search, and scanner results.
- Unit-list row tooltips now report location followed by summary details.
- World Scanner group and item navigation refreshes the current live category, reflecting newly added or removed map items.
- Scanner sorting now stays anchored when inspecting or jumping to items. Changing category or subcategory resets the sorting origin to the current cursor, while spoken directions and distance continue using the cursor's live position. This should no longer jumble items around just because users moved the cursor.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- World Congress navigation now returns to the previously focused resolution after leaving and re-entering the resolution tree.
- Multiplayer join failures restore accessibility mod before displaying their error dialog, including missing-content and failed content-configuration cases. This should solve the mod failing to read localized text or any UI widget roles
- Map tacs now properly speak direction in the map-tacs list. This was broken
- Fixed escape handling for the governer confirm promotion dialog.
- Fixed an issue where the scanner tried to validate all items for every category on every scan. This caused it to lag in huge maps, or maps that are fully revealed. Woops
- Made staging-room team choices display as Team 1, Team 2, and so on instead of exposing zero-based team numbers.
- Fixed open dropdowns so that they keep focus on the same option when their screen content refreshes.
- Play By Cloud game setup refreshes no longer announce a stray `2`.
- Spatial sounds attenuate properly instead of playing at full volume regardless of posission
- Fixed an issue with popup dialogs not letting you press enter to do default action while focused on an edit box

## [0.5.0] - 2026-07-13

### Added

- World Scanner items can play a positional beacon from their map location when focused or when their direction is repeated via the end key (default binding). The beacon can be disabled in the World scanner settings.
- `Ctrl+S` now moves the navigation cursor to your capital city without changing the current selection.
- Successful immediate unit actions now announce their result, including stationary orders, improvements, feature and resource work, repairs, religious actions, support actions, and other direct commands. Improvement results identify what changed, such as `Farm built`, `Woods removed`, or `Farm repaired`.
- Visible unit movements are recorded in the persistent message buffer with their exact visible path, or their net direction when the path is discontinuous, plus their last known location. As with any other buffer entries that carry locations, you may use shift backslash (default) to jump cursor to this tile. Units moving together in a formation produce one movement-log message listing all formation members. Event settings allow you to choose what to announce; Military units, civilian units, both, or neither for each owner relationship. Only barbarian movement is enabled by default.
- Hotseat unit-movement announcements are held until the observing player's next turn begins.

### Changed

- Unit actions now trigger on key down instead of key release. This should solve the issue of them failing to execute due to releasing alt too quickly
- Navigation settings are now organized into Cursor, World scanner, and Events sections. Existing values for the moved settings will reset to their defaults because their storage sections changed. Sorry
- The Resources, City Status, and Gossip tabs in Empire Reports no longer have default key gestures. Their actions remain available for custom key bindings. You can still access the tabs from the reports screen, `f2` by default
- Expanded unit information when pressing the s key: friendly units include movement, status, combat stats, experience, upgrades, promotions, and carried aircraft; enemy units include combat strength, ranged strength, and range.
- Unit information now calls the unit's range value `Range` because it can represent noncombat capabilities such as an Observation Balloon's observation radius.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- - Interface information, spoken on cursor move or via space (default binding), now says that an area is uncharted without revealing hidden tile details.
- Queued paths, waypoints, and unit-action targets in the World Scanner once again announce their tile information instead of the `No tile` debug message.
- Formation movement is now tracked correctly in the unit-movement log and movement-cost previews.

## [0.4.0] - 2026-07-12

### Changed

- English display-language speech now simplifies accented Latin letters and ligatures so names with unsupported characters remain readable.

### Added

- The World Scanner Terrain category now includes all hidden tiles under the new Unexplored sub-category.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- World Scanner item navigation now plays the wrapping sound when crossing the first or last item.
- Optimized the scanner so that it performs better on bigger maps

## [0.3.0] - 2026-07-12

### Added
- Movement cursor information now reports the selected unit's total movement cost and, when nonzero, movement remaining on arrival. It respects all known movement rules.

### Changed

- World Scanner cities can now be grouped by civilization or navigated as one group per city. Grouping by civilization is enabled by default.
- Long tooltips and Great Person biographies are now divided into shorter, natural reading sections. The target length for splitting long text into spoken sections can be changed in mod Settings, under the UI category.
- Movement cursor information now reports the selected unit's total movement cost and, when nonzero, movement remaining on arrival.
- The geography tile readout now includes districts, buildings, and great works.
- Surveyor radius controls now use Shift+W to grow and Shift+X to shrink. Note: You need to manually rebind this or clear your "%localappdata%\Firaxis Games\Sid Meier's Civilization VI\InputSettings.json"

- Queued movement paths and waypoints now reflect the unit's current route whenever they are read, including on non-selected unit flags.

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Movement arriving next turn is now announced as taking 1 turn instead of 2 turns.

## [0.2.0] - 2026-07-12

### Changed

- In the options screen, dropdowns that only offer Enabled and Disabled are now presented as checkboxes.
- The Switch UI Layout control is no longer included in the accessible Options menu. It is useless for us.
- The Ctrl+Y tree now combines yields and strategic resources in two categories.
- Unit quick-move actions now announce `Not enough movement` instead of queueing an adjacent move for a later turn.
- Tooltips that only duplicate a label are no longer spoken.
- civilopedia lookup now opens using ctrl + i

### Fixed

- Zoom shortcuts announce the requested zoom level instead of the previous level.

- Unit movement no longer asks for combat confirmation when entering hostile territory or a non-attackable district without an attackable target.
- Fixed modifier-based input actions not registering when the modifier was released too early.

## [0.1.0]

### Added

- Initial release.
