# The Man Pig: asset pipeline

Everything the game loads for the Man Pig is rebuilt from the project owner's source rig
(`rigged_actorcore.glb`, gltfpack output Godot cannot read) by the scripts here. Run Python with
`python3 -I -B` (no `__pycache__`); Blender is the `bpy` module (5.3).

| step | command | writes |
|---|---|---|
| 1. mesh, LODs, texture | `python3 -I -B tools/manpig/build_manpig.py --src <dir with rigged_actorcore.glb>` | `assets/enemies/manpig/manpig.glb`, `manpig_albedo.png` |
| 2. clips (Blender) | `python3 -I -B tools/manpig/anim/build_anim_a.py <decoded.glb> <dir>` then `build_anim_b.py <decoded.glb> <dir>` (same dir; B samples A's charge_run for the bite's first frame) | `<dir>/manpig_anim_a.glb`, `manpig_anim_b.glb` |
| 2c. new clips (Blender) | `python3 -I -B tools/manpig/anim/build_anim_c.py <decoded.glb> <dir>` (stun_stagger, death v4) | `<dir>/manpig_anim_c.glb`, `check_c.json` (events, contacts, root motion) |
| 2d. audit | `python3 -I -B tools/manpig/anim/check_clips.py <decoded.glb> <dir>/manpig_anim_a.glb <dir>/manpig_anim_b.glb <dir>/manpig_anim_c.glb [--mesh=assets/enemies/manpig/manpig.glb]` | report (stdout, `--out=r.json`) |
| 3. animation library | `godot --headless --path . -s res://tools/manpig/build_anims.gd -- <dir>` (reads A, B and C; B no longer exports its old death, `REPLACES` stays as a guard) | `assets/enemies/manpig/manpig_anims.res` |
| 4. sounds | `python3 -B audio/manpig_el.py`, `python3 -B audio/ps2.py manpig`, `python3 -B audio/credits_md.py` | `audio/manpig/*.wav`, `audio/credits/manpig_el.json` |

`<decoded.glb>` is `meshopt_decode.py`'s output (`python3 -I -B tools/manpig/meshopt_decode.py in.glb out.glb`;
step 1 runs it itself and leaves it in its `--work` folder). Step 2 reproduces the clip GLBs bit for bit.

- `meshopt_decode.py`: pure-numpy decoder for EXT_meshopt_compression (vertex codec v0, index codec v1,
  EXPONENTIAL filter) and KHR_mesh_quantization: 15,768 vertices, 19,344 triangles, 78-joint skin.
- `build_manpig.py`: welds the UV islands, decimates three skinned meshes on the one armature
  (`manpig_lod0` 8,000 tris, `manpig_far` 2,200 tris with the claws and toes protected so it keeps LOD0's
  extent, `manpig_shadow` 700 tris without the hair), and dirties the albedo for the slaughterhouse at
  1024x1024: grime from per-vertex ambient occlusion, filth on the feet, shins, knees and knuckles, blood
  round the mouth and tusks running down the throat, on the hands and forearms, splashes on the body. Every
  mask is computed on the 3D surface and rasterised into the atlas (no seams); alpha is the wet mask
  `shaders/manpig.gdshader` turns into sheen.
