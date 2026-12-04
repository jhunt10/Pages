class_name ThanksMessage
extends CenterContainer

@export var exit_button:TextureButton
@export var done_button:Button

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	done_button.pressed.connect(close_self)
	exit_button.pressed.connect(close_self)
	


func close_self():
	self.queue_free()
