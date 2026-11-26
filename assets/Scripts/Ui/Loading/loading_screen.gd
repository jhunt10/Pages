class_name LoadingScreen
extends Control

signal loading_screen_fully_gone
# Fired by animation
signal loading_screen_has_full_coverage
func __fake_func():
	loading_screen_has_full_coverage.emit()

@onready var animation_player:AnimationPlayer = $AnimationPlayer
@onready var progress_bar:ProgressBar = $ColorRect/VBoxContainer/ProgressBar
@onready var spawn_message_container:VBoxContainer = $ColorRect/VBoxContainer/SpawnMessage

var load_scale = 100

func _update_progress(new_val:float):
	#print("Load Val: %s" % [new_val])
	progress_bar.set_value_no_signal(new_val * load_scale)
	
func _start_outro_animation():
	animation_player.play("outro_animation")
	await  Signal(animation_player, 'animation_finished')
	loading_screen_fully_gone.emit()
	self.queue_free()
	LoadManager._load_screen = null

func _combat_actor_loaded(count, index):
	var val = (float(index) / float(count * 2)) * 100
	progress_bar.call_deferred("set_value_no_signal", val + load_scale)
	#await get_tree().process_frame
	print("Actor Loaded: %s / %s = %s" % [index, count, val])

func show_spawn_message():
	#progress_bar.hide()
	#spawn_message_container.show()
	pass
