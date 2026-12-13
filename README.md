# Car Card Pack Tycoon

A Roblox card-collector / pack-opening tycoon built from `game_design_document_v1_0_car_card_pack_tycoon.md`, synced with **Rojo 7.7.1**.

## Setup

```powershell
rokit install          # installs rojo 7.7.1 + selene (see rokit.toml)
rojo plugin install    # installs the matching Studio plugin
rojo serve             # serves on port 34873 (servePort in default.project.json)
                       # or double-click serve.bat
```

In Studio open **Plugins → Rojo**, set the port to `34873`, and press **Connect**.
Build a place file offline with `rojo build -o CarCardPackTycoon.rbxl`.

## Layout

| Path | Studio location | What |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | Game data (brands, cars, packs, rarities, mutations), upgrades, achievements, monetization IDs, formulas, 5-layer `CardRenderer`, `Net` |
| `src/server` | `ServerScriptService.Server` | `Main.server.luau` + services: Data, Map builder, Base/showcase, Packs, Conveyor, Market, Progression (upgrades/achievements/dungeon), Economy (income + leaderboards), Monetization |
| `src/client` | `StarterPlayerScripts.Client` | HUD, windows (Inventory, Index, Achievements, Upgrades, Market, Drop Rates, Shop, Dungeon), pack reveal overlay, world timers |

The map (1-room layout: 8 bases left/right, conveyor lanes, Market, Plaza, Speed Dungeon) is built by `MapBuilder` at runtime.

## Before publishing

- **Art**: fill the empty `image` / `background` / `logo` fields in `src/shared/GameData.luau` with your uploaded 2D assets. Until then, cards draw styled placeholders.
- **Monetization**: put real gamepass / developer product IDs into `src/shared/Monetization.luau` (all `0` now = "not set up"). Set `DevGrantAllPasses = true` to test pass features in Studio.
- **Data**: enable *Game Settings → Security → Enable Studio Access to API Services* to test saving in Studio. Register the RTBF template `User_{UserId}` for `PlayerData_v1` in Creator Hub.
- **Server size**: set max players to **8** (there are 8 bases).
- The "Instant Market Pack" product is a paid random item: it is hidden for players where `PolicyService` restricts them, and the odds are shown before purchase. Declare it in the maturity questionnaire.

All brand and car names are fictional.
