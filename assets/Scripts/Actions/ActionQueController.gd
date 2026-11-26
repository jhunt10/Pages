class_name ActionQueController

signal que_ordering_changed
signal que_marked_as_dead(que_id:String)

# End round early if no more actions are qued (for testing)
static var SHORTCUT_QUE = true
const DEEP_LOGGING = false
const FRAMES_PER_ACTION = 24
const ACTION_TIME = 1.5 # Seconds
const SUB_ACTION_FRAME_TIME = ACTION_TIME / FRAMES_PER_ACTION

var scaled_sub_action_frame_time:float:
	get: return SUB_ACTION_FRAME_TIME / CombatRootControl.get_time_scale()

# Start of new Round
signal start_of_round()
signal start_of_round_with_state(game_state:GameStateData)
# Start of new Turn
signal start_of_turn()
signal start_of_turn_with_state(game_state:GameStateData)
# Start of new Frame
signal start_of_frame()
signal start_of_frame_with_state(game_state:GameStateData)
# End of current Frame
signal end_of_frame()
signal end_of_frame_with_state(game_state:GameStateData)
# End of current Turn
signal end_of_turn()
signal end_of_turn_with_state(game_state:GameStateData)
signal end_of_turn_post_actors()
# End of current Round (before ques and execution_data have been cleared) 
signal end_of_round()
signal end_of_round_with_state(game_state:GameStateData)
# When the round has ended and all data has been cleaned up
signal after_round()

# Emitted any time the que switches to excuting action
signal execution_active
# Emitted any time the que stops executing actions
signal execution_suspended
signal  execution_paused
signal  execution_resumed

enum ActionStates {
	Waiting, # Waiting for input
	Running, # Executing ques
	Paused, # Paused mid execution
}

var execution_state:ActionStates = ActionStates.Waiting
var is_executing:bool:
	get:
		return execution_state != ActionStates.Waiting
var sub_action_timer = 0
var sub_action_index = 0
var sub_sub_action_index = 0
var round_counter = 0
var que_index = 0
var action_index = 0
var max_que_size = 0

var _action_ques:Dictionary = {}
var _que_order:Array = []
var _cached_actor_speeds:Dictionary = {}
var _cached_que_ppr:Dictionary = {}
var subaction_script_cache:Dictionary = {}

# Ques that have been removed durring execution
# They will be deleted once the round finishes
var _dead_ques:Array = []
var _flagged_for_reorder:bool = false
var _flagged_for_repadding:bool = false

# Actors added mid Turn, and delayed until end of turn
var _to_add_actor_ques = []

func list_actors_by_order()->Array:
	var out_list = []
	for que_id in _que_order:
		var que:ActionQueHolder = _action_ques[que_id]
		out_list.append(que.actor)
	return out_list

func _start_round():
	if DEEP_LOGGING: print("QueController: Start Round")
	action_index = 0
	sub_action_index = 0
	sub_sub_action_index = 0
	que_index = 0
	sub_action_timer = 0
	
	var game_state = CombatRootControl.Instance.GameState
	
	var had_chance = false
	if _flagged_for_reorder:
		_order_ques_by_speed(true)
		had_chance = true
	if _flagged_for_repadding:
		_pad_ques(true)
		had_chance = true
	if had_chance:
		que_ordering_changed.emit()
	
	#for actor:BaseActor in game_state.list_actors():
		#if actor.use_ai:
			#actor.auto_build_que(0)
	
	execution_state = ActionStates.Running
	start_of_round.emit()
	start_of_round_with_state.emit(game_state)
	# Emit start of round for actors
	for que_id in _que_order:
		var que:ActionQueHolder = _action_ques[que_id]
		que.actor.round_starting.emit()
	execution_active.emit()

func _end_round():
	if DEEP_LOGGING: print("QueController: End Round")
	#label.text = "Waiting"
	round_counter += 1
	action_index = 0
	sub_action_index = 0
	que_index = 0
	sub_action_timer = 0
	execution_state = ActionStates.Waiting
	# Emit end of round for actors
	for que_id in _que_order:
		var que:ActionQueHolder = _action_ques[que_id]
		que.actor.round_ended.emit()
	end_of_round.emit()
	end_of_round_with_state.emit(CombatRootControl.Instance.GameState)
			
	execution_suspended.emit()
	_cleanup_dead_ques()
	for que:ActionQueHolder in _action_ques.values():
		que.clear_que(true)
	if true or _flagged_for_repadding:
		clear_and_check_ques()
		#_cached_que_ppr.clear()
		#if _flagged_for_reorder:
			#_order_ques_by_speed()
		#_pad_ques()
	after_round.emit()

