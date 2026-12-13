# The Man Pig: asset pipeline

Everything the game loads for the Man Pig is rebuilt from the project owner's source rig
(`rigged_actorcore.glb`, gltfpack output Godot cannot read) by the scripts here. Run Python with
`python3 -I -B` (no `__pycache__`); Blender is the `bpy` module (5.3).

| step | command | writes |
|---|---|---|
| 1. mesh, LODs, texture | `python3 -I -B tools/manpig/build_manpig.py --src <dir with rigged_actorcore.glb>` | `assets/enemies/manpig/manpig.glb`, `manpig_albedo.png` |
| 2. clips (Blender) | `python3 -I -B tools/manpig/anim/build_anim_a.py <decoded.glb> <dir>` then `build_anim_b.py <decoded.glb> <dir>` (same dir; B samples A's charge_run for the bite's first frame) | `<dir>/manpig_anim_a.glb`, `manpig_anim_b.glb` |
| 2c. new clips (Blender) | `python3 -I -B tools/manpig/anim/build_anim_c.py <decoded.glb> <dir>` (stun_stagger, death v4; its death replaces B's) | `<dir>/manpig_anim_c.glb`, `check_c.json` (events, contacts, root motion) |
| 3. animation library | `godot --headless --path . -s res://tools/manpig/build_anims.gd -- <dir>` | `assets/enemies/manpig/manpig_anims.res` |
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
  clips keeping their stride on the travel line through `mpa_lib.trav2()`). 21 clips; the motion design is "a man
  who became a hog": knuckle-walking crutch-stalk, boar gallop, palm slaps, a human scream breaking into a
  squeal, a man's death and a hog's death kicks.
- `anim/build_anim_c.py`: `stun_stagger` (60 f, STALK->STALK: hit, four heavy backward steps arms windmilling, palm slapped
  to the floor at 42, head shake, square-up step; authored in place, the game moves him back by `ROOT["stun_stagger"]`
  in `check_c.json`, 0.43 u = 0.86 m by frame 41) and `death` v4 (165 f: rears, topples onto his left side, impact 24,
  stuck-hog thrash 28-104, twitches to 140, still). True-frame channels (no 30 deg yaw skew), body-relative limbs and a
  bone-segment floor guard; checked with `check_clips.py`.
- `build_anims.gd`: reads the GLBs with `GLTFDocument` (the scene importer thins keys lossily), drops BoneRoot
  and rest-pose tracks, gives every played clip the same track set (the AnimationPlayer does not reset a bone
  a clip leaves out), sets loops, stores the events (`scripts/manpig_const.gd` EV) as markers and meta.

The game side is `scripts/manpig_model.gd` (body, clips, blends, overlays, LOD, sounds) and
`scripts/manpig_const.gd` (the clip/event/blend/sound interface).
