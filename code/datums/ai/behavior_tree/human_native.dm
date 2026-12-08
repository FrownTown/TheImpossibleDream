// Native human NPC tree: the Verdant root and native leaves reproducing the human_npc controller's behaviour.

GLOBAL_VAR_INIT(bt_human_native, FALSE)

/// Planner trees that have a native human tree, used while the native tree is behind GLOB.bt_human_native.
GLOBAL_LIST_INIT(bt_human_native_trees, list(
	/datum/behavior_tree/node/planner/human_npc = /datum/behavior_tree/node/selector/human_npc_tree,
	/datum/behavior_tree/node/planner/human_npc/melee = /datum/behavior_tree/node/selector/human_npc_tree/melee,
	/datum/behavior_tree/node/planner/human_npc/archer = /datum/behavior_tree/node/selector/human_npc_tree/archer,
))

/// The controller's first planning pass at or after `earliest`; a native root idles on that same cadence, so it is due exactly then.
/proc/native_next_plan_pass(earliest)
	var/pass = SSai_controllers.next_fire
	if(pass < earliest)
		pass += CEILING((earliest - pass) / SSai_controllers.wait, 1) * SSai_controllers.wait
	return pass

/datum/behavior_tree/node/proc/native_possess(mob/living/owner)
	return

/datum/behavior_tree/node/proc/native_unpossess(mob/living/owner)
	return

/// Runs before the brain's target scan on every tick.
/datum/behavior_tree/node/proc/native_before_scan(mob/living/owner, list/blackboard)
	return

/// Whether the brain's planning pass ends before it would scan for targets.
/datum/behavior_tree/node/proc/native_scan_blocked(mob/living/owner, list/blackboard)
	return FALSE

/datum/behavior_tree/node/selector/human_npc_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/human_npc_logic
	converted_from = /datum/ai_controller/human_npc
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/human
	interesting_dist = AI_DEFAULT_INTERESTING_DIST
	max_target_distance = 13
	/// Whether the controller this tree replaces plans the archer subtrees.
	var/archer = FALSE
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

/datum/behavior_tree/node/selector/human_npc_tree/archer
	converted_from = /datum/ai_controller/human_npc/archer
	archer = TRUE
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
		BB_ARCHER_NPC_BOW = null,
		BB_ARCHER_NPC_QUIVER = null,
		BB_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY = 0,
		BB_ARCHER_NPC_TARGET_ARROW = null,
		BB_ARCHER_NPC_STASHED_WEAPON = null,
		BB_ARCHER_NPC_NEXT_SHOT = 0,
		BB_ARCHER_NPC_REPOSITION_TURF = null,
		BB_ARCHER_NPC_REPOSITION_UNTIL = 0,
	)

/datum/behavior_tree/node/selector/human_npc_tree/native_possess(mob/living/owner)
	owner.AddComponent(/datum/component/ai_inventory_manager)
	owner.AddElement(/datum/element/interrupt_on_damage)
	owner.AddComponent(/datum/component/combat_vocalizer)
	var/datum/behavior_tree/node/parallel/root/root = owner.ai_root
	// The controller's first target scan and first plan wait for its next planning pass, so the native ones do too.
	root.blackboard[BB_NATIVE_SCAN_READY_AT] = max(world.time, SSai_controllers.next_fire)
	native_human_wait_first_pass(root.blackboard)
	root.native_update_move_delay()
	root.RegisterSignal(owner, COMSIG_MOB_MOVESPEED_UPDATED, TYPE_PROC_REF(/datum/behavior_tree/node/parallel/root, native_update_move_delay), override = TRUE)

// The controller plans its pass before the scan behaviour it queued runs, so a pass that finds a target still plans with the old one.
/datum/behavior_tree/node/selector/human_npc_tree/native_before_scan(mob/living/carbon/human/owner, list/blackboard)
	native_human_run_queued_find(owner, blackboard)
	native_human_plan_if_due(owner, owner.ai_root, blackboard)

/datum/behavior_tree/node/selector/human_npc_tree/native_scan_blocked(mob/living/carbon/human/owner, list/blackboard)
	if(native_human_obeying(owner, blackboard))
		return TRUE
	// The controller's equip behaviour blocks planning, so no scan is queued while a weapon is being fetched.
	if(native_human_equipping(blackboard))
		return TRUE
	// Shooting and fetching arrows end the controller's pass before its scan.
	if(native_human_ranged(blackboard))
		return TRUE
	// A wanted tree climb also ends the controller's pass first, which is what keeps a target on the level above from being dropped by the scan.
	var/mob/living/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	return !QDELETED(current_target) && owner.npc_climb_trunk_for(current_target)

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
		/datum/behavior_tree/node/action/native_human_utilities,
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
		/datum/behavior_tree/node/action/native_human_techniques,
		/datum/behavior_tree/node/action/native_attack_obstructions,
		/datum/behavior_tree/node/action/native_melee/human,
	)

