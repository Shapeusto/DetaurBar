# Changelog

## 2026-12-08 - Settings > Various: skull size slider

### Added
- Added a **Skull size** slider below "Skull on target" in Settings > Various. It adjusts the local target skull from 8 to 40 px, defaults to 20 px, and is enabled only when custom nameplates and the target skull are enabled. The value is persisted as `DetaurBarDB.settings.skullIconSize`.

## 2026-11-30 — Settings > Various: local skull on target

### Added
- **"Skull on target" checkbox in Settings > Various** (below the nameplate size slider). When both it and "Custom nameplates" are enabled, a skull is drawn above/on the custom nameplate of your current hostile target. It disappears the moment the target is cleared and reappears on a new target. This is a local indicator only (not a group-visible raid marker). The checkbox is dimmed while Custom nameplates is off. Persisted as `DetaurBarDB.settings.skullOnTargetEnabled` (default `false`).
- **The custom nameplate skin mirrors group raid-target icons** (skull, X, moon, …) above the health bar, because the custom skin hides the original Blizzard nameplate art. Non-target plates show their assigned marks; the current target shows the local skull instead.

## 2026-11-30 — Settings > Various: custom scalable nameplates (toggle + size slider)

### Added
- **"Custom nameplates" checkbox and a "Nameplate size" slider in Settings > Various** (below the armor options). When checked, the addon draws its own nameplate (health bar + name + cast bar) scaled by the slider (0.50–2.00). When unchecked, the default Blizzard nameplate is used and the slider is dimmed/disabled.
- Setting persisted as `DetaurBarDB.settings.customNameplatesEnabled` (default `false`); size persisted as `DetaurBarDB.settings.nameplateScale` (default `1.0`).
- The custom skin lives in a child frame anchored to the plate **center**, so `SetScale` stays perfectly centered. Health value/color (class color), name text/color and cast progress are mirrored from the original Blizzard plate each frame; the target gets a gold border, mouseover a white one. Armor icons over nameplates are unaffected.

### Fixed
- **Scaling the real Blizzard nameplate always shifted it in 3.3.5a.** Nameplates are implemented in C++ (`NamePlateFrame.cpp`) and the client renders their position itself, so Lua `SetPoint`/re-anchoring has no visual effect and `SetScale` grows the plate away from its fixed anchor. This is why TidyPlates "solves" it by hiding the Blizzard art and drawing its own art; the addon now uses the same approach when Custom nameplates is enabled.

## 2026-11-24 — People > Guild: everyone reset to "1 day" (member records were being deleted)

### Fixed
- **Every guild member except the guildmaster showed "1 day" in People > Guild.** The roster-pruning code (`GetGuildMembers`, added so ex-members stop lingering) deleted any cached member who was missing from the roster. But at login the roster is streamed in chunks, and if the guild frame is set to hide offline members the roster only contains the online ones — in both cases "missing" just means "not loaded / filtered out", not "left the guild". Deleting the record threw away its `firstSeen`, so when the member reappeared they were re-created with `firstSeen = now` → "1 day" again after every session.
- Pruning no longer deletes records. A member is only flagged `left` (and hidden) when **all** of these hold: roster fully loaded (no `nil` rows), its size has been stable across two refreshes, it is not filtered (`GetNumGuildMembers` vs `GetNumGuildMembers(true)`), offline members are shown (`GetGuildRosterShowOffline`), `numMembers > 1`, and the member was already offline. Even then only `rec.left` is set and the record — including `firstSeen` — is kept, so a re-added member keeps their original join date.
- Members present in the roster clear the `left` flag; `firstSeen` is never reset for an existing record.
- **Note:** the join dates of the affected members were already destroyed by the previous buggy pruning (their records no longer exist in SavedVariables), so they cannot be recovered automatically — they will now count correctly from the next login onward.

## 2026-11-19 — AH scan: items whose name matches many others (e.g. Runecloth) now found on page 0

### Fixed
- **Tracked items were getting no new price points even though scans ran** — most visibly `Runecloth` (`14047`) stuck at its last record. The scan queries the AH by item *name*, and the 3.3.5a name filter is a substring match, so `"Runecloth"` also returns every `Runecloth Belt/Tunic/Robe/Bolt…` listing. The plain item ended up ~10 pages deep, beyond `MAX_PAGES` (and page >0 is unreliable with Auctioneer), so `OnResults` never matched link ID `14047` and nothing was saved.
- The scan now narrows each query by the item's **class + subclass** (`DetaurBar_AHScan.lua`): `StartItemQuery` reads `itemType`/`itemSubType` from `GetItemInfo(itemId)` and maps them to the auction class/subclass indices via `GetAuctionItemClasses()` / `GetAuctionItemSubClasses()` (localization-safe, same technique as Auctionator). The indices are passed as the `class`/`subclass` arguments of `QueryAuctionItems` in both `StartItemQuery` and `QueryNextPage`. For `Runecloth` this yields `Trade Goods`/`Cloth`, dropping all the tailoring gear so the actual cloth sits on page 0.
- Falls back to `0,0` (previous broad behaviour) when the item is not yet in the client cache, so nothing else changes. `MAX_PAGES` and the auto-scan setting were left untouched.

