# Asset provenance

The only borrowed art in this demo is the eight item icons, copied unchanged
from the CC0 Ninja Adventure Asset Pack
(https://pixel-boy.itch.io/ninja-adventure-asset-pack). The pack's CC0 1.0
licence ships beside this file as `LICENSE.txt`.

| File | Source entry in the pack |
|------|--------------------------|
| `icons/wood.png` | `Items/Resource/Branch.png` |
| `icons/stone.png` | `Items/Resource/Rock.png` |
| `icons/apple.png` | `Items/Food/Onigiri.png` |
| `icons/gem.png` | `Items/Resource/GemGreen.png` |
| `icons/iron_ore.png` | `Items/Resource/BarIron.png` |
| `icons/gold_ore.png` | `Items/Resource/BarGold.png` |
| `icons/potion.png` | `Items/Potion/LifePot.png` |
| `icons/coin.png` | `Items/Treasure/Coin2.png` |

Everything else in the demo is Godot primitives: `Panel` nodes with
`StyleBoxFlat` styles in `addons/item_vault/theme/item_vault_lite_theme.tres`, plus `ColorRect` for the backdrop.
No map atlases, character sheets, or AI-generated art are used.