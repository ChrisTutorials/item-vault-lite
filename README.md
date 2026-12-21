# Item Vault Lite — Godot 4 Inventory, Loot & Save System

**Free Lite edition of [Item Vault](https://christutorials.com/plugins/item-vault/) (`v1.2.1`) for Godot 4.5–4.8 (2D & 3D).**

Define an item once as a Godot `Resource` (`ItemDefinition`), then use that same item across inventories, stacks, pickups, weighted drop tables, crafting, shops, and versioned JSON save files — all in 100% readable GDScript.

## Links, Demos & Full Edition

- **Plugin Overview & Playable Web Demos:** [Item Vault on ChrisTutorials.com](https://christutorials.com/plugins/item-vault/)
- **Setup Guides & GDScript API Reference:** [Item Vault Docs](https://christutorials.com/docs/item-vault/)
- **Lite vs. Full Feature Comparison:** [Item Vault Lite vs. Full](https://christutorials.com/articles/item-vault-lite-vs-full/)
- **Full Edition & Bundle Info:** [Get Item Vault Full on ChrisTutorials.com](https://christutorials.com/plugins/item-vault/) · [All-Plugins Bundle](https://christutorials.com/plugins/bundle/)

<p align="center">
  <img src="https://img.itch.zone/aW1hZ2UvMjI1NDU5MC8yOTk1MjE3NS5naWY=/original/XXBcOY.gif" alt="Item Vault for Godot 4: character picking up dropped items into an inventory panel" width="760">
</p>

<p align="center">
  <a href="https://christutorials.com/docs/item-vault/"><strong>Public Guides &amp; API Docs</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot#game_drop"><strong>Play Free Browser Demo</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot"><strong>Full Edition</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://patreon.com/christutorials"><strong>Patreon Supporters</strong></a>
</p>

---

## What Item Vault Does

- **One shared item model (`ItemDefinition`):** Author items once as Godot `Resource` assets (name, icon, max stack size, tags, categories, custom metadata) and reuse them across every system.
- **Inventories & stack operations (`Inventory`):** Add, remove, split, merge, transfer, sort, and filter item stacks with capacity/weight rules and rollback-safe transfers.
- **Safe pickups & world drops (`InventoryPickupBridge`):** Pick up 2D or 3D world items with automatic stacking — overflow items stay safely in the world instead of vanishing when the inventory is full.
- **Weighted loot & drop tables (`DropTable`):** Author weighted loot pools with guaranteed rolls, min/max quantities, and container population.
- **Versioned JSON saves (`InventorySave`):** Serialize and restore inventories, stacks, and per-item state cleanly across game sessions.
- **Battle-tested GDScript:** 100% readable GDScript source, zero C# or GDExtension binaries, backed by 400+ automated tests in the main repo.

---

## Free Lite vs. Full Edition

This repository is an automated one-way release mirror of the verified **Free Lite** build from the main plugin repository.

| Feature | Free Lite (this repo) | Full Edition |
|---|---|---|
| Core GDScript runtime (`addons/item_vault/`) | Included | Included |
| `ItemDefinition`, `Inventory`, stacks, transfers, `DropTable`, `InventorySave` | Included | Included |
| Public guides & full API reference ([christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)) | Included | Included |
| 9 editable UI & gameplay demo scenes (drag-and-drop grid `DemoDragSlot`, NPC shop buy/sell/buyback UI, crafting bench UI, 2D/3D chests & pickups, durability/fuel/charges) | — | **Included** |
| Production UI templates ready to copy & restyle | Minimal starter | **Full suite** |
| Royalty-free commercial game license | Included | Included |

---

### Upgrade to Full

You can upgrade Item Vault to Full in the same Godot project. Back up your project and close Godot. Replace `addons/item_vault/` with the Full edition’s folder of the same name, then reopen Godot and let it reimport. Keep only one edition installed. See the [official Lite vs. Full guide](https://christutorials.com/articles/item-vault-lite-vs-full/) for details.

## Quick Start

1. Download the latest zip from **[Releases](https://github.com/ChrisTutorials/item-vault-lite/releases)** (or copy `addons/item_vault/` from this repo) into your Godot 4.5–4.8 project's `addons/` folder.
2. Enable **Item Vault** in **Project → Project Settings → Plugins**.
3. Follow the step-by-step setup guides and class reference at **[christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)**.

---

## When to Use vs. DIY

- **Grid Placement vs editor-only `TileMapLayer`:** Use [Grid Placement](https://github.com/ChrisTutorials/grid-placement-lite) when players place, rotate, move, or demolish objects on a 2D `TileMapLayer` or 3D `GridMap` grid at runtime, with ghost previews, placement validation, and save/load. Use Godot's built-in `TileMapLayer` and editor-authored tilemaps when levels are painted in the editor and you only need static tilemaps/auto-tiles, not runtime placement rules.
- **Calendar Time vs DIY timers:** Use [Calendar Time](https://github.com/ChrisTutorials/calendar-time-lite) when one shared game clock must drive custom calendars, seasons, event days, day/night cycles, crop/machine ageing across time skips, and save/load. A simple Godot `Timer` or hand-rolled countdown is enough when you only need a single cooldown, spawn delay, or time limit, with no calendar, season, ageing, or save-state requirements.
- **Item Vault vs DIY arrays:** Use [Item Vault](https://github.com/ChrisTutorials/item-vault-lite) when items must share one `ItemDefinition` model across inventories, stacks, pickups, weighted drop tables, versioned JSON saves, and the full edition's crafting and shop systems. A plain `Array` or `Dictionary` is enough when you only need a few fixed item counts in a prototype and do not need stacking rules, loot, shops, or save migration.

---

## Get the Full Edition or All 3 Godot 4 Plugins

<p align="center">
  <a href="https://itch.io/s/229154/godot-4-systems-bundle-building-inventory-calendar">
    <img src="https://christutorials.com/storefront/bundle/godot-4-plugin-bundle-card.png" width="680" alt="Godot 4 Plugin Bundle: All 3 plugins (Grid Placement, Calendar Time, Item Vault)">
  </a>
</p>

- **Full Item Vault:** [chris-tutorials.itch.io/item-vault-godot](https://chris-tutorials.itch.io/item-vault-godot)
- **All 3 Godot 4 Plugins Bundle:** [Grid Placement + Calendar Time + Item Vault](https://itch.io/s/229154/godot-4-systems-bundle-building-inventory-calendar)
- **Related Lite repos:** [Grid Placement Lite](https://github.com/ChrisTutorials/grid-placement-lite) · [Calendar Time Lite](https://github.com/ChrisTutorials/calendar-time-lite)
- **Supporters (paid supporter tiers include download links on Patreon & YouTube Community Posts):** [Patreon](https://patreon.com/christutorials) · [YouTube Membership](https://www.youtube.com/c/ChrisTutorialsYT/join) ([Community Posts](https://www.youtube.com/@ChrisTutorialsYT/posts)) · [Ko-fi](https://ko-fi.com/christutorials)
