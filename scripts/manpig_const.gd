extends RefCounted
## THE MAN PIG's shared constants. The animation interface below (clip events, loops, blends, the additive
## bones, the sounds) belongs to the model (scripts/manpig_model.gd) and the clip set (tools/manpig/anim/,
## built into assets/enemies/manpig/manpig_anims.res by tools/manpig/build_anims.gd, which also stores each
## clip's events as Animation markers). The brain (scripts/manpig.gd) reads the event times from EV and
## resolves its damage on the host at those times; it never waits on animation signals.

# ------------------------------------------------------------ animation interface (MODEL)
const FPS := 30.0
const SCALE := 2.0            # the asset is 1.0 u tall in its crouched bind pose; the game draws it x2.0
# clip -> {event: frame}. The brain uses the gameplay events (hit*, snap, scream, slam, launch); the model
# fires every event as anim_event(clip, name) for sounds, dust and camera shake.
const EV := {
	"idle":          {"breath_in": 2, "breath_in2": 50, "sniff": 62},
	"idle_sniff":    {"root": 10, "sniff1": 22, "sniff2": 25, "sniff3": 28, "snort": 38, "grunt": 40},
	"idle_stare":    {"tilt": 14, "grunt": 30},
	"walk":          {"foot_l": 0, "hand_r": 4, "foot_r": 16, "hand_l": 20},
	"walk_back":     {"hands": 0, "feet": 6},
	"turn_left":     {"hand_in": 8, "foot_out": 12, "foot_in": 18, "hand_out": 22},
	"turn_right":    {"hand_in": 8, "foot_out": 12, "foot_in": 18, "hand_out": 22},
	"charge_windup": {"slap": 11, "snort1": 12, "scrape1": 14, "scrape2": 20, "snort2": 21, "launch": 30},
	"charge_run":    {"hind_l": 0, "hind_r": 2, "fore_r": 5, "fore_l": 7},
	"skid":          {"plant": 2, "scrape_end": 18, "snort": 20},
	"stun":          {"impact": 0, "land": 8, "shake": 44, "snort": 50, "recover": 52},
	"swipe_a":       {"cock": 0, "whoosh": 13, "hit": 17, "slap": 21},
	"swipe_b":       {"spread": 0, "whoosh1": 13, "hit1": 16, "whoosh2": 21, "hit2": 24},
	"bite":          {"lunge": 4, "snap": 7, "shake1": 9, "shake2": 13, "shake3": 17, "release": 20},
	"rage_scream":   {"pant1": 4, "pant2": 10, "scream": 26, "peak": 40, "squeal": 52, "slam": 80, "snort": 92},
	"death":         {"hit": 0, "choke": 14, "knees": 56, "palm": 66, "body": 98, "kick1": 104, "kick2": 110, "kick3": 118, "last_breath": 126},
	"spawn_emerge":  {"sniff1": 14, "sniff2": 17, "sniff3": 20, "tilt": 30, "grunt": 50, "fists": 56},
}
# clip -> frames (length = frames / FPS); the additive overlays are not played by the AnimationPlayer
const FRAMES := {"idle": 96, "idle_sniff": 72, "idle_stare": 60, "walk": 32, "walk_back": 16, "turn_left": 24,
	"turn_right": 24, "charge_windup": 30, "charge_run": 12, "skid": 30, "stun": 60, "swipe_a": 36, "swipe_b": 48,
	"bite": 36, "rage_scream": 100, "death": 135, "spawn_emerge": 75,
	"add_hit_front": 12, "add_hit_back": 12, "add_twitch_snort": 10, "add_twitch_hackles": 14}
const LOOPS := ["idle", "walk", "walk_back", "charge_run"]
const ADDITIVE := ["add_hit_front", "add_hit_back", "add_twitch_snort", "add_twitch_hackles"]
const ADD_BONES := ["Hip", "Waist", "Spine01", "Spine02", "NeckTwist01", "NeckTwist02", "Head",
	"L_Clavicle", "R_Clavicle", "L_Upperarm", "R_Upperarm"]
