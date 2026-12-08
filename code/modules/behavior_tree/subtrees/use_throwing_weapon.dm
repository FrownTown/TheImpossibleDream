/datum/behavior_tree/node/subtree/use_throwable

/datum/behavior_tree/node/subtree/use_throwable/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/mob/living/pawn = controller.pawn
	var/obj/item/throwingknife = pawn.npc_throwable_wanted(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET])
	if(throwingknife)
		controller.queue_behavior(/bt_behavior/use_throwable, BB_HELD_CONSUMABLE, BB_BASIC_MOB_CURRENT_TARGET, throwingknife)

/bt_behavior/use_throwable
	action_cooldown = 4 SECONDS
	behavior_flags = AI_BEHAVIOR_MOVE_AND_PERFORM | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION | AI_BEHAVIOR_EXECUTE_ALONGSIDE

/bt_behavior/use_throwable/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, consumable_key, target_key, obj/item/throwingknife)
	var/mob/living/pawn = controller.pawn
	var/result = pawn.npc_throwable_step(throwingknife, controller.blackboard[target_key])
	if(isnull(result))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(result != TRUE)
		// Still winding up: come back once the throwable may be loosed.
		controller.behavior_cooldowns[src] = result
		return AI_BEHAVIOR_INSTANT
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/bt_behavior/use_throwable/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, consumable_key, target_key)
	. = ..()
	var/mob/living/pawn = controller.pawn
	pawn.npc_throwable_finish()
