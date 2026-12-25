# Free weapon model assets

The first-person weapon visuals use three free CC0 GLB models:

- Assault rifle: https://3dassets.dev/assets/assault-rifle-arctic-station-fps-kit (direct GLB: https://cdn.3dassets.dev/assets/28502/v1/model.glb)
- Submachine gun: https://3dassets.dev/assets/tactical-shooter-hill-town-full-smg-627e8565 (direct GLB: https://cdn.3dassets.dev/assets/27545/v1/model.glb)
- Semi-automatic shotgun: https://3dassets.dev/assets/tactical-shooter-hill-town-semi-auto-shotgun-eed4a083 (direct GLB: https://cdn.3dassets.dev/assets/27548/v1/model.glb)

All three listings state CC0 1.0, allowing modification and use without attribution. Godot downloads each model on first use and caches it under `user://weapon_models`; after the initial download, the cached model can be used offline. An internet connection is therefore required once per weapon on a fresh installation. If a download fails, a simple placeholder remains so the game can still run.

The weapon models are oriented and scaled at runtime in `scripts/player.gd`. Their exact first-person alignment still requires an in-engine visual check on the target device.