const WALK_REF := 1.4         # m/s the walk clip was authored at
const BACK_REF := 3.2         # walk_back, m/s backward
const RUN_REF := 9.75         # charge_run
const TURN_RATE := 112.5      # deg/s during turn_left/right (90 deg per 0.8 s)
const WINDUP_FOURS_FROM := 8  # frame: charge_windup's entry from rage_scream / walk_back (both end on FOURS)
# brain states -> clips (manpig_model.play() takes either)
const STATE_CLIP := {"SPAWN": "spawn_emerge", "IDLE": "idle", "HUNT": "walk", "WALK": "walk", "TURN_L": "turn_left",
	"TURN_R": "turn_right", "SWIPE_A": "swipe_a", "SWIPE_B": "swipe_b", "CHARGE_WINDUP": "charge_windup",
	"CHARGE_RUN": "charge_run", "BITE": "bite", "SKID": "skid", "STUN": "stun", "RAGE_SCREAM": "rage_scream",
	"BACKOFF": "walk_back", "DEAD": "death"}
# cross-fade times (s), motion bible 3.3: [from group, to clip] (first match wins; "*" = any)
const STALK_CLIPS := ["idle", "idle_sniff", "idle_stare", "walk", "turn_left", "turn_right", "swipe_a", "swipe_b",
	"bite", "skid", "stun", "spawn_emerge"]
const BLEND := [
	["charge_windup", "charge_run", 0.0],
	["charge_run", "bite", 0.067], ["charge_run", "skid", 0.10], ["charge_run", "stun", 0.033],
	["*", "death", 0.12],
	["*", "rage_scream", 0.20],
	["rage_scream", "walk_back", 0.15],
	["rage_scream", "charge_windup", 0.10], ["walk_back", "charge_windup", 0.10],
	["*", "charge_windup", 0.20],
	["turn_left", "*", 0.15], ["turn_right", "*", 0.15], ["*", "turn_left", 0.15], ["*", "turn_right", 0.15],
	["*", "swipe_a", 0.10], ["*", "swipe_b", 0.10],
	["*", "*", 0.25],
]
# while a clip is in these frames the body is reared upright: a blend out of it takes at least REAR_BLEND,
# eased, or the body snaps down
const REARED := {"rage_scream": [14, 76], "idle_stare": [6, 46], "swipe_a": [4, 16], "death": [0, 40]}
const REAR_BLEND := 0.35
# the far mesh is drawn past this distance (m); the animation runs every frame within ANIM_NEAR, every 2nd
# frame out to ANIM_MID, and at ANIM_FAR_HZ beyond it or off screen
const LOD_FAR := 30.0
const ANIM_NEAR := 18.0
const ANIM_MID := 30.0
const ANIM_FAR_HZ := 10.0
const FLASH := 0.3            # the hit flash: 30 % toward FLASH_COL
const FLASH_COL := Color(1.0, 0.86, 0.8)
const FLASH_TIME := 0.07

# ------------------------------------------------------------ sounds (audio/manpig_el.py -> audio/manpig/)
# Sfx names "manpig_<slot>_<i>"; COUNT is the number of variants per slot. Played by manpig_model.gd on the
# clip events (EV) on the "Cave" bus (Sfx.fx_bus(): the room reverb on the slaughterhouse).
const SND_COUNT := {"rage_scream": 2, "grunt": 4, "charge": 2, "bite": 3, "pain": 4, "death": 2, "swipe": 3}

