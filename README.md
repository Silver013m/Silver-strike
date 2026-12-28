# BLACKOUT: LAST SIGNAL

An offline, landscape Android first-person tactical shooter built with Godot 4.3.

## Mission
A communications blackout has isolated a fortified industrial district. Deploy alone, clear hostile waves, recover supplies, and defeat the command unit to restore the signal.

## Gameplay systems
- First-person movement, touch joystick and swipe-look controls.
- Hold-to-fire, aiming, reload, weapon switching and rifle, SMG and shotgun.
- Enemy waves with standard, flanker, ranged and boss roles.
- Player health, ammo, pickups, score and hit feedback.
- Survival mode and a six-stage campaign.
- Tactical cover, explosive barrels and industrial arena set pieces.
- Pause/restart, persistent best score and local progress.
- Offline solo play is the primary contest mode.
- Android landscape export for ARMv7 and ARM64.

## Android build
GitHub Actions workflow: `.github/workflows/android-apk.yml`.
The contest branch is configured to run Godot validation and package an Android APK after each push.

Expected artifact: `BLACKOUT-LAST-SIGNAL-Android-APK`.

## Controls
On Android, use the left virtual joystick to move, drag the right side to look, and use the on-screen controls to aim, fire, reload, sprint, crouch, jump and switch weapons.

## Validation
A successful CI build verifies project import/export and APK packaging. It does not replace installation and playtesting on a physical Android phone. Touch layout, frame rate, sound and gameplay balance still require target-device checks.

## Assets and licenses
Third-party assets retain their original licenses. Review included asset/license files before redistribution.
