#define BB_HUMAN_NPC_SEEN_TARGET "human_npc_seen_target"
#define BB_HUMAN_NPC_LAST_SEEN_AT "human_npc_last_seen_at"
#define BB_HUMAN_NPC_LAST_KNOWN_LOC "human_npc_last_known_loc"
#define BB_HUMAN_NPC_LOST_AT "human_npc_lost_at"
#define BB_HUMAN_NPC_SEARCH_FROM "human_npc_search_from"
#define HUMAN_NPC_SIGHT_RANGE 7
#define HUMAN_NPC_TARGET_PERSISTENCE (4 SECONDS)
#define HUMAN_NPC_PURSUE_TIME (10 SECONDS)
#define HUMAN_NPC_SEARCH_TIME (10 SECONDS)

/datum/behavior_tree/node/planner/human_npc/New()
	var/list/nodes = my_nodes.Copy()
	var/find_index = nodes.Find(/datum/behavior_tree/node/subtree/aggro_find_target)
	if(find_index)
		nodes.Insert(find_index, /datum/behavior_tree/node/subtree/human_npc_target_memory)
	var/melee_index = nodes.Find(/datum/behavior_tree/node/subtree/basic_melee_attack_subtree/human_npc)
	if(melee_index)
		nodes.Insert(melee_index + 1, /datum/behavior_tree/node/subtree/human_npc_pursue_search)
	my_nodes = nodes
	return ..()

/mob/living/proc/ai_target_lost_from_sight(atom/target)
	if(!ai_root?.planner || !target)
		return FALSE
	var/list/board = ai_root.blackboard
	if(board[BB_HUMAN_NPC_SEEN_TARGET] != target)
		return FALSE
	if(get_dist(src, target) <= HUMAN_NPC_SIGHT_RANGE && !los_blocked(src, target, TRUE))
		return FALSE
	if(board["bb_last_ranged_attacker"] == target && world.time - (board["bb_last_ranged_hit_time"] || 0) < 15 SECONDS)
		return FALSE
	return world.time - board[BB_HUMAN_NPC_LAST_SEEN_AT] > HUMAN_NPC_TARGET_PERSISTENCE

/datum/behavior_tree/node/subtree/human_npc_target_memory/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/mob/living/pawn = controller.pawn
	var/mob/living/target = controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(target) || QDELETED(target))
		return
	if(controller.blackboard[BB_HUMAN_NPC_SEEN_TARGET] != target)
		controller.set_blackboard_key(BB_HUMAN_NPC_SEEN_TARGET, target)
		controller.blackboard[BB_HUMAN_NPC_LAST_SEEN_AT] = world.time
		controller.blackboard[BB_HUMAN_NPC_LAST_KNOWN_LOC] = get_turf(target)
	if(get_dist(pawn, target) > HUMAN_NPC_SIGHT_RANGE || los_blocked(pawn, target, TRUE))
		return
	controller.blackboard[BB_HUMAN_NPC_LAST_SEEN_AT] = world.time
	controller.blackboard[BB_HUMAN_NPC_LAST_KNOWN_LOC] = get_turf(target)

/datum/behavior_tree/node/subtree/human_npc_pursue_search/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/list/board = controller.blackboard
	if(board[BB_BASIC_MOB_CURRENT_TARGET])
		board -= BB_HUMAN_NPC_LOST_AT
		board -= BB_HUMAN_NPC_SEARCH_FROM
		return
	var/turf/last_known = board[BB_HUMAN_NPC_LAST_KNOWN_LOC]
	if(!last_known)
		return
	var/mob/living/lost = board[BB_HUMAN_NPC_SEEN_TARGET]
	var/datum/targetting_datum/targetting = board[BB_TARGETTING_DATUM]
	if(board[BB_BASIC_MOB_FLEEING] || QDELETED(lost) || (targetting && !targetting.can_attack(controller.pawn, lost)))
		human_npc_forget_pursuit(controller)
		return
	if(!board[BB_HUMAN_NPC_LOST_AT])
		board[BB_HUMAN_NPC_LOST_AT] = world.time
	if(!board[BB_HUMAN_NPC_SEARCH_FROM])
		if(world.time - board[BB_HUMAN_NPC_LOST_AT] < HUMAN_NPC_PURSUE_TIME)
			controller.queue_behavior(/bt_behavior/human_npc_pursue_last_known, BB_HUMAN_NPC_LAST_KNOWN_LOC)
			return SUBTREE_RETURN_FINISH_PLANNING
		board[BB_HUMAN_NPC_SEARCH_FROM] = world.time
	if(world.time - board[BB_HUMAN_NPC_SEARCH_FROM] < HUMAN_NPC_SEARCH_TIME)
		controller.queue_behavior(/bt_behavior/human_npc_search_area)
		return SUBTREE_RETURN_FINISH_PLANNING
	human_npc_forget_pursuit(controller)

/proc/human_npc_forget_pursuit(datum/behavior_tree/node/parallel/root/controller)
	controller.clear_blackboard_key(BB_HUMAN_NPC_SEEN_TARGET)
	controller.blackboard -= BB_HUMAN_NPC_LAST_SEEN_AT
	controller.blackboard -= BB_HUMAN_NPC_LAST_KNOWN_LOC
	controller.blackboard -= BB_HUMAN_NPC_LOST_AT
	controller.blackboard -= BB_HUMAN_NPC_SEARCH_FROM

/bt_behavior/human_npc_pursue_last_known
	required_distance = 0
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/bt_behavior/human_npc_pursue_last_known/setup(datum/behavior_tree/node/parallel/root/controller, location_key)
	. = ..()
	var/turf/destination = controller.blackboard[location_key]
	if(!destination)
		return FALSE
	set_movement_target(controller, destination)

/bt_behavior/human_npc_pursue_last_known/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, location_key)
	controller.blackboard[BB_HUMAN_NPC_SEARCH_FROM] = world.time
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED

/bt_behavior/human_npc_search_area
	action_cooldown = 1 SECONDS
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/bt_behavior/human_npc_search_area/perform(delta_time, datum/behavior_tree/node/parallel/root/controller)
	var/mob/living/pawn = controller.pawn
	if(!prob(40) || world.time < controller.movement_cooldown || !controller.can_move())
		return AI_BEHAVIOR_DELAY
	var/turf/step_turf = get_step(pawn, pick(GLOB.cardinals))
	if(step_turf && !step_turf.density && pawn.Move(step_turf, get_dir(pawn, step_turf)))
		controller.advance_movement_cooldown()
	return AI_BEHAVIOR_DELAY

#undef BB_HUMAN_NPC_SEEN_TARGET
#undef BB_HUMAN_NPC_LAST_SEEN_AT
#undef BB_HUMAN_NPC_LAST_KNOWN_LOC
#undef BB_HUMAN_NPC_LOST_AT
#undef BB_HUMAN_NPC_SEARCH_FROM
#undef HUMAN_NPC_SIGHT_RANGE
#undef HUMAN_NPC_TARGET_PERSISTENCE
#undef HUMAN_NPC_PURSUE_TIME
#undef HUMAN_NPC_SEARCH_TIME
