# Changelog

## v1.7
- Added enemy separation steering so groups are less likely to overlap while approaching the player.
- Added preferred engagement spacing and more varied approach behavior for standard enemies and flankers.
- Kept the existing boss attack telegraph, combat damage, and wave rules unchanged.
- Runtime validation in Godot is still required.

## v0.8
- Added procedural enemy walk cycles with alternating arm and leg movement.
- Added subtle body/head movement while enemies advance.
- Added enemy impact audio and a stronger hit flash.
- Added a brief expanding energy burst when an enemy is defeated.

## v0.7
- Added offline rifle shot audio.
- Added mechanical reload audio.
- Added subtle weapon movement while walking.
- Added recoil animation with smooth recovery.

## v0.6
- Added player damage flash, health display and wave notifications.

## v0.9
- Added collision-enabled tactical cover blocks and industrial drums.
- Added amber cover markings and metallic prop materials.
- No external asset dependencies.

## v1.0
- Added three distinct weapon profiles (rifle, SMG, shotgun).
- Added weapon switching, ammo reserves, weapon-specific reloads and shotgun spread.
- Added mobile weapon-cycle HUD control and desktop keyboard shortcuts.

## v1.1
- Added faster flanker enemy behavior with wider orbit movement.
- Added a heavy boss on every fifth wave, with increased health, scale, and attack damage.
- Added boss-wave HUD announcement.

## v1.2
- Added a telegraphed boss shockwave with a visible ground warning and an evade window.
- Added short, readable close-range lunges for standard enemies.
- Improved flanker circling and varied enemy attack timing.
- Kept the combat logic lightweight for mobile devices.

## v1.3 — Explosive combat props
- Replaced the four decorative edge drums with shootable explosive barrels.
- Barrel detonations apply distance-scaled damage to nearby enemies and the player.
- Added a lightweight expanding/fading blast visual and a small score bonus.
- Explosions remove the barrel collision and clean up the effect automatically.

## Validation status
- Source changes and ZIP integrity were checked.
- Godot editor/runtime is not available in this environment; engine parsing, gameplay execution, Android export, and phone testing remain pending.

## v1.4 — One-pass feature bundle
- Health/ammo pickups with periodic enemy-drop logic.
- Survival and five-wave Mission progression.
- Campaign completion screen and persistent best-score record.
- Pause/resume and mode switching from the HUD.
- Expanded HUD telemetry: mode, enemies remaining and best score.
- Retained the previous weapon, enemy-role, boss, tactical-cover and explosive-barrel systems.
- Validation limited to source/ZIP inspection; Godot runtime and Android device tests are still pending.

## v1.5
- Fixed pause/resume processing while the scene tree is paused.
- Reset active wave state correctly when changing game modes.
- Updated best-score tracking and compacted HUD status typography.

## v1.6 — Responsive mobile HUD
- Added viewport-aware HUD layout sizing for different landscape phone dimensions.
- Status text, health bar, center notifications, joystick and action buttons now scale within safe limits.
- Controls remain anchored to the screen edges while the central notification stays centered.
- Added a resize-triggered layout refresh for window and orientation-size changes.

Validation: source-level inspection and ZIP integrity checks only. Godot engine parsing, gameplay execution and Android device testing remain pending.
## v1.8 — Weapon ammunition persistence
- Fixed weapon switching so each weapon retains its own remaining magazine ammo and reserve ammo.
- Switching between rifle, SMG and shotgun no longer refills the selected weapon or discards its previous ammunition state.
- Engine parsing, gameplay execution and Android device testing are still pending.

## v1.9 — Main menu and game mode selection
- Added an opening SILVER STRIKE title screen before combat begins.
- Added Survival and Campaign Mission selection before deployment.
- Displayed the saved best score on the main menu.
- Deployment now starts the selected mode instead of automatically entering a wave on launch.
- Fixed menu button parenting so the buttons are children of the menu panel.

Validation: GitHub source review only. Godot parsing, runtime behavior, Android export, and phone testing have not yet been performed.


## v2.0 — Six-stage offline campaign
- Expanded Campaign Mission into six named stages with individual objectives and wave counts.
- Added stage-specific enemy scaling and heavy-target encounters in selected missions.
- Added a mission-clear screen with a Next Mission action, preserving campaign flow between stages.
- Saved the highest unlocked campaign stage in the local configuration file.
- Final commander encounter marks the end of the six-stage campaign.
- Source-level changes only; Godot parsing, gameplay, export and Android device testing remain pending.


## v2.1 — Unlocked mission selection
- Added a main-menu selector for choosing any previously unlocked campaign stage.
- Locked stages cannot be selected before the preceding mission is cleared.
- Campaign deployment now starts at the selected unlocked stage.
- The existing saved campaign progress determines the selectable stage range.
- Source-level review only; Godot runtime parsing, gameplay, Android export and device testing remain pending.


