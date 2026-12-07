// Native human NPC tree: the Verdant root and native leaves reproducing the human_npc controller's behaviour.

GLOBAL_VAR_INIT(bt_human_native, FALSE)

/// Planner trees that have a native human tree, used while the native tree is behind GLOB.bt_human_native.
GLOBAL_LIST_INIT(bt_human_native_trees, list(
	/datum/behavior_tree/node/planner/human_npc = /datum/behavior_tree/node/selector/human_npc_tree,
	/datum/behavior_tree/node/planner/human_npc/melee = /datum/behavior_tree/node/selector/human_npc_tree/melee,
))

/datum/behavior_tree/node/proc/native_possess(mob/living/owner)
	return

/datum/behavior_tree/node/proc/native_unpossess(mob/living/owner)
	return

/datum/behavior_tree/node/selector/human_npc_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/human_npc_logic
	converted_from = /datum/ai_controller/human_npc
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/human
	interesting_dist = AI_DEFAULT_INTERESTING_DIST
	max_target_distance = 13
	initial_blackboard = list(
		BB_WEAPON_TYPE = /obj/item/rogueweapon,
		BB_ARMOR_CLASS = 2,
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_PET_TARGETING_DATUM = new /datum/targetting_datum/basic/not_friends(),
		BB_HUMAN_NPC_SWINGS_TAKEN = 0,
		BB_HUMAN_NPC_SWINGS_TARGET = null,
		BB_HUMAN_NPC_ZONE_COMMIT_COUNTER = 0,
		BB_HUMAN_NPC_LAST_ATTACK_ZONE = null,
		BB_HUMAN_NPC_WEAKPOINT = null,
		BB_HUMAN_NPC_JUMP_COOLDOWN = 0,
		BB_HUMAN_NPC_HARASS_MODE = FALSE,
		BB_HUMAN_NPC_HARASS_RETREATING = FALSE,
		BB_HUMAN_NPC_HARASS_COOLDOWN = 0,
	)

/datum/behavior_tree/node/selector/human_npc_tree/melee
	converted_from = /datum/ai_controller/human_npc/melee

/datum/behavior_tree/node/selector/human_npc_tree/native_possess(mob/living/owner)
	owner.AddComponent(/datum/component/ai_inventory_manager)
	owner.AddElement(/datum/element/interrupt_on_damage)
	owner.AddComponent(/datum/component/combat_vocalizer)
	var/datum/behavior_tree/node/parallel/root/root = owner.ai_root
	// The controller's first target scan waits for the next planning pass, so the native one does too.
	root.blackboard[BB_NATIVE_SCAN_READY_AT] = max(world.time, SSai_controllers.next_fire)
	root.native_update_move_delay()
	root.RegisterSignal(owner, COMSIG_MOB_MOVESPEED_UPDATED, TYPE_PROC_REF(/datum/behavior_tree/node/parallel/root, native_update_move_delay), override = TRUE)

/datum/behavior_tree/node/selector/human_npc_tree/native_unpossess(mob/living/owner)
	owner.ai_root?.UnregisterSignal(owner, COMSIG_MOB_MOVESPEED_UPDATED)
	owner.RemoveElement(/datum/element/interrupt_on_damage)
	qdel(owner.GetComponent(/datum/component/ai_inventory_manager))
	qdel(owner.GetComponent(/datum/component/combat_vocalizer))

/// Steps at the pawn's own movespeed, as the controller's movement delay does.
/datum/behavior_tree/node/parallel/root/proc/native_update_move_delay()
	SIGNAL_HANDLER
	if(pawn)
		next_move_delay = CEILING(max(pawn.cached_multiplicative_slowdown, SIMPLEMOB_MINIMUM_MOVE_DELAY), SSai_movement.wait)

/datum/behavior_tree/node/selector/human_npc_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/native_human_target_memory,
		/datum/behavior_tree/node/sequence/native_flee,
		/datum/behavior_tree/node/sequence/combat_human,
		/datum/behavior_tree/node/action/native_human_pursue_search,
	)

