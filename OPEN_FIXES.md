# Open fixes (saved for later)

Not done yet. These are kept here until the owner asks for them.

## Hands: what is left after round 2 (2026-11-29)

After round 2:
- **Without upgrades** (UPG 0,0): all 12 guns pass. No on-screen clip is deeper than 1.5 mm, and no hand faces the wrong way.
- **With the top grip and stock upgrades** (UPG 3,3): 9 of 12 pass. The three below still fail, each for a single frame.

### Root cause shared by the three
- The idle breathing sway in `scripts/weapon_rig.gd` (`_breath_t`, near line 859) moves the gun about ±2 mm and ±6 mrad.
- The sway is still running when a reload starts, so each reload begins at a different phase. A contact can therefore show up in one reload and not the next, in play as well.
- Suggested fix: ease the sway out over the first part of a reload and back in afterwards. Then add the extra clearance listed below for each gun.

### 1. Revolver, with the grip and stock upgrades: partial reload, 69–72 %, on screen
- The right ring fingertip touches the stock rod, 2.5 mm (probe frame f544).
- The left index fingertip goes into the cylinder, 2.0 mm (probe frame f540).
- Fix: add 2–3 mm of margin to the stocked re-grip shift table in `scripts/reloads/revolver.gd`, or pin the right ring finger's curl at 69–72 %.

### 2. Sawbow: empty reload, 6 %, on screen
- The left index fingertip goes into the bow, 2.6 mm (probe frame f455), as the support hand leaves the foregrip.
- Fix: open the left index finger before the hand leaves the foregrip, in the S_OFF_L..0.05 window of `scripts/reloads/sawbow.gd`.

### 3. Pistol, with the stock upgrade: off screen
- The left watch sinks into the stock pad (`stock_mount`), 6.9 mm at 57 % of the empty reload and 6.7 mm at 76 % of the partial.
- It is never visible in first person, but it could be fixed with a small wrist offset during those windows.

### Test tool
- The hand probe does not reset `_breath_t` between guns, so a gun's result depends on which gun the probe ran before it.
- Reset it for each gun, or sweep several breathing phases, so results can be compared from gun to gun.

### Reload movements the reviewers flagged (not clipping, lower priority)
- Revolver: the right hand comes back to the grip from above, and the speed loader is half hidden.
- Finest: the trip to the belt is quick.
- Rifle and AK: the empty-reload rack goes over the top of the gun.
- AK with the vertical foregrip: the hand pops for one frame when it lets go of the foregrip.
- Sawbow: S_OFF_R is 0.08.

### Done means
Run the hand probe at UPG 0,0 and 3,3 for all 12 guns, over several breathing phases:
- no on-screen clip deeper than 1.5 mm;
- no orientation fault;
- the solo and co-op game runs stay clean.

Keep `FLAME_GHOST_DB` at 0.34, keep `_wait_grids`, and don't touch `audio/laser*`.

## Player model: left over after the skin smoothing (2026-11-29)
- **Clothing fit:** small slivers of body skin show through the jacket at the left/right upper arm and the collar, in three-quarter back views (about 70 px at 640x360). Fix in `tools/zbuild/mh_build.py`: push the jacket and collar out a little, or hide those body faces under the clothes.
- **Downed pose:** the third-person curled fist shows hard dark gaps between the fingers and faceted knuckles, visible only very close up. This is shading, not fuzz. Fix: Taubin-smooth only the hand vertices of the body mesh (like `smooth_hand()`) and check clothing clearance, or loosen the downed fist curl.

## Slaughterhouse map: open after the first build (2026-11-29)
- **Frame time:** the kill floor and the main corridor (spine) were the heaviest views, about 1.3x the foundry's frame time (217 ms vs about 165 ms under the software renderer). Since the parametric pig carcasses (levels of detail, visibility ranges, 2026-11-29) every room is lighter: in one session, foundry 151 ms; kill floor door 167 ms (was 249 in the same harness before the pigs; 132k primitives, was 178k), kill floor middle 146 ms (226; 127k, was 194k), corridor west 121 ms (187), corridor east 121 ms (165), pens 131 ms (228), pit walkway 156 ms (300), freezer 99 ms (134). After the pig fixes (2026-11-30: pit pile with three levels in 4 x 4 cells), in one session: foundry 134 ms; kill floor door 156 ms (132k), kill floor middle 144 ms, corridor west 114 ms, corridor east 121 ms (188k, was 203k), pens 128 ms, pit walkway 154 ms (243k primitives, was 230k; 184 draws, was 166), pit middle 134 ms (125k, was 197k), freezer 97 ms (66k; 82 draws, was 79). The kill floor door view is still the heaviest, about 1.15x the foundry. Ideas if it matters: merge the steel kit on the kill floor, shorter visibility ranges on the rail carcasses.
- **Lich:** on the kill floor it can dip into the end of a meat rail (5 of 344 samples).
- **Freezer echo:** its decay is about 0.7 s, the shortest Godot's built-in reverb gives; it is only much quieter than the small rooms. A truly dead freezer would need a different effect (e.g. a short delay/filter chain instead of reverb).
- **The mine probably has the same 3D-sound bug** the slaughterhouse had: its reverb zones send positional sounds only to the reverb, losing the direct sound. Fix: `audio_bus_override = true`, `audio_bus_name = "Cave"` on each zone in `scripts/maps/mine.gd` `_reverb_zones()`, then re-measure.

## Man Pig: open after the animation redo (2026-12-13)
- **Fight length:** the rage gate (health can't pass the next 10% mark while a rage is owed or playing, and he can't die before the 10% rage) makes a solo fight about 75-100 s. Kept as built; shorten it only if the owner asks (e.g. release the gate at the scream's end instead of after the rage charge's bite/skid/stun).
- **Co-op events are not lag-compensated:** a guest plays each host event when it arrives (no shared clock to seek by the lag), so on a slow link a guest sees the windup, bite or scream up to one round trip late. Damage is unaffected (host only).
- **Readability in the darkest rooms:** in the freezer (no light) he can't be seen past the flashlight's reach, so there the windup is a sound cue only; on the lit kill floor and in the pens he reads at 10-20 m. A self-lit skin was tried (an emissive lift and a rim on the pale skin) and made no visible difference at any natural strength under the PS2 post, so it was taken out; a real fix would be light in those rooms (or a stronger flashlight).
- **A charge with no clear line at all** (you inside a pen, him outside): a rage backs off up to 4.5 s looking for a clear line, then charges anyway and is usually stunned on the fence. A smarter rage could walk round to an opening first.
- **Animation notes from the animators:** the hands are small at 10-20 m in a dark room; charge_run reads rounded (heavy arch, tucked arms) with only ~2 airborne frames per stride; the STALK right hand hangs rather than touching the floor; the bite takes are up to 1.1 dB under their level target; the far LOD's fingertips are about 4 cm short (only drawn past 30 m).

## Other optional extras offered earlier (not requested yet)
- Re-shoot the Lich video closer, and fix the "Next wave in 9999" HUD text in it.
- Shade death, pain and psychic-hit sounds.
- Let the Shade's eye flash sound play louder up close.
- A screen-shake on/off setting.
- In co-op, the client doesn't hear the Shade's stare hiss.
- Fix flamer_rumble's wandering partials.
