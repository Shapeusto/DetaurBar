# Changelog

## 2026-11-16 — People > Guild: prune members who left the guild

### Fixed
- **Members who left the guild (kicked / quit) kept showing in People > Guild** with their "days" counter. The guild member cache (`DetaurBarDB.people.guildMembers`) is persisted and was only reset when the guild name changed; members absent from a freshly-loaded roster were just marked `online = false` instead of being removed, so ex-members lingered forever. `GetGuildMembers` (`DetaurBar_Data.lua`) now drops cached members that are not in the current roster **once the roster is fully loaded** (`GetNumGuildMembers() > 0` and no `GetGuildRosterInfo` entry returned `nil`), while still keeping offline members visible during partial roster loads.

## 2026-11-16 — Recipes: reagent price missing for gems not in the offline DB

### Fixed
- **Recipe reagents with no offline DB entry (e.g. the uncut "Dragon's Eye" gem) showed no current price** in Price > Recipes, even when the item was tracked with price history. The offline `ItemDatabase` only contains the *cut* gems (`bright/solid/bold … dragon's eye`), not the base `"dragon's eye"`, so `GetItemIdFromText(reagentName)` returned `nil` at capture time and the reagent was stored with `itemId = nil` — leaving nothing to look up the price history against.
- **Capture fix** (`DetaurBar_UI_Recipes.lua`, `HandleRecipeLink`): the reagent item ID is now also read from `GetTradeSkillReagentItemLink(i, r)` (the client-provided link) when the offline name lookup fails, so new captures always get the correct ID.
- **Render fix**: new helper `DetaurBar.UI.ResolveReagentItemId(reagent)` resolves the ID in order — stored `itemId` → offline DB name lookup → `GetItemInfo(name)` link parse → tracked price-list name match — and writes the resolved ID back into `reagent.itemId` so it persists. `RenderRecipeBox` and `ComputeRecipeTotals` now use it, so existing recipes self-repair (reagent row price and the "Total cost" line appear) and new captures are correct up front.

## 2026-11-15 — Price > Chart: name search input box

### Added
- **Short search input box in the Price > Chart toolbar** (`DetaurBar.UI.chartSearchBox` in `DetaurBar_UI_Price.lua`), placed between the Order mode toggle and the list dropdown. Typing filters the Chart item list live (`OnTextChanged`), case-insensitively, matching against the item name resolved offline via `DetaurBar.Data.GetItemName(itemId)` (fallback to the raw title). e.g. `nor` shows only "Northern Spices" and similar.
- Placeholder "Filter" + tooltip; the box hides automatically in News view (same as the Order mode toggle, via `newsViewToggle:UpdateVisualState`).
- Filter state is runtime-only (`DetaurBar.UI.chartSearchText`); the filter is applied in `RefreshTasks` (`DetaurBar_UI.lua`) only for the non-news Chart view, so News/Bank/List/Recipes/Sales are unaffected.

## 2026-11-15 — Price > Sales sub-tab (my auctions) + group-by-item toggle

### Added
- **New Price sub-tab "Sales"** (`DetaurBar_UI_Price.lua`): lists everything you currently have in the Auction House — icon, name, quantity and price (buyout, else current bid, else min bid). Data is read from the owned-auction list (`GetNumAuctionItems("owner")` / `GetAuctionItemInfo("owner", i)`); the item ID is parsed from `GetAuctionItemLink("owner", i)` because `GetAuctionItemInfo` does not reliably return the ID in 3.3.5a. Hover shows a tooltip (quantity, buyout, current bid); shift-click links the item to chat.
- **Persistent cache** (`DetaurBarDB.salesCache`): the list survives leaving the Auction House and reloads. It is overwritten only when fresh data is available (`GetNumAuctionItems("owner") > 0`) or when `AUCTION_OWNED_LIST_UPDATE` confirms the list is genuinely empty (`RefreshSalesList(true)`); otherwise the last known list is shown.
- **Refresh button + summary** in the Sales header row: "Refresh" reloads the list, and the summary shows the auction count and total buyout.
- **"Group by item" toggle** (icon `INV_Jewelcrafting_Dragonseye03`, next to Refresh): switches between listing every auction individually and grouping identical items with their total count and total buyout (e.g. `10x Earthroot  20G 2S`). Runtime-only state `DetaurBar.UI.salesAggregateMode`; aggregation is done by `DetaurBar.UI.GetAggregatedSalesItems()`.

### Changed
- `DetaurBar_Core.lua` registers `AUCTION_OWNED_LIST_UPDATE` and refreshes the sales list on `AUCTION_HOUSE_SHOW`.
- Price sub-tab visibility (Settings > Price checkboxes) and the `priceSubTabsVisible` default now include "Sales".

## 2026-11-14 — Chart: right-click delete for buy/sell markers + crash fix

### Added
- **Right-click delete for buy/sell markers** on the Price > Chart graph (`DetaurBar_UI_Graph.lua`). The red/green buy/sell dots now register `RightButtonUp` and open the same confirmation dialog as price points, showing "Delete this buy/sell record?". New helper `DetaurBar.Data.DeleteBuySellRecord(itemId, ts, type)` removes the matching record from `DetaurBarDB.buySellHistory`. The confirmation frame was generalized (`ShowDeleteConfirm`) to handle both price points and buy/sell records.

### Fixed
- **Game crash when viewing items with buy/sell records outside the price history time range** (e.g. Swiftthistle). `toX(recTs)` for an out-of-range timestamp produced a huge negative x-coordinate (only `by` was clamped, not `bx`), so `DrawGfLine` computed millions of dot steps and ran out of memory. `bx` is now clamped to the plot area like `by`, and `DrawGfLine` caps its step count at 2000 as a safety net, so no coordinate can ever crash the graph again.
- **Lua 5.1 `for`-loop closure bug**: the loop control variables `p` (price points) and `rec` (buy/sell) were captured by the tooltip/delete closures, so every dot referenced the *last* iteration's timestamp/price — tooltips showed the wrong record and right-click delete removed the wrong entry. Both loops now copy `ts`/`price`/`type` into per-iteration locals before the closures.

## 2026-11-13 — Loot rows: delete button missing until reload

### Fixed
- **The delete (X) button did not appear next to newly added Loot items until a reload.** The `loot_add`/`loot_delete`/`sell` branch in `RefreshTasks` (`DetaurBar_UI.lua`) never set `row.deleteBtn` visibility, unlike every other branch. Rows are pooled and reused across categories, so a row previously used for a header, People > Guild, Price Recipes, or Price order-mode item (all of which hide the delete button) kept it hidden when later reused for a loot item; after a reload the rows are recreated with the button visible by default. Added an explicit `row.deleteBtn:Show()` so the button appears immediately when an item is added.

## 2026-11-02 — People > Guild: "days" counts calendar days

### Fixed
- **The guild-member day counter used full 24-hour periods**, so a member first seen on 31 Oct still showed "1 day" on 2 Nov (only ~1.5 days elapsed). `DetaurBar.Data.GetGuildMembers` now uses the new `GuildDaysSince` helper (`DetaurBar_Data.lua`), which compares calendar dates (31 Oct → 2 Nov = 2 days) and falls back to elapsed days if the date conversion fails.

## 2026-11-01 — People > Guild shows all guild members (not only online)

### Fixed
- **People > Guild only listed members that were in the currently loaded roster** (effectively the online players). The guild roster was requested only on `PLAYER_LOGIN`, and the old code pruned offline members from `guildSeen` on every update, so offline members never appeared and their `firstSeen` kept resetting.
- The roster is now re-requested on `PLAYER_ENTERING_WORLD`, on `PLAYER_GUILD_UPDATE`, when opening People > Guild, and whenever the roster looks incomplete (some entries return no name). New helper `DetaurBar.UI.RequestGuildRoster(force)` in `DetaurBar_UI_People.lua`, throttled to one request per 5s.

### Changed
- **`DetaurBar.Data.GetGuildMembers` now persists every member** in `DetaurBarDB.people.guildMembers` and builds the list from that cache, so offline members stay visible instead of being dropped. Online state is refreshed from the current roster; the list is sorted online-first, then by first-seen date.
- Added a one-time migration from the old `DetaurBarDB.people.guildSeen` timestamp map into `guildMembers` records; `guildSeen` is cleared after migration.
- The member cache is reset automatically when the guild name changes (`DetaurBarDB.people.guildName`), so members from a previous guild do not leak into the new one.

### Notes
- "Days" is the time since the addon first recorded the member, because the 3.3.5a API does not expose a real guild-join date. With the pruning removed, it now increments reliably and is no longer reset between sessions.

## 2026-10-21 — Item tooltips include the last AH scan price

### Added
- **All addon item tooltips now show the latest AH-scanned price** (`AH price:` line, gold value) via the new helper `DetaurBar.UI.AppendLastScanPriceToTooltip(tooltip, itemId)` in `DetaurBar_UI.lua`. It skips the line when the global `OnTooltipSetItem` hook has already added it, so hyperlinked items never show it twice.
- Wired into: loot/sell/price list rows and recipe reagent sub-rows (`DetaurBar_UI.lua`), Price > Recipes ingredient rows (`DetaurBar_UI_Recipes.lua`), Price > Bank grid slots (`DetaurBar_UI_Price.lua`), and the Alert > Buffs item-cooldown + Alert > Item tracking slots (`DetaurBar_UI_Settings.lua`). This covers items not yet in the client cache (offline fallback tooltips), which previously had no price line.

## 2026-10-21 — News view: sort arrows on Low/High price headers

