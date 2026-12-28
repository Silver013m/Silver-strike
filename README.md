# SILVER STRIKE — Android FPS Prototype

This is the first playable prototype scaffold for Godot 4.3+.

## Current prototype
- First-person 3D camera and basic weapon model
- Industrial arena built from primitive geometry
- Touch movement area, swipe-to-look, fire and reload controls
- Enemies that approach and damage the player
- Wave progression, health, ammo and score
- Restart after game over

## Open
1. Install Godot 4.3 or newer.
2. Import this folder using `project.godot`.
3. Press F6/F5 to run the prototype on desktop.

## Android export
1. Install Android Studio / Android SDK and the matching Godot export templates.
2. In Godot, configure Editor Settings → Export → Android (SDK paths).
3. Project → Export → Add Android preset.
4. Set package name to `com.silver.strike`.
5. Export a debug APK and install it on an Android device.

## Important
This is a prototype, not a finished commercial-quality game. The environment and weapon are temporary primitive models. Test on a real phone, then replace placeholder art with optimized PBR assets, animation, sound, improved enemy navigation, and performance settings.

## Version 0.2 — mobile controls pass
- Landscape orientation configured.
- Touch joystick positioning and local-coordinate handling corrected.
- Right-side swipe look area retained.
- Hold-to-fire behavior added.
- HUD sizing and contrast improved for phone screens.

The project still needs an actual Godot editor run and Android device testing before it can be called verified.

## Version 0.3 — combat feedback
- Added a centered aiming reticle.
- Added a brief hit marker when a shot connects with an enemy.
- Kept the feedback lightweight for mobile rendering.

## Validation status
The scripts and project structure were reviewed, but this environment does not have the Godot editor/runtime installed. The project has not been executed, exported to APK, or device-tested. Import and run it in Godot before treating this build as verified.

## Version 0.4 — enemy and wave improvements
- Added a tactical vest, shoulder pads and utility pouches to enemy models.
- Enemies now use smoother acceleration and subtle lateral weaving while approaching.
- Enemy speed and health increase gradually with each wave, with caps to avoid runaway scaling.
- Enemies briefly flash when hit to improve combat feedback.

## Validation status
The source changes and ZIP packaging were checked. Godot is not available in this environment, so this version has not been run in the engine, exported as an APK, or tested on a phone.

## Version 0.5 — weapon and arena polish
- Added a short muzzle flash and point-light flash when firing.
- Added extra weapon silhouette details and a subtle firing kick.
- Added industrial hazard lane markings, support beams and visible ceiling light strips.
- Kept the arena geometry procedural so no external assets are required.

## Validation status
The edited GDScript files and ZIP archive were created. Godot is not installed in this environment, so no engine parse/run, APK export, or physical-device test has been completed.

## Version 0.6 — damage feedback and combat HUD
- Added a brief red screen flash whenever the player takes damage.
- Added a compact health bar with green / amber / red warning states.
- Low health now changes the HUD health text to a warning color.
- Added a wave-incoming message at the start of each wave.

## Validation status
- ZIP contents and source edits were checked. Godot is not installed in this environment, so engine parsing, gameplay execution, APK export, and phone testing remain pending.

## Version 0.7 update
- Added generated, original rifle firing and mechanical reload sound effects.
- Added procedural first-person weapon recoil recovery and subtle walking bob/sway.
- Audio is local/offline and does not require network access.
- Godot editor/runtime validation and Android APK build are still required before release.

## Version 0.8 update
Enemy characters now use lightweight procedural movement animation (no external animation assets required). Hits trigger an impact sound and temporary flash, while defeated enemies play a short expanding energy effect before being removed. These effects are designed to remain lightweight for Android devices.

## v0.9 – Tactical arena pass
- Added six low, collision-enabled tactical barricades with amber identification strips.
- Added four solid industrial drums around the arena perimeter.
- Cover props are generated procedurally in `game.gd`; no external assets required.
- The arena now has additional tactical movement lanes and physical obstacles.

## v1.1 – Tactical enemy roles and boss waves
- Every third regular enemy is a faster flanker that strafes more aggressively.
- Every fifth wave introduces a heavy boss with increased health, size, and contact damage.
- Boss waves are announced in the HUD; normal wave progression is retained.

### v1.2 combat update
Bosses now telegraph a heavy area attack with a ground warning before impact. Move away from the boss to avoid the shockwave. Standard enemies use short close-range lunges, while flankers circle more aggressively.

## v1.3 — Explosive barrels
Four red industrial barrels around the arena can now be shot. Their blast damages nearby enemies and can also hurt the player, so use distance and cover. A detonation awards a small score bonus. This feature is implemented in `scripts/explosive_barrel.gd` and connected to the player raycast hit system.

Validation note: this source package has not been executed in Godot or tested on Android in this environment.

