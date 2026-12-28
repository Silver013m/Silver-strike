# BLACKOUT: LAST SIGNAL — Asset provenance

This file records third-party assets bundled by the Android build. Each asset is subject to its own published license; keep this record with the project.

## Tactical character

- Asset: Special Forces Soldier (static GLB)
- Source: https://mint.gg/free-3d-models/special-forces-soldier
- License: CC0 1.0 Universal
- Published facts: 19,148 triangles, 1.8 MB GLB, 3 embedded textures, 0.802 × 1.91 × 0.429 m.
- Integration: bundled in the Android build at `assets/characters/special-forces-soldier.glb`; the existing soldier controller keeps its movement and hit logic while the imported model supplies the visible tactical character.
- Note: the static GLB has no skeleton or animation clips. Locomotion is currently represented by lightweight root motion; proper skeletal locomotion and weapon-hand poses remain a later art/animation task.

## Sky and lighting

- Asset: Overcast Soil (Pure Sky), 1K HDR
- Source: https://polyhaven.com/a/overcast_soil_puresky
- License: CC0
- Integration: bundled at `assets/environment/overcast_soil_puresky_1k.hdr` and used as the panorama sky. The procedural sky remains as a fallback if the HDR fails to load.

## Weapons

See [WEAPON_ASSETS.md](WEAPON_ASSETS.md) for the three CC0 weapon models and their import notes.

## Build integrity

The Android and Godot validation workflows download the assets before Godot imports the project. The workflows check the GLB and HDR file signatures and sizes so a failed or HTML error response is not silently packaged as a model or sky texture.
