/// Leap toward a distant target to close the gap. Mirrors the old npc_try_jump pre-AI-controller behavior.
/datum/ai_planning_subtree/leap_attack

/datum/ai_planning_subtree/leap_attack/SelectBehaviors(datum/ai_controller/controller, seconds_per_tick)
	. = ..()
	var/mob/living/carbon/human/pawn = controller.pawn
	if(!istype(pawn))
		return
	if(!pawn.npc_leap_wanted(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET], controller.movement_path))
		return
	controller.queue_behavior(/datum/ai_behavior/human_npc_leap, BB_BASIC_MOB_CURRENT_TARGET)

/datum/ai_behavior/human_npc_leap
	action_cooldown = 0.5 SECONDS
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/datum/ai_behavior/human_npc_leap/perform(delta_time, datum/ai_controller/controller, target_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	if(!controller.can_move())
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | (pawn.npc_leap_perform(controller.blackboard[target_key]) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)