### Added
- **Sort arrow in the "Low price" and "High price" header rows** of Price > Chart > News view (`DetaurBar_UI.lua`, row `sortBtn`). Clicking toggles the section between its default order and sorting by the latest AH-scanned price, highest first. Each section has its own independent state (`DetaurBar.UI.newsSortLowByPrice` / `newsSortHighByPrice`, in `DetaurBar_UI_Price.lua`); items without a scanned price sort to the bottom (tie-break by title).
- The arrow is grey in the default state and gold when the price sort is active; its tooltip is split into short lines and explicitly states the state: `Default state: Price list order` vs `Sorted by latest price (highest first)`, with the click action for each.

## 2026-08-15 — News view: new icon + click-through to Chart graph

### Changed
- **The News view toggle icon in Price > Chart is now `INV_Jewelcrafting_Dragonseye03`** (previously `INV_Misc_Note_02`), at `DetaurBar_UI_Price.lua`.

### Added
- **Clicking an item row in the News view now jumps to the Chart view with that item's graph open** (`DetaurBar_UI.lua`, row `OnMouseDown`). It sets `expandedPriceItemId` to the clicked item, switches `newsViewActive` off (and updates the toggle visual state), forces `chartGraphVisible = true`, selects the item in the threshold row and calls `SelectPriceItemSubTab("Chart")`. Header rows (Low/High price, No alerts) are ignored.

## 2026-08-15 — Swapped Chart toolbar toggle order

### Changed
- The **News view toggle** is now the first (leftmost) icon in the Chart toolbar (anchored at `priceChartToolbar` LEFT 6) and the **Order mode toggle** sits right of it (anchored to its RIGHT). Previously the Order mode toggle was leftmost.

## 2026-08-15 — Removed the "AH scan filter" bar; the Chart toolbar dropdown is now the single list filter

### Changed
- **The separate "AH scan filter:" bar (label + dropdown + News Display Mode toggle) is gone.** It was shown only in the News view and the user decided it should not be there — News view now shows just the Low/High alert list with the **Scan AH + AH Scan Interval** row at the bottom.
- **`DetaurBar.UI.chartListDropdown` (right side of the Chart toolbar) is now the single list filter.** Selecting a list sets BOTH `activePriceListName` (Chart item list filter) AND `DetaurBarDB.settings.scanFilterList` (which lists the AH scan includes + what News view shows). News view always respects this dropdown.
- **Removed code:** `newsScanFilterRow`, `newsScanFilterDropdown` (+ `UpdateNewsScanFilterDropdownText`), `newsModeToggle` and the `newsShowMode` setting (including its DB init). News view scroll frame top is back to y = -120.
- On entering the Chart sub-tab, `activePriceListName` is synced from `scanFilterList` and the dropdown text reflects `scanFilterList` (default `All`).

## 2026-08-15 — News merged into Chart as a toggle view

### Changed
- **News is no longer a separate sub-tab.** The Price item sub-tabs are now `Chart / List / Bank / Recipes`. News is now a **view inside the Chart sub-tab**, switched by a new **News toggle icon** in the Chart toolbar (`DetaurBar.UI.newsViewToggle`, `INV_Misc_Note_02`, active state `DetaurBar.UI.newsViewActive`).
- **Chart toolbar icons:** the **Toggle Graph**, **Toggle Threshold** and **Toggle Buy/Sell** icons were removed. Only **Toggle Order Mode** and the new **News view toggle** remain.
- **News view** (toggle ON): shows the Low/High price alert list; the **AH scan filter** row (dropdown + display-mode toggle) appears directly below the toolbar (`newsScanFilterRow`, y = -120) and the **Scan AH + AH Scan Interval** row sits at the bottom (`priceAhIntervalRow`), exactly as the old News sub-tab. The enter-item bar, threshold row and graph are hidden.
- **Chart view** (toggle OFF): everything as before — threshold bar, graph, sub-tab bar and enter-item bar.
- **Code:** all `activePriceItemSubTab == "News"` branches were converted to the helper `DetaurBar.UI.IsNewsView()` (= `activePriceItemSubTab == "Chart" and newsViewActive`) in `RefreshTasks`, `UpdateContentAnchors`, `UpdateInputPlaceholder`, `AddNewItem`, drag-drop and row handlers. Default active sub-tab is now `"Chart"`. Settings > Price no longer lists a News checkbox.

## 2026-08-15 — News bar layout tuning (icon placement)

### Changed
- **Fine-tuned the position of the News display mode toggle icon** (`DetaurBar.UI.newsModeToggle`) so it sits inside the News scan filter bar.
- **Bar layout (final):** left side = the "AH scan filter:" title label, right side = toggle icon + select box. The icon is anchored to the **left edge of the dropdown** (`RIGHT / LEFT` point) with `x = 15, y = 2`.
- **Why these offsets exist:** the icon was originally placed outside the bar (right-aligned to the bar edge, `RIGHT / RIGHT`), which overlapped the selectbox. We then moved it to the left of the dropdown and made several small adjustments (`-4 → +4 → +9 → +13 → +15` px, `0 → 2` px) purely to line up the layout. Any future edits to this row must keep the **Title | icon, selectbox** structure and the icon anchored to the dropdown's left edge, NOT to the bar's right edge.

## 2026-08-15 — News list respects AH scan filter + display mode toggle

### Added
- **New toggle icon on the Price > News scan filter bar** (left of the caption dropdown, `DetaurBar.UI.newsModeToggle`, icon `INV_Misc_Note_02`, with tooltip): ON (gold border) = `DetaurBarDB.settings.newsShowMode == "selected"` — News Low/High list only shows items from the list selected in the AH scan filter dropdown (e.g. selecting `Gems` filters News to Gems items; `Default` shows only items without a list; `All` shows everything). OFF (desaturated) = `"everything"` — News always shows Low/High items from all lists regardless of the filter. Clicking the icon calls `RefreshTasks`.
- The display-mode control now lives in **Price > News** (as a toolbar toggle); it was removed from Settings > Price.

## 2026-08-15 — Scan filter moved from Chart toolbar to a News dropdown

### Changed
- **The AH scan list filter is no longer a toolbar icon in Price > Chart.** The 4th toolbar icon (note icon with a checkbox panel listing every price list) is gone — the Chart toolbar now only has Graph, Threshold, Order mode and Buy/Sell markers.
- **New single-select dropdown in Price > News**, placed directly below the sub-tabs and above the Low price list ("AH scan filter:", right-aligned). It lists every price list plus `All` and `Default` — you pick exactly one. Checkboxes are gone.
- DB: `DetaurBarDB.settings.scanEnabledLists` (multi-select table) is replaced by `DetaurBarDB.settings.scanFilterList` (a single string: `"All"`, `"Default"`, or a list name). Existing data is migrated on load (one checked list keeps that list; multiple/empty map to `"All"`). Default is `"All"`.
- AH scanning (`DetaurBar_AHScan.StartScan`) now uses `scanFilterList`: `All` scans every price item, `Default` only items without a list, a list name only items in that list.

## 2026-08-15 — Price > News: cleared threshold left stale Low/High price alerts

### Fixed
- **Items kept showing in Price > News > Low/High price after clearing their Min/Max threshold** (e.g. Potent Ametrine, Luminous Ametrine). The News list is driven by the sticky `frequent`/`frequentHigh` alert flags (set by the AH scan), not by the threshold value itself. Saving an empty/0 threshold via the ✓ button set `threshold = 0` but left the flag set, so the item stayed in the News list indefinitely (the AH scan skips items without a positive threshold and never cleaned it up).
- `SavePriceThreshold` (`DetaurBar_UI_Price.lua`) now clears `frequent` when the low threshold is saved as 0/blank, and `frequentHigh` when the high threshold is 0/blank, so a cleared threshold immediately removes the item from News.
- Added a one-time DB migration that clears already-stuck `frequent`/`frequentHigh` flags on existing price items whose threshold is 0/unset, so News only lists items that actually have an active threshold.

## 2026-08-04 — Price Chart: some rows rendered indented

### Fixed
- **Price > Chart rows appeared pushed right** (and the same in News/Loot) after visiting Price > Recipes. Recipe reagent sub-rows set the pooled row's icon anchor to `LEFT 26` but never restored it, so any Chart/News/Loot row whose pooled frame had previously rendered a reagent kept its icon at x=26, shifting the whole row right. The icon anchor is now reset to the default `LEFT 6` at the top of every row render in `RefreshTasks` (Recipes still overrides it to 26 for reagent sub-rows).

## 2026-08-04 — Bank: source checkboxes fell outside the panel

### Fixed
- **Price > Bank: the Personal/Bank/Guildbank checkboxes were below the visible panel** at the default frame size (300x430). The 6x6 grid + divider + 3 stacked checkboxes needed ~370px but the panel was only ~296px, so the checkboxes rendered off-screen (and a horizontal workaround made them overlap). The frame's default/min height is now **485** (`DetaurBar_UI.lua`, was 430) so the vertically stacked checkboxes fit below the divider; the grid slots stay 36px (gap 1) so the full 6x6 grid + 3 checkboxes need ~340px against the ~351px panel.

## 2026-08-04 — Recipes: show thresholds on tracked items

### Added
- **Threshold badges in Price > Recipes**: if a recipe's crafted item (or a reagent) is tracked in the Price list and has thresholds set, a very small `Xg` / `Yg` badge is shown right-aligned on that row — gold (`cffffd700`) for the low threshold, orange (`cffff8000`) for the high one, no LOW/HIGH words. Recipe rows get the crafted item's thresholds, reagent rows get each reagent's own thresholds. Resolved via `DetaurBar.UI.GetItemThresholdText(itemId)` (price list lookup by item ID).

## 2026-08-04 — Recipes: fix "could not find" for hidden recipes

