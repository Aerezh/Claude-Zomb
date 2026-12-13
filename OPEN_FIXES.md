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
- **The mine's 3D-sound bug: fixed (2026-12-13, with the mine redo).** Its reverb zones now set `audio_bus_override = true`, `audio_bus_name = "Cave"` like the slaughterhouse's, so positional sounds in a zone keep their direct sound. Checked in code and by the zone log (`GP_AMB=1`: big/tunnel/end as you walk); not yet re-measured by ear in a recording.

## Man Pig: open after the animation redo (2026-12-13)
- **Fight length:** the rage gate (health can't pass the next 10% mark while a rage is owed or playing, and he can't die before the 10% rage) makes a solo fight about 75-100 s. Kept as built; shorten it only if the owner asks (e.g. release the gate at the scream's end instead of after the rage charge's bite/skid/stun).
- **Co-op events are not lag-compensated:** a guest plays each host event when it arrives (no shared clock to seek by the lag), so on a slow link a guest sees the windup, bite or scream up to one round trip late. Damage is unaffected (host only).
- **Readability in the darkest rooms:** in the freezer (no light) he can't be seen past the flashlight's reach, so there the windup is a sound cue only; on the lit kill floor and in the pens he reads at 10-20 m. A self-lit skin was tried (an emissive lift and a rim on the pale skin) and made no visible difference at any natural strength under the PS2 post, so it was taken out; a real fix would be light in those rooms (or a stronger flashlight).
- **A charge with no clear line at all** (you inside a pen, him outside): there is no back-off any more; the rage hunts toward you with its charge held back and launches when a clear line opens, or ends without a charge after 8 s (`MC.RAGE_PURSUE`). Close up the line is nearly always clear, so most rages against a player who stands his ground are short charges straight into the bite. A smarter rage could walk round to an opening on purpose.
- **Post-charge stagger (2026-12-13):** 3.5 s window from the end of each charge, 10% of max health in it (requested damage, every source and player), 12 s cooldown, the rage waits for the window. Tests (AK-12 bot, solo, 5096 HP): 4 staggers in a 115 s fight; 300 dps drain: staggers 1.65 s into the window, a second window inside the 12 s refused (`MANPIGSTUN refused`); 100 dps drain: never (330-357 per window). With an AK it may be on the easy side (a full magazine into his face does it); tune `VULN_T` / `STAGGER_FRAC` if it should be harder. A retreat due at the end of a bite closes the window (the flee is the relief then). The stagger is not offered while he circles at full speed in the last stand, only in the cut-in's bite/skid/stun and the hunting after it. Pass 2: the rage the stagger's damage owed (10% of health is always a rage mark too) now waits a random 2.5-6 s after the stagger (`MC.STAGGER_RAGE_HOLD`; tests: the scream came 4.7-6.5 s after the stagger ended, it was always 2.0 s after it began); with less than the clip's 0.86 m behind him the stagger starts later in the clip (`MC.STAGGER_MIN_START` at most, the squeal still plays), so he no longer shuffles on the spot against a wall (`MANPIGSTUN room=... start_frame=...`). Latest tests: 1 stagger in a 110 s solo AK fight (the other windows got 44-440 of the 510 needed), 3 in a 115 s two-player fight (836-880 of 815), the guest got all three.
- **Death v4 (build_anim_c.py):** the down-side (left) hand and foot scrabble along the floor in the thrash by design (`DESIGNED` in check_clips.py, frames 26-120); after it nothing slides (the under leg's twitch went to the top leg, the hip ground fix is smoothed), the L_Foot pop is gone and from 122 the top (right) arm and leg sag toward the floor, so the corpse no longer holds them up stiffly (final pose in game: R hand about 0.87 m, R toes about 0.48 m over the floor with the hip at 0.54 m; they were 1.09 / 0.87 m). The death take's own body fall (in the ElevenLabs take, 2.9-3.3 s in) sounds during the thrash as a last heave; the real impact thud is the synthesised layer at frame 24 (unchanged).
- **Retreats and stalking (2026-12-13, v3):** with a strong gun nearly every hit is gated, so a solo fight is now about 75-100 s of fighting plus three absences of about 25-75 s (tests: 184-252 s in all with a parked player). The user's 15-60 s is the stalk itself; the run away (at most 7 s, usually 3-4 s) and the run back (at most 10 s, usually 1-4 s) come on top.
- **Where he can hide:** in the two big open halls (the pens, the kill floor) with a player standing in the middle, there's little out of sight within 15-40 m by the route, so he stalks mostly in sight there (83% of the time in the pens test, 39% on the kill floor; 0-18% from the bay, the spine or the freezer). A peek (showing himself on purpose) only happens when a visible spot with a hidden one next to it is in range, so some long stalks have none. Hiding places are a 3 m grid built once per map; player builds aren't on it (he re-picks if one blocks him).
- **No turn-tail clip:** the retreat starts with a 0.5 s spin into the gallop (charge_run from the start, the bank leaning him through it) instead of the designed flee_wheel clip; the retreat scream is played by the brain, not a clip event.
- **Last stand:** the rage gate stays, so a last-enemy fight is still about 90 s solo (AK-12 bot). Option if it should be shorter: release the gate at the end of the scream in the last stand. With a strong gun a rage is owed most of the time, so most circles are rage circles (the first cut-in is the rage's bite).
- **The oinks aren't synced** in co-op (each player hears their own, by design); the hurt squeal is local too.
- **The sounds are measured, not yet judged by ear:** an in-game capture (`--write-movie`, slaughterhouse, real ambience) puts the charge squeals, hurt squeals and screams 7-24 dB over the room. The faint oinks (now unit size 10, 0 dB, out to 40 m) come 3.5-6.6 dB over the slaughterhouse's ambience at about 15 m, about as audible as his stalk grunts there, and fade into it past about 25 m. They could go up another 2-3 dB, but then at range they'd be as loud as his grunts.
- **Hurt squeal retake (2026-12-13):** the first four scared-squeal takes were breathy noise bursts with no pitch. They were replaced by a second run with a tonal prompt (takes e-h: pitched shrieks, f0 about 270-1800 Hz). The old takes are not shipped.
- **Circle radius:** after a blocked-probe shrink he can dip to about 5.3 m from the target for a moment (orbit samples 5.35-9.4 m, mean 7.7, in a 150 s AK-bot test); the target radius never goes under 5.5 m.
- **Clip audit after pass 2 (2026-12-13, `tools/manpig/anim/check_clips.py`, on the source mesh and with `--mesh=` on the game's LOD0):** no self-intersection of 1 cm or more, no hyperextension, slide, floor or pop issue in any clip or overlay (241 issues before, 9 now). The gallop was redesigned (2-frame contacts, hind feet 0.37 m behind and hands 0.26 m ahead of the hips, a transverse footfall order, elbows out, the body vaulting over each leg), the overlays only move the neck and head, the hands that the 30-deg yaw fix had put under the head were re-placed in the true frame (swipes, bite, rage slam), and the hair curtain in front of the right shoulder is now partly weighted to that shoulder and arm (`tools/manpig/anim/mane.py`, applied by build_manpig.py and by the audit). **Left:** 9 joint-twist flags only: the ankles of a lifted foot 55-74 deg against the shin (charge_run, walk R, skid L, bite; limit 50) and the hip of the planted inside leg in the turns (77-79 deg, limit 55) and charge_run R (65). A relaxed swing foot (following the shin) was tried and dug the claws into the floor, so it was taken out. **The verifier's independent test** (game LOD0, its own region/adjacency rules and depth measure) went from 104 region pairs of 1 cm or more (worst 12.2 cm) to 12 (worst 3.7 cm): bite R upper arm vs the hair 3.7 cm (shake), charge_run L upper arm vs head 3.3 / L shoulder vs R thigh 3.0 (1-2 frames), skid L calf vs L forearm 3.6, swipe_b R upper arm vs hair 3.6 (2 frames), spawn 3.0, walk R foot vs R hand 2.8 (2 frames), death 2.1 (1 frame), stun 2.0 (1 frame); its depth for the open hair cards is larger than check_clips' (which only counts a closed inside).
- **Animation notes from the animators:** the hands are small at 10-20 m in a dark room; charge_run reads rounded (heavy arch, tucked arms) with only ~2 airborne frames per stride; the STALK right hand hangs rather than touching the floor; the bite takes are up to 1.1 dB under their level target; the far LOD's fingertips are about 4 cm short (only drawn past 30 m).

## Other optional extras offered earlier (not requested yet)
- Re-shoot the Lich video closer, and fix the "Next wave in 9999" HUD text in it.
- Shade death, pain and psychic-hit sounds.
- Let the Shade's eye flash sound play louder up close.
- A screen-shake on/off setting.
- In co-op, the client doesn't hear the Shade's stare hiss.
- Fix flamer_rumble's wandering partials.

## Coal mine: open after the redo (2026-12-13)
- **First load is slower:** the Surface Nets skin and the rock caps take about 1.7 s to build, so the first load of the mine is about 7.3 s headless (the old maze: 6.0 s). After that they come from the cache in `user://` and the load is about 5.6 s. If it matters, ship the cache file with the game (it is deterministic) or speed up the field evaluation.
- **Spawn points:** 22 (ten faces and twelve bays), not the old 28; the layout is shorter (about 480 m of tunnel against 1380 m), so more bays would start to look like beads on a string. Add bays (`plan_spawns`) if the waves want more variety.
- **Timber posts are not in the navmesh bake** (they pinched it shut at one mouth). The dead walk between them on the centreline; one cutting a corner can brush a post and slide off it.
- **Other maps lose merged props too (not fixed there):** `map.gd` `optimise()` merges each material+cell group with one SurfaceTool; when a group mixes plain bevel boxes with indexed primitives (cylinders, tori, spheres), only the indexed parts' triangles survive and the boxes vanish. The mine now sets `flatten_mixed = true` (such groups are flattened first). Other maps still drop the box parts of these groups: compound 15 groups, foundry 16, slaughterhouse 7, forest 2 (`GP_PERF=1` prints `OPTIMISE ... N left as before`). Turning `flatten_mixed` on for them makes parts appear that have never been seen in game, so it wants a visual pass per map first.
- **Reverb zone edges (cosmetic):** the tunnel boxes overhang their run by 0.3 m and are as wide as the widest ring, so near junctions and dead ends about 3% of open points get the neighbouring zone's bus (55 tunnel->end, 29 tunnel->big of 2830; 5 points in wide junctions have no area). The listener's reverb uses `zone_at()` and is exact.

