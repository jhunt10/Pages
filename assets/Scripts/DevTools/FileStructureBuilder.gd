class_name FileStructureBuilder







static func DoThing():
	print("\nSanity Check")
	#format_def_files()
	#update_def_files()
	#tags_check()
	#everything_to_csv()
	#build_mermaid_def_chart()
	#create_class_def_files("Rogue")
	#rename_test_files()
	#output_descriptions()
	#intake_descriptions()
	#build_gd_tree()
	search_files()
	pass

static func search_files():
	var sufixes = ["_PageDefs", "_ItemDefs", "_ActorDefs", "_EffectDefs"]
	#var files = BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".def")
	#files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".json"))
	var defs = BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".def")
	var jsons = BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".json")
	var matches = []
	var to_delete = []
	var to_check = []
	var old_no_ext = []
	var new_no_ext = []
	for file:String in jsons:
		var no_ext = file.trim_suffix(".json")
		new_no_ext.append(no_ext)
	
	for file in defs:
		var no_ext = file.trim_suffix(".def")
		if new_no_ext.has(no_ext):
			to_delete.append(no_ext)
		else:
			to_check.append(no_ext)
	
	print(to_delete)
	print("\n\n")
	print(to_check)
	#for file in to_delete:
		#var file_path = file + ".def"
		#DirAccess.remove_absolute(file_path)
		
	#for file:String in files:
		#var match_sufix = false
		#var file_name = file.trim_suffix(".def")
		#if file.ends_with(".def"):
			#defs.append(file_name)
		##for suf in sufixes:
			##if file_name.ends_with(suf):
				##match_sufix = true
				##break
		##if not match_sufix:
			##print(file)
			##bad_files.append(file)
		#if file.ends_with(".json"):
			#jsons.append(file.trim_prefix(".json"))
		##else:
			##good_files.append(file)
	#for file_name in defs:
		#print(file_name)
		#if jsons.has(file_name):
			#good_files.append(file_name)
		#else:
			#bad_files.append(file_name)
	#print("Good Count: " + str(good_files.size()))
	#print("Bad Count: " + str(bad_files.size()))
	#print(defs)
	#print(jsons)
	#for file:String in good_files:
		#var dest_file = file.replace(".def", ".json")
		#DirAccess.copy_absolute(file, dest_file)
	#var json_files = BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".json")
	#for file:String in json_files:
		#print(file)
	#print("Count: " + str(json_files.size()))

## Get all tags from everything and output tags that aren't in TagsDef 
static func tags_check():
	var all_defs = get_all_defs()
	var known_tags = TagsLibrary.list_all_tags()
	
	var unknown_tags = []
	for def_key:String in all_defs:
		var def = all_defs[def_key]
		var object_tags = def.get("#ObjDetails", {}).get("Tags", [])
		var effect_added_tags = def.get("EffectData", {}).get("EffectDetails", {}).get("AddTagsToActor", [])
		TagHelper.merge_lists(object_tags, effect_added_tags)
		var passive_page_tags = def.get("PageData", {}).get("AddTags", [])
		TagHelper.merge_lists(object_tags, passive_page_tags)
		
		for tag in object_tags:
			if not known_tags.has(tag) and not unknown_tags.has(tag):
				unknown_tags.append(tag)
	print("Unknown Tags")
	print(unknown_tags)
	

static func output_descriptions():
	var all_defs = get_all_defs()
	var desciption_mapping = {}
	for def_key:String in all_defs:
		var def = all_defs[def_key]
		var description = def.get("#ObjDetails", {}).get("Description", "")
		desciption_mapping[def_key] = description
	
	
	var save_path = "C:\\Users\\johnn\\Documents\\Repos\\Pages\\ObjectDefs\\Descriptions.json"
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)
	print("Saving File: " + save_path)
	save_file.store_string(JSON.stringify(desciption_mapping))
	save_file.close()

static func intake_descriptions():
	var description_file = FileAccess.open("C:\\Users\\johnn\\Documents\\Repos\\Pages\\ObjectDefs\\Descriptions.json", FileAccess.READ)
	var description_text:String = description_file.get_as_text()
	description_file.close()
	var descriptions:Dictionary = JSON.parse_string(description_text)
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".def"))
	for file_path in files:
		## Open File
		var file = FileAccess.open(file_path, FileAccess.READ)
		var text:String = file.get_as_text()
		file.close()
		## Update Defs
		var defs:Dictionary = JSON.parse_string(text)
		for def_key in defs:
			var def:Dictionary = defs[def_key]
			if def.keys().has("#ObjDetails"):
				def['#ObjDetails']['Description'] = descriptions[def_key]
		## Save File
		var save_file = FileAccess.open(file_path, FileAccess.WRITE)
		save_file.store_string(JSON.stringify(defs))
		save_file.close()