## v1.4 — Integrated gameplay and mobile polish bundle
- Added health and ammunition pickups with simple rotating world-space visuals; drops occur periodically after enemy eliminations.
- Added Survival and five-wave Mission modes, with a campaign-complete state after wave five.
- Added persistent best-score storage using Godot's `user://` configuration file.
- Added pause/resume and in-game mode toggle controls.
- HUD now reports game mode, remaining enemies and best score.
- Existing boss, flanker, weapon, cover and explosive-barrel systems remain integrated.
- Android landscape orientation and GL Compatibility remain enabled.

### Validation status
The ZIP archive was integrity-checked and source files were inspected. Godot is not installed in this environment, so GDScript engine parsing, gameplay execution, Android export and physical-device performance testing remain unverified. Treat this as a consolidated development build, not a release-certified APK.

## v1.6 — Responsive HUD
The HUD now recalculates its layout from the current viewport size. This improves scaling and positioning across landscape phone screens. The project still requires in-engine testing on multiple aspect ratios; the resize behavior has not been verified in Godot in this environment.

## v1.7 AI update
Enemy movement now includes local separation steering and role-based preferred engagement spacing. These changes are source-level improvements and still need in-engine gameplay validation.

## Current GitHub mirror note
The source files are being transferred from the v1.7 archive. Audio assets are not yet mirrored in this repository. This repository is source code only, not a prebuilt APK.

## v2.2 — Campaign environment pass
- Each of the six campaign stages now applies its own procedural arena setpiece and lighting palette.
- Mission props are built from lightweight primitive geometry, keeping the prototype self-contained and offline.
- Godot editor/runtime validation and Android device testing are still required.


## v2.3 — Tactical flanker behavior
- Flanker enemies now choose a side based on their spawn position and approach from an angled route instead of following the same direct line as standard enemies.
- Standard enemies retain a more direct pressure approach; bosses retain their separate heavy-attack behavior.
- This is lightweight steering behavior, not full navigation/pathfinding or cover-taking AI.
- Godot runtime and Android device validation are still pending.


## v2.5 — LAN team multiplayer foundation
- Added a Godot ENet LAN session manager for local Wi-Fi / hotspot rooms.
- Added all requested match capacities: 2, 4, 6, and 8 total players (1v1, 2v2, 3v3, 4v4).
- Added host/join session methods, balanced automatic team assignment, manual team selection requests, roster synchronization, and disconnect handling.
- The manager is attached to the game scene and is ready for the lobby and gameplay replication layer.
- **Important:** this is the networking/session foundation only. The in-game lobby UI, remote player avatars, authoritative combat replication, and complete end-to-end multiplayer match are not implemented yet.
- No Godot editor/runtime is available in this environment; script parsing, LAN connectivity, Android permissions, gameplay synchronization, and device testing remain pending.


## v2.6 — LAN team lobby UI
- Added a Local Team Match entry to the main menu.
- Added LAN lobby controls for creating a room, entering the host IP, selecting 2/4/6/8 total-player capacities, and choosing Blue or Red team.
- Added a live roster/team count display and connection status messages.
- LAN uses the same local Wi-Fi network or a phone hotspot and UDP port 24560. Players currently enter the host's local IP manually; automatic room discovery is not included.
- At v2.6 the Start Match action was intentionally disabled; see v2.9 below for the first host-validated launch flow.
- This UI and networking code have not been parsed or run in Godot and have not been tested on Android devices.


## v2.7 — LAN remote player movement preview
- Added a lightweight remote-player avatar with Blue/Red team coloring.
- Added periodic player position and yaw updates over the existing ENet session.
- The host relays connected clients' position updates to the room; disconnected players are removed from the remote-avatar view.
- Position values are bounded to the arena area before the host relays them.
- **Scope:** this is an early movement-visualization layer only. It does not yet provide authoritative movement validation, player-versus-player shooting/damage, match scoring, respawns, or match completion. At that stage, the Start Match control remained disabled; this was superseded by v2.9.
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


## v3.2 — First-person weapon model loading
- Added three bundled low-poly offline weapon models under `assets/weapons/`: three native Godot scenes for Rifle, SMG and Shotgun.
- Player weapon switching now loads the matching model directly from `res://assets/weapons/`; runtime HTTP downloads and cache setup were removed.
- Models use a compact gunmetal / steel / brass palette and are included in the repository, so weapon assets no longer require internet access.
- A primitive fallback remains if a model cannot be imported.
- Model scale, orientation, hand placement, Godot runtime import, Android export, and actual offline gameplay still need in-engine/device testing.

## v3.1 — LAN match-end RPC safety fix
- Removed a redundant authority-only match-state RPC call from the match-finished callback. The callback runs locally on every peer, so only the host is allowed to publish authoritative state; match completion is already carried by the reliable `finish_match` RPC.
- The previous v3.0 LAN feature set remains source-level only; real multi-device gameplay, Android export, and device testing are still required.


