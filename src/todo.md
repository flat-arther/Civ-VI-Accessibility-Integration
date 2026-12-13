## TODO

- [x] cover compatibility with UnitFlags which are used in other modes.
- [x] cover missing info from unit flag, announce levied and relligion at the end present, look at UnitFlag.UpdateName for already localized strings.
- [x] announce hero, promotion levels, and aircraft current count / capacity. note for promotion levels show only when a unit is not levied, and the unit has promotions following vanilla
- [x] investigate if aircraft carriers show their contents to sighted players for units you don't own, so we can say it contains x, y, z
- [x] investigate goverment screen appears to disallow unlock with gold on the same turn if you've confirmed your policies already
- [x] make settler lens recommendations
- [x]make contenents named zones that change if you move in to one, E.G.: contenent of europ. in order to cover the contenent lens.
- [x] show cities with religion majority to cover the religion lens
- [x] show appeal plots grouped by their level to cover the appeal lens. Other lenses that can be useful [https://civilization.fandom.com/wiki/Lens_(Civ6)]
- [x] revise and cover info missing from the unit panel
- [ ] make  a key show a list of units with a detailed view on a tile with enter allowing you to select your own units

## Suggestions

## Informational

- [x]unit promotions interface show a promotion tree for the class of that unit
- [x]settler lens shows differently colored spots, red = can't settle, bluish gray tiles = no access to fresh water, light green = coastal waters +1 to housing, bright green = access to fresh water from a river or a lake +3 to housing. it also shows icons on plots for loyalty , The negative Loyalty pressure from other civilizations is shown with number icons. Coastal tiles that may be flooded as the sea level rises are marked by a wave icon. There are 3 levels of coastal lowland tiles, which are also shown. (The tiles that belong to the first level which may be flooded by the first sea level rise are without numbers.).
  [x]Floodplains tiles and tiles that are susceptible to volcanic eruptions are marked with their corresponding icons.

[x] Add map search accessibility
[x] Add plot info for active lenses
[x] Handle different advisor recommendations
[x]Add some flag info to unit panel selection info plottooltip
[x] confirm that anti-air intercepter combat previews / results work as intended
[x]Make espionage shit accessible
[x] add city states to the cities category in the scanner
[x] Add districts to the scanner
[x]Fix bug in the gov screen, if you choose a policy, go to governments and back, it does not remember your selection while still excluding it from the picker
- [x] Rework the nav cursor class to send a cursor state table for events rather than splitting between jumping and regular movement
[x] Look ats in city-states, espionage, trade, and great people should move the cursor
[x] rework icon processing
[x] Add map pins to plot info and scanner
[x] city actions should not repeat the names in the tooltip
[x] add mod config
[x] / to jump back to selection
[x] Speaking input binding next to city and unit actions if any are bound
[x] Roads should be mentioned in plot info
-[x] Capital city should say capital
[x] turn status in chat panel
[x] the government screen has repeating Empty slot 1, Empty slot 1
[x] unit actions should not repeat name in tooltip
[x] should not stop player from moving if no combat stats are encountered. Game considers entering a city state teratory as a combat even though there is no enemy on the dest plot
[x] Dedications popup should not duplicate dedication name in tooltip
[x] governer panel is missing the biography. 
[x] Rework the diplomacy screen
[x] Recommendation types in tech and civic trees should report the correct advisor
[x] redo the scanner categories for the tourism and power lenses. They are shit
[x] dedup difficulty tooltip, it repeats label. 
[x] change dropdowns that have simple on off options to checkboxes
[x] add custom locale for hotkey strings that are symbols
[x] Make quick move keys not queue movement.

[x] Change label for friends list
[ ] online status repeats in tooltip for friends list, fix it
[x] Fix mp additional content missing dialog.
[x] Popup dialog enter to commit should be disabled for edit boxes so that input can bubble to the dialog's default action
[x] Fix dropdown focus restoration
[x] Play a sound when changing volume for cursor audio
[x] Have shift space announce turn blocker info

[x] offset the team numbering in team slot
[x] Scanner sort should be based on cashed plot id
[x] change scanner sound and add volume setting
[x] Fix wc unknown participant string
[x] Selection cursor move should be a setting
[x] Make home end in treeviews take you to the start or end of a node, control home end can take you to the top or bottom
[x] Add a config for treeview for whether home and end takes you to the end of node
[x] Make current production node function same as queue items
[x] Fix issue with city details panel not updating before the rename popup closes
[x] Add announcements for capturing units
[x] del on map pins in the list deletes them
[x] ctrl enter in unit list to jump cursor without selection
[x] tie mod audio volume to game master volume
[x] Add setting for announcing combats that are not yours
[x ] Religious units that don't share a religion with the player should be enemies
[x] Add buffer messages tab to notifications
[x] typeahead settings for result nav and tooltip search
[x] Fix civilopedia lookup to support colon separators
[x] Add fresh water to the shift z terrain count
[x] Fix the Surveyor terrain counts to remove mountain terrain from the list, since it is already counting how many mountains there are
[x] Group mountains by range in the scanner
[ ] APpend unit type to named units
[x] Merge city-state details in to table
[x] Add graph mode to tech and civic trees.
[x] Fix issue with tutorials losing focus in diplomacy
[x] Item pos should only be spoken in containers
[x] Mod tutorials interrupt focus even when tutorial widget is not the top. 
[x] Add amenities to the city banners
[x] Builders allow you to form escort formations in tutorial. Disable this when not in free roam
[x] Add scanner category quick slot bindings
[x] City status should show production items and turns
[x] Shift required envoy total up by one in city-state screen
[x] Surveyor  should show religious enemy units
[x] Add a way to toggle the mod for hotseat
[x] Typeahead should prioritize current depth
[x] Auto announce yields in city management interface
[x]Add support for detailed map tacs
[x] Add support for better balanced game
[x] Add support for better trade screen
[x] Add support for better reports screen
[x] Add support for extended policy cards
[x] Add support for quick deals
[x] Add volcanos to disasters subcategory even if inactive
[x] Split districts and buildings, as well as repairs in the production panel
[x] Group spies in the espionage screen by civ, copy trade route overview
[x] Food summary in the city details growth tooltip should show net per turn, not raw yield
[x] Sort the valid targets for districts by highest adjacency bonus. Add a yields category that sorts by highest
[x] Cities should be reported as zones
[x] Moving greatworks might be bugged, when trying to move from palace
[x] Look in to handling forest fires in disaster history
[x] 0 build charges doesn't necessarily mean the unit does not support charges. Change the string
[x] Transfer to city for great people should bring up a list similar to espionage and trade
[x] Add confirmation dialogs for appointing governers and leaving mp staging room
[x] add dragging to world builder
[x] Get rid of screen reader interrupt on widget push
[x] Add a setting for simplified treeview navigation
[x] River flow direction reporting
[x] Add support for real Era Tracker
[x] prepend city name to City center
[x] Redo the targetting interfaces, prevent interfaces from closing when pressing enter on an invalid tile
[x] Look in to stacked multiplayer notifications
[x] The location appended to movement log strings is confusing. Change the separator.
[x] alerts on ; and ' say at here, rather than just here
[x] closing popups should have a speech interrupt so that it doesn't read the popup under it. for example when you pick religions and it reads the underlying popup even though it's already closed
[ ] Add support for top panel extension pro, prehistoric era
[ ] Look in to coastal raide yield reporting
[ ] You keep forgetting about the online pause panel. Stop forgetting