## v2.2 — Mission-specific arena environments
- Added six procedural arena setpieces with distinct prop layouts and color palettes.
- Mission selection now applies its matching arena dressing and sky/ambient lighting.
- Advancing to the next campaign stage rebuilds the setpiece for that mission.
- Geometry uses lightweight primitive meshes; no external art assets were added.
- Source-level review only; Godot parsing, runtime, Android export and device testing remain pending.


## v2.3 — Tactical enemy behavior
- Flankers select a left/right approach lane based on spawn position and angle toward the player to create more varied pressure.
- Standard enemy movement and boss attack behavior remain separate.
- Full navigation/pathfinding and cover-taking are not included in this pass.
- Source-level change only; Godot parsing, gameplay and Android export remain unverified.


## v2.4 — Ranged enemy role
- Added a ranged enemy variant with a visible attack wind-up before firing.
- Ranged attacks use a physics ray check and only damage the player when the line of sight reaches the player collider.
- Ranged units try to hold a medium distance and strafe instead of rushing directly into melee.
- Wave spawning now mixes ranged units with standard enemies and flankers.
- Source-level changes only; Godot parsing, live combat, Android export and device testing remain pending.


## v2.7 — LAN remote player movement preview
- Added a lightweight remote-player avatar with Blue/Red team coloring.
- Added periodic player position and yaw updates over the existing ENet session.
- The host relays connected clients' position updates to the room; disconnected players are removed from the remote-avatar view.
- Position values are bounded to the arena area before the host relays them.
- **Scope:** this is an early movement-visualization layer only. It does not yet provide authoritative movement validation, player-versus-player shooting/damage, match scoring, respawns, or match completion. The Start Match control remains disabled.
- Godot parsing/runtime, LAN multi-device testing, Android export, and device testing remain pending.


## v2.8 — Host-checked LAN shot and team damage rules
- Added a host-side shot request path for connected players.
- The host checks the shooter roster entry, weapon index, per-weapon fire cooldown, target range, and aim-ray proximity before applying damage.
- Friendly fire is disabled by skipping targets on the shooter's team.
- Added simple player health and elimination point tracking; eliminated players are restored to full health and the host broadcasts the score/event.
- This is a prototype hitscan layer: cover/obstacle occlusion, authoritative ammo/reload, spawn protection, full respawn flow, match start/end, and polished scoreboard are not implemented.
- Godot parsing, runtime, multi-device LAN and Android testing remain pending.


## v2.9 — LAN match launch and team deployment
- Added a host-authoritative Start Team Match request over the existing ENet session.
- The host refuses to start unless at least two players are connected and both Blue and Red teams have at least one player.
- The lobby start control is enabled only for the host when those readiness checks pass; clients see a waiting state.
- Starting the match closes the lobby on all peers, enters LAN match mode, and deploys Blue and Red players at opposite ends of the arena.
- **Still incomplete:** match timer/score limit, match-end and victory screen, polished live scoreboard, respawn protection, authoritative movement and ammo/reload, and obstacle line-of-sight are not implemented.
- Source-level update only. Godot parsing/runtime, LAN multi-device connectivity, Android export, and phone testing remain pending.


## v3.0 — LAN team match completion pass
- Added a live team scoreboard with per-player eliminations, health, team totals, and a match countdown.
- Added a five-minute match timer and a 15-point team score limit. The host ends the match and broadcasts the winner or a draw.
- Added delayed respawns after elimination and a short spawn-protection window.
- Added host-side movement bounds/speed checks and host-side per-weapon ammunition, reserve-ammo, fire cooldown, and reload timing.
- Added obstacle line-of-sight checks to the host-side hit validation and retained friendly-fire prevention.
- Added a match result screen with team totals and a return-to-menu action.
- LAN rooms still use the same Wi-Fi network or hotspot, UDP port 24560, and manually entered host IP. Supported room sizes remain 2/4/6/8 players.
- **Validation boundary:** these are source-code implementations only. Godot parsing/runtime, real multi-device LAN play, Android export/APK generation, and phone testing have not been completed. Movement is client-predicted with host-side bounds/speed validation; this is not a certified anti-cheat system.


## v3.1 — LAN match-end RPC safety fix
- Removed a redundant authority-only match-state RPC call from the match-finished callback. The callback runs locally on every peer, so only the host is allowed to publish authoritative state; match completion is already carried by the reliable `finish_match` RPC.
- The previous v3.0 LAN feature set remains source-level only; real multi-device gameplay, Android export, and device testing are still required.
