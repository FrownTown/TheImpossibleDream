/datum/ai_planning_subtree/loot
	var/scan_range = 7
	/// Minimum time between world scans. Loot isn't time-sensitive, so we skip most ticks.
	var/scan_cooldown = 4 SECONDS

/datum/ai_planning_subtree/loot/SelectBehaviors(datum/ai_controller/controller, delta_time)
	if(controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET])
		return
	if(controller.blackboard[BB_BASIC_MOB_FLEEING])
		return

	var/next_scan = controller.blackboard[BB_LOOT_NEXT_SCAN]
	if(next_scan && world.time < next_scan)
		return

	var/mob/living/pawn = controller.pawn
	if(pawn.incapacitated())
		return
	var/datum/component/ai_inventory_manager/inv = controller.get_inventory()
	if(!inv)
		return
	if(!inv.has_any_space())
		controller.set_blackboard_key(BB_LOOT_NEXT_SCAN, world.time + scan_cooldown * 3)
		return

	controller.set_blackboard_key(BB_LOOT_NEXT_SCAN, world.time + scan_cooldown)

	var/obj/item/candidate = pawn.npc_loot_candidate(scan_range, controller.blackboard[BB_LOOT_BLACKLIST])
	if(!candidate)
		return
	controller.set_blackboard_key(BB_LOOT_TARGET, candidate)
	controller.queue_behavior(/datum/ai_behavior/loot_pick_up, BB_LOOT_TARGET)
	return SUBTREE_RETURN_FINISH_PLANNING

/datum/ai_behavior/loot_pick_up
	action_cooldown = 0.5 SECONDS
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	var/loot_delay = 2 SECONDS

/datum/ai_behavior/loot_pick_up/setup(datum/ai_controller/controller, target_key)
	. = ..()
	var/obj/item/target = controller.blackboard[target_key]
	if(QDELETED(target) || !isturf(target.loc))
		return FALSE
	set_movement_target(controller, target)
	return TRUE

/datum/ai_behavior/loot_pick_up/perform(delta_time, datum/ai_controller/controller, target_key)
	var/obj/item/target = controller.blackboard[target_key]
	var/mob/living/pawn = controller.pawn
	var/result = pawn.npc_loot_pick_up(target, controller.get_inventory())
	if(result == NPC_LOOT_NO_ROOM)
		controller.add_blackboard_key_lazylist(BB_LOOT_BLACKLIST, target)
		// Prune it after 5 minutes so the list doesn't grow forever
		addtimer(CALLBACK(controller, TYPE_PROC_REF(/datum/ai_controller, remove_thing_from_blackboard_key), BB_LOOT_BLACKLIST, target), 5 MINUTES)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	return AI_BEHAVIOR_DELAY | (result ? AI_BEHAVIOR_SUCCEEDED : AI_BEHAVIOR_FAILED)

/datum/ai_behavior/loot_pick_up/finish_action(datum/ai_controller/controller, succeeded, target_key)
	. = ..()
	controller.clear_blackboard_key(target_key)
