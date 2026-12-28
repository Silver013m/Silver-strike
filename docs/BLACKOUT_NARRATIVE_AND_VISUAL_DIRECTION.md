# BLACKOUT: LAST SIGNAL — Narrative & Visual Direction

Status: production direction for the contest branch. This document is a design specification; it does not claim that the cinematic scenes or final art assets are already implemented.

## Creative target

A grounded, contemporary military thriller. No superheroes, sci-fi weapons, glowing interfaces, or exaggerated battlefield spectacle. The player should feel vulnerable, under-equipped, and responsible for every decision. The visual reference is a believable industrial port district after a night-long communications failure.

## Setting

- **Place:** Veyra, a fictional northern European industrial port city.
- **Time:** Present day, late autumn, from dusk into the early hours before dawn.
- **Weather:** Cold rain has recently stopped. Low cloud, wet asphalt, drifting ground mist, intermittent wind, practical sodium streetlights and emergency lighting.
- **Incident:** A coordinated attack has disabled the port's power distribution and emergency communications. A private security force called **Aegis Meridian** has sealed the freight district and is preventing the evacuation corridor from reopening.
- **Ground rule:** The environment tells the story. Damage, abandoned workstations, emergency notices, blocked roads, cargo manifests, and radio traffic should explain what happened without long exposition.

## Player and central cast

- **Staff Sergeant Alex Mercer — callsign ROOK:** A disciplined reconnaissance NCO separated from his unit during the first response. He is capable, but tired, injured, and short on ammunition. He is not invincible.
- **Corporal Lena Ortiz — callsign SWITCH:** A communications specialist heard over a damaged radio channel. She guides Rook through the district while trying to restore the emergency relay. Her signal is intermittent; she is a character with agency, not a mission-marker voice.
- **Major Adrian Kess — Aegis Meridian field commander:** A professional commander protecting the operation's evidence and escape route. His motives emerge through intercepted radio traffic and environmental clues rather than villain monologues.
- **The missing unit:** Rook's team. Their fate is uncovered gradually through field recordings, personal effects, and the final relay archive.

## Story spine

Rook enters the sealed port to restore the emergency relay and reopen a safe evacuation corridor. At first, the operation appears to be a straightforward recovery mission. Evidence found across the district reveals that Aegis Meridian is concealing an unauthorized shipment and has deliberately cut the emergency network to hide its movement. The deeper Rook advances, the more he discovers that his missing unit was ordered to document the shipment—not destroy it. The final choice is to transmit the evidence and restore the public emergency channel, exposing the operation but revealing Rook's location to the remaining hostile force.

The story is about duty, trust under pressure, and the cost of telling the truth. Keep the writing restrained and human.

## Six-mission campaign

1. **SIGNAL LOST — Outer Perimeter**
   - Rook reaches the port after losing contact with his unit.
   - Establish the district geography, rain-soaked streets, distant alarms, and the first signs of an organized perimeter.
   - Story beat: a broken radio transmission from SWITCH confirms that the emergency relay is still physically intact.

2. **FREIGHT YARD — Paper Trail**
   - Push through container lanes and an abandoned loading yard.
   - Discover shipping records and a damaged body camera showing that the security force arrived before the public blackout alert.
   - Story beat: the incident is not an ordinary power failure.

3. **IRON WALL — The Convoy**
   - Intercept an armored logistics convoy before it leaves the port.
   - Gameplay should emphasize cover, flanking routes, and disabling the convoy's communications—not a cartoonish tank boss.
   - Story beat: recover the missing unit's encrypted field recorder.

4. **NIGHTFALL — Residential Edge**
   - Cross the boundary between the industrial port and a dark residential district.
   - Show evacuated streets, emergency responders' traces, apartment windows, and signs that civilians were moved away from the danger zone.
   - Story beat: SWITCH reveals that the evacuation channel was deliberately jammed.

5. **BLACK SITE — Control Building**
   - Enter the port's private operations building and recover the relay access key.
   - Environmental storytelling reveals the unauthorized shipment and the commander's attempt to erase the record.
   - Story beat: Rook learns his unit was compromised after refusing to falsify its report.

6. **LAST SIGNAL — Relay Station**
   - Reach the exposed relay station before the remaining security force can destroy it.
   - Final encounter with Major Kess should be tense and tactical, with readable enemy behavior and meaningful cover—not a bullet sponge.
   - Ending: Rook transmits the evidence and restores the emergency channel. SWITCH confirms that evacuation teams can now coordinate. The fate of Rook's missing team is answered through the recovered recording.

## Visual realism rules

### Environment
- Replace placeholder box-building silhouettes with authored modular architecture: believable façades, varied rooflines, service doors, loading bays, drainpipes, fire escapes, roof equipment, signage, and interior glimpses.
- Use real scale and consistent dimensions. Doors, stairs, railings, vehicles, containers, and props must share a believable human scale.
- Build readable streets with curbs, gutters, manholes, patched asphalt, road paint, puddles, tire marks, debris clusters, and drainage.
- Give every combat space a clear tactical purpose: sightlines, hard cover, concealment, flanking paths, and safe navigation.
- Avoid repeating the same façade or prop pattern. Use controlled variation, not random clutter.

### Materials and lighting
- Use physically based materials with roughness and normal detail. Wet surfaces should have localized reflections, not a uniform mirror sheen.
- Keep a restrained palette: cold concrete, weathered steel, dirty brick, faded industrial paint, and limited warm practical lights.
- Use a cloudy dusk/night sky, motivated light sources, soft atmospheric depth, contact shadows, and restrained bloom.
- Fog must reveal depth without hiding navigation or enemies. Avoid excessive contrast, neon colors, and over-saturated effects.
- Optimize materials, texture sizes, LODs, occlusion, and shadow distance for Android; visual quality must not destroy frame rate.

### Characters, weapons, and animation
- Prioritize a consistent high-quality first-person rig: visible arms, gloves, weapon, reloads, recoil, weapon sway, sprint transitions, and impact response.
- Use correctly scaled, licensed 3D weapon assets with coherent materials and functional animation rigs. Do not present primitive placeholder geometry as finished weapons.
- Enemies need distinct silhouettes, equipment, movement, cover use, flanking, suppression reactions, and readable hit reactions.
- No gore spectacle. Sell impact through animation, sound, dust, debris, and restrained effects.

### Audio and narrative delivery
- Layer distant port ambience, wind, electrical hum, rain drip, metal movement, alarms, footsteps, weapon handling, and radio static.
- Use short radio exchanges and environmental evidence. Avoid constant exposition.
- Important story information must be recoverable through subtitles and mission records; never rely on audio alone.

## Production order

1. Lock the story, setting, cast, and six-mission progression.
2. Build one representative vertical-slice street block to final visual quality before expanding the map.
3. Replace placeholder architecture and weapon/character assets with licensed, optimized 3D assets.
4. Establish the lighting, weather, materials, and audio identity.
5. Integrate story beats into playable missions, radio dialogue, environmental clues, and mission transitions.
6. Profile and test on target Android hardware; reduce complexity only where measurements require it.

## Acceptance gate

Do not call the game final because the project imports or an APK exports. The vertical slice must be visually coherent, navigable, performant on Android, and playable from mission start to mission end. The campaign is complete only when all six missions have distinct spaces, objectives, story beats, and tested transitions.