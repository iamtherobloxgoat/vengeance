# Blade Clash — Roblox sword fighting

Classic Roblox sword fights in three modes, picked from a menu or by walking into a portal in the lobby.

| Mode | How it works | Reward |
|---|---|---|
| Duels | Queue up, get matched 1v1 in one of 4 duel arenas, best of 3 rounds with a 3-2-1 countdown | 40 coins for the win |
| Free For All | Everyone vs everyone in a sand arena with pillars and a centre stage | 10 per kill, bonus at 3 / 5 / 10 kill streaks |
| Teams | Red vs Blue, first to 25 kills or most kills after 5 minutes, teams rebalance each round | 50 coins to the winners |

The lobby is a safe zone. Everything (map, lighting, swords) is built by code, and every player is forced to R6 with their own avatar look.

## Controls
| Action | PC | Mobile |
|---|---|---|
| Slash (10 damage) | Click | Tap |
| Lunge (30 damage, small hop) | Double-click fast | LUNGE button or double tap |
| Equip / unequip sword | 1 | Tap the sword in the hotbar |

## Swords (coins)
| Sword | Price | Special |
|---|---|---|
| Classic Sword | Free | — |
| Iron Blade | 150 | A bit more slash damage |
| Crimson Saber | 400 | Faster |
| Frost Edge | 750 | Slows enemies |
| Venom Fang | 1,200 | Poison |
| Thunder Katana | 2,000 | Longest reach, fastest |
| Shadow Reaper | 3,500 | Heals you 30% of damage dealt |
| Inferno Greatsword | 5,000 | Sets enemies on fire |
| Golden Blade | VIP pass | — |
| Galaxy Blade | Galaxy pass | Star trail |

## Game passes
VIP (tag, +25% coins, Golden Blade) · 2x Coins · Kill Effects (Lightning, Confetti, Vaporize) · Galaxy Blade.
Create them on the Creator Hub (your game > Monetization > Passes) and paste each ID into `Config.Passes` in `src/ReplicatedStorage/SwordConfig.lua`. Until then they show "Coming soon".

## Admin
The game owner and **abitenvy** get every pass, every pass sword and the ADMIN panel: give coins, unlock all swords, heal, kill, god mode, speed, bring, go to, send to lobby, kick, announce, end team round.

## Publishing (no computer needed)
1. Fill in `UNIVERSE_ID` and `PLACE_ID` at the top of `.github/workflows/publish.yml`.
2. Add a repo secret `ROBLOX_API_KEY` (an Open Cloud key with `universe-places:write` for this game).
3. Actions tab > **Publish to Roblox** > Run workflow. It rebuilds `Blade Clash.rbxlx` from `src/` and uploads it.

## Files
| File | What it is |
|---|---|
| `src/ReplicatedStorage/SwordConfig.lua` | Every number: damage, prices, swords, passes, admins |
| `src/ServerScriptService/GameServer.server.lua` | Starts everything |
| `GameServer/Map` | Builds lobby, arenas, lighting |
| `GameServer/Swords` | Sword models and classic slash / lunge combat |
| `GameServer/Modes` | Spawning, Duels queue, FFA streaks, Team rounds |
| `GameServer/Data` | Saving coins, swords, kills, wins |
| `GameServer/Passes`, `Admin`, `AdminCommands`, `KillFx` | Passes, admins, admin panel commands, kill effects |
| `src/StarterPlayerScripts/ClientMain.client.lua` + modules | HUD, PLAY menu, shop, admin panel |
| `build.py` | Turns `src/` into `Blade Clash.rbxlx` |
