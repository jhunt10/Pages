@tool
class_name CombatTutorialControl
extends Control

enum HighlightTargets {None, Actions, ScriptInput, QueInput, TurnOrder, Gaps, 
	MoveActions, AttackAction, AmmoActions, Objective, Deploy}

@export var highlight_target:HighlightTargets:
	set(val):
		highlight_target = val
		_set_highlight_target()

func _set_highlight_target():
		match highlight_target:
			HighlightTargets.None:
				highlight_node = null
				darken_screen = false
			HighlightTargets.Actions:
				if que_input_contol:
					highlight_node = que_input_contol.get_node("BoxContainer")
					darken_screen = true
			HighlightTargets.Deploy:
				if que_input_contol:
					highlight_node = que_input_contol.get_node("BoxContainer")
					darken_screen = true
			HighlightTargets.ScriptInput:
				if que_input_contol:
					highlight_node = que_input_contol.que_display_control
					darken_screen = true
			HighlightTargets.QueInput:
				if que_input_contol:
					highlight_node = que_input_contol
					darken_screen = true
			HighlightTargets.TurnOrder:
				if combat_panel:
					highlight_node = combat_panel.turns_container
					darken_screen = true
			HighlightTargets.Gaps:
				if combat_panel:
					highlight_node = combat_panel.turns_container
					darken_screen = true
			HighlightTargets.Objective:
				if combat_panel:
					highlight_node = combat_panel.goal_label
					darken_screen = true

@export var darken_screen:bool
@export var highlight_node:Control

@export var que_input_contol:QueInputControl
@export var combat_panel:CombatControlPanel

@export var panel_index:int:
	set(val):
		var children = get_children()
		var child_count = children.size()
		if child_count == 0:
			panel_index = 0
		else:
			panel_index = (val + child_count) % child_count
		var current_child:ComPopContainer = null
		for child_index in range(child_count):
			var child = children[child_index]
			if child is ComPopContainer:
				child.visible = child_index == panel_index
				if child_index == panel_index:
					current_child = child
		if current_child:
			highlight_target = current_child.highlight_target
		self.queue_redraw()

var current_tutorial:String = ""

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if Engine.is_editor_hint():
		return
	
	var done_tutorial = StoryState.get_story_flag("FirstTutorialDone")
	if not done_tutorial:
		panel_index = 0
		current_tutorial = "First"
	else:
		var deploy_tutorial = StoryState.get_story_flag("DeployTutorialDone")
		if not deploy_tutorial and StoryState.list_party_actors().size() > 1:
			panel_index = 11
			current_tutorial = "Deploy"
		
	if current_tutorial == "":
		self.queue_free()
	else:
		for child in get_children():
			if child is ComPopContainer:
				child.confirmed.connect(_on_next)
				child.canceled.connect(_on_cancel)
	
	#CombatRootControl.Instance.QueController.execution_active.connect(_on_round_start)


## Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(_delta: float) -> void:
	#if pause_round:
		#pause_round = false
		#paused_before = true
		#CombatRootControl.pause_combat()
		#self.show()
	#pass

#var pause_round = false
#var paused_before = false
#func _on_round_start():
	#if not paused_before:
		#pause_round = true
		#paused_before = true

func _on_cancel():
	self.queue_free()
	if current_tutorial == "First":
		StoryState.set_story_flag("FirstTutorialDone", true)
	elif current_tutorial == "Deploy":
		StoryState.set_story_flag("DeployTutorialDone", true)
		

func _on_next():
	var old_panel = _get_current_pop_up()
	panel_index += 1
	var current_panel = _get_current_pop_up()
	
	if old_panel and current_panel:
		var old_panel_bot_right = old_panel.position + old_panel.size
		var new_panel_pos = old_panel_bot_right - current_panel.size
		current_panel.safe_set_position(new_panel_pos)
	
	if current_panel.name == "First_End_ComPopContainer": 
		StoryState.set_story_flag("FirstTutorialDone", true)
		self.queue_free()
	
	if current_panel.name == "Party_ComPopContainer": 
		CombatRootControl.Instance.camera.add_no_scroll_node(current_panel)
	if old_panel.name == "Party_ComPopContainer":
		CombatRootControl.Instance.camera.remove_no_scroll_node(old_panel)
		
	if current_panel.name == "Party_End_ComPopContainer": 
		StoryState.set_story_flag("DeployTutorialDone", true)
		self.queue_free()