static func everything_to_csv():
	if !ItemLibrary.Instance:
		ItemLibrary.new()
		print("Newed up Item Libary]")
	else:
		ItemLibrary.Instance.reload()
	if !ActorLibrary.Instance:
		ActorLibrary.new()
	else:
		ActorLibrary.Instance.reload()
	var all_defs = ItemLibrary.Instance._object_defs
	for key in ActorLibrary.Instance._object_defs.keys():
		all_defs[key] = ActorLibrary.Instance._object_defs[key]
	var out_lines = [",".join([
		"Group",
		"LoadPath",
		"Key",
		"DisplayName",
		"Taxonomy",
		"Script",
	])]
	var groups = {}
	for def_key in all_defs.keys():
		var def = all_defs[def_key]
		var taxonomy = def.get("#ObjDetails",{}).get("Taxonomy", [])
		var group = "Unknown"
		if taxonomy.size() > 0:
			group = taxonomy[0]
			if group == 'Item' and taxonomy.size() > 1:
				group = taxonomy[1]
			if group == 'Page' and taxonomy.size() > 2:
				group = taxonomy[2]
		var load_path:String = def.get("#LoadPath", "")
		var file_name = load_path.get_file()
		if file_name.begins_with("Soldier"):
			group = "Soldier"
		if file_name.begins_with("Rogue"):
			group = "Rogue"
		if file_name.begins_with("Priest"):
			group = "Priest"
		if file_name.begins_with("Mage"):
			group = "Mage"
		
		if not groups.keys().has(group):
			groups[group] = {}
		groups[group][def_key] = def
	for group_key in groups.keys():
		if group_key == "Equipment":
			continue
		if group_key == "Supply":
			continue
		var group = groups[group_key]
		for def_key in group.keys():
			var def = all_defs[def_key]
			var script_path:String = def.get("!ObjectScript", "")
			var display_name = def.get("#ObjDetails",{}).get("DisplayName")
			var taxonomy = def.get("#ObjDetails",{}).get("Taxonomy", [])
			taxonomy = "\"" + str(taxonomy).replace("\"", '').replace(", ", "|") + "\""
			var description = def.get("#ObjDetails",{}).get("Description")
			var script_name = script_path.get_file()
			var load_path:String = def.get("#LoadPath", "")
			out_lines.append(",".join([
				group_key,
				load_path.get_file(),
				def_key,
				display_name, 
				taxonomy,
				script_name,
			]))
	
	var save_path = "C:\\Users\\johnn\\Documents\\Repos\\Pages\\notes\\all_objects.csv"
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)
	print("Saving File: " + save_path)
	save_file.store_string("\n".join(out_lines))
	save_file.close()
	


static func page_defs_to_csv():
	if !ItemLibrary.Instance:
		ItemLibrary.new()
	else:
		ItemLibrary.Instance.reload()
	var all_defs = ItemLibrary.Instance._object_defs
	var out_lines = [",".join([
		"PageKey",
		"Title",
		"DisplayName",
		"Script",
		"AmmoType",
		"AmmoCost",
		"AmmoClip",
		"AccMod",
		#"Description",
		"AtkStat",
		"AtkPwrBase",
		"AtkPwrRange",
		"AtkPwrScale",
		"BaseDamage",
		"DamageType",
	])]
	for def_key in all_defs.keys():
		var def = all_defs[def_key]
		var script_path:String = def.get("!ObjectScript", "")
		var taxonomy = def.get("#ObjDetails",{}).get("Taxonomy", [])
		
		if not taxonomy.has("Page"):
			continue
		
		var action_data = def.get("ActionData", {})
		
		var display_name = def.get("#ObjDetails",{}).get("DisplayName")
		var description = def.get("#ObjDetails",{}).get("Description")
		var source_title = def.get("PageData",{}).get("SourceTitle")
		var script_name = script_path.get_file()
		
		var ammo_data = action_data.get("AmmoData", {})
		var ammo_type = ammo_data.get("AmmoType", "")
		var ammo_cost = ammo_data.get("Cost","")
		var ammo_clip = ammo_data.get("Clip","")
		
		var attack_details = action_data.get("AttackDetails", {})
		var acc_mod = attack_details.get("AccuracyMod", "")
		var damage_datas = action_data.get("DamageDatas", {})
		var damage_data = {}
		if damage_datas.size() > 1:
			printerr("MultIDamage Page: " + def_key)
		if damage_datas.size() == 1:
			damage_data = damage_datas.values()[0]
		
		out_lines.append(",".join([
			def_key,
			source_title, 
			display_name, 
			script_name,
			ammo_type, 
			ammo_cost,
			ammo_clip,
			acc_mod,
			#description
			damage_data.get("AtkStat", ""),
			damage_data.get("AtkPwrBase", ""),
			damage_data.get("AtkPwrRange", ""),
			damage_data.get("AtkPwrScale", ""),
			damage_data.get("BaseDamage", ""),
			damage_data.get("DamageType", ""),
		]))
	
	var save_path = "C:\\Users\\johnn\\Documents\\Repos\\Pages\\notes\\pages.csv"
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)
	print("Saving File: " + save_path)
	save_file.store_string("\n".join(out_lines))
	save_file.close()


# sufix = [PageDefs | ItemDefs | ...]
static func get_all_defs(sufix:String='')->Dictionary:
	var defs_dict = {}
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", sufix+".def"))
	var keys = []
	for file:String in files:
		var defs = parse_def_file(file)
		for def_key:String in defs.keys():
			defs_dict[def_key] = defs[def_key]
	#print(defs_dict.keys())
	return defs_dict


