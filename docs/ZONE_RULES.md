# Zone Rules

Checklist for designing classic zones (`godot/Resources/Zones/*.nzne`).
Numbers come from building and playtesting the `30NN_martin_*` zones.
Existing zones don't follow all of these. Shipped zones stay as they are unless one is really broken; new zones balance them out.
The rules evolve as we learn more.

Basics: the world scrolls at 240 px/s, so a 4096 px zone lasts about 17 s. The visible screen is y −512..+512.

## Feel

- [ ] Casual and chill. Nothing harder than `3012_martin_SeaSerpent`.
- [ ] Higher difficulty comes from variety and choices, not from narrower gaps.
- [ ] The zone feels like part of one connected world, not like a separate level.

## File

- [ ] The zone name inside the file matches the filename (`NNNN_Name.nzne`).
- [ ] The `difficulty` field fits the actual feel (zones are picked when difficulty ≤ run level).
- [ ] Zones that must never appear in normal runs (marketing, trailer, test, empty) use difficulty 65535. Bit 15 of `difficulty` (0x8000) set means never picked. Scripts can still spawn them by name.
- [ ] The width ends right after the zone's last obstacle plus its lead out. Pickups beyond the width overlap the next zone.
- [ ] Only the `Obstacles`, `Obstacles_01` and `Pickups_00` layers spawn.

How zones are picked: every pick has a target difficulty that rises during a run. The picker takes the zones closest to the target from below (the difficulty band) and avoids the last 8 picked zones among them. It never widens the band to avoid a repeat, so a difficulty with few zones repeats: today 70 and 90 have one zone each. The `no_repeat` case of the zone selection test prints the band size per target, which shows where new zones are needed.

Demo and full pool: `Resources/Demo-Zones/` is the demo's pool, `Resources/Zones/` the full game's. Each build ships only its own folder, the export presets exclude the other one. `D0001`–`D0024` exist in both folders on purpose, so the full game has them too: change both copies together.

## Lead in / lead out

The next zone spawns exactly at this zone's width, so the empty gap at a seam is the previous zone's lead out plus this zone's lead in.

- [ ] Starts with a middle passage (both edges closed): lead in about 350–400 px.
- [ ] Starts with open edges or a wide field: a short lead in is fine.
- [ ] Ends with a middle passage: lead out about 250–450 px.
- [ ] Ends with a closed middle and only edge lanes (e.g. `D0015_MIDDLE_03`): keep a longer lead out. The next zone may start with a middle gate.
- [ ] Never leave 600+ px empty at both ends. That reads as "level over".
- [ ] The first obstacle that closes both edges sits at x ≥ ~400. Edge riders need about 500 px to reach the middle.
- [ ] Test the seams against the whole pool. Joining two zones must not create a spot tighter than both zones' own tightest spot, unless the join is still ≥ 120 px wide.

## Clearance

Clearance = the narrowest gap the fish must swim through, measured as the best path.

- [ ] Easy (d ≤ 30): clearance ≥ 120 px.
- [ ] Medium (d 30–45): clearance ≥ 100 px.
- [ ] Spicy (d 45+): clearance ≥ 90 px. A short gate may go down to about 88 px.
- [ ] Long corridors (1000+ px) stay at ≥ 90 px. 84 px over 2000 px felt "too tight" in playtest.
- [ ] Points under 100 px make up less than about 5 % of the zone.
- [ ] Sloped channels: the fish's turn rate is limited, so keep slopes gentle.

## Top edge

- [ ] There is a soft barrier: a fish that isn't pressing sits at about y −396 after 5 s, −414 after 8 s, and never reaches −440.
- [ ] An open top lane must clear the lowest idle path by 50+ px, or be clearly closed by a big visible rock.
- [ ] Never leave a small nub that just reaches the idle band (e.g. a ceiling RockA tip at −432). That's a hidden death trap.
- [ ] Top and bottom don't behave the same: the top edge is easier to reach than the bottom.

## Bottom edge

- [ ] A fish holding the button rides the bottom. The same rule applies: either clearly open or clearly closed.
- [ ] Close the floor with kelp or flush rocks, not a lone thin spike.
- [ ] Floating off-centre boulders leave skim-or-die edge lanes. Close them with sunk crags that visibly touch the boulder's line (tip about ±340).

## Rocks & visuals

