# DetaurBar

![Showcase](preview.gif)

In-game organizer addon for **World of Warcraft: Wrath of the Lich King (Patch 3.3.5a)** — designed for Warmane (Icecrown).

## Features

### Note
- User-defined categories (Add / Delete, scroll arrows for many categories)
- Checkbox toggles completed state (greyed out when done)
- Click anywhere on a task to copy its text (1 second to press Ctrl+C)
- Drag task between categories to reorganize
- Daily reset at 3:00 AM unchecks all completed tasks
- Delete (X) removes task

### Loot
- **Add** sub-tab: whitelist items you want to track (icons, rarity colors, tooltips with sell price)
- **Delete** sub-tab: auto-delete list for gray items
- **Delete all grays** checkbox in Delete sub-tab
- Arrow button copies item to Price list (item stays in Loot)
- Shift-click to link item to chat
- Drag & drop items from bags, AH, or profession windows
- Offline item name and icon lookup from 21,000+ database

### Price
- **News view** (toggle icon in Chart toolbar) — Auto-populated alert list on top of Chart:
  - **Low price** section: items where AH price ≤ your set threshold
  - **High price** section: items where AH price ≥ your set high threshold
  - Shows item icon, name, and current price in gold
  - Sort arrows on both section headers: toggle between default Price list order and latest AH price (highest first)
  - Click an item row → jumps to the Chart view with that item's graph open
  - Remove (X) clears threshold and removes the item from Low/High list
  - AH auto-scan interval setting at the bottom
- **Chart** sub-tab — Full item tracking with threshold management:
  - Name search box in toolbar (filters items live, case-insensitive)
  - List filter dropdown (All / Default / custom lists)
  - Order mode toggle to reorder tracked items
  - Click any item row to expand/collapse its price history graph
  - **Threshold row** above time filters:
    - Selected item icon + name (truncated)
    - Low threshold input (gold) + gold icon
    - High threshold input (gold) + gold icon
    - OK (✓) button to save, Clear (X) button to remove thresholds
  - Items with thresholds show `[Xg]` in gold (low) and orange (high) next to name
  - Graph with **Daily / Weekly / Monthly / Yearly** views
  - Right-click a price point or buy/sell marker to delete it (confirmation dialog)
- **List** sub-tab — Manage custom item lists (add/delete with confirmation)
- **Bank** sub-tab — 6×6 grid of bag/bank/guild bank counts above threshold, with source checkboxes
- **Recipes** sub-tab — Profession recipe tracking:
  - Shift-click a recipe from the profession window into the input box; reagents are captured
  - Recipe blocks show big icon, latest price, Min/Max threshold line, framed ingredient box with per-reagent price/threshold and total cost
  - Click a recipe to expand/collapse reagents; reagent rows link to chat
  - Crafted item/reagent tooltips show latest AH price and Min/Max thresholds
- **Sales** sub-tab — Your current AH listings (icon, name, quantity, buyout/bid):
  - Persistent cache survives leaving the AH / reload
  - Refresh button + auction count / total buyout summary
  - **Group by item** toggle groups identical auctions with total count and buyout
- Automatic AH scan when AH is opened (page 0 only, Auctioneer-compatible)
- AH queries narrow by item class/subclass so deeply-paged items (e.g. Runecloth) are found
- Progress bar during AH scan
- Filters by exact item ID

### Item Tooltips
- Item tooltips everywhere (bags, AH, chat, addon lists) show the latest AH-scanned price
- Tracked items with Min/Max thresholds also show their threshold line

### People
- **Guild** sub-tab — Guild roster with tracked days-in-guild:
  - Shows all guild members (online and offline) persisted across sessions
  - "Days" counts calendar days since the member was first seen
  - Members who left the guild are hidden once the full roster confirms they are gone
- **Enemies** sub-tab — List of enemies with per-player notes and delete confirmation

### Enemy Detection
- Detects hostile players via combat events, mouseover, and target scanning
- **Draggable monitor window** with ornate WoW dialog frame (toggle via right-click minimap icon)
- Eye icon toggle on monitor (center-right) — synced with Alert > Enemy > Enable checkbox
- Resizable width (200–500px) with bottom-right grip
- Each row shows: enemy name (red), level + 4-char class abbrev, current activity (configurable via Show cast checkbox)
- **Left-click** row → targets the enemy
- **Right-click** row → dismisses enemy from list (session-only)
- Enemies auto-fade after 120s of inactivity
- Automatically disabled in instances

### Alert
- **Dung** — Screen flash on LFG proposal: enable/disable, flash color (Green/Yellow/Red), flash duration
- **Arena** — Screen flash on arena match start (`ARENA_OPPONENT_UPDATE`): enable/disable, flash color (Green/Yellow/Red), flash duration
- **Raid** — Raid roll / ready-check alerts with flash style, duration, color, sound
- **WG** — Two configurable alerts:
  - **Registration Warning**: minutes before, flash duration, flash color, play sound, sound selection
  - **Battle Start**: minutes before, flash duration, flash color, play sound, sound selection