#define NATIVE_TECH_PLAN_AT "native_tech_plan_at"
#define NATIVE_UTIL_CHOICE "native_util_choice"
#define NATIVE_UTIL_TRAVEL "travel"
#define NATIVE_UTIL_FOLLOW "follow"
#define NATIVE_UTIL_CLIMB "climb"
#define NATIVE_UTIL_HALT "halt"
#define NATIVE_UTIL_EQUIP "equip"
#define NATIVE_UTIL_LOOT "loot"
#define NATIVE_UTIL_LOOT_READY_AT "native_util_loot_ready_at"
#define NATIVE_UTIL_FIND_QUEUED "native_util_find_queued"
#define NATIVE_UTIL_FIND_TARGET "native_util_find_target"
#define NATIVE_UTIL_BOW "bow"
#define NATIVE_UTIL_RETRIEVE "retrieve"
#define NATIVE_UTIL_BOWING "native_util_bowing"
#define NATIVE_UTIL_BOW_READY_AT "native_util_bow_ready_at"
#define NATIVE_UTIL_RETRIEVE_READY_AT "native_util_retrieve_ready_at"
#define NATIVE_UTIL_TRUNK "native_util_trunk"
#define NATIVE_UTIL_CLIMB_READY_AT "native_util_climb_ready_at"
#define NATIVE_UTIL_STRUGGLING "native_util_struggling"
#define NATIVE_UTIL_STRUGGLE_READY_AT "native_util_struggle_ready_at"
#define NATIVE_TECH_HELP_QUEUED "native_tech_help_queued"
#define NATIVE_TECH_HELP_READY_AT "native_tech_help_ready_at"
#define NATIVE_TECH_THROW_KNIFE "native_tech_throw_knife"
#define NATIVE_TECH_THROW_READY_AT "native_tech_throw_ready_at"
#define NATIVE_TECH_KICK_QUEUED "native_tech_kick_queued"
#define NATIVE_TECH_KICK_READY_AT "native_tech_kick_ready_at"
#define NATIVE_TECH_LEAP_QUEUED "native_tech_leap_queued"
#define NATIVE_TECH_LEAP_READY_AT "native_tech_leap_ready_at"

/datum/behavior_tree/node/action/native_human_techniques
	my_action = /bt_action/native_human_techniques

/// Call for help, throwables, kick and leap: planned on the controller's half-second cadence, then performed with its cooldowns.
/bt_action/native_human_techniques/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/mob/living/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return NODE_FAILURE
	if(user.doing)
		return NODE_SUCCESS
	if(blackboard[NATIVE_TECH_HELP_QUEUED] && world.time >= (blackboard[NATIVE_TECH_HELP_READY_AT] || 0))
		user.npc_call_for_help(current_target)
		blackboard[NATIVE_TECH_HELP_READY_AT] = world.time + 45 SECONDS
		blackboard -= NATIVE_TECH_HELP_QUEUED
	var/obj/item/knife = blackboard[NATIVE_TECH_THROW_KNIFE]
	if(knife && world.time >= (blackboard[NATIVE_TECH_THROW_READY_AT] || 0))
		var/result = user.npc_throwable_step(knife, current_target)
		if(!isnull(result) && result != TRUE)
			blackboard[NATIVE_TECH_THROW_READY_AT] = result
		else
			blackboard[NATIVE_TECH_THROW_READY_AT] = world.time + 4 SECONDS
			native_human_end_throw(user, blackboard)
	if(blackboard[NATIVE_TECH_KICK_QUEUED] && world.time >= (blackboard[NATIVE_TECH_KICK_READY_AT] || 0))
		blackboard -= NATIVE_TECH_KICK_QUEUED
		blackboard[NATIVE_TECH_KICK_READY_AT] = world.time + 0.5 SECONDS
		if(!user.npc_kick_perform(current_target))
			root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
		return NODE_RUNNING
	if(blackboard[NATIVE_TECH_LEAP_QUEUED] && world.time >= (blackboard[NATIVE_TECH_LEAP_READY_AT] || 0))
		blackboard -= NATIVE_TECH_LEAP_QUEUED
		blackboard[NATIVE_TECH_LEAP_READY_AT] = world.time + 0.5 SECONDS
		blackboard[BB_NATIVE_LEAP_TICK] = world.time
		if(!user.pulledby && !user.incapacitated() && isturf(user.loc) && (user.mobility_flags & MOBILITY_MOVE))
			user.npc_leap_perform(current_target)
		return NODE_RUNNING
	return NODE_SUCCESS

