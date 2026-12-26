@tool
class_name ComplexActorNode
extends BaseActorNode

#const FACING_ANIMATION:String = 'facing/facing'
@export var editing_facing_direction:MapPos.Directions:
	set(val):
		editing_facing_direction = val
		if Engine.is_editor_hint():
			set_facing_dir(val)
		
@export var main_hand_node:ActorHandNode
@export var off_hand_node:ActorHandNode

@export var tombstone_sprite:Sprite2D
@export var tombstone_portrait_sprite:Sprite2D



var current_main_weapon_animation_action
var current_off_weapon_animation_action

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	super()

func set_actor(actor:BaseActor, connect_signals=true):
	if Actor != actor:
		if Actor and Actor.sprite_changed.is_connected(_sync_sprites):
			Actor.sprite_changed.disconnect(_sync_sprites)
			Actor.health_changed.disconnect(show_hide_tomb_stone)
	super(actor, connect_signals)
	if connect_signals and not actor.sprite_changed.is_connected(_sync_sprites):
		actor.sprite_changed.connect(_sync_sprites)
		actor.health_changed.connect(show_hide_tomb_stone)
	main_hand_node.hand_sprite.hframes = actor_sprite.hframes
	main_hand_node.hand_sprite.vframes = actor_sprite.vframes
	off_hand_node.hand_sprite.hframes = actor_sprite.hframes
	off_hand_node.hand_sprite.vframes = actor_sprite.vframes
	
	if actor.is_player:
		path_arrow.modulate = StoryState.get_player_color(actor)
	_sync_sprites()

func _sync_sprites():
	actor_sprite.texture = Actor.sprite.get_body_sprite()
	if actor_sprite.hframes == 1:
		main_hand_node.visible = false
		off_hand_node.visible = false
		return
	if tombstone_portrait_sprite:
		tombstone_portrait_sprite.texture = Actor.sprite.get_black_and_white_portrait()
	main_hand_node.main_hand_sprite_sheet = Actor.sprite.get_main_hand_sprite()
	main_hand_node.two_hand_sprite_sheet = Actor.sprite.get_two_hand_sprite()
	off_hand_node.off_hand_sprite_sheet = Actor.sprite.get_off_hand_sprite()
	
	if Actor.equipment.is_two_handing():
		main_hand_node.hand = ActorHandNode.HANDS.TwoHand
		off_hand_node.visible = false
	else:
		main_hand_node.hand = ActorHandNode.HANDS.MainHand
		off_hand_node.visible = true
		
	var main_hand_weapon = Actor.equipment.get_primary_weapon()
	if main_hand_weapon:
		main_hand_node.set_weapon(main_hand_weapon)
	else:
		main_hand_node.hide_weapon()
	
	# Resets sprite
	off_hand_node.hand = ActorHandNode.HANDS.OffHand
	var off_hand_weapon = Actor.equipment.get_offhand_weapon()
	if off_hand_weapon:
		off_hand_node.set_weapon(off_hand_weapon)
	else:
		off_hand_node.hide_weapon()
	
	if Actor.is_dead:
		if tombstone_sprite:
			tombstone_sprite.show()
		actor_motion_node.hide()
	else:
		if tombstone_sprite:
			tombstone_sprite.hide()
		actor_motion_node.show()
		

func _on_action_failed():
	super()
	cancel_weapon_animations()

func show_hide_tomb_stone():
	if tombstone_sprite and Actor.is_player:
		if self.is_dieing and damage_animation_player.is_playing():
			return
			
		if Actor.is_dead:
			if tombstone_sprite:
				tombstone_sprite.show()
			if tombstone_portrait_sprite:
				tombstone_portrait_sprite.texture = Actor.sprite.get_black_and_white_portrait()
			actor_motion_node.hide()
		else:
			if tombstone_sprite:
				tombstone_sprite.hide()
			actor_motion_node.show()

func on_death_animation_finished(_animation_name:String):
	show_hide_tomb_stone()

func _on_actor_revive():
	is_dieing = false
	damage_animation_player.play("DamageAnimations/revive_effect")