func _on_turn_start(game_state):
	game_state.current_turn_index = action_index
	start_of_turn.emit()
	start_of_turn_with_state.emit(game_state)
	#_pay_turn_costs()
	# Emit start of turn for actors
	for que_id in _que_order:
		var que:ActionQueHolder = _action_ques[que_id]
		if not que.is_turn_gap(action_index):
			que.actor.turn_starting.emit()

func _on_turn_end(game_state):
	end_of_turn.emit()
	end_of_turn_with_state.emit(game_state)
	end_of_turn_post_actors.emit()
	# Emit end of turn for actors
	for que_id in _que_order:
		var que:ActionQueHolder = _action_ques[que_id]
		if not que.is_turn_gap(action_index):
			que.actor.turn_ended.emit()

	while _to_add_actor_ques.size() > 0:
		var que = _to_add_actor_ques[0]
		execution_state = ActionStates.Waiting
		add_action_que(que)
		execution_state = ActionStates.Running
		_to_add_actor_ques.remove_at(0)
	
	if _flagged_for_reorder:
		_order_ques_by_speed()

func start_or_resume_execution():
	if execution_state == ActionStates.Waiting:
		_start_round()
	else:
		execution_state = ActionStates.Running
		execution_resumed.emit()
		execution_active.emit()

func pause_execution():
	execution_state = ActionStates.Paused
	execution_suspended.emit()
	execution_paused.emit()

func add_action_que(new_que:ActionQueHolder):
	if _action_ques.has(new_que.Id):
		#_cached_que_ppr[new_que.Id] = new_que.get_max_que_size()
		return
	# Don't add ques mid turn
	if execution_state != ActionStates.Waiting:
		_to_add_actor_ques.append(new_que)
		return
	_action_ques[new_que.Id] = new_que
	_cached_que_ppr[new_que.Id] = new_que.get_max_que_size()
	if not new_que.actor.stats_changed.is_connected(_on_actor_stat_change):
		new_que.actor.stats_changed.connect(_on_actor_stat_change.bind(new_que.actor))
	new_que.actor.connect_to_que_controller(self)
	_flagged_for_reorder = true
	_flagged_for_repadding = true

func remove_action_que(que:ActionQueHolder, clean_now=false):
	if not _dead_ques.has(que.Id):
		_dead_ques.append(que.Id)
		que_marked_as_dead.emit(que.Id)
	que.actor.disconnect_from_que_controller(self)
	if clean_now:
		_cleanup_dead_ques(false)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func update(delta: float) -> void:
	if execution_state == ActionStates.Running:
		sub_action_timer += delta
		if sub_action_timer > scaled_sub_action_frame_time:
			if DEEP_LOGGING: 
				print("") 
				print("")
				print("Doing Action: " + str(action_index) + ":" + str(sub_action_index))# + " | delta: " + str(delta))
			sub_action_timer -= scaled_sub_action_frame_time
			
			#TODO: GameState
			var game_state:GameStateData = CombatRootControl.Instance.GameState
			
			# Emit starting signals
			if sub_action_index == 0:
				_on_turn_start(game_state)
			
			# Start Frame
			start_of_frame.emit()
			start_of_frame_with_state.emit(game_state)
			#label.text = str(action_index) + ":" + str(sub_action_index)
			
			# Do all actions for frame
			for q_index in range(que_index, _action_ques.size()):
				var que:ActionQueHolder = _action_ques[_que_order[q_index]]
				
				# Skip Ques for Actors who died this Round
				if que.actor.is_dead:
					continue
				
				# Check that Actor still exist in GameState
				if not game_state.get_actor(que.actor.Id):
					printerr("Tried to execute Que for Actor who is not in GameState: '%s'" % [que.actor.Id])
					continue
				
				_execute_turn_frames(game_state, que, action_index, sub_action_index)
				
				# Check if the last action stopped execution
				if execution_state != ActionStates.Running:
					que_index = q_index
					end_of_frame.emit()
					end_of_frame_with_state.emit(game_state)
					return
					
			# Resolve all missiles that have reached thier target
			for missile:BaseMissile in game_state.Missiles.values():
				if missile.has_reached_target():
					missile.execute_on_reach_target(game_state)
					game_state.delete_missile(missile)
			
			end_of_frame.emit()
			end_of_frame_with_state.emit(game_state)
			que_index = 0
			sub_action_index += 1
			
			# All subactions for turn have finished
			if sub_action_index >= PageItemAction.SUB_ACTIONS_PER_ACTION:
				# Mark turns as executed
				for que:ActionQueHolder in _action_ques.values():
					var turn_data = que.get_data_for_turn(action_index)
					if turn_data:
						turn_data.turn_executed = true
					
				_on_turn_end(game_state)
						
				# Reset / Increment values
				sub_action_index = 0
				que_index = 0
				action_index += 1
				
				if SHORTCUT_QUE and action_index < max_que_size:
					var any_left = false
					for que in _action_ques.values():
						if not _dead_ques.has(que.Id):
							any_left = true
							break
					if not any_left:
						if DEEP_LOGGING: print("\tShort Cutting Que")
						_end_round()
						return
				
			# All actions for que have finished
			if action_index >= max_que_size:
				if DEEP_LOGGING: print("\taction_index reach max_que_size")
				_end_round()


