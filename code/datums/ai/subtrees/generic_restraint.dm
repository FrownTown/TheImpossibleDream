/datum/ai_planning_subtree/generic_break_restraints/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	var/mob/living/carbon/living_pawn = controller.pawn
	if(!iscarbon(living_pawn) || !living_pawn.npc_break_restraints_wanted(seconds_per_tick))
		return
	controller.queue_behavior(/datum/ai_behavior/break_restraints)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/break_restraints
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	action_cooldown = 45 SECONDS

/datum/ai_behavior/break_restraints/perform(seconds_per_tick, datum/ai_controller/controller)
	var/mob/living/carbon/living_pawn = controller.pawn
	return AI_BEHAVIOR_DELAY | (living_pawn.npc_break_restraints() ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)
