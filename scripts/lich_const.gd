extends RefCounted
## The Lich's numbers: the contract between scripts/lich.gd, lich_plan.gd,
## lich_model.gd, lich_sfx.gd, lich_rise_fx.gd and the "# --- lesser" blocks in
## enemy.gd. Owned by the Lich BRAIN; everyone else reads it (preload it as
## `const LC = preload("res://scripts/lich_const.gd")`). Change a number here,
## never a copy of it somewhere else.

# ---- when it comes
const FIRST_WAVE := 7                 # waves 7, 11, 15, 19, ... (never an even, Shade wave)
const EVERY := 4
const ARRIVE_AT := 0.75               # it arrives when the wave's still-to-spawn falls to 75 % of its start
const MAX_ALIVE_LICH_WAVE := 24       # regular zombies alive at once on a Lich wave (room for its 30)

# ---- health and damage taken
const BASE_HP := 1200.0               # x the wave's hp_scale (1 + (wave - 1) * 0.16) (FIXER: kept; ROBE / STILL / STANDOFF took wave-7 solo non-stop AK time from ~110 s to ~43 s)
const HP_PER_PLAYER := 0.5            # x (1 + 0.5 * (players - 1))
const SKULL_MULT := 2.0
const CHEST_MULT := 1.0
const ARM_MULT := 0.6
const ROBE_MULT := 0.6                # the tattered skirt below the waist: mostly cloth (FIXER: 0.35 -> 0.6: 4 of 5 hits land there)
const STILL_MULT := 1.75              # while it summons or laughs its aura is down (FIXER: 1.25 -> 1.75: the laugh is the moment to strike)
const BURST_WINDOW := 1.5             # damage past BURST_FRAC of max hp inside any 1.5 s window
const BURST_FRAC := 0.15              #   counts at BURST_OVER_MULT (source "debug" is exempt)
const BURST_OVER_MULT := 0.25
const KILL_POINTS := 1000             # to the killer
const TEAM_POINTS := 250              # to every other player in the game
const HURT_FLINCH_CD := 0.15

# ---- timings (seconds)
const ENTER_LEN := 2.0                # materialising in its pillar of green fire (untouchable)
const FIRST_SUMMON := 3.0             # after the entrance ends
const SUMMON_PERIOD := 10.0           # start to start
const SUMMON_LEN := 2.0               # perfectly still for all of it
const SUMMON_MIN := 3
const SUMMON_MAX := 5
const LESSER_CAP := 30                # alive lessers raised by this Lich
const PUMP_START := [0.20, 0.65, 1.10, 1.55]   # "raise the roof": each up-stroke starts here
const PUMP_UP := 0.18                 # up-stroke length; the down-stroke takes the rest of the 0.45 s
const PUMP_PEAKS := [0.38, 0.83, 1.28, 1.73]   # = PUMP_START + PUMP_UP: the chant's accents fall here
const RISE_FIRST := 0.83              # the lessers break the ground at linspace(RISE_FIRST, RISE_LAST, n)
const RISE_LAST := 1.73
const PRECRACK_AT := 0.30             # the cracks at every rise spot start glowing here
const LAUGH_LEN := [1.05, 1.35, 1.65, 1.95]    # lich_laugh_0..3: the laugh lasts exactly its file
const LAUGH_CD := 6.0                 # from the end of one laugh to the earliest next
const LAUGH_NOT_BEFORE_SUMMON := 2.5  # no laugh starts when a summon is due this soon
const BRAKE_MAX := 0.3                # it comes to a stop (not counted in the still time)
const DEATH_LEN := 3.0
const BONES_FALL_AT := 0.8            # in the death: the magic lets go and the bones drop
const COLLAPSE_DELAY := Vector2(0.3, 1.0)      # each lesser drops this long after the Lich dies

# ---- dodging
const AIM_DWELL := 0.25               # aimed at (within the aim cone) this long: may dodge
const AIM_CONE_M := 0.6               # aim ray passes within max(this, dist * tan(2.5 deg)) of its chest
const DODGE_P_AIM := 0.55
const DODGE_P_SHOT := 0.7             # a shot passing within SHOT_NEAR m, or a hit
const SHOT_NEAR := 2.0
const DODGE_DIST := Vector2(2.2, 3.2)
const DODGE_TIME := 0.35
const DODGE_CD := 1.1
const DODGE_BURST := 3                # this many dodges inside DODGE_WINDOW, then a DODGE_REST
const DODGE_WINDOW := 4.0
const DODGE_REST := 2.0
const WEAVE_AMP := 1.4                # the constant side-to-side shift while it hovers (INTEGRATOR: 0.8 -> 1.1; FIXER: 1.4, T6 on compound)
const WEAVE_PERIOD := Vector2(2.6, 3.4)

# ---- flight
const CRUISE := 3.0                   # m/s
const SPRINT := 4.5                   # repositioning more than 15 m
const ACCEL := 5.0
const CLIMB := 1.6                    # vertical m/s
const HEIGHT := 2.0                   # hem tips (the node's origin) to hood top, standing straight
const CHEST_Y := 1.3                  # chest above the origin (= Enemy.chest_height() at s 1.0)
const STOOP_DROP := 0.25              # how much lower its top is when fully stooped
const ROOF_MARGIN := 0.35             # gap kept under any ceiling (visual or solid)
const FLOOR_MIN := 0.2                # lowest hem height
const MIN_PLAYER_DIST := 6.0          # never closer (horizontal) to any player
const STANDOFF := [9.0, 16.0]         # from its focus player, open ground (FIXER: was 10-20: at a median 16-17 m it was a green smudge)
const STANDOFF_TIGHT := [7.0, 12.0]   # under a roof lower than 6 m (FIXER: was 7-14)
const BANDS := {                      # hem height above the floor [min, max] where the sky is open
	"compound": [3.0, 5.5], "forest": [3.0, 5.0], "foundry": [1.8, 3.0], "mine": [0.8, 3.6],
	"slaughterhouse": [1.4, 3.0]}   # --- slaughter
const VISUAL_ROOF := {                # height above the floor of things it must not pass through that don't collide
	"mine_tunnel": 2.35,              #   timber caps (2.6, cracked ones sag to ~2.4)
	"mine_chamber": 5.9,
	"foundry_works": 3.5,             #   pipes and cables under the 4.2 m ceiling
	"foundry_hall": 5.0,               #   steam mains from 5.4 m, the crane hook block
	# --- slaughter: the slaughterhouse (keys from its map's lich_roof_key(p); every floor at y 0)
	"slaughter_hall": 4.6,             #   the pens' dish lamps and their cables from 4.9 m
	"slaughter_kill": 5.5,             #   the kill floor's dish lamps hang to 5.8 m
	"slaughter_rail": 3.1,             #   within 1.2 m of a meat rail: rails at 3.4-4.8, trolleys and hooks under them
	"slaughter_pit": 6.5,              #   the hoist beam across the pit at 7.0 m
	"slaughter_scald": 4.4}            #   the scald room's lamps at 4.8 m
	# --- /slaughter

# ---- coordination
const REPLAN := 1.0                   # roles and goals refreshed this often
const PRED_T := [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
const ROAM_PICK := Vector2(2.5, 4.0)  # a new hover spot this often (or sooner)
const SNAP_BUDGET := 2                # (PERF) planner navmesh closest-point lookups a physics frame (~0.3 ms each on a big map)
const SNAP_CACHE_M := 1.0             # (PERF) a lesser's goal is re-snapped only when its point moved this far

const FIRE_MULT := 0.5               # THE BRAZIER's fire on the Lich (it already burns)

# ---- lesser zombies
const LESSER_HP := 0.30               # x a walker's max hp at the same wave
const LESSER_SPEED := 1.05            # x a walker's speed at the same wave
const LESSER_DAMAGE := 13.0           # walker 22
const LESSER_STRUCT := 15.0           # walker 30
const LESSER_RISE_RATE := 1.0         # `rising` per second (regular zombies 0.7)
const LESSER_STAGGER := 1.5           # x stagger and knockdown chances
const LESSER_KILL := 20               # kill points (walkers 50), + LESSER_HEAD for a headshot kill
const LESSER_HEAD := 20
const LESSER_LATE_AFTER := 180.0      # (FIXER) lessers raised this long after the Lich arrived pay
const LESSER_LATE_KILL := 5           #   only this a kill and nothing a hit: no farming a Lich kept alive
const LESSER_NEAR := 7.0              # within this of its target it forgets its role and just attacks

# ---- look
const GREEN := Color(0.35, 1.0, 0.35)          # the fire, its light, the lessers' eyes
const GREEN_CORE := Color(0.78, 1.0, 0.5)
const GREEN_DARK := Color(0.02, 0.25, 0.06)