# ------------------------------------------------------------ the brain (BEHAVIOUR: scripts/manpig.gd)
const MAP := "slaughterhouse"  # the only map it comes to
const FIRST_WAVE := 7          # from round 7 (the request: "after round 6"), one a wave (waves.gd manpig_quota)
const ARRIVE_AT := 0.85        # it arrives when to_spawn falls to 85 % of the wave
const ARRIVE_ROOM := "pens"    # it comes up in the pens (its spawn points there, out of sight first)
const MAX_ALIVE_WAVE := 24     # the wave's crowd cap while it is in
# health: BASE_HP x (1 + HP_WAVE (wave - 1)) x (1 + HP_PER_PLAYER (players - 1)): 5096 solo at wave 7
const BASE_HP := 2600.0
const HP_WAVE := 0.16
const HP_PER_PLAYER := 0.6
const HEAD_MULT := 1.5         # the head (a sphere on the Head bone)
const FIRE_MULT := 1.0         # the Brazier's fire, through take_hit
# damage: every swipe, bite and trample is DAMAGE_MULT x a walker's (enemy.gd: 22) = 66
const DAMAGE_MULT := 3.0
const STRUCT_DAMAGE := 150.0   # a swipe or a charge into a fortification
const KILL_POINTS := 1000
const TEAM_POINTS := 250
const HIT_POINTS := 10
# body
const CAP_RADIUS := 0.5
const CAP_HEIGHT := 1.9
const HEAD_R := 0.34
const CHEST_Y := 1.15
const GRAVITY := 16.0
# hunting
const HUNT_SPEED := 1.85       # m/s (walk clip x1.32)
const WALK_TURN := 100.0       # deg/s steering while walking
const TURN_IN_PLACE := 50.0    # deg: a bigger error (and slow) turns on the spot (turn_left/right)
const REPATH := 0.5
const IDLE_VAR := Vector2(4.0, 9.0)   # an idle variant every 4-9 s
# swipes
const SWIPE_RANGE := 2.7
const SWIPE_ARC := 40.0        # +-deg in front
const SWIPE_B_RANGE := 2.6
const SWIPE_B1 := Vector2(-10.0, 70.0)   # rake 1: deg, positive = his right
const SWIPE_B2 := Vector2(-70.0, 10.0)   # rake 2
const SWIPE_A_P := 0.6
const SWIPE_CD := 1.4
const SWIPE_TRACK_UNTIL := 12  # frame: it turns with the target until then
# charge
const CHARGE_MIN := 7.0        # an ordinary charge: target 7-18 m off, a clear straight run
const CHARGE_MAX := 18.0
const CHARGE_FIRST := 5.0      # s of hunting before its first ordinary charge
const CHARGE_CD := Vector2(9.0, 14.0)
const CHARGE_SPEED := 9.75     # m/s on all fours
const RUN_ACCEL := 30.0        # m/s^2 from the launch
const RUN_TURN := 55.0         # deg/s: the steering limit on the run
const RUN_TURN_CONE := 75.0    # it steers only while the target is within this of its line
const RUN_MAX := 3.2           # s on the run, then it skids
const BITE_DIST := 1.8         # snout to target
const BITE_ARC := 35.0
const BITE_REACH := 2.4        # body to target at the snap (frame 7): the lunge
const WALL_STUN := 1.0         # a wall this close ahead at more than STUN_SPEED: stun
const STUN_SPEED := 5.0
const TRAMPLE_R := 1.2         # a player this close to its line on the run (not the target) is trampled
const SKID_DECEL_FRAMES := 24
const STUN_KNOCK := 0.5        # m knocked back over frames 0-6
# rage: one rage (scream, then a charge) for every 10 % of max health lost (90 % .. 10 %): RAGE_MARKS
const RAGE_STEP := 0.1
const RAGE_MARKS := 9
const BACKOFF_IF := 7.5        # after the scream: closer than this, it backs off first
const BACKOFF_SPEED := 3.2
const BACKOFF_MAX := 2.6
const BACKOFF_CLEAR_MAX := 4.5 # s: with no clear line at its target it keeps backing off (sideways if need be) up to this
# the bite's leap (the clip has all four limbs off the floor over frames 0-7): the brain carries the body forward
const BITE_LUNGE := 0.35       # m at most, ease-out over BITE_LUNGE_FRAMES
const BITE_LUNGE_FRAMES := 7
const BITE_SNOUT := 1.48       # m: the snout ahead of the body at the snap (bite frame 7, before the leap)
const BITE_STOP := 0.3         # m: the leap stops the snout this far short of the target's centre
const SWEEP_H := 1.3           # the body capsule swept along a charge line (bottom 0.1 m off the floor)
# stuck
const STUCK_T := 4.0           # no progress this long (and not held up by a crowd near a visible player)
const RELOCATE_T := 10.0       # stuck this long: it goes back to the pens out of sight
