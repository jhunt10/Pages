class_name CampMenu
extends Control

static var Instance:CampMenu

@export var dialog_control:DialogController
@export var camp_options_container:CampOptionsContainer
@export var system_options_container:CampOptionsContainer
@export var records_options_container:CampOptionsContainer
@export var pretty_picture_texure_rect:TextureRect

@export var quest_button:CampOptionButton
@export var shop_button:CampOptionButton
@export var character_button:CampOptionButton
@export var explort_button:CampOptionButton
@export var records_button:CampOptionButton
@export var system_button:CampOptionButton

@export var sys_back_button:CampOptionButton
@export var sys_save_button:CampOptionButton
@export var sys_load_button:CampOptionButton
@export var sys_debug_button:CampOptionButton
@export var sys_quit_button:CampOptionButton

@export var rec_back_button:CampOptionButton
@export var rec_cards_button:CampOptionButton
@export var rec_pages_button:CampOptionButton
@export var rec_actors_button:CampOptionButton

@export var thanks_message:ThanksMessage

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Instance = self
	character_button.pressed.connect(_on_prepare_button)
	quest_button.pressed.connect(_on_quest_button)
	shop_button.pressed.connect(_on_shop_button)
	explort_button.pressed.connect(_on_explore_button)
	#records_button.pressed.connect(_sub_menu_open.bind("Records"))
	system_button.pressed.connect(_sub_menu_open.bind("System"))
	sys_back_button.pressed.connect(_sub_menu_open.bind("Main"))
	sys_save_button.pressed.connect(_on_save_button)
	sys_load_button.pressed.connect(_on_load_button)
	sys_debug_button.pressed.connect(_on_debug_button)
	sys_quit_button.pressed.connect(_on_quit)
	
	#rec_back_button.pressed.connect(_sub_menu_open.bind("Main"))
	#rec_cards_button.pressed.connect(_on_records)
	#rec_pages_button.pressed.connect(_on_pages)
	#rec_actors_button.pressed.connect(_on_actors)
	records_button.pressed.connect(_on_actors)
	
	if StoryState.get_story_flag("CampShopDisabled"):
		shop_button.disabled = true
	if StoryState.get_story_flag("CampScribeDisabled"):
		system_button.disabled = true
	StoryState.title_skills_changed.connect(check_for_new_stuff)
	check_for_new_stuff()
	
	#var location = StoryState.get_location()
	#if location != "":
		#var image_path = "res://Scenes/Menus/CampMenu/PrettyPictures/" + location.replace(' ', '') + ".png"
		#var pretty_picture = SpriteCache.get_sprite(image_path)
		#if pretty_picture:
			#pretty_picture_texure_rect.texture = pretty_picture
			
	_sub_menu_open("Main")
	pass # Replace with function body.

var _showed_level_up_already = false
func check_for_new_stuff():
	var has_new_thing = false
	var can_level_up = false
	for actor:BaseActor in StoryState.list_party_actors():
		if actor.get_unspent_skill_points() > 0:
			can_level_up = true
			break
	if can_level_up and not _showed_level_up_already:
		has_new_thing = true
	if PlayerInventory._new_items.size() > 0:
		has_new_thing = true
	if has_new_thing:
		character_button.text = "+ Party"
		_showed_level_up_already = true
	else:
		_showed_level_up_already = true
		character_button.text = "Party"
	
	var shop_index = StoryState.get_story_flag("ShopIndex", 0)
	var shop_max_seen_index = StoryState.get_story_flag("ShopIndexSeen", 0)
	if shop_index == 0:
		shop_button.disabled = true
	else:
		shop_button.disabled = false
	if shop_index > shop_max_seen_index:
		shop_button.text = "+ Shop"
	else:
		shop_button.text = "Shop"
	
	var game_done = StoryState.get_story_flag("GameDone", false)
	if game_done:
		var showed_thanks = StoryState.get_story_flag("ShowedThanks", false)
		if not showed_thanks:
			thanks_message.show()
			StoryState.set_story_flag("ShowedThanks", true)

func load_dialog(dialog_script:String):
	dialog_control.load_dialog_script(dialog_script)
	dialog_control.show()

func _sub_menu_open(name_val:String):
	if name_val == "System":
		camp_options_container.hide()
		records_options_container.hide()
		system_options_container.show()
		system_options_container.resize_options = true
	elif name_val == "Records":
		camp_options_container.hide()
		system_options_container.hide()
		records_options_container.show()
		records_options_container.resize_options = true
	else:
		camp_options_container.show()
		system_options_container.hide()
		records_options_container.hide()

func _on_shop_button():
	MainRootNode.Instance.open_shop_menu()

func _on_quest_button():
	_on_records()
	#StoryState.load_next_story_scene()
	##MainRootNode.Instance.start_combat("res://Scenes/Maps/StoryMaps/2_Cross_Road/crossroad_dialog_map.tscn")
	##MainRootNode.Instance.load_dialog_scene("res://Scenes/Maps/StoryMaps/2_Cross_Road/crossroad_dialog_script.json")
	pass

func _on_explore_button():
	MainRootNode.Instance.open_map_selection_menu()

func _on_prepare_button():
	var menu = MainRootNode.Instance.open_character_sheet(null, self)
	menu.closed.connect(on_char_menu_closed)
	#if character_menu and CharacterMenuControl.Instance != null:
		#character_menu.show_menu()
	#else:
		#character_menu = 
	#if not character_menu.menu_closed.is_connected(on_char_menu_closed):
		#character_menu.menu_closed.connect(on_char_menu_closed)

func on_char_menu_closed():
	check_for_new_stuff()
	pass

func _on_records():
	var new_cards:TutorialCardsController = load("res://Scenes/TutorialCards/tutorial_cards.tscn").instantiate()
	self.add_child(new_cards)

func _on_pages():
	var new_cards = load("res://Scenes/Menus/PageLibraryMenu/page_library_menu.tscn").instantiate()
	self.add_child(new_cards)

func _on_actors():
	MainRootNode.Instance.open_archive()
	#var new_cards = load("res://Scenes/Menus/ActorsLibrary/actors_library.tscn").instantiate()
	#self.add_child(new_cards)
	

func _on_save_button():
	MainRootNode.Instance.open_save_menu()
	_sub_menu_open("Main")
	pass

func _on_load_button():
	MainRootNode.Instance.open_load_menu()
	_sub_menu_open("Main")
	pass

func _on_debug_button():
	MainRootNode.Instance.open_dev_tools()

func _on_quit():
	Instance = null
	MainRootNode.Instance.go_to_main_menu()