/proc/native_human_end_throw(mob/living/user, list/blackboard)
	if(!blackboard[NATIVE_TECH_THROW_KNIFE])
		return
	blackboard -= NATIVE_TECH_THROW_KNIFE
	user.npc_throwable_finish()

/bt_action/native_human_techniques/abort(mob/living/user, list/blackboard)
	blackboard -= NATIVE_TECH_HELP_QUEUED
	blackboard -= NATIVE_TECH_KICK_QUEUED
	blackboard -= NATIVE_TECH_LEAP_QUEUED
	native_human_end_throw(user, blackboard)

/// What the controller's melee does when a plan drops it: forget the swing setup, let go of the target unless a threat is tracked, and release the claimed tile.
/datum/behavior_tree/node/action/native_human_utilities
	my_action = /bt_action/native_human_utilities

/// Runs the controller's planning pass on its cadence, then carries out a pass-ending utility choice; otherwise leaves the tick to flee and combat.
/bt_action/native_human_utilities/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	// An idle root only thinks on planning passes, so a search queued last pass runs before this pass plans.
	native_human_run_queued_find(user, blackboard)
	native_human_plan_if_due(user, root, blackboard)
	switch(blackboard[NATIVE_UTIL_CHOICE])
		if(NATIVE_UTIL_TRAVEL)
			return travel(user, root, blackboard)
		if(NATIVE_UTIL_FOLLOW)
			return follow(user, root, blackboard)
		if(NATIVE_UTIL_CLIMB)
			return climb(user, root, blackboard)
		if(NATIVE_UTIL_EQUIP)
			return equip(user, root, blackboard)
		if(NATIVE_UTIL_BOW)
			return bow(user, root, blackboard)
		if(NATIVE_UTIL_RETRIEVE)
			return retrieve(user, root, blackboard)
		if(NATIVE_UTIL_LOOT)
			return loot(user, root, blackboard)
		if(NATIVE_UTIL_HALT)
			return NODE_RUNNING
	return NODE_FAILURE

