/datum/ai_planning_subtree/retrieve_arrows
	parent_type = /datum/ai_planning_subtree/archer_base

/datum/ai_planning_subtree/retrieve_arrows/SelectBehaviors(datum/ai_controller/controller, delta_time)
	var/mob/living/carbon/human/pawn = controller.pawn
	if(!pawn.npc_arrow_wanted())
		return
	controller.queue_behavior(/datum/ai_behavior/retrieve_arrow, BB_ARCHER_NPC_TARGET_ARROW)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/retrieve_arrow
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	action_cooldown = 0.5 SECONDS

/datum/ai_behavior/retrieve_arrow/setup(datum/ai_controller/controller, arrow_key)
	. = ..()
	if(!.)
		return FALSE
	var/obj/item/arrow = controller.blackboard[arrow_key]
	if(!arrow || QDELETED(arrow))
		controller.clear_blackboard_key(arrow_key)
		return FALSE
	set_movement_target(controller, arrow)
	return TRUE

/datum/ai_behavior/retrieve_arrow/perform(delta_time, datum/ai_controller/controller, arrow_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	return AI_BEHAVIOR_DELAY | (pawn.npc_retrieve_arrow(controller.blackboard[arrow_key]) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/retrieve_arrow/finish_action(datum/ai_controller/controller, succeeded, arrow_key)
	. = ..()
	controller.clear_blackboard_key(arrow_key)
