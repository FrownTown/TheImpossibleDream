/datum/behavior_tree/node/subtree/call_for_help

/datum/behavior_tree/node/subtree/call_for_help/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, seconds_per_tick)
	. = ..()
	var/mob/living/living_pawn = controller.pawn
	if(living_pawn.npc_help_wanted())
		controller.queue_behavior(/bt_behavior/call_for_help, BB_BASIC_MOB_CURRENT_TARGET)

/bt_behavior/call_for_help
	action_cooldown = 45 SECONDS
	behavior_flags = AI_BEHAVIOR_MOVE_AND_PERFORM | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION | AI_BEHAVIOR_EXECUTE_ALONGSIDE

/bt_behavior/call_for_help/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key)
	var/mob/living/living_pawn = controller.pawn
	if(!living_pawn.npc_call_for_help(controller.blackboard[target_key]))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED
