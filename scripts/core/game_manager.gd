extends Node
## Autoload "Game": the state of the night. Survives scene reloads, so the loop lives here.

enum Stage { INTRO, CHORES, DOORBELL, SANTA, BLACKOUT, SEARCH, ENDING }

@warning_ignore("unused_signal")
signal stage_changed(stage: Stage)
@warning_ignore("unused_signal")
signal task_completed(task_id: String)
@warning_ignore("unused_signal")
signal clock_changed(minutes: int)
@warning_ignore("unused_signal")
signal noise_made(position: Vector3, radius: float)
@warning_ignore("unused_signal")
signal caught
@warning_ignore("unused_signal")
signal chase_requested(seconds: float)
@warning_ignore("unused_signal")
signal chase_changed(on: bool)
@warning_ignore("unused_signal")
signal globe_found
@warning_ignore("unused_signal")
signal lure_made(position: Vector3)  # a loud distraction

const START_MINUTES: int = 23 * 60 + 15  # 11:15 PM
const END_MINUTES: int = 24 * 60         # midnight
const MAX_MISTLETOE: int = 3

var stage: Stage = Stage.INTRO
var clock_minutes: int = START_MINUTES
var clock_running: bool = false
var done_tasks: Array[String] = []
var santa_answer: String = "silent"      # "yes", "no" or "silent"
var has_mistletoe: bool = false          # true once the snow globe is held
var globe_hint: String = ""
var secret_ending: bool = false

# Kept between loops, cleared only by new_run().
var loop: int = 0
var past_answers: Array[String] = []
var sprig_burned: bool = false
var last_hide: String = ""    # where the child hid last night: he looks there first
var lies_last_night: int = 0  # he remembers

# Tonight only.
var tonight_hide: String = ""
var lies_tonight: int = 0
var threw_bauble: bool = false
var opened_trap: bool = false


func _unhandled_key_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_F1 and key.keycode <= KEY_F7:
		var index: int = key.keycode - KEY_F1
		set_stage(index as Stage)


func set_stage(new_stage: Stage) -> void:
	stage = new_stage
	clock_running = stage in [Stage.CHORES, Stage.DOORBELL, Stage.SANTA, Stage.SEARCH]
	print("Stage: %s | loop %d | %s" % [Stage.keys()[stage], loop, clock_text()])
	stage_changed.emit(stage)


func advance_clock(minutes: int) -> void:
	if not clock_running:
		return
	# Holds at 8:59 until the ending strikes nine.
	var limit: int = END_MINUTES if stage == Stage.ENDING else END_MINUTES - 1
	var new_time: int = mini(clock_minutes + minutes, limit)
	if new_time != clock_minutes:
		clock_minutes = new_time
		clock_changed.emit(clock_minutes)


func strike_nine() -> void:
	clock_minutes = END_MINUTES
	clock_changed.emit(clock_minutes)


func clock_text() -> String:
	var hour: int = floori(clock_minutes / 60.0) % 12
	if hour == 0:
		hour = 12
	return "%d:%02d" % [hour, clock_minutes % 60]


## One sprig fewer each loop, never less than one.
func required_mistletoe() -> int:
	return maxi(MAX_MISTLETOE - loop, 1)


const TASKS: Array[String] = ["back_door", "porch", "dishes", "laundry", "table", "trash"]


## Takes one of the ids in TASKS.
func complete_task(task_id: String) -> void:
	if task_id in done_tasks:
		return
	done_tasks.append(task_id)
	task_completed.emit(task_id)
	if stage == Stage.CHORES and all_tasks_done():
		set_stage(Stage.DOORBELL)


## The order the child thinks of the chores. It ends by the front door.
const CHORE_ORDER: Array[String] = ["dishes", "table", "trash", "laundry", "back_door", "porch"]


func next_chore() -> String:
	for id: String in CHORE_ORDER:
		if not id in done_tasks:
			return id
	return ""


func all_tasks_done() -> bool:
	return TASKS.all(func(id: String) -> bool: return id in done_tasks)


## Story beats jump the clock to a set time.
func set_clock(minutes: int) -> void:
	clock_minutes = minutes
	clock_changed.emit(clock_minutes)


func take_globe() -> void:
	if has_mistletoe:
		return
	has_mistletoe = true
	globe_found.emit()


func make_noise(position: Vector3, radius: float) -> void:
	noise_made.emit(position, radius)


## Third night or later, honest (home alone) every night, and no sprig ever used up.
func earned_secret() -> bool:
	return loop >= 2 and santa_answer == "yes" and not sprig_burned \
		and past_answers.all(func(answer: String) -> bool: return answer == "yes")


## Call when Santa catches the child.
func player_caught() -> void:
	loop += 1
	past_answers.append(santa_answer)
	if tonight_hide != "":
		last_hide = tonight_hide
	lies_last_night = lies_tonight
	caught.emit()


## "Try again" button: same run, one more night.
func try_again() -> void:
	_reset_night()
	get_tree().paused = false
	get_tree().reload_current_scene()


## Menu start and pause Restart: forget every loop. The caller changes the scene.
func new_run() -> void:
	loop = 0
	past_answers.clear()
	sprig_burned = false
	last_hide = ""
	lies_last_night = 0
	_reset_night()
	get_tree().paused = false


func _reset_night() -> void:
	stage = Stage.INTRO
	clock_minutes = START_MINUTES
	clock_running = false
	done_tasks.clear()
	santa_answer = "silent"
	has_mistletoe = false
	globe_hint = ""
	secret_ending = false
	tonight_hide = ""
	lies_tonight = 0
	threw_bauble = false
	opened_trap = false
