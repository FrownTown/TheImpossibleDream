/datum/behavior_tree/node/subtree/kick_attack

/datum/behavior_tree/node/subtree/kick_attack/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, seconds_per_tick)
	. = ..()
	var/mob/living/pawn = controller.pawn
	if(!pawn.npc_kick_wanted(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
		return
	controller.queue_behavior(/bt_behavior/npc_kick_attack, BB_BASIC_MOB_CURRENT_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

/bt_behavior/npc_kick_attack
	action_cooldown = 0.5 SECONDS
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/bt_behavior/npc_kick_attack/setup(datum/behavior_tree/node/parallel/root/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(!target)
		return FALSE
	set_movement_target(controller, target)

/bt_behavior/npc_kick_attack/perform(seconds_per_tick, datum/behavior_tree/node/parallel/root/controller, target_key)
	var/mob/living/pawn = controller.pawn
	if(!pawn.npc_kick_perform(controller.blackboard[target_key]))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/bt_behavior/npc_kick_attack/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key)
	. = ..()
	if(!succeeded)
		controller.clear_blackboard_key(target_key)
