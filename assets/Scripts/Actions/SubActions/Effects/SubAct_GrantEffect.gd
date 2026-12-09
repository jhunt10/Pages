class_name SubAct_GrantEffect
extends BaseSubAction

func get_required_props()->Dictionary:
	return {
		"TargetKey": BaseSubAction.SubActionPropTypes.TargetKey,
		"EffectKey": BaseSubAction.SubActionPropTypes.EffectKey,
		"AutoApply": BaseSubAction.SubActionPropTypes.BoolVal
	}
## Returns Tags that are automatically added to the parent Action's Tags
func get_action_tags(_parent_action:PageItemAction, _subaction_data:Dictionary)->Array:
	var tags = ["Grant"]
	if _subaction_data.get("TargetKey", "") == "Self":
		tags.append("Self")
	var effect_key = get_effect_key(_parent_action, _subaction_data)
	var effect_tags = EffectLibrary.get_nested_tags_for_effect(effect_key)
	TagHelper.merge_lists(tags, effect_tags)
	return tags

func do_thing(parent_action:PageItemAction, subaction_data:Dictionary, que_exe_data,
				game_state:GameStateData, actor:BaseActor)->bool:
	
	#var turn_data = que_exe_data.get_current_turn_data()
	var target_key = subaction_data['TargetKey']
	var targets:Array = _find_target_effected_actors(parent_action, subaction_data, target_key, que_exe_data, game_state, actor)
	
	var effect_key = get_effect_key(parent_action, subaction_data)
	var effect_data = {}
	if subaction_data.has("EffectDataKey"):
		effect_data = parent_action.get_effect_data(subaction_data['EffectDataKey'])
		effect_key = effect_data.get("EffectKey", '')
	if effect_key == '':
		effect_key = subaction_data.get('EffectKey')
	#TODO: Resist chance
	if subaction_data.has('EffectData'):
		effect_data = subaction_data['EffectDataDef']
	var source_actor = parent_action.get_holding_actor()
	for target:BaseActor in targets:
		EffectHelper.create_effect(target, source_actor, effect_key, effect_data, game_state)
	return BaseSubAction.Success

## This exist because I was dumb and made two ways to reference effect key
func get_effect_key(parent_action:PageItemAction, subaction_data:Dictionary)->String:
	var effect_key = ''
	var effect_data = {}
	if subaction_data.has("EffectDataKey"):
		effect_data = parent_action.get_effect_data(subaction_data['EffectDataKey'])
		effect_key = effect_data.get("EffectKey", '')
	if effect_key == '':
		effect_key = subaction_data.get('EffectKey')
	return effect_key