func _cleanup_dead_ques(clear_on_remove:bool=true):
	if _dead_ques.size() == 0:
		return
	for dead_que_id in _dead_ques:
		var dead_que = _action_ques.get(dead_que_id, null)
		if dead_que:
			if clear_on_remove:
				dead_que.clear_que()
			var actor_id = dead_que.Id
			_cached_actor_speeds.erase(actor_id)
		_action_ques.erase(dead_que_id)
		_cached_que_ppr.erase(dead_que_id)
	_dead_ques.clear()
	_flagged_for_reorder = true
	_flagged_for_repadding = true

func _execute_turn_frames(game_state:GameStateData, que:ActionQueHolder, turn_index:int, subaction_index:int):
	if DEEP_LOGGING: print("\tChecking Que: %s(%s)" %[que.actor.ActorKey, que.Id])
	if que.is_turn_gap(turn_index):
		if DEEP_LOGGING: print("\t\tGap action")
		return
		
	# Check if Que is dead
	if _dead_ques.has(que.Id):
		if DEEP_LOGGING: print("\t\tQue is dead")
		return
	
	if not que.actor.can_act():
		if DEEP_LOGGING: print("\t\tActor can't Act")
		return
		
		
	# Get the action for this turn
	var action:PageItemAction = que.get_action_for_turn(turn_index)
	# If no action, skip. Ussually caused by short-cut ques.
	if !action:
		if DEEP_LOGGING: print("\t\tNo action")
		return
	
	var turn_data = que.get_data_for_turn(turn_index)
	 
	if subaction_index == 0:
		if action.has_ammo() and not action.can_pay_ammo_cost():
			VfxHelper.create_flash_text(que.actor, "AMMO", BaseFlashTextVfxNode.FlashTextType.NoAmmo)
			que.fail_turn()
			return
	
	# Get subaction for this frame
	var sub_action_list = action.get_sub_action_datas_for_frame(subaction_index)
	if !sub_action_list:
		if DEEP_LOGGING: print("\t\tNo SubAction List on action: %s" % [action.ActionKey])
		return
	
	if DEEP_LOGGING: print("Starting SubAction Index: %s of  %s" % [sub_sub_action_index, sub_action_list.size()])
	while sub_sub_action_index < sub_action_list.size():
		if DEEP_LOGGING: print("Executing SubAction Index: %s " % [sub_sub_action_index])
		if turn_data.turn_failed:
			if DEEP_LOGGING: print("\t\tTurn Failed")
			sub_sub_action_index = 0
			return
		var sub_action_data = sub_action_list[sub_sub_action_index]
		
		if sub_action_data.has("RequiredConditions"):
			var required_conditions = sub_action_data['RequiredConditions']
			var all_meet = true
			for condition_key in required_conditions.keys():
				if turn_data.condition_flags.has(condition_key):
					var val = turn_data.condition_flags.get(condition_key)
					if val != required_conditions.get(condition_key):
						all_meet = false
				elif required_conditions[condition_key] != null:
					all_meet = false
			if not all_meet:
				sub_sub_action_index += 1
				continue
				
		
		var script_key = sub_action_data['!SubActionScript']
		var subaction = _get_subaction(script_key)
		if !subaction:
			printerr("No script found for subaction " + script_key)
			que.fail_turn()
			return
		
		if DEEP_LOGGING: print("\t\tExecuting SubAction: " + script_key)
		# Finnaly do subaction
		var result = subaction.do_thing(
			action, # Parent Action
			sub_action_data, # SubAction configuration
			que._current_que, # Metadata for action execution
			game_state, # GameState
			que.actor # Actor
		)
		if DEEP_LOGGING: print("SubAction finished: %s " % [result])
		if result == BaseSubAction.Failed:
			que.fail_turn()
		
		# Check if the last sub action stopped execution
		if execution_state != ActionStates.Running:
			if DEEP_LOGGING: print("\t\tExecution no loger running")
			return
		sub_sub_action_index += 1
	if DEEP_LOGGING: print("SubSubActions finished")
	# All sub actions for this frame completed
	sub_sub_action_index = 0