// Same blackboard keys and timings as the planner's pursuit (human_npc_pursuit.dm).
#define NATIVE_PURSUIT_SEEN_TARGET "human_npc_seen_target"
#define NATIVE_PURSUIT_LAST_SEEN_AT "human_npc_last_seen_at"
#define NATIVE_PURSUIT_LAST_KNOWN_LOC "human_npc_last_known_loc"
#define NATIVE_PURSUIT_LOST_AT "human_npc_lost_at"
#define NATIVE_PURSUIT_SEARCH_FROM "human_npc_search_from"
#define NATIVE_PURSUIT_MEMORY_AT "native_pursuit_memory_at"
#define NATIVE_PURSUIT_SEARCH_AT "native_pursuit_search_at"

/datum/behavior_tree/node/action/native_human_target_memory
	my_action = /bt_action/native_human_target_memory

/// Remembers where the current target was last seen, refreshed on the planner's half-second cadence; never claims the tick.
/bt_action/native_human_target_memory/evaluate(mob/living/user, atom/target, list/blackboard)
	var/mob/living/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(current_target) || QDELETED(current_target))
		return NODE_FAILURE
	if(blackboard[NATIVE_PURSUIT_SEEN_TARGET] != current_target)
		blackboard[NATIVE_PURSUIT_SEEN_TARGET] = current_target
		blackboard[NATIVE_PURSUIT_LAST_SEEN_AT] = world.time
		blackboard[NATIVE_PURSUIT_LAST_KNOWN_LOC] = get_turf(current_target)
	if(world.time < (blackboard[NATIVE_PURSUIT_MEMORY_AT] || 0))
		return NODE_FAILURE
	blackboard[NATIVE_PURSUIT_MEMORY_AT] = world.time + 0.5 SECONDS
	if(get_dist(user, current_target) > 7 || los_blocked(user, current_target, TRUE))
		return NODE_FAILURE
	blackboard[NATIVE_PURSUIT_LAST_SEEN_AT] = world.time
	blackboard[NATIVE_PURSUIT_LAST_KNOWN_LOC] = get_turf(current_target)
	return NODE_FAILURE

/datum/behavior_tree/node/action/native_human_pursue_search
	my_action = /bt_action/native_human_pursue_search

/// Once the target is lost, walk to where it was last seen for up to ten seconds, then search nearby for ten seconds.
/bt_action/native_human_pursue_search/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(blackboard[BB_BASIC_MOB_CURRENT_TARGET])
		blackboard -= NATIVE_PURSUIT_LOST_AT
		blackboard -= NATIVE_PURSUIT_SEARCH_FROM
		return NODE_FAILURE
	var/turf/last_known = blackboard[NATIVE_PURSUIT_LAST_KNOWN_LOC]
	if(!last_known)
		return NODE_FAILURE
	var/mob/living/lost = blackboard[NATIVE_PURSUIT_SEEN_TARGET]
	var/datum/targetting_datum/targetting = blackboard[BB_TARGETTING_DATUM]
	if(blackboard[BB_BASIC_MOB_FLEEING] || QDELETED(lost) || (targetting && !targetting.can_attack(user, lost)))
		forget(user, blackboard)
		return NODE_FAILURE
	if(!blackboard[NATIVE_PURSUIT_LOST_AT])
		blackboard[NATIVE_PURSUIT_LOST_AT] = world.time
	if(!blackboard[NATIVE_PURSUIT_SEARCH_FROM])
		if(world.time - blackboard[NATIVE_PURSUIT_LOST_AT] < 10 SECONDS)
			if(get_turf(user) == last_known)
				blackboard[NATIVE_PURSUIT_SEARCH_FROM] = world.time
				if(root.path || root.move_destination)
					user.clear_ai_path()
			else
				root.native_hybrid_move(last_known)
			return NODE_RUNNING
		blackboard[NATIVE_PURSUIT_SEARCH_FROM] = world.time
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(world.time - blackboard[NATIVE_PURSUIT_SEARCH_FROM] < 10 SECONDS)
		search_step(user, root, blackboard)
		return NODE_RUNNING
	forget(user, blackboard)
	return NODE_FAILURE

