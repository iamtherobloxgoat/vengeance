# Blade Clash — classic Roblox sword fighting

Round-based classic sword fights. Everyone waits in the lobby, votes on a mode and a map, gets teleported, gets a 10 second grace period, then fights until one player or team is left.

## Round flow
1. **Not enough players** → "Invite Your Friends" (needs 2 players; admins can Force Start alone to test).
2. **Voting** (15 s): pick a mode and one of 3 random maps.
3. **"Mode selected X on map Y"** → teleport.
4. **Grace period** (10 s): no damage, grab the coins scattered around the map.
5. **Fight** until one player/team is left (4 min max). Winners get $50 and a Win.

| Mode | Rules |
|---|---|
| Forced To Fight | Free for all, a purple storm shrinks to the middle and 1-taps anyone outside it |
| Teams | Red vs Blue, last team standing |
| FFA | Last one standing |
| Duos | Teams of 2 (needs 3+ players) |

**Maps (6, big):** Beach, Castle, Volcano (lava kills), Snowy Peaks (slippery lake), Neon City (night), Jungle Temple.

## Combat (classic)
Every sword fights the same: click to slash (10), double-click to lunge (30). Mobile gets a LUNGE button. Forced R6.

## Coins, crates and levels
- Coins come from kills, wins and coins on the map.
- **Sword levels:** every kill with a sword levels it up (Lv 1–10). Each level adds $3 per kill ($10 at Lv 1, $37 at Lv 10).
- **8 crates**, 4 on each side of the lobby, each with one sword per rarity:

| Rarity | Chance | Kill effect |
|---|---|---|
| Common | 50% | Poof |
| Uncommon | 28% | Sparks |
| Rare | 14.5% | Shatter |
| Legendary | 6% | The crate's theme effect |
| Godly | 1.5% | Huge version of the theme + shockwave + sky beam |

| Crate | Price | Theme effect | Godly |
|---|---|---|---|
| Starter | $100 | Lightning | Excalibur |
| Forest | $200 | Nature's Grasp | Gaia's Wrath |
| Ocean | $350 | Tidal Splash | Poseidon's Fury |
| Inferno | $500 | Flame Pillar | Hellfire Reaver |
| Frost | $750 | Deep Freeze | Absolute Zero |
| Shadow | $1,000 | Black Hole | Eclipse |
| Celestial | $1,500 | Starburst | Supernova |
| Divine | $2,500 | Ascension | Heaven's Judgment |

## Social
- **Player list** (top right): tap anyone to see their kills, wins, time played and full inventory, and send a **trade**.
- **Trading:** both add swords, both press READY, 3 second countdown, swap. Lobby only. The Classic Sword can't be traded.
- **Lobby leaderboards:** top WINS, top TIME, top KILLS (all-time, saved).
- **Spectate** (eye button) after you die.

## Game passes
VIP (+25% coins, chat tag) · 2x Coins · Lucky Crates (2x Godly, 1.5x Legendary). Paste the IDs into `Config.Passes` in `src/ReplicatedStorage/SwordConfig.lua`.

## Admin
The owner and **abitenvy**: force start (even alone), end round, give coins, give any sword by name, heal, kill, god mode, bring, go to, kick, announce.

## Publishing (no computer needed)
1. Fill in `UNIVERSE_ID` and `PLACE_ID` in `.github/workflows/publish.yml`.
2. Add the repo secret `ROBLOX_API_KEY` (Open Cloud key with `universe-places:write` for this game).
3. Actions → **Publish to Roblox** → Run workflow. It rebuilds `Blade Clash.rbxlx` from `src/` and uploads it.