# Get script either load script or retreave from cache 
func _get_subaction(script_key:String)->BaseSubAction:
	if !subaction_script_cache.keys().has(script_key):
		if ResourceLoader.exists(script_key):
			var script = load(script_key)
			if script:
				var new_subaction = script.new()
				subaction_script_cache[script_key] = new_subaction
			else:
				printerr("Failed to load subaction script: " + script_key)
				subaction_script_cache[script_key] = null
		else:
			printerr("Failed to find subaction script: " + script_key)
			subaction_script_cache[script_key] = null
	return subaction_script_cache[script_key]

func _on_actor_stat_change(actor:BaseActor):
	var speed = actor.stats.get_stat("Speed", 0)
	if _cached_actor_speeds.get(actor.Id, null) != speed:
		_flagged_for_reorder = true
	#var que_size = actor.get_max_que_size()
	#if _cached_actor_ppr.get(actor.Id, 0) != que_size:
		#_flagged_for_repadding = true

func clear_and_check_ques(clear_cached_ppr:bool=false):
	if clear_cached_ppr:
		_cached_que_ppr.clear()
		_flagged_for_repadding = true
	for que:ActionQueHolder in _action_ques.values():
		var actor = que.actor
		if _cached_actor_speeds.get(actor.Id, null) != actor.stats.get_stat(StatHelper.Speed, 0):
			_flagged_for_reorder = true
		if !_cached_que_ppr.keys().has(que.Id):
			_cached_que_ppr[que.Id] = que.get_max_que_size()
		#if _cached_actor_ppr.get(actor.Id, null) != actor.stats.get_stat(StatHelper.PPR, 0):
			#_flagged_for_repadding = true
	
	var had_chance = false
	if _flagged_for_reorder:
		_order_ques_by_speed(true)
		had_chance = true
	if _flagged_for_repadding:
		_pad_ques(true)
		had_chance = true
	if had_chance:
		que_ordering_changed.emit()

## Sort ques in order of Actor.Speed desc
func _order_ques_by_speed(supress_signal=false):
	var speeds = []
	var speed_to_ques = {}
	_cached_actor_speeds.clear()
	for que:ActionQueHolder in _action_ques.values():
		var actor:BaseActor = que.actor
		var speed = actor.stats.get_stat("Speed", 0)
		_cached_actor_speeds[actor.Id] = speed
		if not speeds.has(speed):
			speed_to_ques[speed] = []
			speeds.append(speed)
		speed_to_ques[speed].append(que.Id)
	speeds.sort()
	speeds.reverse()
	_que_order.clear()
	for spd in speeds:
		var spd_ques = speed_to_ques[spd]
		for que_id in spd_ques:
			_que_order.append(que_id)
	_flagged_for_reorder = false
	if not supress_signal:
		que_ordering_changed.emit()

func _pad_ques(supress_signal=false):
	var new_max_que_size = -1
	var max_que_last_index = 0
	#_cached_actor_ppr.clear()
	for index in range(_que_order.size()):
		var que_id = _que_order[index]
		#var que:ActionQueHolder = _action_ques[que_id]
		var que_size = _cached_que_ppr[que_id] #que.get_max_que_size()
		#_cached_actor_ppr[que.actor.Id] = que.get_max_que_size()
		if que_size >= new_max_que_size:
			new_max_que_size = que_size
			max_que_last_index = index
	max_que_size = new_max_que_size
	for index in range(_que_order.size()):
		var que_id = _que_order[index]
		var que:ActionQueHolder = _action_ques[que_id]
		var is_slow = index >= max_que_last_index
		var que_size = _cached_que_ppr[que_id] 
		var que_gaps = _get_premade_que_gaps(que_size, max_que_size, is_slow)
		que._set_turn_padding(que_gaps)
	_flagged_for_repadding = false
	if not supress_signal:
		que_ordering_changed.emit()