- `anim/`: the clip builders (procedural, frame by frame on the rig, contact-locked) and their shared rig
  module `mp_common.py` (canonical poses STALK / FOURS / REAR, IK, and the yaw fix: the bind mesh is turned
  ~30 deg to his right, so every built frame is turned back by `YAW` about the armature origin, the travelling
  clips keeping their stride on the travel line through `mpa_lib.trav2()`). 21 clips (walk_back is retired with the rage back-off: its
  class stays in build_anim_a.py, unbuilt; B's old death likewise); the motion design is "a man
  who became a hog": knuckle-walking crutch-stalk, boar gallop, palm slaps, a human scream breaking into a
  squeal, a man's death and a hog's death kicks.
- `anim/build_anim_c.py`: `stun_stagger` (60 f, STALK->STALK: hit, four heavy backward steps arms windmilling, palm slapped
  to the floor at 42, head shake, square-up step; authored in place, the game moves him back by `ROOT["stun_stagger"]`
  in `check_c.json`, 0.43 u = 0.86 m by frame 41) and `death` v4 (165 f: rears, topples onto his left side, impact 24,
  stuck-hog thrash 28-104, twitches to 140, still). True-frame channels (no 30 deg yaw skew), body-relative limbs and a
  bone-segment floor guard; checked with `check_clips.py`.
- `anim/check_clips.py`: the clip audit, `python3 -I -B tools/manpig/anim/check_clips.py <decoded.glb> <clips.glb>...
  [--clips=a,b] [--out=r.json]`. Plays every clip on the real skin weights and reports, in cm in game: self-intersection
  (BVH triangle overlap, grouped by body-region pair, depth by a flood fill + nearest-face + ray-parity inside test; bind-
  pose overlaps, same hand/foot and joint folds within 0.09 u in the bind pose are ignored; issue at 1 cm, 3 cm for
  parent/child folds), knee/elbow hyperextension, joint twist against the bind relation (candy-wrapper), planted-contact
  slide with the game's root motion (`ROOT`; designed slides such as the skid in `DESIGNED`), floor penetration and
  one-frame angular pops; also the three canonical poses and the additive overlays on STALK and FOURS. The "head" region
  includes the mane, which is skinned to Head and drapes over the right shoulder. Root motion of other builders' clips is read
  from any `check_*.json` next to a clip GLB (`root_motion_u`; `--root=<json>` adds one). `--mesh=<manpig.glb>` audits the GAME
  mesh (`manpig_lod0`, decimated, with the curtain weights) instead of the decoded source; debug env: `SI_DUMP=clip:ra~rb:frame`
  (the intersecting triangles' bind-pose centroids; `HAIR_MASK=<npy>` adds the hair share), `SLIDE_DUMP=clip:part` (per-frame
  contact slide), `MANE=0` (the source weights without the curtain hand-over).
- `anim/mane.py`: the hair curtain. The lank strands hanging from the right side of his head in front of his right shoulder were
  skinned rigidly to Head, so every forward move of the right arm went through them. Below the scalp (z 0.80 -> 0.70) and right of
  x 0.17 up to half of their Head weight goes to R_Upperarm 45 %, R_Clavicle 35 %, Spine02 20 % (Head stays dominant, so every
  audit still counts them as head). `build_manpig.py` applies it to the game mesh (583 welded vertices) and `check_clips.py` to the
  source mesh it audits (1251), after its regions and ignore sets are taken from the source weights.
- Clip pass 2 (2026-12-13, the `FIX (clip pass 2)` comments): charge_run redesigned (2-frame contacts at 9.75 m/s, true-frame homes:
  hind feet 0.37 m behind and hands 0.26 m ahead, a transverse order hind L 0 / hind R 2 / fore L 5 / fore R 7, softer swing tangents
  so the swing no longer overshoots under the chest, elbows turned out, the spine rolled 3-5 deg to bring the high right shoulder
  down, the body vaulting over each strut), the windup's launch blend fixed (a missing elbow pole lerped from (0,0,0): 100-120 deg
  upper-arm pops), the overlays only on the neck and head, the hands that sat under the head after the yaw fix re-placed in the true
  frame (swipe_b's rake stops at his midline, swipe_a's cock wide of the ear and its slap right of centre, the bite's grab either side
  of the snout, the rage slam out to his right), lift-offs and landings made vertical and flat (no claw scuffs), finger closes and
  wrist locks eased over several frames, straight-arm elbow flips fixed by closer targets or explicit poles, the stun and skid
  crouches opened up, death v4's top arm and leg sag from 122 and its under limbs stay put after the thrash. Audit: 241 issues -> 9
  (all joint-twist flags: lifted ankles 55-74 deg in charge_run/walk/skid/bite, the planted hip in the turns 77-79 deg); the
  verifier's independent LOD0 test 104 region pairs of 1 cm or more -> 12 (worst 12.2 -> 3.7 cm).
  Audit pass (2026-12-13): FOURS rh and STALK lh/rh moved so that after the yaw fix the right hand is no longer under the
  head and the left forearm no longer lies on the left leg; the foot-roll pivot is the claw tips on the floor (it was 4 cm
  under it); swings are placed by the claw tips and the knee pole stays above a lifted ankle; walk, turns, idle_sniff,
  stun, skid, charge_windup, the swipes and the rage were re-placed around the head and legs (see the `AUDIT` comments).
  The issue count over all clips went from 422 to 225 (death excluded from the work; it is rebuilt in build_anim_c.py).
- `build_anims.gd`: reads the three GLBs (`FILES`; a clip in two files is an error unless the later file is listed in
  `REPLACES`) with `GLTFDocument` (the scene importer thins keys lossily), drops BoneRoot
  and rest-pose tracks, gives every played clip the same track set (the AnimationPlayer does not reset a bone
  a clip leaves out), sets loops, stores the events (`scripts/manpig_const.gd` EV) as markers and meta.

Integration (2026-12-13): the library has 21 clips (stun_stagger added, death v4 from C, walk_back retired with the rage
back-off). The brain moves the body back along `MC.STAGGER_ROOT` (the
`root_motion_u.stun_stagger` table of `check_c.json`, x2 for metres) during STAGGER; death v4's floor impact (frame
24) is where `audio/manpig_el.py` mixes its body thud (`BODY_AT`), with lighter thumps on the four kicks.

The game side is `scripts/manpig_model.gd` (body, clips, blends, overlays, LOD, sounds) and
`scripts/manpig_const.gd` (the clip/event/blend/sound interface).
