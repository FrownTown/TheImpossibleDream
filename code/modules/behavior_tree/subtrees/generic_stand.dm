/datum/behavior_tree/node/subtree/generic_stand/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, seconds_per_tick)
	var/mob/living/living_pawn = controller.pawn
	if(!living_pawn.npc_stand_wanted(seconds_per_tick))
		return
	controller.queue_behavior(/bt_behavior/stand)
	return SUBTREE_RETURN_FINISH_PLANNING


/bt_behavior/stand/perform(seconds_per_tick, datum/behavior_tree/node/parallel/root/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.stand_up()
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED
