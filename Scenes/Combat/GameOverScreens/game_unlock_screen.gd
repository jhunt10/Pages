class_name GameUnlockScreen
extends Control


@export var new_actor_name_label:Label
@export var new_actor_icon:TextureRect
@export var camp_button:Button
@export var shop_unlock_label:Label

func _ready() -> void:
	self.hide()
	camp_button.pressed.connect(_on_camp_button)

func show_game_result():
	var changes = StoryState.progress_story()
	if changes.get("UnlockedShop", false):
		shop_unlock_label.show()
	var new_actor:BaseActor = changes.get("AddedActor", null)
	if new_actor:
		new_actor_name_label.text = new_actor.get_display_name()
		new_actor_icon.texture = new_actor.get_large_icon()
	self.show()
	

func _on_camp_button():
	MainRootNode.Instance.open_camp_menu()
