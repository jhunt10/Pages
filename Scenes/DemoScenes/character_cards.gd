extends Control

@export var soldier_node:ComplexActorNode
@export var rogue_node:ComplexActorNode
@export var mage_node:ComplexActorNode
@export var priest_node:ComplexActorNode
@export var hero_node:ComplexActorNode

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var soldier = ActorLibrary.create_actor("SoldierTemplate", {})
	soldier_node.set_actor(soldier)
	var rogue = ActorLibrary.create_actor("RogueTemplate", {})
	rogue_node.set_actor(rogue)
	var mage = ActorLibrary.create_actor("MageTemplate", {})
	mage_node.set_actor(mage)
	var priest = ActorLibrary.create_actor("PriestTemplate", {})
	priest_node.set_actor(priest)
	hero_node.set_actor(soldier)
	DeploymentHelper.merge_actors(soldier, rogue)
	DeploymentHelper.merge_actors(soldier, priest)
	DeploymentHelper.merge_actors(soldier, mage)
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
