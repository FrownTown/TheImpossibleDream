/datum/behavior_tree/node/subtree/tree_climb


#define BB_TREE_CLIMB_TARGET_TRUNK "tree_climb_target_trunk"


/datum/behavior_tree/node/subtree/tree_climb/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	. = ..()
	var/mob/living/carbon/human/pawn = controller.pawn
	var/obj/structure/flora/newtree/trunk = pawn.npc_climb_trunk_for(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET])
	if(!trunk)
		return
	controller.set_blackboard_key(BB_TREE_CLIMB_TARGET_TRUNK, trunk)
	controller.queue_behavior(/bt_behavior/human_npc_climb_tree, BB_TREE_CLIMB_TARGET_TRUNK)
	return SUBTREE_RETURN_FINISH_PLANNING


/bt_behavior/human_npc_climb_tree
	action_cooldown = 1 SECONDS
	required_distance = 1
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT


/bt_behavior/human_npc_climb_tree/setup(datum/behavior_tree/node/parallel/root/controller, trunk_key)
	. = ..()
	var/obj/structure/flora/newtree/trunk = controller.blackboard[trunk_key]
	if(!trunk)
		return FALSE
	set_movement_target(controller, trunk)


/bt_behavior/human_npc_climb_tree/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, trunk_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	var/obj/structure/flora/newtree/trunk = controller.blackboard[trunk_key]
	if(QDELETED(trunk) || !istype(get_step_multiz(pawn, UP), /turf/open/transparent/openspace))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	controller.ai_movement.stop_moving_towards(controller)
	return AI_BEHAVIOR_DELAY | (pawn.npc_climb_tree(trunk) ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)


/bt_behavior/human_npc_climb_tree/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, trunk_key)
	. = ..()
	controller.clear_blackboard_key(trunk_key)


#undef BB_TREE_CLIMB_TARGET_TRUNK
