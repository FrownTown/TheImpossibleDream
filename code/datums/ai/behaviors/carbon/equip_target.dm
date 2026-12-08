/datum/ai_behavior/equip_target
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH

/datum/ai_behavior/equip_target/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/atom/target = controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	set_movement_target(controller, target)

/datum/ai_behavior/equip_target/perform(seconds_per_tick, datum/ai_controller/controller, target_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	return AI_BEHAVIOR_DELAY | (pawn.npc_equip_weapon(controller.blackboard[target_key]) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/equip_target/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	controller.clear_blackboard_key(target_key)