## First-person character arms
- Added the **WRAD ARMS** low-poly, rigged first-person arms model by wriks.
- Source: https://github.com/wwwriks/wrad-arms
- License: CC0 1.0 (license text is included at `assets/characters/WRAD_ARMS_LICENSE.txt`).
- The GLB is bundled as base64 text at `assets/characters/arms.glb.base64` and decoded locally at runtime; no network connection is required.
- The model is attached to the first-person weapon rig. Its exact hand-to-weapon alignment, pose, and scale still require an in-engine visual check.


## Visual combat and character pass
- Replaced remote LAN player capsules with an articulated low-poly tactical soldier, including helmet, face shield, plate carrier, pouches, rear backpack, boots, team markings and a carried rifle silhouette.
- Remote player transforms are interpolated and the soldier rig animates its stride and weapon sway.
- Improved first-person weapon handling with per-weapon recoil, camera kick, reload pose, ejected brass, bullet impact sparks and distance-based damage falloff.
- Added tactical gear to enemies, hit reactions and a fall-down death animation.
- Expanded the industrial arena with perimeter service pipes, overhead steel trusses, floor joints, hazard markings, storage crates, ventilation grilles, warning lights, debris and subtle atmospheric fog.
- Visual proportions, imported armature pose, muzzle alignment, and all combat animations still need in-engine visual verification on the target Android device.

- Added an optional third-person rear camera view; use the on-screen **VIEW 1P / VIEW 3P** control (or press **V** on desktop) to switch views. A SpringArm camera helps keep the third-person camera from clipping through nearby geometry.


## v4.0 — Combat, movement and LAN action pass
- Added mobile/keyboard crouch and jump controls, capsule resizing, lower camera stance, slower crouch movement and faster sprint movement (Shift on desktop).
- Added lightweight procedural offline footstep audio with different cadence/volume for crouch, walk and sprint.
- Added short-lived emissive bullet tracers alongside impact sparks.
- LAN now relays player action events for firing, reloading, crouching and jumping so remote tactical avatars respond to those actions.
- Remote soldier rigs now include crouch and jump pose reactions.
- **Validation boundary:** source updates only. Confirm Godot parsing, mobile input overlap, camera/collision fit, generated audio playback, tracer rendering, LAN action replication and Android performance in-engine before release.

- Enemy steering now performs short forward/side ray checks and chooses a clear lateral route around nearby obstacles instead of pressing directly into walls or crates. This is lightweight local avoidance, not full tactical cover/pathfinding.
- GitHub Actions now includes a headless gameplay smoke run after editor parsing; it catches startup/runtime script errors but does not replace real Android or LAN device tests.

- Added a dedicated mobile sprint toggle; sprint changes movement speed and footstep cadence, and is automatically cancelled when aiming or crouching.

- Replaced a malformed rifle GLB with a native, fully local Godot scene built from separate receiver, handguard, barrel, stock, magazine, grip and sight meshes. No network or binary import is required for the rifle model.

- Replaced all malformed binary weapon imports with native `.tscn` scenes. The three weapons are built from local low-poly meshes and material resources, eliminating external GLB import dependency.

- Headless smoke validation filters a known dummy-renderer `mesh_get_surface_count` warning while still failing on GDScript errors, parse failures and missing resources. Real visual validation still requires a rendered desktop/Android run.


## v3.2 — Android graphics foundation
- Added a dedicated graphics-quality controller with Low, Medium, High, and Ultra profiles, selectable from the main menu.
- Profiles tune 3D render scale, shadow availability, atmospheric fog, ambient lighting, and frame-rate caps.
- Adaptive quality samples frame rate and steps down after sustained low performance; it steps back up only after a longer stable period to avoid rapid profile oscillation.
- The selected profile and adaptive-quality preference are saved locally in `user://graphics_settings.cfg`; the main menu includes an Adaptive ON/OFF toggle.
- The controller is initialized after the world environment and key directional light are created; existing gameplay, touch controls, campaign flow, and LAN systems are not modified.
- This is a graphics/performance foundation, not a claim of completed AAA art replacement. Realistic soldier, environment, and weapon asset integration remains a separate content pass. GL Compatibility also limits some advanced rendering features, so the current profiles prioritize Android compatibility.
- Godot import, runtime validation, APK export, and physical-device FPS/thermal testing must pass before this change is considered verified.


## v3.2 — Lightweight battlefield dressing
- Added perimeter sandbag positions, broken concrete slabs, exposed reinforcement rods, deterministic rubble scatter, and subtle ground-wear patches.
- Kept the center combat approach clear and used procedural meshes/materials so no external downloads or extra asset licenses are required.
- Decorative geometry is intentionally lightweight; this is a visual-detail pass, not a replacement with scanned photogrammetry or high-end PBR environment assets.
- Godot import/runtime validation and Android device testing are still required.
