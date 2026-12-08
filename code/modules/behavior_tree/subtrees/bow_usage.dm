/datum/behavior_tree/node/subtree/ranged_attack_subtree
	parent_type = /datum/behavior_tree/node/subtree/archer_base

/datum/behavior_tree/node/subtree/ranged_attack_subtree/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/mob/living/carbon/human/pawn = controller.pawn
	if(!pawn.npc_bow_wanted())
		return
	controller.queue_behavior(/bt_behavior/ranged_attack_bow, BB_BASIC_MOB_CURRENT_TARGET)
	if(LAZYACCESS(controller.current_behaviors, GET_BT_BEHAVIOR(/bt_behavior/ranged_attack_bow)))
		return SUBTREE_RETURN_FINISH_PLANNING
	AI_THINK(pawn, "BOW: ranged_attack_bow setup FAILED - could not enter bow stance")
	_restore_stashed_weapon(pawn)

// Make the archer kite away in a burst of movement, stand still after a shot, and continue doing so, which should reduce player frustration with stutterstepping that makes it nearly impossible to hit
/bt_behavior/ranged_attack_bow
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION | AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_MOVE_AND_PERFORM
	action_cooldown = 0.2 SECONDS
	required_distance = 0

/bt_behavior/ranged_attack_bow/setup(datum/behavior_tree/node/parallel/root/controller, target_key)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/carbon/human/pawn = controller.pawn
	return pawn.npc_bow_setup(controller.blackboard[target_key])

/bt_behavior/ranged_attack_bow/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	return pawn.npc_bow_step(controller.blackboard[target_key])

/bt_behavior/ranged_attack_bow/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key)
	. = ..()
	var/mob/living/carbon/human/pawn = controller.pawn
	pawn.npc_bow_end()