- [ ] RockA–F and SeaWeed have a flat cut base. Put the cut on y = ±512 (flush or sunk) or cover it with another rock that comes later in the file.
- [ ] Only `RockMiddleB` floats free.
- [ ] Flush |y| puts the cut exactly on the screen edge. Use a larger |y| to sink the rock further; a smaller |y| shows the cut. Ceiling pieces use −y and rotation 180.

  | Rock | flush \|y\| | | Kelp | flush \|y\| |
  |---|---|---|---|---|
  | RockA | 467.5 | | SeaWeedA | 455 |
  | RockB | 402 | | SeaWeedB | 421.5 |
  | RockC | 325.5 | | SeaWeedC | 393 |
  | RockD | 294 | | SeaWeedD | 364 |
  | RockE | 234 | | SeaWeedE | 347 |
  | RockF | 243 | | | |
- [ ] Rotated (tilted) rocks move their cut edge. Re-check every tilt.
- [ ] A cover rock only hides a cut edge if it comes later in the file, because all obstacles share the same draw layer.
- [ ] To set a rock's tip height, sink a bigger rock instead of floating a small one.
- [ ] Ceiling pieces use rotation 180. Use few tilts and keep the look natural.
- [ ] No identical rocks repeated at even spacing. Mix sizes and sink depths, and vary the gaps.
- [ ] Gaps and jaws have shoulders, so tips don't stand alone as bare needles.

## Coins

The game is about swimming. Coins are a bonus. Surviving is what has to feel chill; not getting every coin is fine.

- [ ] **No coin-lure death traps.** A coin, or the line between coins, must never pull a player into a crash they can't see coming or get out of. This is the one hard rule.
- [ ] Zones without coins are fine.
- [ ] Not every coin has to be reachable without upgrades. Coins that only a bigger magnet can pull in are fine.
- [ ] Coin lines don't have to be swimmable in one go. Missing coins is OK. Dying because you went for them is not.
- [ ] Coins are a semi rare bonus, and uneven on purpose: a walk through the desert, then an oasis. Many zones have no coins, a few are rich.
- [ ] What counts is the pool, not the single zone: about 0.8–1.0 coins/s on average over the zones of a difficulty band (see [Designers](#designers)).
- [ ] Short groups beat long unbroken lines.
- [ ] A jackpot zone can go clearly higher, but only rarely. Harder zones put more of their coins on brave lines, not more coins overall.
- [ ] Coin centres are ≥ ~35 px from rock and kelp pixels (include kelp sway). Coins draw under obstacles, so they hide otherwise.
- [ ] Brave coins sit in valleys about 190 px past the safe line. The magnet makes coins near tips free.

### Coin caches (teasers)

- [ ] Coins may be boxed in by rocks so they can't be swum to: a teaser.
- [ ] The magnet works on distance only and pulls through rocks. Caches become reachable with magnet upgrades or a Magnet pickup, which makes them a hint at upgrades.
- [ ] A cache must be clearly closed. It can't have a gap that looks like you could swim in, and it can't sit right next to the safe line, so nobody dives at it and dies.
- [ ] Place caches so the base magnet just misses them from the safe line and an upgraded magnet or Magnet boost reaches them.
- [ ] Use them sparingly: one cache per zone at most.

## Specials (Magnet / Explosion / Rain)

- [ ] 0–1 per zone. A jackpot zone may have 3.
- [ ] Forks: the harder route carries the bigger reward. Never put the Explosion on the easy route.
- [ ] Rain works as a finale: the coin rhythm leads into it.
- [ ] Explosion spawns its coins 50 px ahead of the fish with forward speed, so leave open water after it.

## Designers

Zones carry their designer in the filename. Each designer has a habit, and the pool gets its balance from the mix.

Measured 2026-11-29 from the zone files (coins per second of swimming):

| Zones                       | Count | Coins/s | Coins per zone | Zones without coins |
|-----------------------------|-------|---------|----------------|---------------------|
| Old pool (no designer name) | 40    | 0.76    | 7.7            | 18                  |
| martin (`30NN_martin_*`)    | 19    | 2.37    | 32.3           | 0                   |

- **martin** places too many coins: 1.8–3.9 coins/s in every zone. His zones are the oases.
- **george** (`40NN_george_*`) gives very little to no coins: most zones have none, the others up to about 5. At most one special in every fourth zone, because from skill level 3 on a single Explosion or Rain pays more than a zone full of coins.
- [ ] Every martin zone needs about 1.5–2 george zones at the same difficulty. That brings a band from about 2.4 to about 0.8–0.9 coins/s.
- [ ] Order: difficulty 55–90 first (2 george zones each for 55, 62, 70, 80, 90; today these bands are almost only martin), then 22–46, then 2–11.

## Before shipping

- [ ] Check clearance and difficulty in the simulator.
- [ ] Check that no rock's cut edge is visible on screen.
- [ ] Check coin visibility and check for lures: nothing that leads into a crash.
- [ ] Check what an idle rider and an edge rider hit, from every entry height.
- [ ] Check the seams against the pool.
- [ ] Playtest.