func _get_current_pop_up()->ComPopContainer:
	var children = get_children()
	if panel_index >= 0 and panel_index < children.size():
		if children[panel_index] is ComPopContainer:
			return children[panel_index]
	return null

func _draw() -> void:
	if darken_screen:
		var darken_color = Color(0,0,0,0.5)
		var boarder = 5
		if highlight_node:
			var node_space = _get_highlight_node_space()
			# Left side
			draw_rect(Rect2(0,0, node_space.position.x - boarder, self.size.y), darken_color)
			# Right Side
			draw_rect(Rect2(node_space.position.x + node_space.size.x + boarder,0, 
				self.size.x - node_space.position.x - node_space.size.x + (2*boarder), self.size.y), darken_color)
			# Top Middle
			draw_rect(Rect2(node_space.position.x - boarder,0, node_space.size.x + (2*boarder), node_space.position.y - boarder), darken_color)
			# Bottom Middle
			draw_rect(Rect2(node_space.position.x - boarder, node_space.position.y + node_space.size.y + boarder, 
				node_space.size.x + (2*boarder), self.size.y - node_space.position.y - node_space.size.y), darken_color)
			
			# Outline
			draw_rect(Rect2(node_space.position.x - boarder, node_space.position.y - boarder, 
			node_space.size.x + boarder + boarder, node_space.size.y + boarder + boarder), Color.RED, false, 3)
		else:
			draw_rect(self.get_global_rect(), darken_color)
		_draw_extra()

func _get_highlight_node_space()->Rect2:
	if !highlight_node:
		return Rect2(0,0,0,0)
	var node_space = highlight_node.get_global_rect()
	if highlight_target == HighlightTargets.QueInput:
		node_space = Rect2(0,0,0,0)
		if que_input_contol:
			var que_input_node = que_input_contol.get_node("BoxContainer")
			var que_display_node = que_input_contol.que_display_control
			var input_rect:Rect2 = que_input_node.get_global_rect()
			var display_rect:Rect2 = que_display_node.get_global_rect()
			node_space.position = display_rect.position
			node_space.size.x = max(display_rect.size.x, input_rect.size.x)
			node_space.size.y = (display_rect.size.y + input_rect.size.y + 
			(input_rect.position.y - (display_rect.position.y + display_rect.size.y)))
	return node_space
	

func _draw_extra():
	if Engine.is_editor_hint():
		return
	# Highlight Gaps
	if highlight_target == HighlightTargets.Gaps:
		_highlight_gaps()
		
	if (highlight_target == HighlightTargets.MoveActions
		or highlight_target == HighlightTargets.AttackAction
		or highlight_target == HighlightTargets.AmmoActions
		or highlight_target == HighlightTargets.Deploy) :
		_highlight_actions()

func _highlight_gaps():
	var que_collection:QueCollectionControl = CombatRootControl.Instance.ui_control.combat_control_panel.turns_container
	for que:QueCollection_QueDisplayContainer in que_collection._ques.values():
		for slot:QueMiniSlotIcon in que._slots:
			if slot.is_gap:
				var rect = slot.get_global_rect()
				draw_rect(rect, Color.BLUE, false, 6)

func _highlight_actions():
	for action_id:String in que_input_contol._page_buttons.keys():
		var button:QueInputButtonControl =  que_input_contol._page_buttons[action_id]
		var action = ItemLibrary.get_item(action_id)
		var highlight = false
		
		if (highlight_target == HighlightTargets.MoveActions
			and action.get_tags().has("Move")):
				highlight = true
		if (highlight_target == HighlightTargets.AttackAction
			and action.get_tags().has("Attack")):
				highlight = true
		if (highlight_target == HighlightTargets.Deploy
			and action.get_tags().has("Deploy")):
				highlight = true
		if highlight_target == HighlightTargets.AmmoActions:
			var tags = action.get_tags()
			if tags.has("PhyAmmo") or tags.has("Reload"):
				highlight = true
		if highlight:
				var rect = button.get_global_rect()
				draw_rect(rect, Color.BLUE, false, 6)
			