/bt_action/native_human_utilities/proc/travel(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/destination = blackboard[BB_TRAVEL_DESTINATION]
	if(QDELETED(destination))
		blackboard -= NATIVE_UTIL_CHOICE
		return NODE_FAILURE
	if(get_turf(user) != get_turf(destination))
		root.native_hybrid_move(destination)
		return NODE_RUNNING
	// The controller's travel stops on arrival and forgets the destination.
	root.clear_blackboard_key(BB_TRAVEL_DESTINATION)
	blackboard -= NATIVE_UTIL_CHOICE
	if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/follow(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/following = blackboard[BB_FOLLOW_TARGET]
	if(QDELETED(following))
		blackboard -= NATIVE_UTIL_CHOICE
		return NODE_FAILURE
	if(get_dist(user, following) > 1)
		root.native_hybrid_move(following)
	else if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/climb(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/obj/structure/flora/newtree/trunk = blackboard[NATIVE_UTIL_TRUNK]
	if(QDELETED(trunk))
		blackboard -= NATIVE_UTIL_CHOICE
		return NODE_FAILURE
	if(get_dist(user, trunk) > 1)
		root.native_hybrid_move(trunk)
		return NODE_RUNNING
	if(user.doing || world.time < (blackboard[NATIVE_UTIL_CLIMB_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[NATIVE_UTIL_CLIMB_READY_AT] = world.time + 1 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	blackboard -= NATIVE_UTIL_TRUNK
	blackboard -= NATIVE_UTIL_CHOICE
	INVOKE_ASYNC(user, TYPE_PROC_REF(/mob/living/carbon/human, npc_climb_tree), trunk)
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/equip(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/weapon = blackboard[BB_MOB_EQUIP_TARGET]
	if(!QDELETED(weapon) && !user.CanReach(weapon))
		if(isturf(weapon.loc))
			root.native_hybrid_move(weapon)
			return NODE_RUNNING
	// Reaching the weapon, or losing it, ends the equip and lets planning resume, as the controller's finished behaviour does.
	if(!QDELETED(weapon) && user.CanReach(weapon))
		user.npc_equip_weapon(weapon)
	root.clear_blackboard_key(BB_MOB_EQUIP_TARGET)
	blackboard -= NATIVE_UTIL_CHOICE
	blackboard[NATIVE_TECH_PLAN_AT] = native_next_plan_pass(world.time + world.tick_lag)
	if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/loot(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/item = blackboard[BB_LOOT_TARGET]
	if(QDELETED(item) || !isturf(item.loc))
		blackboard -= NATIVE_UTIL_CHOICE
		root.clear_blackboard_key(BB_LOOT_TARGET)
		return NODE_FAILURE
	if(!user.CanReach(item))
		root.native_hybrid_move(item)
		return NODE_RUNNING
	if(world.time < (blackboard[NATIVE_UTIL_LOOT_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[NATIVE_UTIL_LOOT_READY_AT] = world.time + 0.5 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	var/result = user.npc_loot_pick_up(item, user.GetComponent(/datum/component/ai_inventory_manager))
	if(result == NPC_LOOT_NO_ROOM)
		var/list/blacklist = blackboard[BB_LOOT_BLACKLIST]
		LAZYADD(blacklist, item)
		blackboard[BB_LOOT_BLACKLIST] = blacklist
		// Prune it after 5 minutes so the list doesn't grow forever.
		addtimer(CALLBACK(root, TYPE_PROC_REF(/datum/behavior_tree/node/parallel/root, remove_thing_from_blackboard_key), BB_LOOT_BLACKLIST, item), 5 MINUTES)
	root.clear_blackboard_key(BB_LOOT_TARGET)
	blackboard -= NATIVE_UTIL_CHOICE
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/bow(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	// The controller's bow behaviour steps every 0.2 s and never while a do_after runs; cocking a crossbow sleeps, so that step runs async.
	if(!user.doing && world.time >= (blackboard[NATIVE_UTIL_BOW_READY_AT] || 0))
		blackboard[NATIVE_UTIL_BOW_READY_AT] = world.time + 0.2 SECONDS
		var/mob/living/target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
		if(user.npc_bow_step_sleeps())
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(native_human_bow_step), user, target)
		else
			native_human_bow_step(user, target)
	if(blackboard[NATIVE_UTIL_CHOICE] == NATIVE_UTIL_BOW)
		native_human_follow_move_goal(user, root, blackboard)
	return NODE_RUNNING

/bt_action/native_human_utilities/proc/retrieve(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/arrow = blackboard[BB_ARCHER_NPC_TARGET_ARROW]
	if(!QDELETED(arrow) && isturf(arrow.loc) && !user.CanReach(arrow))
		root.native_hybrid_move(arrow)
		return NODE_RUNNING
	if(world.time < (blackboard[NATIVE_UTIL_RETRIEVE_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[NATIVE_UTIL_RETRIEVE_READY_AT] = world.time + 0.5 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	user.npc_retrieve_arrow(arrow)
	// The controller's finished pickup forgets its arrow and leaves the rest of the pass idle.
	root.clear_blackboard_key(BB_ARCHER_NPC_TARGET_ARROW)
	blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT
	return NODE_RUNNING

/bt_action/native_human_utilities/abort(mob/living/user, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination) && (blackboard[NATIVE_UTIL_CHOICE] in list(NATIVE_UTIL_TRAVEL, NATIVE_UTIL_FOLLOW, NATIVE_UTIL_CLIMB, NATIVE_UTIL_EQUIP, NATIVE_UTIL_LOOT, NATIVE_UTIL_BOW, NATIVE_UTIL_RETRIEVE)))
		user.clear_ai_path()

/// Runs the controller's planning pass once per pass, from whichever of the target scan or the utilities leaf gets there first.
/proc/native_human_plan_if_due(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(world.time < (blackboard[NATIVE_TECH_PLAN_AT] || 0) || blackboard[NATIVE_UTIL_CHOICE] == NATIVE_UTIL_EQUIP)
		return
	blackboard[NATIVE_TECH_PLAN_AT] = SSai_controllers.next_fire > world.time ? SSai_controllers.next_fire : world.time + SSai_controllers.wait
	native_human_plan(user, root, blackboard)

/// Whether a minion's orders end the controller's planning pass before its target scan.
/proc/native_human_obeying(mob/living/user, list/blackboard)
	if(SHOULD_RESIST(user))
		return FALSE
	var/mob/living/threat = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(threat) || QDELETED(threat) || threat.stat == DEAD)
		threat = blackboard[BB_HIGHEST_THREAT_MOB]
	if(isliving(threat) && !QDELETED(threat) && threat.stat != DEAD)
		return FALSE
	return blackboard[BB_TRAVEL_DESTINATION] || blackboard[BB_FOLLOW_TARGET]

/// One planning pass in the human_npc controller's subtree order. A subtree that ends the pass drops everything after it, the way the controller drops behaviours a plan no longer picks.
/proc/native_human_plan(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/previous = blackboard[NATIVE_UTIL_CHOICE]
	blackboard -= NATIVE_UTIL_CHOICE
	native_human_plan_pass(user, root, blackboard)
	var/now = blackboard[NATIVE_UTIL_CHOICE]
	// A pickup the pass did not pick again is dropped and forgets its item, as the controller's dropped behaviour does.
	if(previous == NATIVE_UTIL_LOOT && now != NATIVE_UTIL_LOOT)
		root.clear_blackboard_key(BB_LOOT_TARGET)
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(previous == NATIVE_UTIL_RETRIEVE && now != NATIVE_UTIL_RETRIEVE)
		root.clear_blackboard_key(BB_ARCHER_NPC_TARGET_ARROW)
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(blackboard[NATIVE_UTIL_BOWING] && now != NATIVE_UTIL_BOW)
		native_human_leave_bow(user, blackboard)

/proc/native_human_plan_pass(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/seconds_per_tick = SSai_controllers.wait * 0.1
	var/mob/living/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		current_target = null
	// Techniques only plan while the combat branch would run, as they did before the utilities joined the pass.
	var/fighting = current_target && !blackboard[BB_BASIC_MOB_FLEEING]

	if(native_human_obeying(user, blackboard))
		if(blackboard[BB_TRAVEL_DESTINATION])
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_TRAVEL
		else if(get_dist(user, blackboard[BB_FOLLOW_TARGET]) > 12)
			root.clear_blackboard_key(BB_FOLLOW_TARGET)
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT
		else
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_FOLLOW
		if(fighting)
			blackboard -= NATIVE_TECH_HELP_QUEUED
		native_human_drop_after_restraints(user, root, blackboard)
		return

	if(fighting)
		if(user.npc_help_wanted())
			blackboard[NATIVE_TECH_HELP_QUEUED] = TRUE
		else
			blackboard -= NATIVE_TECH_HELP_QUEUED

	if(user.npc_break_restraints_wanted(seconds_per_tick))
		blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT
		native_human_drop_after_restraints(user, root, blackboard)
		native_human_struggle_if_ready(user, blackboard)
		return

	if(fighting)
		var/obj/item/knife = user.npc_throwable_wanted(current_target)
		if(knife)
			if(!blackboard[NATIVE_TECH_THROW_KNIFE])
				blackboard[NATIVE_TECH_THROW_KNIFE] = knife
		else
			native_human_end_throw(user, blackboard)

	if(user.npc_wield_wanted() && !user.doing)
		user.npc_wield()

	if(fighting)
		if(user.npc_kick_wanted(current_target))
			blackboard[NATIVE_TECH_KICK_QUEUED] = TRUE
			// A kick ends the controller's plan, so the melee it was running is dropped and set up again afterwards.
			native_human_drop_melee(user, blackboard)
			blackboard -= NATIVE_TECH_LEAP_QUEUED
			return
		native_human_drop_kick(root, blackboard)

	if(user.npc_resist_wanted(blackboard[BB_RESISTING]))
		if(isliving(user.pulledby))
			root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, user.pulledby)
			root.set_blackboard_key(BB_HIGHEST_THREAT_MOB, user.pulledby)
		if(!user.doing)
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(native_human_resist), user)

	if(user.npc_stand_wanted(seconds_per_tick))
		blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT
		native_human_drop_after_stand(user, blackboard)
		if(!user.doing)
			INVOKE_ASYNC(user, TYPE_PROC_REF(/mob/living, stand_up))
		return

	// Fleeing ends the controller's pass here; the flee branch carries it out.
	if(current_target && blackboard[BB_BASIC_MOB_FLEEING])
		return

	if(current_target)
		var/obj/structure/flora/newtree/trunk = user.npc_climb_trunk_for(current_target)
		if(trunk)
			blackboard[NATIVE_UTIL_TRUNK] = trunk
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_CLIMB
			native_human_drop_after_stand(user, blackboard)
			return
	blackboard -= NATIVE_UTIL_TRUNK

	// The archer subtrees sit between tree climb and the target scan; fetching an arrow or shooting ends the pass.
	var/datum/behavior_tree/node/selector/human_npc_tree/tree = root.native_tree
	if(tree.archer)
		if(user.npc_arrow_wanted())
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_RETRIEVE
			native_human_drop_after_stand(user, blackboard)
			return
		if(user.npc_bow_wanted())
			if(blackboard[NATIVE_UTIL_BOWING] || user.npc_bow_setup(current_target))
				blackboard[NATIVE_UTIL_BOWING] = TRUE
				blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_BOW
				native_human_drop_after_stand(user, blackboard)
				return
			_restore_stashed_weapon(user)

	if(fighting)
		if(user.npc_leap_wanted(current_target, root.path))
			blackboard[NATIVE_TECH_LEAP_QUEUED] = TRUE
		else
			blackboard -= NATIVE_TECH_LEAP_QUEUED

	// The human melee subtree ends the pass while there is a target, unless the NPC is unarmed with a weapon in view, which hands the pass to the weapon search instead of fighting.
	if(current_target)
		if(!user.npc_melee_waits_for_weapon())
			return
		native_human_drop_melee(user, blackboard)
		blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT

	// The controller's search performs after its pass, so the equip subtree only sees a weapon found this pass on the next one.
	var/obj/item/equip_target = blackboard[BB_MOB_EQUIP_TARGET]
	// The controller performs one behaviour per tick in queue order, so the search runs the tick after its scan, and a target that scan finds cancels it.
	if(QDELETED(equip_target) && !ai_npc_has_weapon(user))
		if(isnull(blackboard[NATIVE_UTIL_FIND_QUEUED]))
			blackboard[NATIVE_UTIL_FIND_QUEUED] = world.time
			blackboard[NATIVE_UTIL_FIND_TARGET] = current_target
	else
		blackboard -= NATIVE_UTIL_FIND_QUEUED

	if(equip_target)
		if(ai_npc_has_weapon(user))
			root.clear_blackboard_key(BB_MOB_EQUIP_TARGET)
		else
			// The controller's equip behaviour blocks planning until it ends, so the pass planner stands down until then.
			blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_EQUIP
			return

	native_human_plan_loot(user, root, blackboard)

/// Runs a weapon search the pass queued, once a tick has passed and nothing is doing; a target found since cancels it.
/proc/native_human_run_queued_find(mob/living/carbon/human/user, list/blackboard)
	var/queued_at = blackboard[NATIVE_UTIL_FIND_QUEUED]
	if(isnull(queued_at) || world.time <= queued_at || user.doing)
		return
	blackboard -= NATIVE_UTIL_FIND_QUEUED
	var/atom/planned_target = blackboard[NATIVE_UTIL_FIND_TARGET]
	blackboard -= NATIVE_UTIL_FIND_TARGET
	if(blackboard[BB_BASIC_MOB_CURRENT_TARGET] != planned_target)
		return
	GLOB.native_human_weapon_finder.evaluate(user, null, blackboard)

/proc/native_human_wait_first_pass(list/blackboard)
	blackboard[NATIVE_TECH_PLAN_AT] = max(world.time, SSai_controllers.next_fire)

/proc/native_human_ranged(list/blackboard)
	return blackboard[NATIVE_UTIL_CHOICE] == NATIVE_UTIL_BOW || blackboard[NATIVE_UTIL_CHOICE] == NATIVE_UTIL_RETRIEVE

/// One bow step; a failed step ends the stance for the rest of the pass, as the controller's failed behaviour finishes until the next plan.
/proc/native_human_bow_step(mob/living/carbon/human/user, mob/living/target)
	if(!(user.npc_bow_step(target) & AI_BEHAVIOR_FAILED))
		return
	var/list/blackboard = user.ai_root?.blackboard
	if(QDELETED(user) || !blackboard || blackboard[NATIVE_UTIL_CHOICE] != NATIVE_UTIL_BOW)
		return
	native_human_leave_bow(user, blackboard)
	blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_HALT

/proc/native_human_leave_bow(mob/living/carbon/human/user, list/blackboard)
	blackboard -= NATIVE_UTIL_BOWING
	blackboard -= BB_NATIVE_MOVE_GOAL
	user.npc_bow_end()
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/// Walks toward the movement goal the shared archery code set, stopping on its tile as the controller's zero-distance behaviour does.
/proc/native_human_follow_move_goal(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/goal = blackboard[BB_NATIVE_MOVE_GOAL]
	if(QDELETED(goal))
		blackboard -= BB_NATIVE_MOVE_GOAL
		return
	if(get_turf(user) == get_turf(goal))
		if(root.path || root.move_destination)
			user.clear_ai_path()
		return
	root.native_hybrid_move(goal)

/proc/native_human_equipping(list/blackboard)
	return blackboard[NATIVE_UTIL_CHOICE] == NATIVE_UTIL_EQUIP

/// The controller's loot subtree: with no target and not fleeing, every 4 s it picks wanted floor loot in view and ends the pass to fetch it.
/proc/native_human_plan_loot(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(blackboard[BB_BASIC_MOB_CURRENT_TARGET] || blackboard[BB_BASIC_MOB_FLEEING])
		return
	if(world.time < (blackboard[BB_LOOT_NEXT_SCAN] || 0))
		return
	if(user.incapacitated())
		return
	var/datum/component/ai_inventory_manager/inv = user.GetComponent(/datum/component/ai_inventory_manager)
	if(!inv)
		return
	if(!inv.has_any_space())
		root.set_blackboard_key(BB_LOOT_NEXT_SCAN, world.time + 12 SECONDS)
		return
	root.set_blackboard_key(BB_LOOT_NEXT_SCAN, world.time + 4 SECONDS)
	var/obj/item/candidate = user.npc_loot_candidate(7, blackboard[BB_LOOT_BLACKLIST])
	if(!candidate)
		return
	root.set_blackboard_key(BB_LOOT_TARGET, candidate)
	blackboard[NATIVE_UTIL_CHOICE] = NATIVE_UTIL_LOOT

GLOBAL_DATUM_INIT(native_human_weapon_finder, /bt_action/native_find/weapon, new)

/// The controller's find_weapon search: unarmed humans look for a better weapon in view, then watch for one to come into view.
/bt_action/native_find/weapon
	set_key = BB_MOB_EQUIP_TARGET
	watches_weapons = TRUE

/bt_action/native_find/weapon/wants_search(mob/living/carbon/human/user, list/blackboard)
	return ..() && !ai_npc_has_weapon(user)

/bt_action/native_find/weapon/search(mob/living/carbon/human/user, list/blackboard)
	return user.npc_find_better_weapon(blackboard[BB_WEAPON_TYPE], search_range)

/bt_action/native_find/weapon/atom_allowed(atom/movable/checking, mob/living/carbon/human/user, list/blackboard)
	return user.npc_weapon_wanted(checking, blackboard[BB_WEAPON_TYPE])

// The controller's find behaviour only sets its key; the equip subtree reacts on the next pass.
/bt_action/native_find/weapon/found_atom(mob/living/user, atom/found, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.set_blackboard_key(set_key, found)
	var/datum/field = blackboard[BB_NATIVE_SEARCH_FIELD(type)]
	if(field)
		qdel(field)
	blackboard[BB_NATIVE_SEARCH_READY_AT(type)] = world.time + 2 SECONDS

/// A kick the plan no longer picks fails, and the controller's failed kick forgets its target.
/proc/native_human_drop_kick(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(!blackboard[NATIVE_TECH_KICK_QUEUED])
		return
	blackboard -= NATIVE_TECH_KICK_QUEUED
	root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/// Drops the throw, kick, leap and melee that a pass ending at the restraints subtree never reaches.
/proc/native_human_drop_after_restraints(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	native_human_end_throw(user, blackboard)
	native_human_drop_kick(root, blackboard)
	native_human_drop_after_stand(user, blackboard)

/// Drops the leap and melee that a pass ending at the stand or tree-climb subtree never reaches.
/proc/native_human_drop_after_stand(mob/living/user, list/blackboard)
	blackboard -= NATIVE_TECH_LEAP_QUEUED
	native_human_drop_melee(user, blackboard)

/// Struggles against restraints on the controller's cooldown, which only starts once a struggle ends.
/proc/native_human_struggle_if_ready(mob/living/carbon/user, list/blackboard)
	if(user.doing || blackboard[NATIVE_UTIL_STRUGGLING] || world.time < (blackboard[NATIVE_UTIL_STRUGGLE_READY_AT] || 0))
		return
	blackboard[NATIVE_UTIL_STRUGGLING] = TRUE
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(native_human_struggle), user)

/proc/native_human_struggle(mob/living/carbon/user)
	user.npc_break_restraints()
	var/list/blackboard = user.ai_root?.blackboard
	if(QDELETED(user) || !blackboard)
		return
	blackboard -= NATIVE_UTIL_STRUGGLING
	blackboard[NATIVE_UTIL_STRUGGLE_READY_AT] = world.time + 45 SECONDS

/proc/native_human_resist(mob/living/user)
	user.ai_root?.blackboard[BB_RESISTING] = TRUE
	var/still_resisting = user.npc_resist()
	if(!QDELETED(user) && user.ai_root)
		user.ai_root.blackboard[BB_RESISTING] = still_resisting

/proc/native_human_drop_melee(mob/living/user, list/blackboard)
	if(!blackboard[BB_NATIVE_MELEE_PREPARED])
		return
	blackboard -= BB_NATIVE_MELEE_PREPARED
	blackboard -= BB_NATIVE_MELEE_APPROACH
	blackboard -= BB_NATIVE_SWING_MODIFIERS
	SSai.release_claim(user)
	if(!blackboard[BB_HIGHEST_THREAT_MOB])
		user.ai_root?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	SEND_SIGNAL(user, COMSIG_COMBAT_TARGET_SET, FALSE)

#undef NATIVE_TECH_PLAN_AT
#undef NATIVE_UTIL_CHOICE
#undef NATIVE_UTIL_TRAVEL
#undef NATIVE_UTIL_FOLLOW
#undef NATIVE_UTIL_CLIMB
#undef NATIVE_UTIL_HALT
#undef NATIVE_UTIL_EQUIP
#undef NATIVE_UTIL_LOOT
#undef NATIVE_UTIL_LOOT_READY_AT
#undef NATIVE_UTIL_FIND_QUEUED
#undef NATIVE_UTIL_FIND_TARGET
#undef NATIVE_UTIL_BOW
#undef NATIVE_UTIL_RETRIEVE
#undef NATIVE_UTIL_BOWING
#undef NATIVE_UTIL_BOW_READY_AT
#undef NATIVE_UTIL_RETRIEVE_READY_AT
#undef NATIVE_UTIL_TRUNK
#undef NATIVE_UTIL_CLIMB_READY_AT
#undef NATIVE_UTIL_STRUGGLING
#undef NATIVE_UTIL_STRUGGLE_READY_AT
#undef NATIVE_TECH_HELP_QUEUED
#undef NATIVE_TECH_HELP_READY_AT
#undef NATIVE_TECH_THROW_KNIFE
#undef NATIVE_TECH_THROW_READY_AT
#undef NATIVE_TECH_KICK_QUEUED
#undef NATIVE_TECH_KICK_READY_AT
#undef NATIVE_TECH_LEAP_QUEUED
#undef NATIVE_TECH_LEAP_READY_AT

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
		// The controller only queues melee on the planning pass after it picks a target, so a new engagement waits for that pass.
		if(!blackboard[BB_NATIVE_ENGAGE_AT])
			blackboard[BB_NATIVE_ENGAGE_AT] = native_next_plan_pass(world.time + world.tick_lag)
		if(world.time < blackboard[BB_NATIVE_ENGAGE_AT])
			return NODE_RUNNING
		blackboard -= BB_NATIVE_ENGAGE_AT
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
	// The controller runs a leap beside its melee, so a leap taking the tick keeps the target and swing setup and only drops the path.
	if(blackboard[BB_NATIVE_LEAP_TICK] == world.time)
		var/datum/behavior_tree/node/parallel/root/root = user.ai_root
		if(root && (root.path || root.move_destination))
			user.clear_ai_path()
		return
	blackboard -= BB_NATIVE_SWING_MODIFIERS
	blackboard -= BB_NATIVE_MELEE_PREPARED
	blackboard -= BB_NATIVE_MELEE_APPROACH
	blackboard -= BB_NATIVE_SNEAK_FAILS
	blackboard -= BB_NATIVE_LEASH_TURF
	blackboard -= BB_NATIVE_LEASH_CELL
	blackboard -= BB_NATIVE_BASIC_FAILS
	blackboard -= BB_NATIVE_PATH_ATTEMPTS
	blackboard -= BB_NATIVE_ENGAGE_AT
	. = ..()
	SEND_SIGNAL(user, COMSIG_COMBAT_TARGET_SET, FALSE)
