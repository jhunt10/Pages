class_name SubAct_DEV_KillAllEnemies
extends BaseSubAction

func get_required_props()->Dictionary:
	return {
		"TargetKey": BaseSubAction.SubActionPropTypes.TargetKey,
		"DamageKey": BaseSubAction.SubActionPropTypes.DamageKey
	}
## Returns Tags that are automatically added to the parent Action's Tags
func get_action_tags(_parent_action:PageItemAction, _subaction_data:Dictionary)->Array:
	return ["Attack", "_Dev_Action"]

func do_thing(parent_action:PageItemAction, _subaction_data:Dictionary, _que_exe_data,
				game_state:GameStateData, actor:BaseActor)->bool:
	var targets = []
	for check_actor:BaseActor in game_state.list_actors():
		if game_state.are_enemies(actor, check_actor):
			targets.append(check_actor)
		if check_actor is LeverActor:
			targets.append(check_actor)
	var tag_chain = SourceTagChain.new()\
			.append_source(SourceTagChain.SourceTypes.Actor, actor)\
			.append_source(SourceTagChain.SourceTypes.Action, parent_action)
	
	var damage_data = {
		"DevKillDamage":{
					"AtkPwrBase": 100,
					"AtkPwrRange": 0,
					"AtkStat": "Fixed",
					"BaseDamage": 5000,
					"DamageType": "RAW",
					"DamageVfxKey": "Pierce_DamageEffect",
					"DefenseType": "None"
				}
			}
	
	AttackHandler.handle_attack(
		actor, 
		targets,
		{
			"AccuracyMod": 100.0,
			"CanEvade": false,
			"CanBlock": false,
			"CanCrit": false
		}, 
		damage_data, 
		{}, 
		tag_chain, 
		game_state,
		true
	)
	
	
	#for target:BaseActor in targets:
		#DamageHelper.handle_attack(actor, target, damage_data, tag_chain, game_state)
	
	return BaseSubAction.Success