- **Random** — Multiple named timer alerts:
  - Per-alert: interval, flash duration, flash color, play sound, sound selection
  - Add / Delete buttons to manage alerts
  - Click to select which alert is active
- **Enemy** — Enemy detection configuration:
  - Enable/disable detection
  - **Show cast**: show/hide casting activity in the monitor window
  - Screen flash on new enemy (on/off)
  - Flash color (Green/Yellow/Red)
  - Flash style (Smooth = border fade / Aggressive = fullscreen pulse)
  - Play sound (on/off) + sound picker (Raid/Ready)
  - **Alert Mind Control**: center-screen red text when party/raid member gets Mind Controlled (4s fade)
- **Buffs** — Cooldown & stack tracking:
  - Enable/disable tracking
  - 5×2 drag-from-spellbook cooldown slots (10 slots) with icon display
  - Center-screen alert on cooldown expiry or stack change
  - Maelstrom Weapon stack tracking (Show maelstorm stack checkbox)
  - **Dont hide unused** checkbox — keeps alert icons visible until spell is used again (or timeout expires)
  - **Timeout (minutes)** — configurable max lifetime for persistent icons (default 1 min)
  - **Item Cooldowns** — 1×4 drag-from-bags slots for potions/flasks/elixirs, shows center-screen alert when cooldown expires
- **Item** — Bag item tracking:
  - Enable/disable tracking
  - 5×5 drag-from-bags grid (25 item slots)
  - Configurable alert interval (minutes) and threshold (count)
  - Periodic bag scan via OnUpdate timer
  - Chat alert when item count drops to or below threshold
- **Debuffs** — Enemy debuff tracking:
  - Enable/disable tracking
  - **Show Everything**: unchecked = only show debuffs from your current target
  - 5×5 drag-from-spellbook grid (25 slots)
  - Center-screen icon pool (10 frames) when tracked debuff is applied by/on hostile units
  - Stack counting with auto-hide on removal

### Settings (gear button)
- **Main sub-tab**: Show/hide main tabs (Note/Loot/Price/People/Alert); hidden tabs keep working
- **Loot sub-tab**: Show/hide Add and Delete sub-tabs in Loot tab
- **Alert sub-tab**: Show/hide Dung/Raid/WG/Arena/Random/Enemy/Buffs/Debuffs/Item sub-tabs in Alert tab
- **Price sub-tab**: Show/hide Chart/Bank/List/Recipes/Sales sub-tabs in Price tab, plus "Scan auction house" toggle below a divider
- **Various sub-tab**:
  - **Autosell junk and autorepair**: auto-sells all grey items and repairs equipment on merchant open
  - **Show alerts in chat**: prints alert name to chat when any alert fires
  - **Ignore Yell**: filters out all Yell messages from chat frames
  - **Show armor** + armor-type rows (Mail/Plate/Cloth/Leather): draws armor icons above enemy player nameplates, with pickable icons
  - **Custom nameplates**: draws the addon's own scaled nameplate (health bar + name + cast bar + raid target icons) with a **Nameplate size** slider (0.50–2.00)
  - **Skull on target**: draws a local skull on your current hostile target's custom nameplate, with a **Skull size** slider (8–40 px)

### Price History Viewer (standalone)
- `Dataanalysis/` folder contains an offline HTML/JS tool to browse price history from SavedVariables
- Open `index.html` in a browser, load `WTF/.../SavedVariables/Detaurtodo.lua`, view charts
- No server required, works offline, 21k+ item name database included

### General
- Shift-click item linking from bags, profession windows, Auction House
- Shift-click inserts item link into edit box when focused
- Drag & drop items directly onto the addon window
- 21,000+ item offline database (Warmane-correct IDs)
- Draggable minimap button with saved position
- Resizable and movable window with saved position
- Mouse wheel scrolling on item list
- Row pool system for smooth scrolling performance

## Commands
- `/todo` or `/detaurbar` — Toggle main window
- `/detaurdebug` — Debug info (UI state, DB, minimap button)
- `/detaurenemy` — Toggle enemy monitor window
- `/detaurid scan` — Scan items in bags/bank for ID lookup
- `/detaurid icon <id>` — Show icon path for an item ID
- `/detaurid save <id>` — Save current target/item to price list by ID
- `/detaurfixherbs` — Fix Northrend herb item IDs (safe mapping, no data loss)
- `/detaurrecover` — Recover items stuck in legacy array format
- `/detaurrestore` — Restore items from backup
- `/detaurmigrate` — Manually re-run data migrations
- Right-click minimap icon — Toggle enemy monitor window

## Installation
1. Download and extract the `Detaurtodo` folder
2. Place it in `World of Warcraft\Interface\AddOns\`
3. Launch the game and enable **Detaurtodo** in the AddOns list
4. Type `/todo` or `/detaurbar` to open

## Requirements
- WoW client patch **3.3.5a** (Build 12340)
- Tested on Warmane Icecrown