/bt_action/native_human_pursue_search/proc/search_step(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(world.time < (blackboard[NATIVE_PURSUIT_SEARCH_AT] || 0))
		return
	blackboard[NATIVE_PURSUIT_SEARCH_AT] = world.time + 1 SECONDS
	if(!prob(40) || world.time < root.next_move_tick)
		return
	if(user.client || user.incapacitated() || user.pulledby || !isturf(user.loc) || !(user.mobility_flags & MOBILITY_MOVE))
		return
	var/turf/step_turf = get_step(user, pick(GLOB.cardinals))
	if(step_turf && !step_turf.density && user.Move(step_turf, get_dir(user, step_turf)))
		root.native_advance_movement_cooldown()

/bt_action/native_human_pursue_search/proc/forget(mob/living/user, list/blackboard)
	SSai.release_claim(user)
	blackboard -= NATIVE_PURSUIT_SEEN_TARGET
	blackboard -= NATIVE_PURSUIT_LAST_SEEN_AT
	blackboard -= NATIVE_PURSUIT_LAST_KNOWN_LOC
	blackboard -= NATIVE_PURSUIT_LOST_AT
	blackboard -= NATIVE_PURSUIT_SEARCH_FROM
	blackboard -= NATIVE_PURSUIT_SEARCH_AT
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/bt_action/native_human_pursue_search/abort(mob/living/user, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

#undef NATIVE_PURSUIT_SEEN_TARGET
#undef NATIVE_PURSUIT_LAST_SEEN_AT
#undef NATIVE_PURSUIT_LAST_KNOWN_LOC
#undef NATIVE_PURSUIT_LOST_AT
#undef NATIVE_PURSUIT_SEARCH_FROM
#undef NATIVE_PURSUIT_MEMORY_AT
#undef NATIVE_PURSUIT_SEARCH_AT

/datum/behavior_tree/node/sequence/combat_human
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/native_attack_obstructions,
		/datum/behavior_tree/node/action/native_melee/human,
	)

/datum/behavior_tree/node/sequence/movement_tree/human
	my_nodes = list(
		/datum/behavior_tree/node/action/check_move_valid/human,
		/datum/behavior_tree/node/action/check_has_path,
		/datum/behavior_tree/node/action/process_movement/human,
	)

/datum/behavior_tree/node/action/process_movement/human
	my_action = /bt_action/process_movement/converted/human

/bt_action/process_movement/converted/human/native_step_failed(mob/living/user, datum/behavior_tree/node/parallel/root/root)
	. = ..()
	// Hybrid pathing regenerates its path whenever a step leaves it off the path, so a blocked tile (often an ally) gets routed around.
	if(root.path || root.move_destination)
		user.clear_ai_path()

/datum/behavior_tree/node/action/check_move_valid/human
	my_action = /bt_action/check_move_valid/converted/human

/bt_action/check_move_valid/converted/human/evaluate(mob/living/user, atom/target, list/blackboard)
	// The human_npc controller refuses to move while pulled at all, not only when grabbed past passive.
	if(user.pulledby)
		return NODE_FAILURE
	return ..()

/datum/behavior_tree/node/action/native_melee/human
	my_action = /bt_action/native_melee/human

/bt_action/native_melee/human
	sidestep_chance = 15
	sidestep_seeks_flank = FALSE

/bt_action/native_melee/human/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(blackboard[BB_NATIVE_SWING_AT])
		return NODE_RUNNING
	if(blackboard[BB_NATIVE_MELEE_PREPARED] != current_target)
		if(!user.npc_melee_prepare(current_target))
			return NODE_FAILURE
		blackboard[BB_NATIVE_MELEE_PREPARED] = current_target
		blackboard[BB_NATIVE_MELEE_APPROACH] = blackboard[BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION] || current_target
		leash_check_due(user, blackboard[BB_NATIVE_MELEE_APPROACH], blackboard)
	var/atom/approach = blackboard[BB_NATIVE_MELEE_APPROACH]
	if(QDELETED(approach) || (leash_check_due(user, approach, blackboard) && !root.native_target_in_leash(approach)))
		abort(user, blackboard)
		return NODE_SUCCESS
	track_sneaking(user, approach, blackboard)
	if(prob(8))
		user.emote("cidle")
	var/reach = 1
	if(isliving(approach))
		reach = max(reach, user.used_intent?.reach || 1)
	var/in_range = user.CanReach(approach, user.get_active_held_item()) && get_dist(user, approach) <= reach
	if(in_range || blackboard[BB_NATIVE_SNEAK_FAILS] > 4)
		blackboard -= BB_NATIVE_SNEAK_FAILS
		blackboard -= BB_NATIVE_PATH_ATTEMPTS
		if(root.path || root.move_destination)
			user.clear_ai_path()
		if(user.doing || (blackboard[BB_NATIVE_MELEE_READY_AT] || 0) > world.time)
			return NODE_RUNNING
		return begin_swing(user, root, current_target, blackboard)
	root.native_hybrid_move(approach)
	return NODE_RUNNING

/// One hybrid-pathing move toward `goal`: steps straight at targets without a client, falls back to A* after three failed steps, repaths at most every half second and gives up after twelve failures.
/datum/behavior_tree/node/parallel/root/proc/native_hybrid_move(atom/goal)
	var/mob/living/user = pawn
	if(!length(path) && native_basic_movement_allowed(goal))
		var/stepped = native_basic_step(goal)
		if(isnull(stepped) || stepped)
			if(stepped)
				blackboard -= BB_NATIVE_BASIC_FAILS
			return
		var/fails = (blackboard[BB_NATIVE_BASIC_FAILS] || 0) + 1
		blackboard[BB_NATIVE_BASIC_FAILS] = fails
		if(fails >= 12)
			blackboard -= BB_NATIVE_BASIC_FAILS
			native_cancel_actions()
			return
		if(fails < 3)
			return
	if((move_destination != goal || !length(path)) && world.time >= (blackboard[BB_NATIVE_REPATH_READY_AT] || 0))
		blackboard[BB_NATIVE_REPATH_READY_AT] = world.time + 0.5 SECONDS
		var/attempts = (blackboard[BB_NATIVE_PATH_ATTEMPTS] || 0) + 1
		blackboard[BB_NATIVE_PATH_ATTEMPTS] = attempts
		if(attempts >= 12)
			blackboard -= BB_NATIVE_PATH_ATTEMPTS
			native_cancel_actions()
			return
		user.set_ai_path_to(goal)

/// Hybrid pathing only plans a path for player targets, other z-levels or exhausting water.
/datum/behavior_tree/node/parallel/root/proc/native_basic_movement_allowed(atom/goal)
	var/mob/target_mob = goal
	if(istype(target_mob) && target_mob.client)
		return FALSE
	var/turf/target_turf = get_turf(goal)
	var/turf/current_turf = get_turf(pawn)
	if(!target_turf || !current_turf || target_turf.z != current_turf.z)
		return FALSE
	var/move_dir = get_dir(current_turf, target_turf)
	for(var/turf/open/water/water_turf in list(current_turf, target_turf))
		if(water_turf.is_swim_exhausting(pawn, move_dir))
			return FALSE
	return TRUE

/// One hybrid-pathing basic step: null when not due or unable to move, otherwise whether the pawn moved.
/datum/behavior_tree/node/parallel/root/proc/native_basic_step(atom/goal)
	var/mob/living/user = pawn
	if(world.time < next_move_tick)
		return null
	native_advance_movement_cooldown()
	if(user.client || user.incapacitated() || user.pulledby || !isturf(user.loc) || !(user.mobility_flags & MOBILITY_MOVE))
		return null
	var/turf/target_turf = get_turf(goal)
	var/turf/current_turf = get_turf(user)
	if(!is_type_in_typecache(target_turf, GLOB.dangerous_turfs))
		step_to(user, target_turf)
	var/turf/landed = get_turf(user)
	if(landed == current_turf)
		return FALSE
	if(landed.z == current_turf.z && landed.x != current_turf.x && landed.y != current_turf.y)
		next_move_tick += next_move_delay
		user.set_glide_size(DELAY_TO_GLIDE_SIZE(next_move_delay * 2))
	return TRUE

/// The controller only re-checks its leash when the movement target moves or the pawn enters a new spatial grid cell, so it keeps walking toward a target that jumped out of range.
/bt_action/native_melee/human/proc/leash_check_due(mob/living/user, atom/approach, list/blackboard)
	var/turf/target_turf = get_turf(approach)
	var/cell = GET_SPATIAL_INDEX(user.x) + GET_SPATIAL_INDEX(user.y) * 1000 + user.z * 1000000
	. = blackboard[BB_NATIVE_LEASH_TURF] != target_turf || blackboard[BB_NATIVE_LEASH_CELL] != cell
	blackboard[BB_NATIVE_LEASH_TURF] = target_turf
	blackboard[BB_NATIVE_LEASH_CELL] = cell

/bt_action/native_melee/human/proc/track_sneaking(mob/living/user, atom/approach, list/blackboard)
	if(!isliving(approach))
		return
	var/mob/living/living_target = approach
	if(!living_target.rogue_sneaking)
		blackboard -= BB_NATIVE_SNEAK_FAILS
		return
	if(!user.npc_detect_sneak(living_target, 0))
		blackboard[BB_NATIVE_SNEAK_FAILS] = (blackboard[BB_NATIVE_SNEAK_FAILS] || 0) + 1

/bt_action/native_melee/human/begin_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/list/modifiers = user.npc_melee_pre_swing(current_target, blackboard[BB_TARGETTING_DATUM], BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION)
	if(isnull(modifiers))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(!islist(modifiers))
		end_swing(blackboard)
		return NODE_RUNNING
	var/reaction_time = user.npc_reaction_time()
	blackboard[BB_NATIVE_SWING_TURF] = get_turf(current_target)
	blackboard[BB_NATIVE_SWING_MODIFIERS] = modifiers
	blackboard[BB_NATIVE_SWING_AT] = world.time + reaction_time
	INVOKE_ASYNC(src, PROC_REF(timed_resolve), user, current_target, reaction_time)
	return NODE_RUNNING

/bt_action/native_melee/human/resolve_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/list/modifiers = blackboard[BB_NATIVE_SWING_MODIFIERS] || list()
	var/atom/swing_at = user.pick_swing_target(current_target, blackboard[BB_NATIVE_SWING_TURF], blackboard[BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION])
	if(!swing_at)
		end_swing(blackboard)
		abort(user, blackboard)
		return FALSE
	root.ai_interact(swing_at, TRUE, TRUE, modifiers)
	if(QDELETED(user) || !user.ai_root)
		return FALSE
	user.npc_melee_post_swing(current_target, modifiers, TRUE, sidestep_chance, null, sidestep_seeks_flank)
	end_swing(blackboard)
	return TRUE

/bt_action/native_melee/human/end_swing(list/blackboard)
	blackboard -= BB_NATIVE_SWING_MODIFIERS
	return ..()

/bt_action/native_melee/human/abort(mob/living/user, list/blackboard)
	blackboard -= BB_NATIVE_SWING_MODIFIERS
	blackboard -= BB_NATIVE_MELEE_PREPARED
	blackboard -= BB_NATIVE_MELEE_APPROACH
	blackboard -= BB_NATIVE_SNEAK_FAILS
	blackboard -= BB_NATIVE_LEASH_TURF
	blackboard -= BB_NATIVE_LEASH_CELL
	blackboard -= BB_NATIVE_BASIC_FAILS
	blackboard -= BB_NATIVE_PATH_ATTEMPTS
	. = ..()
	SEND_SIGNAL(user, COMSIG_COMBAT_TARGET_SET, FALSE)