## 2026-11-17 — Wrong/missing item icons (Titanium Bar, Saronite Ore, Encrypted Twilight Text)

### Fixed
- **Titanium Bar (`41163`) showed the Volatile Rum icon.** The hand-written `ItemIcons` path `INV_Ingot_Titanium` does not exist in 3.3.5a, so `SetTexture` failed and the recycled row kept the previous item's texture. Correct server-verified paths: Titanium Bar `INV_Ingot_Platinum`, Saronite Ore (`36912`) `INV_Ore_Saronite_01`, Titanium Ore (`36910`) `INV_Ore_Platinum_01`, Saronite Bar (`36913`) `INV_Ingot_Yoggthorite`.
- **`36912` had no name or icon** because `"saronite ore"` was missing from the offline DB and its `ItemIcons` entry was wrong (it pointed at the Titanium Ore icon). Added the server-verified names `"cobalt ore"` (`36909`), `"titanium ore"` (`36910`), `"saronite ore"` (`36912`) and `"encrypted twilight text"` (`20404`) in a supplement block placed **outside** the generated `ItemDatabase` so `parse_itemcache.py` cannot drop them; added the Encrypted Twilight Text icon (`INV_Misc_Note_06`).
- **`DetaurBar.Data.GetItemTexture` now prefers `DetaurBarDB.iconCache` → `GetItemInfo` (both id and full-link query) → offline `ItemIcons`**, so the client/server texture always wins over the hand-maintained table; the corrected `ItemIcons` paths are used only while the item is not cached.
- The Price Chart, Price News view and the Chart threshold row all use `GetItemName`/`GetItemTexture` plus the stored `itemName`/link name, so these items show their name even before the server replies.

## 2026-11-17 — Price > Chart: row shows only the numeric ID (no name/icon)

### Fixed
- **A tracked item in Price > Chart (e.g. `36912`) rendered as a bare number with no icon**, although its threshold and graph worked. The Chart row resolved the name with `GetOfflineItemNameById` and, when that failed, a single bare `GetItemInfo(id)`; it also required `itemName and itemTexture` to render. For IDs missing from the offline `ItemDatabase` (36912 only exists in `ItemIcons`) both lookups can return `nil` in 3.3.5a, so the row fell back to the ID.
- The Chart row now uses `DetaurBar.Data.GetItemName` (offline DB → persistent `itemNameCache` → `GetItemInfo(id)` → `GetItemInfo("item:ID:0:0:0:0:0:0:0")`) and `DetaurBar.Data.GetItemTexture` (static `ItemIcons` → `iconCache` → full-link query), writes the resolved name back to the entry, and renders the name even if the texture is missing (question-mark fallback). The fallback branch also forces the full-link query. (`DetaurBar_UI.lua` Price Chart branch)

## 2026-11-17 — Loot: item names no longer lost (rows showed only an item ID)

### Fixed
- **Some items in Loot > Add / Delete (and Sell / Price) showed only their numeric ID** after the client's item cache was cleared. The addon resolves a name from the offline `ItemDatabase` or from `GetItemInfo`; when neither knows the ID it fell back to printing `2xxxx`. Two problems caused this:
  - Adding an item through a shift-clicked link / drag stored only `"item:ID"`, discarding the name that was already present in the link, so the name was gone forever once the client cache no longer had the item.
  - The loot row only queried the server with a bare `GetItemInfo(id)`, which in 3.3.5a can return `nil` for uncached items without fetching them; and the name was only read from the offline DB.
- **Name is now persisted** (`DetaurBarDB.itemNameCache[itemId]`, plus a per-entry `item.itemName` written by `AddNewItem` / `OnReceiveDragHandler`) whenever a link is added or a name is resolved, so it survives `/reload` and cache clears.
- **Robust resolution on render**: offline DB → saved name → `GetItemInfo(id)` → `GetItemInfo("item:ID:0:0:0:0:0:0:0")` (full link forces the server request). Resolved names are written back to the cache automatically.
- Rows now render the name even when the icon texture is unavailable (question-mark fallback) instead of falling back to the ID.
- `DetaurBar.Data.GetItemName` / `GetItemTexture` also use the full-link query and populate the persistent caches.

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

---

_Older entries are in CHANGELOG_ARCHIVE.md._