### Fixed
- **Some recipes couldn't be added** ("Could not find ... in the open profession window", e.g. Last Week's Mammoth). In 3.3.5a, collapsed subclass headers hide their recipes from `GetNumTradeSkills`/`GetTradeSkillInfo`, and the "Have Materials" filter hides un-craftable ones. Capture now expands all collapsed headers (`ExpandTradeSkillSubClass`) and temporarily disables the Have Materials filter, then restores both. Matching is done by item ID via `GetTradeSkillItemLink(i)` (`item:(\d+)`) with a name fallback — `GetTradeSkillInfo`'s 2nd return is `"header"`/`"rank"`, not a texture.

## 2026-08-04 — Recipes: correct icons + linkable reagents

### Fixed
- **Recipe icons were wrong** (e.g. Goblin Rocket Fuel showed Potion of Speed's icon). `GetTradeSkillInfo(i)` returns an unreliable texture in 3.3.5a. The crafted item ID is now parsed from the recipe link and the icon is resolved offline via `DetaurBar.Data.GetItemTexture(itemId)`. Existing recipes are auto-repaired on render (name → offline ID lookup). Recipe entries now store `itemId`.
- **Expanded reagents were plain text** ("1x Goldthorn"). Each reagent now renders as its own indented sub-row with icon + `countx name` (icons resolved offline). Clicking a reagent row links it to chat; shift-click on a recipe row links the crafted item.
- Reagent entries now store a resolved `itemId` at capture time (offline name → ID via `DetaurBar.UI.GetItemIdFromText`).

## 2026-08-04 — Price > Recipes sub-tab

### Added
- **New Price sub-tab "Recipes"**: track your profession recipes with a linked material list.
- **Profession dropdown** ("All" + your primary professions, detected via `GetNumSkillLines()`/`GetSkillLineInfo(i)` — `GetProfessions()`/`GetProfessionInfo()` do not exist in 3.3.5a). The list below filters recipes by the selected profession.
- **Recipe link input**: shift-click a recipe in your open profession book (TradeSkill window) into the input box and press Enter. The addon matches the linked recipe by name against the open profession window and captures its icon + reagents (`GetTradeSkillReagentInfo`) at link time, storing them in the recipe entry — the profession book never has to be open again.
- **Click a recipe row** to expand/collapse its reagents under the recipe name (e.g. `2x Frost Lotus`). Click again to collapse. Delete (X) removes the recipe.
- Stored in `DetaurBarDB.recipes` (new DB section), created with `DetaurBar.Data.AddRecipe`, removed with `DetaurBar.Data.DeleteRecipe`.
- New module `DetaurBar_UI_Recipes.lua` added to the TOC after `DetaurBar_UI_Price.lua`.

## 2026-08-04 — Price Chart: list-scoped move up/down + News delete tooltip

### Fixed
- **Chart move up/down buttons did nothing when a specific price list was selected** (e.g. "Gems"). The reorder worked on the full `price` array, so the button swapped the row with a neighbour that belonged to a different (invisible) list — the displayed order never changed. Now both buttons operate on the list-filtered set (`GetVisiblePriceItems`, same filter logic as `RefreshTasks`) and swap with the adjacent **visible** row.
- **Price > News delete (X) button had no tooltip.** Added hover tooltip: in News it reads "Remove Alert — Removes this item from the alert list and clears its threshold." (it clears `frequent`/`threshold` or `frequentHigh`/`thresholdHigh`), elsewhere "Delete — Removes this item from the list."

## 2026-08-04 — Armor icons over all visible enemy players

### Changed
- **Show armor** now draws the armor icon above **every visible enemy player** nameplate — no targeting needed and no separate "All enemies" checkbox. The previous target/mouseover-only mode is gone.
- **How it works**: in 3.3.5a enemy player nameplates show a class-colored health bar, so the class (and armor type) is read from the bar color via a reverse `RAID_CLASS_COLORS` lookup (the same technique LibNameplates uses). Friendly players show a blue bar and NPCs show reaction colors, so they never match and no icon is drawn for them. Works with default, TidyPlates, Aloft and ElvUI plates.
- **Performance**: per-plate class-color→armor result is cached (`plateCache`) and only recomputed when the bar color changes; icons are created lazily (only for confirmed enemy plates) and `SetTexture` only runs when the icon path changes. Settings are read once per scan instead of per plate.

### Fixed
- **Icons showed nothing until mouseover**: the class was only read from the health bar color, and enemy player nameplates are red by default when the client has **Show Class Colors in Nameplates** off — a red bar matches no class. The addon now auto-enables the `ShowClassColorInNameplate` CVar on login so enemy bars become class-colored. The current target and mouseover plates always fall back to reliable unit-based class detection, so those icons work regardless of the CVar.

## 2026-08-03 — Armor type icons on enemy nameplates

### Added
- **Settings > Various**: below the 3 existing checkboxes a divider (`UI-FriendsFrame-OnlineDivider`) and a **Show armor** checkbox (`DetaurBarDB.settings.showArmorEnabled`).
- Below it 4 armor-type rows (Mail / Plate / Cloth / Leather), each with an enable checkbox (`armorShowMail`/`armorShowPlate`/`armorShowCloth`/`armorShowLeather`) and a clickable icon button.
- **Icon picker**: clicking an armor icon opens a small panel with a preset grid of armor icons (`INV_Chest_*`, shoulders, helmets). Selection is saved to `DetaurBarDB.settings.armorIcons[type]`. The picker is hidden on sub-tab switch and settings-menu close, and reuses the same divider pattern (created once, `Hide()`-only).
- **New module `DetaurBar_UI_ArmorIcons.lua`**: when Show armor is enabled, draws the chosen icon on the nameplate of the current **target** and the **mouseover** unit.
- 3.3.5a limitation: nameplates have no native unitID (no `C_NamePlate`/`NAME_PLATE_*` events). The plate is matched the same way PlateBuffs does it — target plate has full alpha (≥0.99) and mouseover plate has a visible highlight region, both cross-checked against the unit name. Works with default, TidyPlates, Aloft, Kui, dNameplates and ElvUI plates.
- Armor type is inferred from class (max-level mapping): Warrior/Paladin/DK→Plate, Hunter/Shaman→Mail, Rogue/Druid→Leather, Mage/Priest/Warlock→Cloth. Only enemy players are shown.

## 2026-08-01 — Settings menu divider leaked into all sub-tabs

### Fixed
- **Divider (Settings > Price) visible in all Settings sub-tabs**: `RebuildSettingsMenuCheckboxes` cleared content via `panel.content:GetChildren()`, which returns only Frames — Textures are not included, so the divider was never cleaned up and stayed visible after switching sub-tabs.
- **`SetParent(nil)` crash on texture**: 3.3.5a does not allow `SetParent(nil)` on textures/fontstrings. Fixed by creating the divider once (`panel.priceDivider`), reusing it, and only `Hide()`-ing it in the clear step.

## 2026-08-01 — Move "Scan auction house" checkbox to Settings > Price

### Changed
- **"Scan auction house" checkbox moved from Settings > Various to Settings > Price**: now shown below a divider (`UI-FriendsFrame-OnlineDivider`) under the News/Chart/Bank/List sub-tab checkboxes. Same persisted setting `DetaurBarDB.settings.ahScanningEnabled`.
- Settings > Various now has: Autosell junk and autorepair, Show alerts in chat, Ignore Yell.

## 2026-08-01 — "All" default price list (shows every item, no scanning)

### Added
- **"All" as a second always-available default list** alongside "Default" in both the Chart and List sub-tab dropdowns. Shows **all** tracked items (no list filtering). Like "Default", it's hardcoded and not stored in `DetaurBarDB.priceLists`.
- **"All" has no scan option** — excluded from the Chart scan-filter checkbox panel (which only lists real lists from `priceLists`).
- `InitializeDB` cleanup: removes any legacy `"All"` from `priceLists` and untags items with `list == "All"` (reserved name).

### Changed
- `RefreshTasks` list filtering: `"All"` inserts every item; `"Default"` still shows only untagged items.
- Adding items while "All" is selected in List sub-tab does **not** tag them with a list (falls to Default).
- Add-list input/button rejects creating lists named `"Default"` or `"All"`; delete button refuses to delete them.
- Item copy-to-list popup skips `"All"` (not a real list target).

## 2026-08-01 — Deleted price item prints to chat

### Added
- **Deleting a price item now prints to chat** `[DetaurBar] Deleted: <name>` (name resolved via offline DB / `GetItemInfo`, falls back to raw title). Applies to Price > Chart, List and Bank sub-tabs.

## 2026-08-01 — Buy/Sell markers: connected line + tooltips, no vertical line

### Changed
- **Buy/Sell markers in Chart graph redesigned**: previously each buy/sell was a dot + full-height vertical line. Now:
  - **Vertical line removed**.
  - **Markers connected chronologically** with a thin line (colored by the point type), like the regular price series.
  - **Hover tooltip** on each marker (same as regular price points): date/time + "Buy"/"Sell" + amount in gold. Dot enlarges on hover.
- Right-click delete intentionally not added for buy/sell markers (deletion only exists for price history points).

## 2026-08-01 — Chart item switching too slow (3s freeze)

### Fixed
- **Switching between items in Price > Chart froze for ~3 seconds**: every switch redraws the graph, and `DrawGfLine` created one texture per pixel. Axes (x2), 3 gridlines and buy/sell marker lines each spanned the full plot width (~650px), so one redraw created ~4000–5000 textures via `CreateTexture` — the freeze.
- **Axis-aligned lines now use a single texture each**: added `DrawGfHLine` / `DrawGfVLine` (one texture per horizontal/vertical line) used for axes, gridlines and buy/sell marker lines. Dot-stepping (`DrawGfLine`) remains only for diagonal data-point connectors.
- **Texture/label/frame pooling**: `ClearGraphObjects` no longer drops the object tables; `GfTex`/`GfLabel`/`GfFrame` now reuse hidden objects from the pool instead of re-creating them on every redraw. First draw still builds the pool; subsequent item switches just reposition existing objects.

## 2026-08-01 — Sold-auction detection fix + mailbox scan performance

### Fixed
- **Sold auctions never recorded to graph**: mail subject is `"Auction successful: <item>"` (server string), but detection matched `AUCTION_SOLD` (`"Auction Sold"`) which never matches. Added `IsAuctionSoldSubject()` — matches `"Auction successful"` and `"Auction sold"` literals plus the localized global as fallback.
- **Sold mail had no itemLink**: successful-auction mail contains only money (item name lives in the subject). Added `SubjectItemName()` to extract the name after the colon and look it up in the offline DB.
- **Whole game lag while collecting mail**: the scan iterated all 50 inbox mails on every `MAIL_INBOX_UPDATE` calling `GetInboxItemLink()` for each, then rebuilt the whole UI via `RefreshTasks()` on every event. Now:
  - Subject pre-filtered for `"auction"` before any `GetInboxItemLink()` call (only auction mails resolved).
  - Sold (money-only) mails processed without `GetInboxItemLink` at all.
  - 1s throttle between scans (`lastMailScan`).
  - `RefreshTasks()` only called when a transaction was actually recorded.
- Removed per-mail DEBUG spam lines from `ScanMailboxForSells`.

## 2026-07-29 — Buy/Sell price markers on graph (Auctioneer-compatible)

### Added
- **Buy/Sell price tracking**: records when you buy or sell items from your price tracking list. Data stored in `DetaurBarDB.buySellHistory[itemId:faction]` as array of `{ts, type, price, quantity}` records.
- **5th Chart toolbar icon** (bag icon `INV_Misc_Bag_01`): toggles `chartBuySellVisible` setting. Show/hide buy/sell markers on the price graph.
- **Graph markers**: red vertical line + dot (7px) for buys, green vertical line + dot for sells. Larger than regular data points (5px). Vertical lines at 30% alpha.
- **DB functions**: `RecordBuyTransaction`, `RecordSellTransaction`, `GetBuySellHistory`, `IsItemInPriceList`.
- **RecordBuyTransaction fallback**: when price=0 (mailbox buy), uses last scanned AH price from `priceHistory` for accurate graph positioning.

### Changed
- **Detection via mailbox only** (Auctioneer-compatible): removed all AH hooks (`BuyoutAuction`, `BrowseBuyoutButton`). Auctioneer replaces the AH UI making those hooks unreliable.
- **Sell detection**: `MAIL_INBOX_UPDATE` event (not `MAIL_SHOW` — the latter fires before inbox data is ready). Scans for "Auction Sold" mails with money, extracts item name from subject, looks up ID in offline DB.
- **Buy detection**: via mailbox "Auction Won" mails (item attachment). Captures both buyouts and bid wins.
- **Deduplication**: `processedMails` table, cleared on `MAIL_CLOSED`.
- **Case-insensitive subject matching**: `"Auction won"` vs `"Auction Won"` — both match now using `subjectLower:find(wonStr:lower())`.
- **Uses Blizzard globals**: `AUCTION_WON`, `AUCTION_SOLD` for localization, with hardcoded fallbacks.
- **Auctioneer note**: added to AGENTS.md that Auctioneer breaks AH hooks so mailbox is the only reliable source.

### Fixed
- **Buy marker price=0**: mailbox buys had price=0, causing red dot at graph bottom edge. Now falls back to last scanned AH price from `priceHistory`.
- **`MAIL_SHOW` timing**: `MAIL_INBOX_UPDATE` used instead — fires after inbox data is actually loaded.
- **Case-sensitive match**: `"Auction won"` (lowercase w on Warmane) failed `subject:find("Auction Won")`.
- **Graph nil guard**: `rec.price or dMin` prevents error when price is nil.

## 2026-07-28 — Order mode buttons leaking into Bank/Notes/Loot tabs

### Fixed
- **`listCopyBtn` and `downBtn` visible in Bank sub-tab**: order mode check (`chartOrderMode`) applied globally to all price sub-tabs, so Bank rendered with order-mode buttons when `chartOrderMode = true`. Added `activePriceItemSubTab == "Chart"` guard to only show these buttons in Chart.
- **`listCopyBtn` and `downBtn` visible in Notes tab**: `tasks_` rendering section never hid these buttons — they remained visible from previous tab state. Added `row.downBtn:Hide()` and `row.listCopyBtn:Hide()`.
- **`listCopyBtn` and `downBtn` visible in Loot tab**: same issue — `loot_add`/`loot_delete` section missing hides. Added both `:Hide()` calls.

## 2026-07-27 — Scan filter toggle, list semantics fix

### Added
- **Chart toolbar 4th icon (scan filter toggle)**: click opens a checkbox panel below the toolbar with one checkbox per price list. Checked lists are included in AH scanning; unchecked lists are skipped. Positioned after the 3 existing toggle icons.
- **`DetaurBarDB.settings.scanEnabledLists`**: table tracking which lists are enabled for AH scanning (`["Default"] = true` default). Each checkbox stores its enabled state directly.
- **`RebuildScanFilterCheckboxes()`**: rebuilds the checkbox panel from `DetaurBarDB.priceLists` each time the icon is clicked. Panel has no backdrop border (clean dropdown appearance).
- **`List` sub-tab delete confirmation**: delete button now shows `StaticPopupDialogs["DETAURBAR_DELETELIST"]` with YES/NO before removing a list.

### Changed
- **Default list semantics**: "Default" now shows only items WITHOUT a `list` field. Items in a specific list are hidden from Default view. This affects both Chart and List sub-tab displays (filtering in `RefreshTasks`).
- **AH scan filter logic**: Default checkbox controls items without a list; each other checkbox controls only its own list. No more "Default overrides everything" — each checkbox independently filters its items.
- **List dropdowns (Chart + List)**: "Default" no longer appears twice — static "Default" entry is already added, so `DetaurBarDB.priceLists["Default"]` is skipped during iteration.

### Added
- **AH Scan button**: "Scan AH" button (UIPanelButtonTemplate) on the right side of the AH Scan Interval row in Price > News. Immediately triggers a scan via `DetaurBar.AHScan.StartScan(true)` bypassing the interval timer. Always works even if "Scan auction house" is unchecked in Settings > Various.
- **Scan AH button bypass**: `StartScan(force)` now skips the `ahScanningEnabled` check when `force=true`. Manual scan always works; "Scan auction house" checkbox only controls auto-scan.

### Fixed
- **Price > Bank grid icons misaligned**: icon size increased from 34×34 to 38×38, Y=-2 offset removed → icons now fill slot properly and are centered.
- **Guild bank cache lost on reload**: `GetNumGuildBankTabs()` returns cached tab count even when guild bank is closed, causing `gbankAvailable = true` on login → all guildbank counts cleared without rescan. Fixed by adding `GuildBankFrame:IsShown()` check.
- **`RebuildScanFilterCheckboxes` error**: `child:SetParent(nil)` called on FontStrings, which 3.3.5a does not allow. Changed to just `child:Hide()`.
- **List dropdown showed "Default" twice**: both `InitChartListDropdown` and `InitListSubTabDropdown` added "Default" as a static entry first, then again from iterating `DetaurBarDB.priceLists`. Added `if name ~= "Default"` guard.

## 2026-07-26 — Price List sub-tab & Chart list selector

### Added
- **Price > List sub-tab**: 4th price item sub-tab with list selector dropdown (left) and add-list input + button (right). Creating a new list adds it to `DetaurBarDB.priceLists`.
- **Price > Chart toolbar**: list selector dropdown on the right side of the toolbar (next to the 3 toggle icons). Selecting a list filters Chart items to only those with matching `list` field.
- **Default list**: always present, shows all tracked items (no filtering).
- **DB field**: `DetaurBarDB.priceLists` — table of list names (`["Default"] = true`).
- **Item list tagging**: each price item can have a `list` field; `"Default"` or nil = unfiltered.
- **Settings > Price**: added "List" checkbox (default enabled).

### Fixed
- **Upvalue limit crash**: `UpdateAlertPanel` had >60 upvalues (Lua 5.1 limit) → file errored during load → `SelectAlertSubTab` stayed nil → tab switch to Settings crashed. Fixed by moving all 9 `alert*Controls` arrays from `local` to `DetaurBar.UI.*`, freeing 9 upvalue slots (~61 → ~52).
- **Price sub-tab overlap**: `SelectPriceItemSubTab` no longer leaves elements visible from previous sub-tab. Added general cleanup at start that hides all sub-tab-specific panels, then each branch only shows what it needs.
- **WG faction icon (reverted)**: attempted to add Horde/Alliance crest icon next to WG countdown, but neither `GetWorldPVPAreaInfo` nor `GetWorldStateValue` exist in 3.3.5a. Removed.
- **WG text position**: moved `monitorWGText` from Y=-4 (inside frame) to Y=15 (above frame border) to prevent overlap with frame border.
- **Price→Alert tab overlap**: `priceChartToolbar` and `bankPanel` not hidden when switching to Settings tab, causing overlap with Alert panel content. Added missing `Hide()` calls in `SelectTab` Settings branch. Also added `priceAhIntervalRow` to the non-Price `else` branch.

## 2026-07-26 — WG countdown on enemy tracker, Chart toolbar icon fixes, Scrollbar fix

### Added
- **Price > Chart toolbar**: three toggle icon buttons (Graph, Threshold, Order mode) below the price sub-tab bar, visible only in Chart sub-tab
- **Graph toggle** (book icon): show/hide the price history graph section and time-filter sub-tab bar
- **Threshold toggle** (coin icon): show/hide the price threshold row
- **Order mode toggle** (arrow icon): switch between threshold mode and reorder mode (up/down arrows) within Chart sub-tab, replicating Order sub-tab functionality
- Visual ON/OFF state on toggle buttons (gold border = ON, dark border = OFF)
- Toolbar hidden when settings panel is open or non-Price tab is active
- Settings: `chartGraphVisible`, `chartThresholdVisible`, `chartOrderMode` saved in `DetaurBarDB.settings`
- **Alert > WG > "Show time in enemy tracker" checkbox**: when enabled, displays a Wintergrasp countdown (minutes:seconds) at the top of the enemy monitor window. Rows shift down to accommodate the timer. Countdown updates every 1s via the enemy detection OnUpdate loop. Exposed `GetWintergraspRemainingSeconds` on `DetaurBar.Alerts` for external access.

### Changed
- Chart sub-tab rows respect `chartOrderMode`: up/down arrows replace delete button when order mode is active
- `swapBtn`/`downBtn` click handlers and tooltips work in Chart sub-tab when `chartOrderMode` is true

### Fixed
- **Chart toolbar icons**: icon textures changed from `SetAllPoints(btn)` (22×22) to `SetSize(16, 16)` centered — no longer protrude past button border
- **Chart toolbar order toggle**: replaced broken texture `INV_Misc_Arrow_01` (does not exist in 3.3.5a) with `UI-ScrollBar-ScrollUpButton-Up`

### Removed
- **Price > Order sub-tab**: fully removed — no longer needed since order mode is accessible via Chart toolbar toggle (order mode toggle button)
- Removed "Order" from `priceItemSubTabNames`, `priceKeys` (Settings > Price checkboxes), and `priceSubTabsVisible` defaults
- Removed all Order sub-tab dead code: `SelectPriceItemSubTab` Order branch, `UpdateContentAnchors` Order branch, `RefreshTasks` Order rendering block, row OnClick/swap/down btn Order conditions, placeholder text check

### Fixed
- **Chart toolbar**: replaced semi-transparent texture backdrop with proper frame backdrop (solid dark + border) so icons don't visually overlap with item list
- **Chart layout**: scroll frame now positioned below toolbar (TOPLEFT at -120 instead of -88) — no overlap with item rows
- **Chart layout**: `priceThresholdRow` re-anchored to frame bottom when graph is hidden, preventing gaps
- **Chart layout**: scroll frame bottom extends dynamically — when both graph and threshold are hidden, scroll fills full width below toolbar to near frame bottom
- **Scrollbar overhang when threshold toggle OFF**: `listBackground` backdrop uses `insets = { right = 3 }`, so the dark bgFile ends 3px before the frame's right edge. Anchor offset `20` only covered scrollbar to its midpoint. Changed `listBackground` BOTTOMRIGHT x-offset from `20` to `24` so the dark area extends 1px past the scrollbar's right edge, eliminating the visible overhang.

## 2026-07-26 — Bank scan fixes

### Fixed
- **Bank scan**: opening guild bank no longer clears bank counts (only sources being rescanned are cleared)
- **Bank scan**: opening bank no longer clears guild bank counts
- **Bank scan**: old combined-format migration now sets all per-source counts to 0 (next scan populates them correctly) instead of copying the old combined count to all sources
- Alert > Enemy: Alert Mind Control checkbox was outside the scroll area (contentHeight 300 → 340)

### Added
- Alert > Enemy: **Alert Mind Control** checkbox now has a tooltip explaining functionality

## 2026-07-25 — Price > Bank sub-tab

### Added
- **Price > Bank sub-tab**: scans bags, personal bank, and guild bank for items with count ≥ threshold
- **Persistent cache** (`DetaurBarDB.bankCache`): stores all found items and counts, survives reload
- **6×6 grid** (36 slots) showing item icons + count, sorted by count descending
- **Threshold input** (numeric EditBox) — items filtered by threshold on display; changing threshold instantly refilters (no data loss)
- **Auto-scan** on login (`PLAYER_LOGIN`), bank open (`BANKFRAME_OPENED`), guild bank open (`GUILDBANKFRAME_OPENED`)
- Guild bank scan works with **Bagnon** addon (no `GuildBankFrame` dependency)
- Settings > Price: **Bank** checkbox to show/hide the sub-tab
- **3 source checkboxes** (Personal, Bank, Guildbank) below the grid with horizontal divider — filter which sources contribute to display
- Per-source cache: counts stored separately per source (`DetaurBarDB.bankCache[itemId] = { personal, bank, guildbank }`)
- Old cache format auto-migrated on access

### Changed
- Cache stores all scanned items regardless of threshold; threshold applied only at display time via `BuildBankDisplayList()`
- Cache format changed from `{ [itemId] = count }` to `{ [itemId] = { personal, bank, guildbank } }`

### Fixed
- `ScanBankItems` now pre-clears ALL source counts (personal, bank, guildbank) before merging fresh scan data — only items actually found in the current scan retain their counts. Fixes stale data: "Personal" showing guild-bank-only items, "Bank" showing stale guild bank data, etc.

## 2026-07-13 — Debuffs "Show Everything", Enemy "Show cast", Price Order sub-tab

### Added
- **Price > Order sub-tab**: reorder tracked items with up/down arrow buttons
  - Up (↑) and down (↓) arrows on each row to move items in the list
  - No delete, no thresholds, no graph — clean reorder-only view
  - Order changes are shared with Chart (same data source)
  - Order is the third (last) sub-tab, after Chart
- **Settings > Price** sub-tab: 3 checkboxes (News, Chart, Order) — show/hide Price sub-tabs, same pattern as Settings > Loot
  - Price sub-tab widths adapt to visible count on tab switch (like Loot)
- **Alert > Debuffs > Show Everything** checkbox: unchecked = only show debuffs from current target (filters out irrelevant nearby units)
- **Alert > Enemy > Show cast** checkbox: unchecked = hide casting/activity text in the enemy monitor window

### Fixed
- Up/down arrow buttons: 21×21 (was 14×14), repositioned to rightmost edge of each row
- Order sub-tab no longer shows leftover UI elements (AH interval row, input box, add button)
- Layout anchoring for Order: separate `elseif` branch in `UpdateContentAnchors`
- Price sub-tab width uses `#visiblePrice` instead of hardcoded `/2`
- Swap button tooltip shows "Move Up" in Order mode instead of "Set Price Threshold"
- `DetaurBar.UI.UpdateTabAnchors()` now called in Price tab block (was only in Loot)
- `AddOrUpdateEnemy` checks `enemyShowCast` before storing activity — off = no activity saved
- `DetaurBar.Enemy.ClearActivities()` helper clears all stored activities when toggling Show cast off

## 2026-07-12 — Debuffs sub-tab (Alert > Debuffs), CLE parameter fix

### Added
- **Debuffs sub-tab** in Alert: 5×5 drag-from-spellbook grid (25 slots), Enable Debuffs Tracking checkbox
- **Center-screen icon pool** (10 frames, DIALOG strata, y=200) — shows icon when a tracked enemy debuff is applied, hides on removal
- **Stack counting** — multiple applications increment counter, icon hides only when all stacks are gone
- **Hostile-only filter** — only shows icons for spells cast by or on hostile units (bit.band with COMBATLOG_OBJECT_REACTION_HOSTILE)
- Settings > Alert: **Debuffs** checkbox to show/hide the sub-tab

### Fixed
- **COMBAT_LOG_EVENT_UNFILTERED parameter order** in `DetaurBar_Core.lua:120` — in patch 3.3.5a, CLE has NO `timestamp` or `hideCaster` parameters. The old destructuring had 2 extra variables that shifted all subsequent values (eventType → sourceGUID, sourceFlags → destName, spellId/spellName → nil). Fixed to match the working Enemy module pattern: `local eventType, sourceGUID, sourceName, sourceFlags, destGUID, destName, destFlags, spellId, spellName, spellSchool = ...`

## 2026-07-09 — Item cooldown tracking in Alert > Buffs

### Added
- **Buffs > Item Cooldowns** — 1×4 drag-from-bags slots for potions/flasks/elixirs below the timeout row. Uses `GetItemCooldown(itemId)` to track shared potion/category cooldowns. Shows center-screen alert when cooldown expires, with the same "Dont hide unused" and timeout behavior as spell cooldowns. Data stored in `DetaurBarDB.settings.buffsItemCooldownSlots`.

## 2026-07-09 — Buffs persistent timeout: OnUpdate not firing on hidden frame

### Fixed
- **Persistent alert timeout not working** (`DetaurBar_UI_Buffs.lua:61`) — `ShowAlert` called `f.animFrame:Hide()` before setting up the timeout OnUpdate. When `f.animFrame` was reused from a previous call (persistent branch), it stayed hidden, and WoW 3.3.5a does not fire `OnUpdate` on hidden frames. The timeout ticker never ran, so the icon stayed indefinitely. Non-persistent (normal fade) was unaffected because it creates a new Frame with `CreateFrame` (which defaults to shown). Fixed by adding `f.animFrame:Show()` before setting the new OnUpdate on the reused frame.

## 2026-07-09 — Lua 5.1 upvalue limit fix (>60 upvalues in UpdateAlertPanel)

### Fixed
- **"function has more than 60 upvalues" error** in `DetaurBar_UI_Settings.lua:1289` — Lua 5.1 limits upvalues per function to 60. `UpdateAlertPanel` reached 61 after adding `buffsDontHideCheckbox` and `buffsTimeoutEdit`. Fixed by:
  - Moving `SetButtonGroupValue` and `SetAlertControlsVisible` from local functions to `DetaurBar.UI.*` (global lookup, not upvalue)
  - Storing new buffs controls on `DetaurBar.UI.buffsDontHideCheckbox` / `DetaurBar.UI.buffsTimeoutEdit` instead of direct local references
  - Result: ~57 upvalues, safely under limit

## 2026-07-09 — Buffs: "Dont hide unused" with configurable timeout

### Added
- **Alert > Buffs: "Dont hide unused" checkbox** — when checked, center-screen alert icons for cooldown expiry and Maelstrom Weapon 5-stacks stay visible until the spell is used again (or MW stacks drop below 5).
- **"Timeout (minutes)" edit box** below the checkbox — sets how many minutes the icon stays visible even with "Dont hide unused" enabled. Default: 1 minute. Overrides the permanent display with a max lifetime.

## 2026-07-09 — Ignore Yell checkbox in Settings > Various

### Added
- **Settings > Various: "Ignore Yell" checkbox** — when checked, filters out all Yell messages (`CHAT_MSG_YELL`) from the chat frame using `ChatFrame_AddMessageEventFilter`. Toggleable in real-time without reload.

## 2026-07-09 — Enemy monitor 0→1 transition: hit-rect fix

### Fixed
- **Enemy row bottom half unclickable after 0→1 enemy transition** — when monitor went from 0 enemies to exactly 1, the frame height stayed the same (47px), so `OnSizeChanged` never fired and the re-entrant layout correction never ran. Fixed by:
  - **4-point anchoring**: rows now anchored by all 4 corners (`TOPLEFT/TOPRIGHT/BOTTOMLEFT/BOTTOMRIGHT`) instead of 2 corners + `SetHeight`, defining hit-rect explicitly.
  - **`updatingMonitor` guard**: prevents re-entrant calls to `UpdateMonitor` via `OnSizeChanged` → `SetHeight` → `OnSizeChanged` → `UpdateMonitor`, ensuring layout runs exactly once regardless of whether frame height changes.
  - **`SetHitRectInsets(0,0,0,0)`** to eliminate any hidden insets.

## 2026-07-09 — Enemy row click stability, PrintAlert fix, Dataanalysis price viewer

### Fixed
- **Enemy row click broken after dismiss all** — `ClearAllPoints` called after `Show()` caused rows to momentarily lose anchors. Row anchors changed from chained (row2 → row1's BOTTOM) to direct (each row → monitorFrame TOPLEFT). Added `Enable()` and `Show()` after all positioning. Unused rows are cleared + moved off-screen before `Hide()` to prevent stale layout on re-show.
- **Enemy PrintAlert fires on every alert** — moved from `AddOrUpdateEnemy` (first detection only) to `OnNewEnemy` (fires alongside every flash).
- **Dismissed enemies reappear on re-detection** — `dismissed[name]` is cleared when `AddOrUpdateEnemy` creates a new entry for a previously dismissed enemy.

### Removed
- **ALT+RightClick move to bank** — feature removed entirely (Settings > Various checkbox, `SetupAltClickHooks`, debug frame, `/altdebug`/`/altdebugshow`).

### Added
- **Dataanalysis/ folder** — standalone offline HTML/JS price history viewer.
  - Load `WTF/.../SavedVariables/Detaurtodo.lua` via File API
  - Canvas-based price chart with Daily/Weekly/Monthly/Yearly/All filters
  - Item name lookup from 21k+ offline database (`items.js` generated from `DetaurBar_ItemDB.lua`)
  - Tooltip hover on data points
  - See `Dataanalysis/README.md`

---

## 2026-07-09 — Buffs 5×2 grid, Arena sub-tab, sub-tab arrow leak fix

## 2026-07-08 — Item tracking (Alert > Item sub-tab), bugfixes

### Added
- **Item sub-tab** in Alert: 5×5 drag-from-bags grid (25 slots), Enable Item Tracking checkbox
- Divider, Alert interval (minutes, default 30) and Alert threshold (count, default 0) edit boxes
- **Item tracking timer** in `DetaurBar_Core.lua` – OnUpdate on eventFrame, checks item counts in bags every N minutes
- **Chat alert** when count ≤ threshold: `[DetaurBar] Low on <name>: <count> remaining`
- Settings > Alert checkbox to hide Item sub-tab (in settingsMenuPanel)

### Fixed
- **Settings file crash** – `DetaurBar.UI.SetSimpleTooltip()` called on a **FontString** (not Frame), which crashes in 3.3.5a. Entire `DetaurBar_UI_Settings.lua` failed to load → `SelectAlertSubTab` stayed nil → all sub-tab controls were visible at once
- **Drag into slot** – `GetCursorInfo()` in 3.3.5a returns second value as **itemID (number)**, not itemLink string. Fixed to `type(itemId) == "number"` and direct usage
- **Threshold not displaying** – `if thresh > 0 then` hid value 0. Now always shows the current value
- **Values not saving without Enter** – added `OnEditFocusLost` to `CreateAlertEditRow`; `SaveSettings()` now reads `itemTrackingEnabled`, `itemTrackingInterval`, `itemTrackingThreshold`
- **Positioning** – interval/threshold labels aligned at divider_left + 10
- **Price threshold row wrong/missing names** – `UpdateThresholdRow()` in `DetaurBar_UI_Price.lua` had two bugs: (1) no `GetItemInfo` fallback when offline DB had no name – showed raw `item.title` (e.g. `"item:20532"`) instead of the resolved name. Fixed by adding the same fallback chain as the chart list (offline DB → `GetItemInfo` → `GetItemTexture` → `item.title`).
- **Settings menu sub-tabs not resizing with window** – `CreateSettingsMenuPanel()` in `DetaurBar_UI.lua` calculated sub-tab widths once at creation from `frame:GetWidth()`, with no `OnSizeChanged` handler. Added `LayoutSettingsMenuSubTabs()` with `OnSizeChanged` on the sub-tab bar, matching the pattern used by price sub-tabs.
- **Alert sub-tabs now scrollable with arrows** – Converted `alertSubTabBar` from a plain Frame to a ScrollFrame with scroll child (matching the Notes sub-tab pattern). Added left/right arrow buttons, dynamic min-width based on text content + padding (`insets left/right = 4`, label `LEFT`/`RIGHT` with 8px offset, `CENTER` justify). No more squished text.

### Changed
- Removed dead `DetaurBar.UI.alertSubTabNames` from `DetaurBar_UI.lua` (was outdated, never used)

---

## 2026-07-08 — Buffs sub-tab: cooldown tracking, stack tracking, UI

### Added
- **Buffs sub-tab** in Alerts: 4 cooldown slots (drag-from-spellbook), Maelstrom Weapon stack tracking, Follow Stacks checkbox
- Center-screen alert pool: 6 frames, horizontal, 1s + 0.5s fade
- `GetSpellCooldown(bookIndex, bookType)` — works in 3.3.5a same as `GetSpellInfo`

### Fixed
- **Cooldown alert not showing**: `prevCooldownState` was keyed by spell ID, but `data.id` was book index (not spell ID). Fix: key by slot index `i` (1-4).
- **False alerts after casting**: `GetSpellCooldown` returned GCD (1-1.5s) for spells without their own cooldown, triggering alert after GCD expired. Fix: filter `duration > 1.5` ignores GCD.
- Removed `LookupSpellInfo` — in 3.3.5a `GetSpellInfo(index, bookType)` does not return spellID as 10th value
- Removed `FindSpellIdOnBars` — unnecessary dependency on action bars

### Changed
- **Stack tracking**: simplified to Maelstrom Weapon (spell ID 53817) — alert at 5 stacks. No learning/peak cycles.
- **Independent controls**: `buffsEnabled` (Enable Cooldown Tracking) controls only cooldown slots; `buffsFollowStacks` (Show maelstorm stack) controls only stack tracking
- **Divider** (same `UI-FriendsFrame-OnlineDivider` as in WG) between cooldown slots and stack checkbox
- **Label "Cooldown Slots"**: changed to `GameFontNormalSmall`, gray (0.6, 0.6, 0.6)
- **"Follow Stacks"** → **"Show maelstorm stack"**
- **Center-screen alert icons**: 34×34 (40% smaller), y=-200 (bottom half), no text
- **Spell names removed** from slots and alerts — only icons remain

### Fixed
- Enable Cooldown Tracking checkbox now restores state from `DetaurBarDB.settings.buffsEnabled`
- Drag handler correctly saves `bookIndex`/`bookType` from `GetCursorInfo()` for reliable icon display

---

## 2026-07-07

### Fixed: Dismount on action did not work from keybindings and caused taint

#### Problem 1: Syntax error – missing `end` in event handler
- `DetaurBar_Core.lua:131` – after the `MERCHANT_SHOW` block, a second `end` was missing to close the main `if...elseif` chain. Lua parser reported "unexpected symbol near ')'".

#### Problem 2: PreClick hook did not catch keybinding
- In 3.3.5a, keybinding calls `UseAction(slot)` directly in C code, bypassing `PreClick` on action buttons.
- A wrapper around `UseAction` worked but caused **taint** ("Detaurtodo has been blocked from an action only available to Blizzard UI").

#### Solution: SetOverrideBindingClick instead of UseAction wrapper
- Added `DetaurBar.Core.SetupOverrideBindings()` – for each action slot (ActionButton1-12, MultiBar*, PetActionButton1-10, StanceButton1-10, ExtraActionButton1) gets the binding key via `GetBindingKey()` and sets `SetOverrideBindingClick`, which redirects the keybind to `:Click()` on the corresponding button frame.
- `:Click()` triggers the secure `OnClick` handler, which calls `PreClick` – and there our `HookScript` hook calls `TryDismount()`.
- Registered `UPDATE_BINDINGS` event – refreshes overrides when keybindings change.

#### Resulting flow
- **Mouse**: click → PreClick (hook) → TryDismount() → OnClick → spell
- **Keyboard**: keybind → SetOverrideBindingClick → ActionButton:Click() → PreClick (hook) → TryDismount() → OnClick → spell
- No taint because `HookScript` and `SetOverrideBindingClick` are taint-safe APIs.

### Changed: Dismount on action – only on flying mount (no dismount for gear/equipset)

#### Problem
- Dismount on every action caused unnecessary dismounts when switching gear (equipment manager, `/equipset`).
- Detection via `GetActionInfo` / `GetAttribute` failed because equipment manager calls `UseEquipmentSet()` directly (bypasses action buttons).

#### Solution: Only dismount when on a flying mount
- Added `IsOnFlyingMount()` – flying mount detection:
  - `IsMounted()` + `IsFlyableArea()` (non-flyable zone = ground mount → never dismount)
  - `GetUnitSpeed("player") > 2.25` (speed multiplier; ground max ~2.0, flying min ~2.5)
  - Speed = 0 (standing still) in flyable zone → assume flying → dismount
- `TryDismount()` now checks `IsOnFlyingMount()` instead of `IsMounted()`
- Removed complex `GetActionSlot`, `IsEquippableId`, `MacroIsGearEquip` – no longer needed
- `HookActionButton` simplified back to direct `TryDismount()` call

#### Flow
- **Flying mount**: action → PreClick → `IsOnFlyingMount()` = true → `Dismount()`
- **Ground mount**: action → PreClick → `IsOnFlyingMount()` = false → no dismount (gear, macro, equipset, everything works)
- **No mount**: `IsMounted()` = false → no dismount (not needed)

### Added: Show alerts in chat (Settings > Various)
- New option "Show alerts in chat" in Settings > Various
- `DetaurBar.Core.PrintAlert(msg)` – helper that checks the setting and prints a blue message with `[DetaurBar]` prefix to chat
- Chat output added to all alerts:
  - **Dungeon Alert** – on LFG_PROPOSAL_SHOW
  - **Wintergrasp Alert** / **Wintergrasp Battle Start** – on WG alerts
  - **Random Alert: <name>** – on random alerts (prints alert name)
  - **Enemy Alert: <name>** – on first appearance in monitor window (reappears after fade and rediscovery)
  - **Mind Control Alert: <name>** – on Mind Control in party/raid
- Default off

### Fixed: Enemy chat alert only on first appearance in monitor; Buffs no chat
- **Enemy Alert** – moved from `OnNewEnemy` (called on every combat log event) to `AddOrUpdateEnemy()` – only prints when an enemy first appears in the monitor window. After fading (120s) and reappearing, it prints again.
- **Buff Alert** – removed chat output entirely (cooldown alert and Maelstrom Weapon stacks). Flash and center-screen icon remain.

### Added: Delete price data point (right-click on graph dot)
- Each dot in the graph has a hover frame (Button) with `RegisterForClicks("RightButtonUp")` and `OnClick` handler
- Right-clicking a dot shows a custom confirm frame with Yes/No buttons
- After confirmation, `DetaurBar.Data.DeletePricePoint(itemId, timestampStr)` deletes only that single data point
- `DetaurBar_Data.lua` – new function `DeletePricePoint`
- `DetaurBar_UI_Graph.lua` – `GfFrame` changed from `Frame` to `Button` (RegisterForClicks not available on Frame in 3.3.5a)
- Tooltip shows "Right-click to delete"

### Changed: SavedVariables → SavedVariablesPerCharacter
- `Detaurtodo.toc` – `## SavedVariables` → `## SavedVariablesPerCharacter`
- Data is per-character, not account-wide
- Migration: account-wide `Detaurtodo.lua` copied to `Account\MATUSY\Icecrown\Detaur\SavedVariables\`
- Other characters on MATUSY start with empty DetaurBarDB

### Added: Scan auction house checkbox (Settings > Various)
- New checkbox "Scan auction house" in Settings > Various
- `ahScanningEnabled = true` default
- When disabled, `AHScan.StartScan()` returns immediately – no scan starts
- `DetaurBar_Data.lua`, `DetaurBar_UI.lua`, `DetaurBar_AHScan.lua`

### Removed: Dismount on action (functionality is built-in in 3.3.5a)
- Removed `IsOnFlyingMount()`, `TryDismount()`, `HookActionButton()`, `HookActionButtons()`, `SetupOverrideBindings()`, `OverrideActionBinding()`
- Removed "Dismount on action" checkbox from Settings > Various
- Removed `dismountOnActionEnabled` from InitializeDB
- Removed `UPDATE_BINDINGS` event and handler
- All files: `DetaurBar_Core.lua`, `DetaurBar_Data.lua`, `DetaurBar_UI.lua`

---

## 2026-07-06

### Fixed: Northrend herb ID nightmare (finally correct)

#### Problem
Warmane (WotLK 3.3.5a private server) uses **different itemIDs for Northrend herbs** than the official Blizzard cache `itemcache.wdb`. Herbs are shifted – not systematically (not +N), but each has a different offset from the stock WotLK database.

#### Everything that failed

| Attempt | What happened |
|---------|---------------|
| **v1** (forward mapping) | V1 applied old→new ID mapping to all `item:ID` entries. Worked for those that had the correct original name. |
| **v2** | Ran the same mapping AGAIN. Stacking: 36903→36905→36906→36908→36902 – each subsequent run shifted IDs by another step. |
| **v3** | Same problem – stacking continued. Herbs chain-mutated into completely different ones. |
| **`_migratedHerbIdsFinal`** | Only fixed **link format** (`\|Hitem:ID\|h[Name]\|h`), not `item:ID` – because `item:ID` stores no name and cannot be cross-referenced with DB. This approach was correct but did not solve `item:ID` entries. |
| **`/detaurfixherbs` (original)** | **DEVASTATING**: set `DetaurBarDB.price = {}` instead of fixing IDs. Deleted all price entries. **REMOVED**. |
| **ItemDatabase manual fix** | Instead of generating DB from Warmane cache, IDs were guessed: `frost lotus=36902`, `fire leaf=36903`, `adder's tongue=36905`, `lichbloom=36906`, `icethorn=36908`. **NONE of these IDs are correct on Warmane!** |
| **DetaurIDFinder in-game** | Tool showed correct ID for Goldclover, but other herbs were not in session cache and `GetItemInfo` returned nil. Result: database remained incorrect. |

#### What Warmane cache showed (July 7, 2026)
After directly reading `Cache/WDB/enUS/itemcache.wdb`:

| ID | Warmane name | What old DB said |
|----|--------------|------------------|
| 36901 | Goldclover | Goldclover (✓) |
| 36902 | **NOT FOUND** (does not exist) | frost lotus (✗) |
| 36903 | **Adder's Tongue** | fire leaf (✗) |
| 36904 | Tiger Lily | Tiger Lily (✓) |
| 36905 | **Lichbloom** | adder's tongue (✗) |
| 36906 | **Icethorn** | lichbloom (✗) |
| 36907 | Talandra's Rose | Talandra's Rose (✓) |
| 36908 | **Frost Lotus** | icethorn (✗) |
| 39970 | **Fire Leaf** | missing from DB |

No ID 36902 exists on Warmane. Frost Lotus is at 36908, Fire Leaf at 39970.

#### Final solution
1. **ItemDatabase** (name→ID) fixed according to Warmane cache:
   - `frost lotus = 36908` (was 36902)
   - `adder's tongue = 36903` (was 36905)
   - `lichbloom = 36905` (was 36906)
   - `icethorn = 36906` (was 36908)
   - `fire leaf = 39970` (was 36903)
2. **ItemIcons** (ID→texture) fixed:
   - [36905] → Lichbloom (was AddersTongue)
   - [36906] → Icethorn (was Lichbloom)
   - [39970] → FireLeaf (was missing)
   - [36903] and [36905] removed from ItemIcons → left to be resolved via `GetItemInfo` (server provides actual icon path)
3. **Migration v4** (`_migratedHerbIdsV4`): fixes `item:ID` and link format on every reload using mapping:
   - `36902→36908, 36903→39970, 36905→36903, 36906→36905, 36908→36906`
4. **`/detaurfixherbs`** (new safe version): applies the same mapping immediately, deletes nothing, only changes IDs.
5. **`/detaurrecover` and `/detaurrestore`** restore data from disk (which was in old array format and inaccessible).

#### Lessons learned
- Never edit `ItemDatabase` manually – always generate from `itemcache.wdb` (parse_itemcache.py)
- With `item:ID` format, the original name cannot be determined – if ID is wrong, old→new ID must be mapped explicitly
- Warmane IDs DIFFER from stock WotLK – always verify from cache, not from websites
- `DetaurIDFinder` is reliable only if the item is in session cache (`GetItemInfo` returns data)
- Deleting price list in the name of migration is unacceptable – always remap IDs, never delete

### Fixed: Price list data was empty in memory but intact on disk
- **Cause**: code in `GetItems("price")` expected `DetaurBarDB.price["Horde"]` (faction key), but old data was stored as array `DetaurBarDB.price[1], [2], ...` (array format). After switching to faction format, no one wrote a migration for old data.
- **Consequence**: `GetItems("price")` returned `DetaurBarDB.price["Horde"]` which was empty `{}`, while actual entries existed at indices 1-13.
- **Fix**: migration in `InitializeDB()` + `/detaurrecover` (immediate in-memory fix without reload).

### Added
- `/detaurrecover` – rescues items stuck in old array format
- `/detaurrestore` – restores 18 missing entries from backup (July 1) with thresholds
- `_migratedHerbIdsV4` – herb ID migration in `InitializeDB()`
- Settings Menu (gear) > Various sub-tab with two checkboxes:
  - **Alert Mind Control**: when a party member gets Mind Control, shows red text "[Name] has Mind Control!" in center screen (fade after 4s). Detection via `COMBAT_LOG_EVENT_UNFILTERED` for spells containing "Mind Control" on players in party/raid.
  - **Autosell junk and autorepair**: on merchant open (`MERCHANT_SHOW`) automatically sells all grey items (quality=0) and repairs equipment (`RepairAllItems()`).
- Both settings persistent in `DetaurBarDB.settings.mindControlAlertEnabled` / `autoSellRepairEnabled`.
- Settings > Various: added **Dismount on action** checkbox — automatically dismounts (`Dismount()`) on `UNIT_SPELLCAST_SENT`, `ACTIONBAR_UPDATE_STATE` and `BAG_UPDATE` (to catch actions blocked by mount as well as bag items). Debounce 1s.
- Fixed `AutoSellAndRepair`: `RepairAllItems(true)` → `RepairAllItems()` (3.3.5a does not have guild bank parameter) + `CanMerchantRepair()` check.

### Changed
- Settings Menu checkboxes (Loot and Alert) use `GameFontNormal` instead of `GameFontNormalSmall` (larger text)
- Enemy monitor toggle icon: `INV_Misc_Eye_01` → `Spell_Nature_BloodLust`
- Minimap button icon: `INV_Misc_Note_01` → `Spell_Nature_BloodLust`

### Renamed (code — no functional impact)
- **Alert tab** code: all `settings*` prefixes renamed to `alert*` to avoid confusion with Settings Menu (gear button). Affects `DetaurBar.UI.*` API and local variables/functions in `DetaurBar_UI_Settings.lua`:
  - `settingsPanel/SubTabBar/SubTabs/ListBackground/ScrollFrame/ScrollChild/SaveButton` → `alert*`
  - `activeSettingsSubTab` → `activeAlertSubTab`
  - `UpdateSettingsSubTabBar/Visuals/Panel/Scroll` → `UpdateAlert*`
  - `SelectSettingsSubTab` → `SelectAlertSubTab`
  - `SetSettingsControlsVisible/SubTabStyle` → `SetAlert*`
  - All control group variables (`settingsDungeonControls`, `settingsRaidRollColorButtons`, etc.) → `alert*`
  - Factory functions (`CreateSettingsLabel/Check/ChoiceRow/EditRow/EditBox`) → `CreateAlert*`
- **Settings Menu** (gear) names (`settingsMenu*`, `settingsBtn`, `smSettings*`) remained unchanged.

### Merged
- Merged Todo and Notes tabs into a single "Note" tab
- New data structure `DetaurBarDB.tasks` (old `todo` / `notes` are ignored)
- Daily reset at 3:00 unchecks all items in all categories

### Added
- Checkbox for each item (completed/unchecked) in Todo
- User-defined categories (Add/Delete category, scroll arrows)
- Click-to-copy: clicking a row copies text, 1 second for Ctrl+C
- Drag-to-move: dragging a row to another category
- New **Settings Menu** panel (gear button) — instead of opening Alert tab
  - Two sub-tabs: Loot (Add/Delete checkboxes) and Alert (Dung/Raid/WG/Random/Enemy checkboxes)
  - Persistent settings in `DetaurBarDB.settings.lootSubTabsVisible` / `alertSubTabsVisible`
- Dynamic hiding/showing of Loot and Alert sub-tabs based on Settings Menu checkboxes
- General category protection (cannot be deleted — `DeleteTaskCategory` + UI)

### Changed
- Tab button "Notes" → "Note"
- Tab button "Settings" → "Alert"
- Sub-tab "Dungeon" → "Dung" in Alert tab
- Resize grip: uses `RegisterForDrag` instead of `OnMouseDown`/`OnMouseUp`
- `DetaurBar_UI_Todo.lua` removed from TOC
- Tooltip for copy-to-chat shortened, copyBtn icon removed from task rows
- Gear button opens Settings Menu panel (inline in main frame) instead of Alert tab
- Settings Menu panel: container without its own backdrop, dark box is a separate frame 28px below sub-tabs (visually identical to Loot tab)
- Closing Settings Menu (gear button / tab switch) returns view to Notes > General
- Gear button does not leave a focused tab — all 4 main tabs remain in normal state

### Fixed
- **`listBackground` overlap (RECURRING BUG)**: when switching to Settings tab (Alert) or opening Settings Menu (gear), `listBackground` (dark list box) remained visible and overlapped with `settingsListBackground`. Manifested as duplicate borders/double lines.
  - Cause 1: `UpdateContentAnchors()` was missing `listBackground:Hide()` in the `activeTab == "Settings"` branch
  - Cause 2: `UpdateContentAnchors()` is defined before the local declaration of `listBackground` (Lua 5.1 scope — local variable is not visible before its declaration), so bare `listBackground` evaluated as global → nil, and `if listBackground then` never passed. Fix: use `DetaurBar.UI.listBackground` (always accessible via global namespace)
  - **Same problem** applies to `editBox` and `addButton` — all three local variables are declared after `UpdateContentAnchors`, so always use `DetaurBar.UI.*` version inside it
- Checkboxes in Settings Menu save changes to DB immediately (not only after reload)
- `ToggleVisibility` (minimap button / slash command) always shows Notes > General
- `ToggleSettingsMenu`: added `SetTabButtonsActive` for correct tab focus
- `tabs` and `activeTab` scope: functions `SetTabButtonsActive` and `ToggleSettingsMenu` moved after local variable declarations

### Removed
- Copy button (icon) from task rows — unnecessary since copy works by clicking the entire row

---

## 2026-07-03 — Flask icons fix

### Fixed: Flask icons in Price > Chart
- Flask of Endless Rage (46377), Pure Mojo (46378), Stoneblood (46379),
  Frost Wyrm (46376) had incorrect icon paths `INV_Flask_1`–`INV_Flask_4`,
  which do not exist in 3.3.5a
- Fixed to `inv_alchemy_endlessflask_03`–`06` (verified from WotLK database)

## 2026-07-02 — Notes clipboard, delete button, loot fallback

### Fixed: Loot items without name showed "Loading Item [ID: ...]"
- When item was not in offline DB and GetItemInfo returned nil, it showed
  "Loading Item [ID: 9276]..." instead of the saved text
- Fix: shows `item.title` (e.g. "9276" or "item:9276")
- GetItemInfo is still called for server request; when data arrives
  (GET_ITEM_INFO_RECEIVED), RefreshTasks is called and shows the item name

### Added: Delete button on Notes rows
- Notes rows now show delete (X) button — `row.deleteBtn:Show()`
- Previously the button was hidden for all notes categories

### Changed: Click on note copies text to clipboard
- Instead of `ChatFrame_OpenChat()` (opened chat) uses a hidden `EditBox`
  with `InputBoxTemplate`, positioned off-screen
- After click: text is set, selected (highlighted) and the edit box gets focus
- Player presses Ctrl+C and can paste anywhere
- Same behavior for row click and copy (📋) button
- Focus is automatically cleared after 1 second, on Escape, or clicking elsewhere
- OnKeyDown handler for Escape: `ClearFocus()`; OnUpdate timeout 1s

## 2026-07-01 — Icon cache, gem icon fixes, AH pagination

### Fixed: Missing/incorrect gem icons
- Most `DetaurBar.Data.ItemIcons` for WotLK gems (rare and epic) had
  incorrect icon paths — used specific names (`Bloodstone_01`,
  `TwilightOpal_01`, etc.) which don't exist in 3.3.5a client. Real icons
  on Warmane are `INV_Jewelcrafting_Gem_XX` (XX = 04–36).
- Fixed entries: 36917, 36918, 36919, 36922, 36923, 36925, 36927, 36928,
  36929, 36931, 36932, 36934. Verified in-game via `/detaurid icon <id>`.
- Two entries (36921 Autumn's Glow, 36930 Monarch Topaz) were not in session
  cache — left with old paths until verified.

### Added: Automatic icon cache
- `DetaurBar.Data.GetItemTexture(itemId)` in `DetaurBar_Data.lua`
- Checks: `ItemIcons` → `DetaurBarDB.iconCache` → `GetItemInfo`
- If `GetItemInfo` returns a texture, saves it to `DetaurBarDB.iconCache`
- On next reload, icon is immediately available
- In UI, replaces inline `ItemIcons[itemId]` + `GetItemInfo` with
  `GetItemTexture` (Price tab, Loot tab)

### Fixed: AH scan did not find items on later pages
- Problem: `QueryAuctionItems` sent the `page` parameter at the wrong position
  (4th instead of 7th). Effect: never queried page > 0, only
  repeatedly called page 0 with different invTypeIndex filter.
- Fix: correct signature `QueryAuctionItems(name, minLvl, maxLvl,
  invType, class, subclass, page, usable, quality, getAll)` — `page` is
  7th parameter.
- Added pagination: if item was not found on page 0 and results are 50+
  (full page), tries page 1, 2, ... up to MAX_PAGES (10).
- Exclusively `OnUpdate` driver calls `QueryAuctionItems` (guards:
  `CanSendAuctionQuery()`, `AucAdvanced.Scan.IsScanning()`).
- `OnResults` only reads results and sets state flags
  (`scanNeedsNextPage`, `scanItemComplete`).
- For 3.3.5a: `GetNumAuctionItems("list")` returns only 1 value
  (numOnPage), totalAuctions is not available.
