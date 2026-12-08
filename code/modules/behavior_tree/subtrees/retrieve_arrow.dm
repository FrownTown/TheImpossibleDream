/datum/behavior_tree/node/subtree/retrieve_arrows
	parent_type = /datum/behavior_tree/node/subtree/archer_base

/datum/behavior_tree/node/subtree/retrieve_arrows/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/mob/living/carbon/human/pawn = controller.pawn
	if(!pawn.npc_arrow_wanted())
		return
	controller.queue_behavior(/bt_behavior/retrieve_arrow, BB_ARCHER_NPC_TARGET_ARROW)
	return SUBTREE_RETURN_FINISH_PLANNING

/bt_behavior/retrieve_arrow
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	action_cooldown = 0.5 SECONDS

/bt_behavior/retrieve_arrow/setup(datum/behavior_tree/node/parallel/root/controller, arrow_key)
	. = ..()
	if(!.)
		return FALSE
	var/obj/item/arrow = controller.blackboard[arrow_key]
	if(!arrow || QDELETED(arrow))
		controller.clear_blackboard_key(arrow_key)
		return FALSE
	set_movement_target(controller, arrow)
	return TRUE

/bt_behavior/retrieve_arrow/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, arrow_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	return AI_BEHAVIOR_DELAY | (pawn.npc_retrieve_arrow(controller.blackboard[arrow_key]) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/bt_behavior/retrieve_arrow/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, arrow_key)
	. = ..()
	controller.clear_blackboard_key(arrow_key)