static func get_all_gd_scripts()->Array:
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://", ".gd"))
	return files

static func build_gd_tree():
	var files = get_all_gd_scripts()
	var godot_classes = {
		"Node":{"!ParentKey":"" },
		"Node2D":{"!ParentKey":"Node" },
		"Sprite2D":{"!ParentKey":"Node2D" },
		"Camera2D":{"!ParentKey":"Node2D" },
		"Control":{"!ParentKey":"Node" },
		"Container":{"!ParentKey":"Control" },
		"HBoxContainer":{"!ParentKey":"Container" },
		"BoxContainer":{"!ParentKey":"Container" },
		"VBoxContainer":{"!ParentKey":"Container" },
		"CenterContainer":{"!ParentKey":"Container" },
		"Button":{"!ParentKey":"Control" },
		"TextureButton":{"!ParentKey":"Button" },
		"RichTextLabel":{"!ParentKey":"Control" },
		"ColorRect":{"!ParentKey":"Control" },
		"LineEdit":{"!ParentKey":"Control" },
		"TabBar":{"!ParentKey":"Control" },
		"NinePatchRect":{"!ParentKey":"Control" },
		"TextureRect":{"!ParentKey":"Control" },
		"OptionButton":{"!ParentKey":"Button"}
	}
	var classes = godot_classes.duplicate(true)
	for file_path:String in files:
		var file = FileAccess.open(file_path, FileAccess.READ)
		var text:String = file.get_as_text()
		var lines = text.split("\n")
		var class_name_val = ""
		var parent_name = ""
		for line:String in lines:
			if line.begins_with("class_name"):
				class_name_val = line.trim_prefix("class_name ")
			if line.begins_with("extends"):
				parent_name = line.trim_prefix("extends ")
			if line.begins_with("func"):
				break
		if class_name_val:
			classes[class_name_val] = {
				"File": file_path,
				"!ParentKey": parent_name
			}
		if parent_name and not classes.keys().has(parent_name):
			classes[parent_name] = {
			}
	var relation_tree = build_def_relation_tree(classes)
	relation_tree['Node'] = {}
	relation_tree['BaseLoadObject'] = {}
	relation_tree = relation_tree
	var key_ids = []
	var mappings = []
	for key:String in relation_tree.keys():
		_rec_mermaid(key, relation_tree[key], classes, key_ids, mappings, godot_classes.keys())
	var out_str = "flowchart LR\n"
	for id in key_ids:
		out_str += "\t" + id + "\n"
	for map in mappings:
		out_str += "\t" + map + "\n"
	
	print(out_str)
	#print(relation_tree)


static func build_mermaid_def_chart():
	var all_defs = get_all_defs()
	var def_tree = build_def_relation_tree(all_defs)
	var key_ids = []
	var mappings = []
	for key:String in def_tree.keys():
		_rec_mermaid(key, def_tree[key], all_defs, key_ids, mappings)
	var out_str = "flowchart LR\n"
	for id in key_ids:
		out_str += "\t" + id + "\n"
	for map in mappings:
		out_str += "\t" + map + "\n"
	
	print(out_str)

static func _rec_mermaid(def_key:String, def_tree_branch:Dictionary, all_defs:Dictionary, key_ids:Array, mappings:Array, extra = null):
	var def = all_defs[def_key]
	var id_val = ''
	if def.keys().has("#ObjDetails"):
		id_val = ("%s[\"'%s\n%s'\"]" % [def_key.trim_prefix("#"), def_key, def.get("#ObjDetails", {}).get("DisplayName", "NO NAME")])
	else:
		if extra.has(def_key): # Is Godot Class
			id_val = ("%s(\"%s\n%s\")" % [def_key.trim_prefix("#"), def_key, "Godot Class"])
		else:
			id_val = ("%s[\"%s\"]" % [def_key.trim_prefix("#"), def_key.capitalize()])
	key_ids.append(id_val)
	var parent_key = def.get("!ParentKey", null)
	if parent_key:
		var mapping_val = ("%s --> %s" % [parent_key.trim_prefix("#"), def_key.trim_prefix("#")])
		mappings.append(mapping_val)
	for sub_key in def_tree_branch.keys():
		_rec_mermaid(sub_key, def_tree_branch[sub_key], all_defs, key_ids, mappings, extra)
	pass
	

static func build_def_relation_tree(all_defs:Dictionary = {})->Dictionary:
	var tree_dict = {}
	if all_defs.size() == 0:
		all_defs = get_all_defs()
	for def_key in all_defs.keys():
		_rec_build_parent_chain
		var def = all_defs[def_key]
		var parent_chain = _rec_build_parent_chain(def, all_defs)
		# No parent 
		if parent_chain.size() == 0:
			tree_dict[def_key] = {}
		# Has Parent
		else:
			parent_chain.append(def_key)
			var working_dict = tree_dict
			for key:String in parent_chain:
				if not working_dict.keys().has(key):
					working_dict[key] = {}
				working_dict = working_dict[key]
	return tree_dict

