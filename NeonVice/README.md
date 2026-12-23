# NEON VICE: AFTER DARK

A publishable Roblox open-world neon-city crime sandbox in a single place file: **`NeonVice.rbxlx`**.
Open it in Roblox Studio and hit **Publish to Roblox** — the world, lighting, HUD, phone, NPCs, vehicles and all systems boot automatically from the server scripts (no external assets or model IDs required).

---

## Quick start (publish in ~2 minutes)

1. Download/open `NeonVice.rbxlx` in **Roblox Studio** (File → Open from File…).
2. Press **Play** (F5) to test. The first 11 seconds are the opening cinematic; press Enter/Space or **Skip Intro** to jump in.
3. **File → Publish to Roblox** (or Alt+P) → name it, set access, publish.
4. In **Game Settings** (Home tab):
   - Enable **API Services** if you want DataStore saving (already coded with a safe in-Studio fallback).
   - Set **Max Players** to 8–12 for the best NPC/performance balance.
   - Add a thumbnail and description; set genre to *Roleplay / Action*.
5. Publish an update whenever you edit the Luau scripts in `src/` and rerun `python3 build.py`.

---

## Controls

| Input | Action |
|---|---|
| `WASD` | Walk / run |
| `E` | Interact with almost everything (buildings, dumpsters, ATMs, NPCs, cars, shops, jail, bank vault, customs) |
| `P` or `Tab` | Toggle the in-game smartphone (15 apps) |
| Left click (weapon equipped) | Fire / swing / throw |
| `R` | Reload weapon |
| `G` | Special actions (detonate C4, assassinate the Prime Minister) |
| `F` | Pick up dropped cash |
| `H` | Horn |
| `Space` / `Shift` | Helicopter ascend / descend |
| `Esc` | Close phone or dialogue |

**Talking to NPCs:** walk up and press `E` → pick one of the contextual quick replies **or type anything** into the chat box. Cops, criminals, dealers, paramedics, taxi drivers and the Prime Minister each have their own dialogue and reactions.

---

## What's in the world

**8 settlements (1 huge capital + 2 medium cities + 5 towns/villages)**
- **Neon Vice City** — huge neon night capital: skyscrapers, financial district, docks, Parliament, neon billboards, alleyways, clubs, elevated bridges, airport, hospital, schools, banks, army/gun dealers.
- **Port Aurelia** & **Sunset Heights** — two larger medium cities.
- **Pine Hollow**, **Dust Creek**, **Bayview** — three small towns.
- **Little Farm** & **Moss Village** — two villages with farms, cabins, trees and cheap contraband.
- Interstate highways connecting all of them, a full river with bridges, three lakes, and an open sea. Every road, building, alley, dumpster, ATM, landmark and prop has collision or a prompt.

**Living NPCs**
- Animated R6 player-like rigs with outfits, hats, badges, name tags and speech bubbles.
- Roles: civilians, criminals, gangs, gun/street dealers, police, SWAT, military, paramedics, taxi & bus drivers, shopkeepers, teachers, journalists, workers, and the NPC Prime Minister.
- Population scales **down per player** as the server fills and adapts to each district; NPCs **never spawn in your view** (camera-frustum checked) or within 85 studs, and despawn when far away or when an area gets crowded.
- They walk routes, chat unprompted, answer you, **flee from gunshots / explosions / crashes**, **fight back**, call police, and can be **shoved off your back** (melee a cop or use the shove interaction).
- NPC-driven **taxis and buses** you can board and ride; police cars and ambulances dispatch automatically.

**Vehicles & destruction**
- Sedans, sports cars, muscle cars, vans, pickups, taxis, buses, police cruisers, SWAT vans, ambulances, army trucks, helicopters and boats.
- Scripted driving physics with steering, drift, sirens, neon underglow, headlights, water drag/sinking.
- High-speed crashes (and C4 attached as a **bomb car**) trigger **explosions, fire, sparks, camera shake, damage and wanted heat**.

**Wanted, jail & bail**
- 1–5 star wanted system with heat accumulation and decay, police/SWAT pursuit, arrest, jail cell, bail desk, lawyers, bribes, and automated dispatch.

**Economy, government & crime**
- 14 jobs (including government jobs: Police, SWAT, Military, Paramedic, Teacher, Prime Minister), paychecks and **income/sales/property taxes**.
- 12 weapons from fists/bats to SMGs, snipers, RPGs, molotovs, tasers and C4; shooting people drops cash; PvP bounties.
- **Smuggling**: buy avocado, coffee beans, cacao, rare sneakers, mystery fruit cheaply in villages/docks and sell at up to 8× in the capital — dodge the **customs checkpoint** or pay the bribe.
- **Money printers** you can place, collect from, get raided, overheat into fires and explode.
- **Player-owned businesses** (corner shops, diners, warehouses, garages, nightclubs) with revenue, stock, pricing and custom neon signs; **apartments** with rent/upkeep.
- **Prime Minister**: nominated and voted in at Parliament (or from your phone), sets tax rates, passes laws (Tax Holiday, Avocado Amnesty/Ban, Martial Law), and **places hit contracts** on players with NPC hitmen. The PM is **assassination-able**, triggering martial law and an emergency election.

**Missions & extras**
- 12 quests: first night, dumpster diving, the avocado run, taxi fare, shaking the heat, street sweep, bank vault heist, money printing, business ownership, city tour, bounty claims, and regicide.
- Hospitals, ambulances, airports with flights, schools (education raises pay), bank heists, searchable alley dumpsters, bank ATMs, court, clubs, police scanner radio, armor, food, and dynamic neon night lighting with bloom, atmosphere and color grading.

---

## Performance notes

- The world is procedurally generated on server startup (~8,000 anchored parts) with `StreamingEnabled`. First load takes a few seconds; set Max Players to 8–12 for smooth play.
- Tune `Config.NPC_BASE`, `Config.NPC_PER_PLAYER`, `Config.NPC_DESPAWN_DIST` and `Config.SETTLEMENTS[1].grid` in `src/shared/Config.lua` if you want even more or fewer objects/NPCs, then run `python3 build.py`.

## Project layout

```
NeonVice.rbxlx          <- the publishable Roblox place file
build.py                <- rebuilds the .rbxlx from src/
src/shared/             <- Config.lua, Utils.lua
src/server/             <- Main.server.lua + 12 system modules
src/client/             <- Main.client.lua + HUD, Phone, Dialogue, Cutscene, Effects
```

All sources are also embedded directly inside the `.rbxlx` under `ServerScriptService`, `ReplicatedStorage.Shared` and `StarterPlayerScripts`, so publishing requires only the single file.