func set_facing_dir(dir:MapPos.Directions):
	super(dir)
	#if LOGGING: print("Setting Complex Actor Dir: %s" % [dir])
	if actor_sprite: 
		actor_sprite.direction = facing_dir
	else:
		return
		
	#offset_node.remove_child(actor_sprite)
	#offset_node.remove_child(main_hand_node)
	#offset_node.remove_child(off_hand_node)
	if facing_dir == MapPos.Directions.North:
		offset_node.move_child(off_hand_node, 0)
		offset_node.move_child(main_hand_node, 1)
		offset_node.move_child(actor_sprite, 2)
		#actor_sprite.z_index = 4
		#main_hand_node.z_index = 2
		#off_hand_node.z_index = 0
		main_hand_node.two_hand_z_west_override = false
	if facing_dir == MapPos.Directions.East:
		offset_node.move_child(off_hand_node, 0)
		offset_node.move_child(actor_sprite, 1)
		offset_node.move_child(main_hand_node, 2)
		#actor_sprite.z_index = 3
		#main_hand_node.z_index = 3
		#off_hand_node.z_index = 0
		main_hand_node.two_hand_z_west_override = false
	if facing_dir == MapPos.Directions.South:
		offset_node.move_child(actor_sprite, 0)
		offset_node.move_child(off_hand_node, 1)
		offset_node.move_child(main_hand_node, 2)
		#actor_sprite.z_index = 0
		#main_hand_node.z_index = 2
		#off_hand_node.z_index = 1
		main_hand_node.two_hand_z_west_override = false
	if facing_dir == MapPos.Directions.West:
		offset_node.move_child(main_hand_node, 0)
		offset_node.move_child(actor_sprite, 1)
		offset_node.move_child(off_hand_node, 2)
		#actor_sprite.z_index = 3
		#main_hand_node.z_index = 0
		#off_hand_node.z_index = 3
		main_hand_node.two_hand_z_west_override = true
	
	actor_sprite.z_index = 0
	main_hand_node.z_index = 0
	off_hand_node.z_index = 0
	
	if main_hand_node: main_hand_node.set_facing_dir(facing_dir)
	if off_hand_node: off_hand_node.set_facing_dir(facing_dir)
	
	vfx_holder.position = actor_sprite.get_sprite_center() + offset_node.position

####################################################
#			Weapon ANIMATIONS
####################################################
func _on_pause_animations():
	super()
	body_animation.pause()

func _on_resume_animations():
	super()
	if current_body_animation_action:
		body_animation.play()

func ready_action_animation(action_name:String, speed:float=1, off_hand:bool=false):
	var weapon_animation = ''
	if ['Swing', 'Raise', 'Stab'].has(action_name):
		weapon_animation = action_name
	elif action_name == "Self":
		weapon_animation = 'Raise'
	elif action_name == "Forward":
		weapon_animation = 'Stab'
	elif action_name == "Arch":
		weapon_animation = 'Swing'
	elif action_name == "Default":
		if off_hand:
			var off_weapon = Actor.equipment.get_offhand_weapon()
			if off_weapon:
				weapon_animation = off_weapon.get_default_weapon_animation_name()
		else:
			var primary_weapon = Actor.equipment.get_primary_weapon()
			if primary_weapon:
				weapon_animation = primary_weapon.get_default_weapon_animation_name()
		if weapon_animation == '':
			# Unarmed
			var default_attack_animation = Actor.get_unarmed_attack_weapon_animation()
			if default_attack_animation != '':
				weapon_animation = default_attack_animation
		
	if weapon_animation != '':
		ready_weapon_animation(weapon_animation, speed, off_hand)

func execute_action_motion_animation(speed:float=1, off_hand:bool=false):
	execute_weapon_motion_animation(speed, off_hand)
	pass

func cancel_action_animations():
	cancel_weapon_animations()
	
func ready_weapon_animation(action_name:String, speed:float=1, off_hand:bool=false):
	if off_hand and off_hand_node:
		off_hand_node.ready_animation(action_name, speed)
	elif main_hand_node:
		main_hand_node.ready_animation(action_name, speed)

func execute_weapon_motion_animation(speed:float=1, off_hand:bool=false):
	if off_hand and off_hand_node:
		off_hand_node.execute_animation(speed)
	elif main_hand_node:
		main_hand_node.execute_animation(speed)

func cancel_weapon_animations():
	if main_hand_node and main_hand_node.animation_is_ready:
		main_hand_node.cancel_animation()
	if off_hand_node and off_hand_node.animation_is_ready:
		off_hand_node.cancel_animation()

func execute_animation_motion():
	if current_body_animation_action and (current_body_animation_action.begins_with("move_") or current_body_animation_action.begins_with("move_")):
		var animation_name = current_body_animation_action.replace("/ready_", "/motion_")
		#_start_anim(animation_name)
		if LOGGING: print("Playing Motion Animation: " + animation_name)
	elif main_hand_node.readied_animation:
		main_hand_node.execute_animation()

#func cancel_current_animation():
	#if current_body_animation_action:
		#if current_body_animation_action.begins_with("weapon_"):
			#if main_hand_node.current_animation.contains("/ready"):
				#main_hand_node.cancel_animation()
		#elif current_body_animation_action.contains("/ready_"):
			#var animation_name = current_body_animation_action.replace("/ready_", "/cancel_")
			#if LOGGING: print("Playing Cancel Animation: " + animation_name)

#func clear_any_animations():
	#main_hand_node.clear_any_animations(_get_animation_dir_sufix())
