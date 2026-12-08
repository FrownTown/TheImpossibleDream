/datum/ai_planning_subtree/generic_wield/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/living_pawn = controller.pawn
	if(living_pawn.npc_wield_wanted())
		controller.queue_behavior(/datum/ai_behavior/wield_weapon)

/datum/ai_behavior/wield_weapon/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.npc_wield()
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED
