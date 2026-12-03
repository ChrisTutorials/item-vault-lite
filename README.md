# Item Vault Lite — Godot 4 Inventory, Loot & Save System

**Free Lite edition of [Item Vault](https://christutorials.com/plugins/item-vault/) for Godot 4.5+ (2D & 3D).**

Define an item once as a Godot `Resource` (`ItemDefinition`), then use that same item across inventories, stacks, pickups, weighted drop tables, crafting, shops, and versioned JSON save files — all in 100% readable GDScript.

<p align="center">
  <img src="https://img.itch.zone/aW1hZ2UvMjI1NDU5MC8yOTk1MjE3NS5naWY=/original/XXBcOY.gif" alt="Item Vault for Godot 4: character picking up dropped items into an inventory panel" width="760">
</p>

<p align="center">
  <a href="https://christutorials.com/docs/item-vault/"><strong>Public Guides &amp; API Docs</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot#game_drop"><strong>Play Free Browser Demo</strong></a> &nbsp;&middot;&nbsp;
  <a href="https://chris-tutorials.itch.io/item-vault-godot"><strong>Full Edition ($15 on itch.io)</strong></a> &nbsp;&middot;&nbsp;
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

## Free Lite vs. Full Paid Edition ($15)

This repository is an automated one-way release mirror of the verified **Free Lite** build from the main plugin repository.

| Feature | Free Lite (this repo) | Full Paid Edition ($15) |
|---|---|---|
| Core GDScript runtime (`addons/item_vault/`) | Included | Included |
| `ItemDefinition`, `Inventory`, stacks, transfers, `DropTable`, `InventorySave` | Included | Included |
| Public guides & full API reference ([christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)) | Included | Included |
| 9 editable UI & gameplay demo scenes (drag-and-drop grid `DemoDragSlot`, NPC shop buy/sell/buyback UI, crafting bench UI, 2D/3D chests & pickups, durability/fuel/charges) | — | **Included** |
| Production UI templates ready to copy & restyle | Minimal starter | **Full suite** |
| Royalty-free commercial game license | Included | Included |

---

## Quick Start

1. Download the latest zip from **[Releases](https://github.com/ChrisTutorials/item-vault-lite/releases)** (or copy `addons/item_vault/` from this repo) into your Godot 4.5+ project's `addons/` folder.
2. Enable **Item Vault** in **Project → Project Settings → Plugins**.
3. Follow the step-by-step setup guides and class reference at **[christutorials.com/docs/item-vault/](https://christutorials.com/docs/item-vault/)**.

---

## Get the Full Edition or All 3 Godot 4 Plugins ($40 Bundle)

<p align="center">
  <a href="https://itch.io/s/229154/godot-4-plugin-bundle-all-3-plugins">
    <img src="https://christutorials.com/storefront/bundle/godot-4-plugin-bundle-card.png" width="680" alt="Godot 4 Plugin Bundle: All 3 plugins (Grid Placement, Calendar Time, Item Vault) for $40 — save $15 (27% off)">
  </a>
</p>

- **Full Item Vault ($15 on itch.io):** [chris-tutorials.itch.io/item-vault-godot](https://chris-tutorials.itch.io/item-vault-godot)
- **All 3 Godot 4 Plugins Bundle ($40 — save $15):** [Grid Placement + Calendar Time + Item Vault](https://itch.io/s/229154/godot-4-plugin-bundle-all-3-plugins)
- **Supporters (paid supporter tiers include download links on Patreon & YouTube Community Posts):** [Patreon](https://patreon.com/christutorials) · [YouTube Membership](https://www.youtube.com/c/ChrisTutorialsYT/join) ([Community Posts](https://www.youtube.com/@ChrisTutorialsYT/posts)) · [Ko-fi](https://ko-fi.com/christutorials)
