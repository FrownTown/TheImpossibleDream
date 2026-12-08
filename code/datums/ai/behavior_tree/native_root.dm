/datum/behavior_tree/node
	var/converted_from
	var/sync_dispatch = FALSE
	var/list/initial_blackboard
	var/interesting_dist = AI_DEFAULT_INTERESTING_DIST
	var/max_target_distance = 14

/datum/behavior_tree/node/parallel/root
	var/native_path_failures = 0
	var/turf/pending_path_goal
	var/turf/pending_path_start
	var/list/pending_path_result
	var/pending_path_searching = FALSE
	var/datum/behavior_tree/node/action/deferred_previous
	var/native_next_climb = 0
	var/datum/behavior_tree/node/native_tree

/datum/behavior_tree/node/parallel/root/proc/setup_native(mob/living/owner)
	pawn = owner
	var/datum/behavior_tree/node/sequence/main/main_sequence = main_node
	var/datum/behavior_tree/node/tree = locate(tree_typepath) in main_sequence.my_nodes
	if(!tree)
		return
	converted_from = tree.converted_from
	sync_dispatch = tree.sync_dispatch
	interesting_dist = tree.interesting_dist
	max_target_distance = tree.max_target_distance
	for(var/key in tree.initial_blackboard)
		blackboard[key] = tree.initial_blackboard[key]
	native_tree = tree
	tree.native_possess(owner)
	if(converted_from)
		RegisterSignal(owner, COMSIG_ATOM_WAS_ATTACKED, PROC_REF(native_on_attacked), override = TRUE)

/datum/behavior_tree/node/parallel/root/proc/clear_pending_path()
	pending_path_goal = null
	pending_path_start = null
	pending_path_result = null
	pending_path_searching = FALSE

/datum/behavior_tree/node/parallel/root/proc/native_on_attacked(mob/living/source, atom/attacker, damage)
	SIGNAL_HANDLER
	blackboard[BB_LAST_HIT_TIME] = world.time
	wake_for_combat()

/datum/behavior_tree/node/parallel/root/proc/native_cancel_actions()
	if(isliving(pawn))
		SSai.release_claim(pawn)
	abort_running()
	if(pawn && (path || move_destination))
		pawn.clear_ai_path()

/datum/behavior_tree/node/parallel/root/proc/native_mirror_key(key)
	if(key == BB_BASIC_MOB_CURRENT_TARGET && !planner)
		target = blackboard[key]

/datum/behavior_tree/node/parallel/root/proc/native_advance_movement_cooldown()
	if(next_move_tick < world.time)
		next_move_tick = world.time
	next_move_tick += next_move_delay

/datum/behavior_tree/node/parallel/root/proc/native_nudge_target_scan()
	// A controller nudge only shortens the cooldown of a scan it already ran, so it cannot pull the first scan forward.
	if(blackboard[BB_NATIVE_SCANNED])
		blackboard[BB_NATIVE_SCAN_READY_AT] = world.time

/datum/behavior_tree/node/parallel/root/proc/native_target_in_leash(atom/movement_target)
	if(!movement_target || get_dist_3d(pawn, movement_target) <= max_target_distance)
		return TRUE
	var/last_hit = blackboard["bb_last_ranged_hit_time"] || 0
	var/mob/last_shooter = blackboard["bb_last_ranged_attacker"]
	if(movement_target == blackboard[BB_TRAVEL_DESTINATION])
		return TRUE
	return last_shooter == movement_target && (world.time - last_hit < 15 SECONDS)