func _get_premade_que_gaps(que_size:int, max_que_size_val:int, is_slow:bool)->Array:
	if que_size == 0:
		return []
	var out_list = []
	if max_que_size_val == 1:
		if que_size == 1: out_list = [1]
	elif max_que_size_val == 2:
		if que_size == 1: out_list = [1, 0]
		if que_size == 2: out_list = [1, 1]
	elif max_que_size_val == 3:
		if que_size == 1: return [0, 1, 0] # No shifting
		if que_size == 2: out_list = [1, 1, 0]
		if que_size == 3: out_list = [1, 1, 1]
	elif max_que_size_val == 4:
		if que_size == 1: out_list = [0, 1, 0, 0]
		if que_size == 2: out_list = [1, 0, 1, 0]
		if que_size == 3: out_list = [1, 1, 1, 0]
		if que_size == 4: out_list = [1, 1, 1, 1]
	elif max_que_size_val == 5:
		if que_size == 1: return [0, 0, 1, 0, 0]
		if que_size == 2: out_list = [0, 1, 0, 1, 0]
		if que_size == 3: out_list = [1, 0, 1, 0, 1]
		if que_size == 4: out_list = [1, 1, 1, 1, 0]
		if que_size == 5: out_list = [1, 1, 1, 1, 1]
	elif max_que_size_val == 6:
		if que_size == 1: out_list = [0, 0, 1, 0, 0, 0]
		if que_size == 2: out_list = [0, 1, 0, 1, 0, 0]
		if que_size == 3: out_list = [1, 0, 1, 0, 1, 0]
		if que_size == 4: out_list = [1, 1, 0, 1, 1, 0]
		if que_size == 5: out_list = [1, 1, 1, 1, 1, 0]
		if que_size == 6: out_list = [1, 1, 1, 1, 1, 1]
	elif max_que_size_val == 7:
		if que_size == 1: return     [0, 0, 0, 1, 0, 0, 0]
		if que_size == 2: out_list = [0, 1, 0, 0, 1, 0, 0]
		if que_size == 3: return     [0, 1, 0, 1, 0, 1, 0]
		if que_size == 4: return     [0, 1, 1, 0, 1, 1, 0]
		if que_size == 5: return     [0, 1, 1, 1, 1, 1, 0]
		if que_size == 6: out_list = [1, 1, 1, 1, 1, 1, 0]
		if que_size == 7: out_list = [1, 1, 1, 1, 1, 1, 1]
	elif max_que_size_val == 8:
		if que_size == 1: out_list = [0, 0, 0, 1, 0, 0, 0, 0]
		if que_size == 2: out_list = [0, 1, 0, 0, 0, 1, 0, 0]
		if que_size == 3: out_list = [0, 1, 0, 1, 0, 1, 0, 0]
		if que_size == 4: out_list = [1, 0, 1, 0, 1, 0, 1, 0]
		if que_size == 5: out_list = [1, 1, 0, 1, 1, 0, 1, 0]
		if que_size == 6: out_list = [1, 1, 1, 0, 1, 1, 1, 0]
		if que_size == 7: out_list = [1, 1, 1, 1, 1, 1, 1, 0]
		if que_size == 8: out_list = [1, 1, 1, 1, 1, 1, 1, 1]
	elif max_que_size_val == 9:
		if que_size == 1: return     [0, 0, 0, 0, 1, 0, 0, 0, 0]
		if que_size == 2: return     [0, 0, 1, 0, 0, 0, 1, 0, 0]
		if que_size == 3: return     [0, 0, 1, 0, 1, 0, 1, 0, 0]
		if que_size == 4: return     [0, 1, 0, 1, 0, 1, 0, 1, 0]
		if que_size == 5: return     [0, 1, 1, 0, 1, 0, 1, 1, 0]
		if que_size == 6: out_list = [1, 1, 0, 1, 1, 0, 1, 1, 0]
		if que_size == 7: return     [1, 1, 0, 1, 1, 1, 0, 1, 1]
		if que_size == 8: out_list = [1, 1, 1, 1, 1, 1, 1, 1, 0]
		if que_size == 9: out_list = [1, 1, 1, 1, 1, 1, 1, 1, 1]
	elif max_que_size_val == 10:
		if que_size == 1: out_list = [0, 0, 0, 0, 1, 0, 0, 0, 0, 0]
		if que_size == 2: out_list = [0, 0, 1, 0, 0, 0, 1, 0, 0, 0]
		if que_size == 3: out_list = [0, 1, 0, 0, 1, 0, 0, 1, 0, 0]
		if que_size == 4: out_list = [0, 1, 0, 1, 0, 1, 0, 1, 0, 0]
		if que_size == 5: out_list = [1, 0, 1, 0, 1, 0, 1, 0, 1, 0]
		if que_size == 6: return     [0, 1, 1, 0, 1, 1, 0, 1, 1, 0]
		if que_size == 7: out_list = [1, 1, 0, 1, 1, 1, 0, 1, 1, 0]
		if que_size == 8: out_list = [1, 1, 1, 1, 0, 1, 1, 1, 1, 0]
		if que_size == 9: out_list = [1, 1, 1, 1, 1, 1, 1, 1, 1, 0]
		if que_size == 9: out_list = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1]
	
	if out_list.size() == 0:
		printerr("No Premade Que Gaps found for QueSize: %s MaxQue: %s" % [que_size, max_que_size_val])
		for i in range(max_que_size_val):
			out_list.append(0)
		return out_list
			
	if out_list[-1] == 0 and is_slow:
		var shifted_list = []
		shifted_list.append(0)
		shifted_list.append_array(out_list)
		shifted_list.remove_at(shifted_list.size()-1)
		return shifted_list
	return out_list

