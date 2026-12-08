/datum/ai_planning_subtree/generic_stand/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/living_pawn = controller.pawn
	if(!living_pawn.npc_stand_wanted(seconds_per_tick))
		return
	controller.queue_behavior(/datum/ai_behavior/stand)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/stand/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.stand_up()
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED
