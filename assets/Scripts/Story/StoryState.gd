# This class hold the current saveable state of of the entire game, both in and out of combat. 
extends Node

signal money_changed()
signal title_skills_changed()

var story_id
var save_id
var _party_actor_ids:Array = []
var _party_skills_data:Dictionary = {}
var _story_stage_index:int
var _story_flags:Dictionary = {}
var _encountered_actors:Dictionary = {}

var _money:int = 0

var _skill_trees_data:Dictionary = {}

#TODO: Curent set up doesn't account for time spent in the save menu
var _total_play_time
var _session_start_unix_time
#var _cached_save_name

func add_actor_to_party(actor)->BaseActor:
	# Find actor from Sting
	if actor is String:
		# Assume Id and check if actor exists 
		var existing_actor = ActorLibrary.get_actor(actor, false)
		if existing_actor:
			actor = existing_actor
		else:
			# Assume Actor Key and create actor from def
			var actor_def = ActorLibrary.get_actor_def(actor)
			if actor_def.size() > 0:
				var player_id = "Player_" + str(_party_actor_ids.size()) + ":" + str(ResourceUID.create_id())
				actor = ActorLibrary.create_actor(actor, {}, player_id)
	
	if actor and actor is BaseActor:
		_party_actor_ids.append(actor.Id)
		add_encounter_with_actor(actor)
		set_unlocked_skills_for_actor(actor, {})
						
		return actor
	else:
		printerr("StoryState.add_actor_to_party: Invalid / Fail to find Actor from: %s" % [actor])
		return null

func get_party_index_of_actor(actor)->int:
	if actor is String:
		actor = ActorLibrary.get_actor(actor)
	for index in range(_party_actor_ids.size()):
		if actor.Id == _party_actor_ids[index]:
			return index
	return -1

func get_party_actor_by_index(index:int)->BaseActor:
	if index >= 0 and index < _party_actor_ids.size():
		var actor_id = _party_actor_ids[index]
		return ActorLibrary.get_actor(actor_id)
	return null

func list_party_actors_ids()->Array:
	return _party_actor_ids

func list_party_actors()->Array:
	var out_list = []
	for index in range(_party_actor_ids.size()):
		var player_id = _party_actor_ids[index]
		if player_id:
			out_list.append(ActorLibrary.get_actor(player_id))
	return out_list

func get_player_color(actor)->Color:
	if actor is String:
		actor = ActorLibrary.get_actor(actor)
	
	var title = actor.get_title_page()
	if title:
		return title.get_player_color()
	#if index == 0: return Color.BLUE
	#elif index == 1: return Color.DARK_GREEN
	#elif index == 2: return Color.YELLOW
	#elif index == 0: return Color.DARK_RED
	return Color.WHITE

func start_new_story():
	#if !Instance: Instance = StoryState.new()
	if story_id != null:
		purge_game()
	save_id = null
	_story_stage_index = 0
	_story_flags.clear()
	_total_play_time = 0
	
	_party_actor_ids = []
	story_id = "Story:" + str(ResourceUID.create_id())
	var player_actor_keys = [
		"SoldierTemplate", 
		#"RogueTemplate", 
		#"MageTemplate", 
		#"PriestTemplate"
	]
	for i in range(player_actor_keys.size()):
		var player_id = "Player_" + str(i) + ":" + str(ResourceUID.create_id())
		var _new_player = ActorLibrary.create_actor(player_actor_keys[i], {}, player_id)
		if _new_player:
			_party_actor_ids.append(player_id)
			set_unlocked_skills_for_actor(_new_player, {})
			add_encounter_with_actor(_new_player)
	## Add Dev Win
	#var dev_win_page = ItemLibrary.get_static_inst_of_item("Dev_KillAll")
	#if dev_win_page :
		#PlayerInventory.add_item(dev_win_page, 1)
	
	# Add all pages
	#var has_pages = []
	#for actor:BaseActor in list_party_actors():
		#has_pages.append_array(actor.pages.list_page_keys())
	#for item_key:String in ItemLibrary.list_all_item_keys():
		#if has_pages.has(item_key):
			#continue
		#if not not item_key.begins_with("#"):
			#continue
		#var item = ItemLibrary.get_static_inst_of_item(item_key)
		#if item is BasePageItem:
			#if item is BasePageItem:
				#if (item.get_tags().has("_Dev_Action")):
					#PlayerInventory.add_item(item, 1)
	
	
	
	# Add Supplies
	#for item_key in ItemLibrary.get_item_keys_with_tag("Supply"):
		#PlayerInventory.add_item(item_key, 3)
		
	# Add all Equipment
	#var has_equipment = []
	#for actor:BaseActor in list_party_actors():
		#for equip:BaseEquipmentItem in actor.equipment.list_items():
			#has_equipment.append(equip.ItemKey)
	#for item_key:String in ItemLibrary.Instance.get_item_keys_with_tag("Equipment"):
		#if has_equipment.has(item_key):
			#continue
		#PlayerInventory.add_item(item_key, 1)
	
	_session_start_unix_time = Time.get_unix_time_from_system()
	#load_next_story_scene()
	MainRootNode.Instance.open_camp_menu()

func progress_story()->Dictionary:
	var changes = {}
	var story_index = StoryState._story_stage_index
	var new_actor_key = ""
	match story_index:
		0: 
			new_actor_key = "RogueTemplate"
			StoryState.set_story_flag("ShopIndex", 1)
			changes['UnlockedShop'] = true
		1: 
			new_actor_key = "PriestTemplate"
			StoryState.set_story_flag("ShopIndex", 2)
		2: 
			new_actor_key = "MageTemplate"
			StoryState.set_story_flag("ShopIndex", 3)
	if new_actor_key:
		var new_actor:BaseActor = StoryState.add_actor_to_party(new_actor_key)
		changes['AddedActor'] = new_actor
	if _story_stage_index < 3:
		StoryState._story_stage_index += 1
	return changes

func load_next_story_scene():
	#var next_scene_data = StatcStoryStages.get_stage_data(_story_stage_index + 1)
	#if next_scene_data.size() == 0:
		#printerr("Story Over")
		#MainRootNode.Instance.open_camp_menu()
		#return
	#_story_stage_index += 1
	#var next_map = next_scene_data.get("MapScene", '')
	#var next_dialog = next_scene_data.get("DialogScript", '')
	#if next_map:
		#LoadManager.load_combat(next_map, true)
	#else:
		#MainRootNode.Instance.open_camp_menu(next_dialog)
	MainRootNode.Instance.open_camp_menu()

func add_encounter_with_actor(actor):
	if actor is String:
		if not ActorLibrary.list_all_actor_keys().has(actor):
			printerr("StoryState.add_encounter_with_actor: Unknown ActorKey '%s'." % [actor])
			return
	if actor is BaseActor:
		actor = actor.ActorKey
	
	if actor is String:
		if not _encountered_actors.keys().has(actor):
			_encountered_actors[actor] = 0
		_encountered_actors[actor] += 1


func load_skill_trees():
	var file_path = "res://ObjectDefs/ClassDefs/TitlePages/SkillTreeDef.json"
	var file = FileAccess.open(file_path, FileAccess.READ)
	var text:String = file.get_as_text()
	var data = JSON.parse_string(text)
	if data is Dictionary:
		_skill_trees_data = data

func get_skill_tree_data_for_actor(actor:BaseActor)->Array:
	if _skill_trees_data.size() == 0:
		load_skill_trees()
	var title = actor.get_title()
	var skill_tree_data = _skill_trees_data.get(title)
	if skill_tree_data:
		return skill_tree_data.duplicate()
	return []

func get_unlocked_skills_for_actor(actor)->Dictionary:
	var actor_id = actor
	if actor_id is BaseActor:
		actor_id = actor.Id
	var data = _party_skills_data.get(actor_id, {})
	var out_dict = data.get("Unlocked", []).duplicate()
	
	# TODO: Remove Hack for PageItemId to SkillNodeKey change
	if out_dict is Array:
		var real_dict = {}
		for kay:String in out_dict:
			real_dict[kay.trim_suffix("_PageItem")] = {}
		out_dict = real_dict
	
	return out_dict

func set_unlocked_skills_for_actor(actor:BaseActor, setting_skills:Dictionary):
	var actor_id = actor.Id
	var unlocked_skills = {}
	var always_skills = []
	#print("StoryState Set Skill: %s : %s" % [actor_id, setting_skills])
	var tree_data = get_skill_tree_data_for_actor(actor)
	var items_to_move = {
		"AddToInventory":[],
		"RemoveFromInventory":[],
		"RemoveFromPlayer":{actor:[]}
	}
	var not_unlocked_page_keys = []
	var all_page_keys = []
	var x_index = -1
	var y_index = -1
	for row in tree_data:
		y_index+= 1
		for node_data in row:
			x_index+= 1
			if node_data.get("Spacer", false):
				continue
			var skill_node_key = node_data.get("SkillNodeKey")
			if !skill_node_key:
				printerr("StoryState.set_unlocked_skills_for_actor: Miss SkillNodeKey in Skill Tree for %s at (%s, %s)" %[actor.Id, x_index, y_index])
				continue
			var page_list = []
			# Paired Node
			if node_data.keys().has("PairType"):
				page_list = node_data.get("Pages")
			# Single Node
			else:
				page_list = [node_data.get("PageKey")] 
			
			for page_index in range(page_list.size()):
				var page_key = page_list[page_index]
				if !page_key:
					continue
				all_page_keys.append(page_key)
				var is_unlocked = ( 
						node_data.get("AlwaysUnlocked", false)  # Always Unlocked Pages
						or setting_skills.keys().has(skill_node_key) # Skill is unlocked
					)
				# "Or" paired skills
				if setting_skills.keys().has(skill_node_key) and node_data.get("PairType", "").to_lower() == "or":
					is_unlocked = setting_skills[skill_node_key].get("Index", -1) == page_index
					
				# Add Unlocked and Always skills to list
				if is_unlocked:
					if node_data.get("AlwaysUnlocked"):
						always_skills.append(skill_node_key)
					else:
						unlocked_skills[skill_node_key] = setting_skills[skill_node_key]
				else:
					not_unlocked_page_keys.append(page_key)
	
	for page_key in all_page_keys:
		var has_page_in_book = actor.pages.list_items_with_key(page_key).size() > 0
		var has_page_in_inventory = PlayerInventory.get_item_stack_count(page_key) > 0
		
		var item_inst:BasePageItem = ItemLibrary.get_static_inst_of_item(page_key)
		var held_by_other_actor:BaseActor = null
		if item_inst.is_shareble(): # Check other actors
			for other_actor:BaseActor in list_party_actors():
				if other_actor == actor:
					continue
				if other_actor.pages.list_items_with_key(page_key).size() > 0:
					held_by_other_actor = other_actor
					break
				
		if page_key == "HaloOfLight_PageItem":
			var t = true
		# Is Unlocked
		if not not_unlocked_page_keys.has(page_key):
			# Mark to add to inventory
			if( not has_page_in_book and not has_page_in_inventory
				and not held_by_other_actor):
				items_to_move["AddToInventory"].append(page_key)
		# Add or remove item from player inventory or actor pages
		# If not unlocked, find where page is and log it to remove
		else:
			if has_page_in_book:
				items_to_move["RemoveFromPlayer"][actor].append(page_key)
			elif has_page_in_inventory:
				items_to_move["RemoveFromInventory"].append(page_key)
			# Not in book or inventory, must be on other actor
			elif held_by_other_actor:
				if not items_to_move["RemoveFromPlayer"].keys().has(held_by_other_actor):
					items_to_move["RemoveFromPlayer"][held_by_other_actor] = []
				items_to_move["RemoveFromPlayer"][held_by_other_actor].append(page_key)
						
	# This need to be set before we start triggering recaches by moving items
	_party_skills_data[actor_id] = {
		"Unlocked": unlocked_skills,
		"Always": always_skills
	}
	
	for page_key in items_to_move["AddToInventory"]:
		PlayerInventory.add_item(page_key)
	for remove_from_actor:BaseActor in items_to_move["RemoveFromPlayer"].keys():
		for page_key in items_to_move["RemoveFromPlayer"][remove_from_actor]:
			var items = remove_from_actor.pages.list_items_with_key(page_key)
			for item in items:
				ItemHelper.try_delete_item_from_holder(item, remove_from_actor)
	
	for page_key in items_to_move["RemoveFromInventory"]:
			var item = ItemLibrary.get_item(page_key)
			PlayerInventory.delete_item_from_inventory(item)
	title_skills_changed.emit()

func get_runtime_untix_time()->float:
	var val = _total_play_time + (Time.get_unix_time_from_system() - _session_start_unix_time)
	return val

func build_save_data()->Dictionary:
	var out_data = {}
	out_data['Money'] = _money
	out_data['StoryId'] = story_id
	out_data['StoryStageIndex'] = _story_stage_index
	out_data['Actors'] = ActorLibrary.Instance.build_save_data()
	out_data['PartyActors'] = _party_actor_ids
	out_data['PlayerInventory'] = PlayerInventory.build_save_data()
	#out_data['Items'] = ItemLibrary.Instance.build_save_data()
	out_data['RunTime'] = _total_play_time + (Time.get_unix_time_from_system() - _session_start_unix_time)
	out_data['StoryFlags'] = _story_flags.duplicate(true)
	out_data['Encounters'] = _encountered_actors
	out_data['PartySkillData'] = _party_skills_data
	return out_data

func load_save_data(data:Dictionary):
	#if !Instance: Instance = StoryState.new()
	purge_game()
	
	story_id = data['StoryId']
	save_id = data['SaveId']
	_story_stage_index = data.get('StoryStageIndex', 0)
	_money = data.get("Money", 0)
	_story_flags = data.get("StoryFlags", {}).duplicate(true)
	ItemLibrary.load_items(data.get("Items", {}))
	
	
	_party_actor_ids = data.get("PartyActors", [])
	var actors_data = data.get("Actors", {})
	ActorLibrary.load_actors(actors_data)
	
	var inv_data = data['PlayerInventory']
	PlayerInventory.load_save_data(inv_data)
	
	_encountered_actors = data.get("Encounters", {})
	_party_skills_data = data.get("PartySkillData", {})
	_total_play_time = data.get("RunTime", 0)
	_session_start_unix_time = Time.get_unix_time_from_system()

func get_location()->String:
	var data = StatcStoryStages.get_stage_data(_story_stage_index)
	return data.get("Location", "")

func set_story_flag(key:String, val):
	_story_flags[key] = val

func get_story_flag(key:String, default=null):
	if _story_flags.keys().has(key):
		return _story_flags[key]
	return default

func get_current_money()->int:
	return _money

func spend_money(cost:int):
	_money = max(0, _money - cost)
	money_changed.emit()

func add_money(val:int):
	_money = max(0, _money + val)
	money_changed.emit()

func purge_game():
	EffectLibrary.purge_effects()
	ActorLibrary.purge_actors()
	ItemLibrary.purge_items()
	PlayerInventory.clear_items()
	story_id = null
	_party_actor_ids = []
	_story_stage_index = 0
	_story_flags.clear()
	_total_play_time = 0
	_encountered_actors.clear()
	_party_skills_data.clear()