### Add padding to make shorter ques match the longest
## To solve this, think of each que as a bar cut into sections
## A sider moves across all the bars and adds a action slot every time it reaches a new section
## when it reaches a new section in the longest que a gap is added to all other ques
#func _calc_turn_padding():
	#var que_section_sizes = {}
	#var que_section_indexes = {}
	#var ques_to_slots = {}
	#max_que_size = -1
	#var max_que_last_key = ''
	#for que_id in _que_order:
		#var que:ActionQueHolder = _action_ques[que_id]
		#if que.get_max_que_size() >= max_que_size:	
			#max_que_size = que.get_max_que_size()
			#max_que_last_key = que_id
		#ques_to_slots[que_id] = []
		#que_section_indexes[que_id] = 0
		#que_section_sizes[que_id] = floori(120 / maxi(que.get_max_que_size(), 1))
	#
	## Add slots up front, or only as thier section is passed
	## changes behavior in way I can't exomplain right now
	#var pre_offset = 0.5 # 0
	#
	#var natural_index = 0
	#var had_increase = false
	#var increased_cache = []
	## 120 is a common multiple of most numbers
	#for index in range(121):
		#increased_cache.clear()
		#had_increase = false
		## Check if any ques entered new section
		#for key in que_section_sizes.keys():
			#var section_size = que_section_sizes[key]
			#var section_index = que_section_indexes[key]
			#var next_section = (section_index + pre_offset) * section_size
			## Has entered new section
			#if index >= next_section and _action_ques[key].get_max_que_size() > 0:
				#had_increase = true
				#increased_cache.append(key)
		#
		## If we had an increase on the max que, go through all the ques and record gap or not
		#if had_increase and increased_cache.has(max_que_last_key):
			#for key in que_section_sizes.keys():
				#if increased_cache.has(key):
					#que_section_indexes[key] += 1
					#ques_to_slots[key].append(true)
				#else:
					#ques_to_slots[key].append(false)
	#
	#if DEEP_LOGGING: printerr("Que Padding Results")
	#
	#var shift_forward = true
	#for que_id in _que_order:
		#var que:ActionQueHolder = _action_ques[que_id]
		#if que.Id == max_que_last_key:
			#shift_forward = false
			#
		#var slots:Array = ques_to_slots[que_id]
		#if shift_forward and slots.size() > 0 and slots[0] == false:
			#slots.remove_at(0)
			#slots.append(false)
		#if DEEP_LOGGING: printerr("Key: %s | Sec: %s | Shift: %s | %s" % [que_id, que_section_sizes[que_id], shift_forward, slots])
			#
		#que._set_turn_mapping(slots)
	#que_ordering_changed.emit()
