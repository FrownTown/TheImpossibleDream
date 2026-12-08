/datum/behavior_tree/node/subtree/generic_resist/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, seconds_per_tick)
	var/mob/living/living_pawn = controller.pawn
	if(!living_pawn.npc_resist_wanted(controller.blackboard[BB_RESISTING]))
		return
	controller.queue_behavior(/bt_behavior/resist)
	if(isliving(living_pawn.pulledby))
		controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, living_pawn.pulledby)
		controller.set_blackboard_key(BB_HIGHEST_THREAT_MOB, living_pawn.pulledby)
	// Planning goes on so the melee and kick subtrees after this one still fight back.


/bt_behavior/resist/perform(seconds_per_tick, datum/behavior_tree/node/parallel/root/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.ai_bb_set(BB_RESISTING, TRUE)
	living_pawn.npc_resist()
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED


/bt_behavior/resist/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, ...)
	. = ..()
	var/mob/living/living_pawn = controller.pawn
	if(!QDELETED(living_pawn))
		living_pawn.ai_bb_set(BB_RESISTING, SHOULD_RESIST(living_pawn))