static func _rec_build_parent_chain(def:Dictionary, all_defs:Dictionary)->Array:
	var parent_key = def.get("!ParentKey", null)
	if not parent_key:
		return []
	var parent_def = all_defs.get(parent_key)
	if not parent_def:
		return []
	var parent_chain = _rec_build_parent_chain(parent_def, all_defs)
	parent_chain.append(parent_key)
	return parent_chain
	
			

static func create_class_def_files(thing_name:String):
	var base_file_path = "res://ObjectDefs/ClassDefs/"
	var class_dir_path = base_file_path.path_join(thing_name)
	DirAccess.make_dir_absolute(class_dir_path)
	
	# Actors Dir
	if true:
		var main_dir_path = class_dir_path.path_join("Actors")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "Actors_ActorDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)
	
	# Pages Dir
	if true:
		var main_dir_path = class_dir_path.path_join("Pages")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "ActionPages_ActionDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		
		#def_file_path = main_dir_path.path_join(thing_name + "ActionPages_ItemDefs.json")
		#def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		#def_file.store_string("[\n\n]")
		#def_file.close()
		
		def_file_path = main_dir_path.path_join(thing_name + "PassivePages_ItemDefs.json")
		def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)
	
	# Effects Dir (Under Pages so they can share Icons)
	if true:
		var main_dir_path = class_dir_path.path_join("Pages").path_join("Effects")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "PagesEffects_EffectDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)

	
	var items_dir_path = class_dir_path.path_join("Items")
	DirAccess.make_dir_absolute(items_dir_path)
	var supplies_dir_path = items_dir_path.path_join("Supplies")
	DirAccess.make_dir_absolute(supplies_dir_path)
	var equipment_dir_path = items_dir_path.path_join("Equipment")
	DirAccess.make_dir_absolute(equipment_dir_path)
	
	# Armor Dir
	if true:
		var main_dir_path = equipment_dir_path.path_join("Armor")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "Armor_ItemDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)
	
	# Weapons Dir
	if true:
		var main_dir_path = equipment_dir_path.path_join("Weapons")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "Weapons_ItemDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)
	
	# BooksBagsTrinkets Dir
	if true:
		var main_dir_path = equipment_dir_path.path_join("BooksBagsTrinkets")
		DirAccess.make_dir_absolute(main_dir_path)
		var def_file_path = main_dir_path.path_join(thing_name + "BooksBagsTrinkets_ItemDefs.json")
		var def_file = FileAccess.open(def_file_path, FileAccess.WRITE)
		def_file.store_string("[\n\n]")
		def_file.close()
		var spites_dir_path = main_dir_path.path_join("Sprites")
		DirAccess.make_dir_absolute(spites_dir_path)
		
static func get_def_class_type(file_name, other_files)->String:
	var obj_type = ''
	if file_name.contains("_ActorDefs."):
		obj_type = "Actor"
	elif file_name.contains("_EffectDefs."):
		obj_type = "Effect"
	elif file_name.contains("_ActionDefs."):
		obj_type = "Action"
	elif file_name.contains("_ItemDefs."):
		var would_be_action_name = file_name.replace("ItemDefs", "ActionDefs")
		var match_actions =  ''
		for f:String in other_files:
			if f.get_file() == would_be_action_name:
				match_actions = f
				break
		if match_actions != '' or file_name.contains("PassivePages"):
			obj_type = 'Page'
		else: 
			obj_type = 'Item'
	return obj_type



static func scan_def_props():
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", "Defs.def"))
	var objs_to_props = {}
	for file:String in files:
		var file_name = file.get_file()
		var obj_type = get_def_class_type(file_name, files)
		if obj_type != "Actor":
			continue
		if not objs_to_props.has(obj_type):
			objs_to_props[obj_type] = {}
		for new_prop in scan_props(file):
			if not objs_to_props[obj_type].has(new_prop):
				objs_to_props[obj_type][new_prop] = []
			objs_to_props[obj_type][new_prop].append(file_name)
	for key in objs_to_props.keys():
		print("\n"+key)
		for val in objs_to_props[key].keys():
			print(val + ": " + str(objs_to_props[key][val].size()))
	print(objs_to_props)


static func scan_props(file_path)->Array:
	var file = FileAccess.open(file_path, FileAccess.READ)
	var text:String = file.get_as_text()
	var data = JSON.parse_string(text)
	var out_list = []
	if data is Dictionary:
		data = data.values()
	for obj in data:
		if not obj is Dictionary:
			continue
		for key in obj.keys():
			if not out_list.has(key):
				out_list.append(key)
	return out_list

static func rename_test_files():
	var dir_path = "C:\\Users\\johnn\\Documents\\Repos\\Pages\\ObjectDefs\\Items\\Equipment\\Weapons\\Sprites"
	var  files = BaseLoadObjectLibrary._search_for_files(dir_path, ".png")
	var dir : DirAccess = DirAccess.open(dir_path)
	for file:String in files:
		if file.contains(".png_Icon.png"):
			print("Renaming: " + file)
			var file_name = file.get_file()
			#if not file_name.ends_with("_WeaponSprite.png"):
				#file_name += "_Icon.png"
			#file_name = "Base"+file_name
			file_name = file_name.replace(".png_Icon.png", "_Icon.png")
			dir.rename(file, dir_path.path_join(file_name))
	

static func parse_def_file(file_path)->Dictionary:
	var file = FileAccess.open(file_path, FileAccess.READ)
	var text:String = file.get_as_text()
	var data = JSON.parse_string(text)
	return data

static func get_frame_timing_from_files():
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", "PageDefs.def"))
	var frames_to_scripts = []
	for val in range(24):
		frames_to_scripts.append([])
	var keys = []
	for file:String in files:
		var defs = parse_def_file(file)
		for def_key:String in defs.keys():
			keys.append(def_key)
			var sub_actions = defs[def_key].get("ActionData", {}).get("SubActions", {})
			for sub_act in sub_actions.values():
				var script:String = sub_act.get("!SubActionScript", "")
				script = script.get_file()
				var frame:int = sub_act.get("#FrameIndex", 0)
				if not frames_to_scripts[frame].has(script):
					frames_to_scripts[frame].append(script)
					
	print(frames_to_scripts)
	#print(keys)

static func get_common_props_in_files():
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", ".def"))
	var common_def = {}
	var keys = []
	for file:String in files:
		var defs = parse_def_file(file)
		for def_key:String in defs.keys():
			keys.append(def_key)
			var def_props = _rec_dic_to_keys(defs[def_key])
			deep_merge_dicts(common_def, def_props)
	print(common_def)
	#print(keys)

static var known_keyed_dictionary_suffixes:Array:
	get:
		return [
			"SubActions",
			"Datas",
			"Mods",
			"Params"
		]

## Return a nested Dictionary of Key to Property Type 
static func _rec_dic_to_keys(dict):
	if not dict is Dictionary:
		return {}
	var out_dict = {} 
	# Filter SubActions
	if dict.keys().has("!SubActionScript"):
		if dict['!SubActionScript'] != "res://assets/Scripts/Actions/SubActions/Targeting/SubAct_GetTarget.gd":
			return {}
	for key:String in dict.keys():
		var val = dict[key]
		if val is Dictionary:
			# Check if it's something with distinct keys like "StatMods":{"AtkMod":{}, "DefMod":{}}
			var is_sub_dict = false
			for sufix in known_keyed_dictionary_suffixes:
				if key.ends_with(sufix):
					is_sub_dict = true
				
			if is_sub_dict:
				var merged_sub_dict = {}
				for sub_key in val.keys():
					var sub_dict = val[sub_key]
					var sub_dict_props = _rec_dic_to_keys(sub_dict)
					deep_merge_dicts(merged_sub_dict, sub_dict_props)
				var false_key = "#"+key+"_KEY"
				var val_dict = {}
				val_dict[false_key] = merged_sub_dict
				out_dict[key] = val_dict
			else:
				out_dict[key] = _rec_dic_to_keys(val)
		else:
			out_dict[key] = type_string(typeof(val))
	return out_dict

static func deep_merge_dicts(main:Dictionary, other:Dictionary):
	for key:String in other.keys():
		var val = other[key]
		if not main.keys().has(key):
			main[key] = val
		else: # Main has Key
			if val is Dictionary:
				deep_merge_dicts(main[key], val)








const DefVersion = "1"

# Throw stuff in here to be printed after the update (or while deving update)
static var print_data_cache:Dictionary = {}

static func format_def_files():
	var files = []
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", "Defs.def"))
	for file_path:String in files:
		# Read File
		var file = FileAccess.open(file_path, FileAccess.READ)
		var text:String = file.get_as_text()
		file.close()
		
		var defs = JSON.parse_string(text)
		
		# Write File
		var save_file = FileAccess.open(file_path, FileAccess.WRITE)
		save_file.store_string(JSON.stringify(defs, "\t"))
		save_file.close()
		print("Formated File: " + file_path)

# Dynamic Func for applying update_def(..)
static func update_def_files():
	var files = []
	
################### UPDATE ME ############################
	SAVE_DEF_UPDATE = false
	files.append_array(BaseLoadObjectLibrary._search_for_files("res://ObjectDefs/", "_PageDefs.def"))
##########################################################
	
	
	if SAVE_DEF_UPDATE:
		print("\n Updating Files:")
	else:
		print("\n (NOT) Updating Files:")
	print_data_cache.clear()
	for file:String in files:
		update_def_file(file)
	print(print_data_cache)

# Dynamic Func for applying update_def(..)
static func update_def_file(file_path:String):
	var file = FileAccess.open(file_path, FileAccess.READ)
	var text:String = file.get_as_text()
	file.close()
	var new_defs = {}
	var old_defs:Dictionary = JSON.parse_string(text)
	
	if not should_update(file_path, old_defs):
		return
	var new_file_name = file_path.get_file()
	new_file_name = update_file_name(file_path, new_file_name, old_defs)
	#print(file_path)
	var path = file_path.get_base_dir()
	for old_def_key in old_defs.keys():
		var key_and_def = update_def(file_path, old_def_key, old_defs[old_def_key])
		var new_key = key_and_def[0]
		var new_def = key_and_def[1]
		if key_and_def.size() > 2:
			new_file_name = key_and_def[2]
		new_defs[new_key] = new_def
	var save_path = path.path_join(new_file_name)
	if SAVE_DEF_UPDATE:
		var save_file = FileAccess.open(save_path, FileAccess.WRITE)
		print("Saving File: " + save_path)
		save_file.store_string(JSON.stringify(new_defs))
		save_file.close()
		if save_path != file_path:
			print("Deleting File: " + file_path)
			DirAccess.remove_absolute(file_path)
	else:
		var old_file_name = file_path.get_file()
		if old_file_name != new_file_name:
			print(old_file_name + "\t>\t" +save_path)

static var SAVE_DEF_UPDATE = false


static func should_update(old_file_path:String, defs:Dictionary)->bool:
	var is_pages = false
	for def in defs.values():
		var object_script = def.get("!ObjectScript", "")
		if (object_script == "res://assets/Scripts/Items/Pages/PageItemAction.gd"
			or object_script == "res://assets/Scripts/Items/Pages/PageItemPassive.gd"):
				is_pages = true
	return is_pages

# Template
static func _update_def(file_path:String, def_key:String, def:Dictionary)->Array:
	var object_script = def.get("!ObjectScript", "")
	if not (object_script == "res://assets/Scripts/Items/Pages/PageItemAction.gd"
		or object_script == "res://assets/Scripts/Items/Pages/PageItemPassive.gd"):
			return [def_key, def]
	return [def_key, def]


static func update_file_name(old_file_path:String, old_file_name:String, defs:Dictionary)->String:
	return old_file_name
	#var base_file_name = old_file_name.replace("Pages", "").replace("_ItemDefs.def", "")
	#if old_file_path.contains("ClassDefs") and (base_file_name.ends_with("Passive") or base_file_name.ends_with("Action")):
		#base_file_name += "s"
	#return base_file_name + "_PageDefs.def"
		

# Rebasing Pages to BaseItem (not Equipment), moving EquipmentData under PageData
static func update_def(file_path:String, def_key:String, def:Dictionary)->Array:
	var object_script = def.get("!ObjectScript", "")
	if not (object_script == "res://assets/Scripts/Items/Pages/PageItemAction.gd"
		or object_script == "res://assets/Scripts/Items/Pages/PageItemPassive.gd"):
			print("Skipping " + def_key)
			return [def_key, def]
	
	var equipment_data = def.get("EquipmentData", {})
	if not print_data_cache.keys().has("EquipDataProps"):
		print_data_cache['EquipDataProps'] = []
	
	for key in equipment_data.keys():
		if not print_data_cache['EquipDataProps'].has(key):
			print_data_cache['EquipDataProps'].append(key)
	
	var page_data = def.get("PageData", {})
	if not print_data_cache.keys().has("PageDataProps"):
		print_data_cache['PageDataProps'] = []
	for key in page_data.keys():
		if not print_data_cache['PageDataProps'].has(key):
			print_data_cache['PageDataProps'].append(key)
	for prop_key in equipment_data.keys():
		page_data[prop_key] = equipment_data[prop_key]
	def.erase("EquipmentData")
	def.get("#ObjDetails", {}).get("Taxonomy", []).erase("Equipment")
	return [def_key, def]


static func update_def__old_taxonomy(file_path:String, def_key:String, def:Dictionary)->Array:
	var object_script = def.get("!ObjectScript", "")
	# [Actor, Effect, Item] 
	var object_type = ''
	var taxonomy = []
	match object_script:
		"res://assets/Scripts/Actors/BaseActor.gd":
			object_type = "Actor"
			taxonomy = ["Actor"]
			
		"res://assets/Scripts/Actors/Effects/BaseEffect.gd":
			object_type = "Effect"
			taxonomy = ["Effect"]
			
		"res://assets/Scripts/Items/BaseItem.gd":
			object_type = "Item"
			taxonomy = ["Item"]
			
		"res://assets/Scripts/Items/BagItems/BaseSupplyItem.gd":
			object_type = "Item"
			taxonomy = ["Item", "Supply"]
			
		"res://assets/Scripts/Items/BagItems/AmmoItem.gd":
			object_type = "Item"
			taxonomy = ["Item", "Supply", "Ammo"]
			
		"res://assets/Scripts/Items/BagItems/ConsumablePotion.gd":
			object_type = "Item"
			taxonomy = ["Item", "Supply", "Potion"]
			
		"res://assets/Scripts/Items/Equipment/BaseEquipmentItem.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment"]
		"res://assets/Scripts/Items/Equipment/BaseArmorEquipment.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Armor"]
		"res://assets/Scripts/Items/Equipment/BaseBagEquipment.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Bag"]
		"res://assets/Scripts/Items/Equipment/BaseQueEquipment.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Book"]
		"res://assets/Scripts/Items/Equipment/Tools/BaseWeaponEquipment.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Weapon"]
		"res://assets/Scripts/Items/Pages/BasePageItem.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Page"]
		"res://assets/Scripts/Items/Pages/PageItemAction.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Page", "Action"]
		"res://assets/Scripts/Items/Pages/PageItemPassive.gd":
			object_type = "Item"
			taxonomy = ["Item", "Equipment", "Page", "Passive"]
			
	if file_path.ends_with("EffectDefs.def"):
		object_type = "Effect"
		taxonomy = ["Effect"]
		object_script = "res://assets/Scripts/Actors/Effects/BaseEffect.gd"
	if file_path.ends_with("ActorDefs.def"):
		object_type = "Actor"
		taxonomy = ["Actor"]
		object_script = "res://assets/Scripts/Actors/BaseActor.gd"
		
	if !object_script:
		printerr("Missing Object Srcipt on '%s'>'%s' : %s" % [def_key, file_path])
	if !object_type or taxonomy.size() == 0:
		printerr("Unknown Script Type for '%s'>'%s': %s : %s" % [def_key, object_script, file_path])
	var object_details = def.get("#ObjDetails", {})
	
	
	if object_details.get("Tags", []).has("Title"):
		taxonomy = ["Item", "Equipment", "Page", "Title"]
	
	
	object_details["ObjectType"] = object_type
	object_details["Taxonomy"] = taxonomy
	if not def.has("!ObjectScript"):
		def["!ObjectScript"] = object_script
	if def.has("ItemDetails"):
		def['ItemData'] = def['ItemDetails']
		def.erase("ItemDetails")
	def.erase('#ObjectDetails')
	
	if taxonomy.has("Page"):
		var title = ''
		if file_path.contains("ClassDefs/Mage/"):
			title = "Mage"
		elif file_path.contains("ClassDefs/Priest/"):
			title = "Priest"
		elif file_path.contains("ClassDefs/Rogue/"):
			title = "Rogue"
		elif file_path.contains("ClassDefs/Soldier/"):
			title = "Soldier"
		
		var title_req = 'None'
		if title:
			title_req = 'Match'
		
		if def_key.ends_with("TitlePage"):
			title = def_key.trim_suffix("TitlePage")
			title_req = "None"
		var page_data = {
			"SourceTitle": title,
			"Requirments": {
				# [ None | Same | Inherate | Shared ]
				"TitleReq": title_req,
				"IncompatiblePages": [],
				"ConflictingPages": []
			}
		}
		def['PageData'] = page_data
	
	#print(def_key)
	return [def_key, def]


# First update function
static func update_def_json_file(object_type:String, file_path):
	var file = FileAccess.open(file_path, FileAccess.READ)
	var text:String = file.get_as_text()
	file.close()
	#var backup_file_path = file_path.replace(".json", "_backup.json")
	#var backup_file = FileAccess.open(backup_file_path, FileAccess.WRITE)
	#backup_file.store_string(text)
	#backup_file.close()
	
	var object_key_name = ''
	if object_type == 'Action':
		object_key_name = 'ActionKey'
	elif object_type == 'Actor':
		object_key_name = 'ActorKey'
	elif object_type == 'Effect':
		object_key_name = 'EffectKey'
	elif object_type == 'Page':
		object_key_name = 'ItemKey'
	elif object_type == 'Item':
		object_key_name = 'ItemKey'
	else:
		printerr("Unknown Object Type: " + object_type)
	
	
	var old_defs = {}
	if text.begins_with("["):
		var index = 0
		var old_arr:Array = JSON.parse_string(text)
		for val:Dictionary in old_arr:
			var key = val.get(object_key_name, '')
			if key == '':
				printerr("Failed to find '%s' on a def in %s." % [key, file_path])
				old_defs['NoKey' + str(index)] = val
				index += 1
			else:
				old_defs[key] = val
	
	# Order of Chars for Json Keys  !  #  $  %  &  (  )  *  +  ,  -  .  /  <  =  >  ?  @  ObjectName  _  |
	
	var new_defs = {}
	for key in old_defs.keys():
		var object_key = ''
		var old_def = old_defs[key].duplicate(true)
		var new_def = {}
		if object_type == 'Action':
			new_def["ActionData"] = {}
			old_def["_ObjectScript"] = "res://assets/Scripts/Items/Pages/PageItemAction.gd"
		if object_type == 'Page':
			old_def["_ObjectScript"] = "res://assets/Scripts/Items/Pages/PageItemPassive.gd"
		for prop_key in old_def.keys():
			var new_prop_key = prop_key
			## Skip old "ActionKey"
			if prop_key == object_key_name:
				continue
			if prop_key == "CanStack":
				continue
			if prop_key == "CostData":
				continue
			
			if prop_key == "ParentKey":
				new_prop_key = "!ParentKey"
			if prop_key == "Details":
				new_prop_key = "#ObjDetails"
			if prop_key == "_ObjectScript":
				new_prop_key = "!ObjectScript"
			
			if prop_key == "WeaponDetails":
				new_prop_key = "WeaponData"
			if prop_key == "EquipmentDetails":
				new_prop_key = "EquipmentData"
			if prop_key == "PageDetails":
				new_prop_key = "PageData"
			
			if prop_key == "TargetParameters":
				old_def[prop_key].erase("EffectsAllies")
				old_def[prop_key].erase("EffectsEnemies")
				
			
			if prop_key == "SubActions":
				var old_subacts = old_def[prop_key]
				var new_subacts = {}
				for frame_index in range(24):
					var arr = old_subacts.get(str(frame_index), [])
					var sub_index = 0
					for subact in arr:
						var sub_act_script = subact.get("SubActionScript", "????")
						var tokens = sub_act_script.split("/")
						var new_key:String = tokens[tokens.size()-1]
						new_key = new_key.trim_prefix("SubAct_").trim_suffix(".gd")
						if new_subacts.keys().has(new_key):
							new_key = new_key + str(frame_index) + str(sub_index)
						subact.erase("SubActionScript")
						new_subacts[new_key] = subact
						new_subacts[new_key]["!SubActionScript"] = sub_act_script
						new_subacts[new_key]["#FrameIndex"] = frame_index
						new_subacts[new_key]["#SubIndex"] = sub_index
						sub_index += 1
				new_def[prop_key] = new_subacts
				#print("SubActs: %s" % [new_subacts])
			else:
				#print("Not Sub Acts: %s" % [new_prop_key])
				new_def[new_prop_key] = old_def[prop_key]
		
		if object_type == "Action":
			if new_def.keys().has("UseEquipmentIcon"):
				if not new_def.keys().has("Preview"):
					new_def['Preview'] = {}
				new_def['Preview']['UseEquipmentIcon'] = new_def['UseEquipmentIcon']
				new_def.erase("UseEquipmentIcon")
			if new_def.keys().has("UseDynamicIcons"):
				if not new_def.keys().has("Preview"):
					new_def['Preview'] = {}
				new_def['Preview']['UseDynamicIcons'] = new_def['UseDynamicIcons']
				new_def.erase("UseDynamicIcons")
			
			var move_props = ["AttackDetails", "AmmoData", "DamageDatas", "EffectDatas", "MissileDatas", "Preview", "SubActions", "TargetParams", "ZoneDatas"]
			var action_data = {}
			for prop in move_props:
				var val = new_def.get(prop, null)
				if val:
					action_data[prop] = val
				new_def.erase(prop)
			new_def['ActionData'] = action_data
		
			if not new_def.keys().has("ItemDetails"):
				new_def['ItemDetails'] = {
					"Rarity": "Common",
					"Value": 50
				}
			new_def['ItemDetails']['ItemType'] = "Page"
		
		elif object_type == "Page":
			if not new_def.keys().has("PassiveData"):
				new_def['PassiveData'] = {}
			if new_def.keys().has("EffectKey"):
				new_def['PassiveData']['EffectKey'] = new_def['EffectKey']
				new_def.erase("EffectKey")
			
			var move_props = ["Requirments", "StatMods", "TargetMods", "DamageMods", "AmmoMods", "AttackMods"]
			var page_data = new_def.get("PageData", {})
			for prop in move_props:
				var val = new_def.get(prop, null)
				if val and page_data.has(prop):
					print("Prop Match: %s -> %s | %s" % [prop, page_data[prop], val])
				if val:
					page_data[prop] = val
				new_def.erase(prop)
			new_def['EquipmentData'] = page_data
			if new_def.keys().has("PageData"):
				new_def.erase("PageData")
			new_def['ItemDetails']['ItemType'] = "Page"
		
		
		
		elif object_type == "Effect":
			var move_props = ["StatMods", "EffectDetails", "SubEffects", "AmmoMods", "AttackMods", "NestedEffectDatas", "ZoneDatas", "DamageDatas", "DamageMods"]
			var effect_data = {}
			for prop in move_props:
				var val = new_def.get(prop, null)
				if val:
					effect_data[prop] = val
				new_def.erase(prop)
			new_def['EffectData'] = effect_data
		elif new_def.has("BaseActionCount"):
			var move_props = ["BaseActionCount", "BasePassiveCount", "PagesPerRound"]
			var sub_data = {}
			for prop in move_props:
				var val = new_def.get(prop, null)
				if val:
					sub_data[prop] = val
				new_def.erase(prop)
			new_def['BookData'] = sub_data
		
		if new_def.keys().has("ItemSlotsData"):
			if not new_def.keys().has("EquipmentData"):
				new_def['EquipmentData'] = {}
			new_def['EquipmentData']['ItemSlotsData'] = new_def['ItemSlotsData']
			new_def.erase("ItemSlotsData")
		

		new_def['_DefVersion'] = DefVersion
		new_defs[key] = new_def
	var new_file_path = file_path.replace(".json", ".def")#.replace(".json", "_new.json")
	if object_type == "Action":
		new_file_path = new_file_path.replace("_ActionDefs", "_ItemDefs")
	#print("Writing to: " + new_file_path)
	var meta_file = FileAccess.open(new_file_path, FileAccess.WRITE)
	meta_file.store_string(JSON.stringify(new_defs))
	meta_file.close()
	#DirAccess.remove_absolute(file_path)
