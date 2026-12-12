#define AIBLK_TARGET_SCAN_READY_AT 4947576
#define AIBLK_ABILITY_READY_AT 5975931
#define AIBLK_ABILITY_PENDING 9727255
#define AIBLK_ABILITY_CASTING 15594843
#define AIBLK_ABILITY_CAST_DONE 8812514
#define AIBLK_SPACING_GOAL 6353004
#define AIBLK_PURSUE_RANGE 12987477
#define AIBLK_CIRCLE_PENDING 8350619
#define AIBLK_RANGED_READY_AT 9529694
#define AIBLK_RANGED_FIRING 14749428
#define AIBLK_LURKER_COCOON_ACTIVE 270325
#define AIBLK_LURKER_COCOONING 14388088
#define AIBLK_LURKER_COCOON_DONE 3279167
#define AIBLK_LURKER_COCOON_READY_AT 3450818

/datum/behavior_tree/node/decorator/service/target_scan
	interval = 0
	var/vision_range = 9
	var/find_targets_above = TRUE

/datum/behavior_tree/node/decorator/service/target_scan/closest

/datum/behavior_tree/node/decorator/service/target_scan/rat
	vision_range = 2

/datum/behavior_tree/node/decorator/service/target_scan/mimic
	vision_range = 1

/datum/behavior_tree/node/decorator/service/target_scan/evaluate(mob/living/npc, atom/target, list/blackboard)
	if(service_tick(npc, blackboard))
		return NODE_SUCCESS
	return child.evaluate(npc, target, blackboard)

/datum/behavior_tree/node/decorator/service/target_scan/service_tick(mob/living/npc, list/blackboard)
	if((blackboard[AIBLK_TARGET_SCAN_READY_AT] || 0) > world.time)
		return FALSE
	blackboard[AIBLK_TARGET_SCAN_READY_AT] = world.time + 2 SECONDS
	var/datum/behavior_tree/node/parallel/root/root = npc.ai_root
	if(!find_target(npc, root, blackboard) || QDELETED(npc))
		return FALSE
	root.cancel_actions()
	found_target(npc, root)
	return TRUE

/datum/behavior_tree/node/decorator/service/target_scan/proc/found_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root)
	return

/datum/behavior_tree/node/decorator/service/target_scan/mimic/found_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root)
	root.cancel_actions()
	var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/mimic_pawn = npc
	if(istype(mimic_pawn))
		mimic_pawn.undisguise()

/datum/behavior_tree/node/decorator/service/target_scan/proc/find_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(npc.pet_passive)
		return FALSE
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum)
		CRASH("No target datum was supplied in the blackboard for [npc]")
	if(targetting_datum.can_attack(npc, blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
		return FALSE
	root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	var/list/potential_targets = viewers(vision_range, npc) - npc
	var/list/targets_from_above
	if(find_targets_above)
		var/turf/turf_above = GET_TURF_ABOVE(get_turf(npc))
		if(turf_above && istransparentturf(turf_above))
			var/list/above_targets = viewers(vision_range, turf_above) - npc
			if(length(above_targets))
				targets_from_above = above_targets
				potential_targets |= above_targets
	if(!length(potential_targets))
		return FALSE
	var/list/filtered_targets = list()
	var/low_hp = (npc.health <= npc.maxHealth * 0.5)
	for(var/atom/potential_target in potential_targets)
		if(targetting_datum.can_attack(npc, potential_target))
			filtered_targets += potential_target
	for(var/mob/living/living_target in filtered_targets)
		if(living_target.stat == DEAD)
			filtered_targets -= living_target
			continue
		if(HAS_TRAIT(living_target, TRAIT_RUN_FOR_IT))
			filtered_targets -= living_target
			continue
		if(!living_target.rogue_sneaking)
			continue
		if(targets_from_above && (living_target in targets_from_above))
			filtered_targets -= living_target
			continue
		if(!npc.npc_detect_sneak(living_target, low_hp ? 30 : 0))
			filtered_targets -= living_target
	if(!length(filtered_targets))
		return FALSE
	var/atom/chosen_target = pick_final_target(npc, filtered_targets)
	root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, chosen_target)
	var/atom/hiding_location = targetting_datum.find_hidden_mobs(npc, chosen_target)
	if(hiding_location)
		root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_location)
	return TRUE

/datum/behavior_tree/node/decorator/service/target_scan/proc/pick_final_target(mob/living/npc, list/filtered_targets)
	return pick(filtered_targets)

/datum/behavior_tree/node/decorator/service/target_scan/closest/pick_final_target(mob/living/npc, list/filtered_targets)
	return get_closest_atom(/atom, filtered_targets, get_turf(npc))

/proc/bt_engaged(mob/living/user, bt_action/action)
	var/datum/behavior_tree/node/action/running = user.ai_root?.running_node
	return istype(running) && running.my_action == action

/datum/behavior_tree/node/action/ability
	my_action = /bt_action/ability

/datum/behavior_tree/node/action/ability/continue_planning
	my_action = /bt_action/ability/continue_planning

/bt_action/ability
	interruptible = FALSE
	var/finish_planning = TRUE
	var/ability_cooldown = 5 SECONDS

/bt_action/ability/continue_planning
	interruptible = TRUE
	finish_planning = FALSE

/bt_action/ability/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_ABILITY_CASTING])
		return held()
	if(blackboard[AIBLK_ABILITY_CAST_DONE])
		blackboard -= AIBLK_ABILITY_CAST_DONE
		if(finish_planning && bt_engaged(user, src))
			return NODE_SUCCESS
	if(blackboard[AIBLK_ABILITY_PENDING])
		if(user.doing || (blackboard[AIBLK_ABILITY_READY_AT] || 0) > world.time)
			return held()
		blackboard -= AIBLK_ABILITY_PENDING
		return cast(user, blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !length(user.actions))
		return NODE_FAILURE
	var/list/candidates = list()
	for(var/datum/action/cooldown/special in user.actions)
		if(!special.IsAvailable() || !special.can_use(current_target))
			continue
		if(!prob(special.npc_use_chance(current_target)))
			continue
		candidates += special
	if(!length(candidates))
		return NODE_FAILURE
	if(length(candidates) > 1)
		candidates -= blackboard[BB_CHOSEN_ACTION]
	user.ai_root.set_blackboard_key(BB_CHOSEN_ACTION, pick(candidates))
	if(user.doing || (blackboard[AIBLK_ABILITY_READY_AT] || 0) > world.time)
		blackboard[AIBLK_ABILITY_PENDING] = TRUE
		return held()
	return cast(user, blackboard)

/bt_action/ability/proc/held()
	return finish_planning ? NODE_RUNNING : NODE_FAILURE

/bt_action/ability/proc/cast(mob/living/user, list/blackboard)
	blackboard[AIBLK_ABILITY_CASTING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(perform_ability), user)
	if(blackboard[AIBLK_ABILITY_CASTING])
		return held()
	blackboard -= AIBLK_ABILITY_CAST_DONE
	return finish_planning ? NODE_SUCCESS : NODE_FAILURE

/bt_action/ability/proc/perform_ability(mob/living/user)
	var/list/blackboard = user.ai_root.blackboard
	var/datum/action/cooldown/ability = blackboard[BB_CHOSEN_ACTION]
	var/mob/living/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!QDELETED(ability) && !QDELETED(current_target))
		user.face_atom(current_target)
		ability.set_ai_aim_lock(get_turf(current_target))
		if(ability.Trigger(target = current_target) && !QDELETED(user) && user.ai_root)
			var/commit = ability.ai_commit_time()
			if(commit > 0)
				user.ai_root.set_blackboard_key(BB_ABILITY_COMMITTED_UNTIL, world.time + commit)
	if(QDELETED(user) || !user.ai_root)
		return
	blackboard = user.ai_root.blackboard
	blackboard[AIBLK_ABILITY_READY_AT] = world.time + ability_cooldown
	if(!isnull(blackboard[BB_BASIC_MOB_CURRENT_TARGET]) && QDELETED(blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
		user.ai_root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	blackboard -= AIBLK_ABILITY_CASTING
	blackboard[AIBLK_ABILITY_CAST_DONE] = TRUE

/bt_action/ability/abort(mob/living/user, list/blackboard)
	blackboard -= AIBLK_ABILITY_PENDING
	if(!isnull(blackboard[BB_BASIC_MOB_CURRENT_TARGET]) && QDELETED(blackboard[BB_BASIC_MOB_CURRENT_TARGET]))
		user.ai_root?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/proc/bt_spacing_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/range = blackboard[AIBLK_PURSUE_RANGE]
	if(range)
		var/atom/goal = blackboard[AIBLK_SPACING_GOAL]
		if(QDELETED(goal) || get_dist(user, goal) <= range)
			bt_spacing_stop(user, root, blackboard)
	var/circle_distance = blackboard[AIBLK_CIRCLE_PENDING]
	if(circle_distance && world.time >= root.next_move_tick)
		blackboard -= AIBLK_CIRCLE_PENDING
		bt_circle_target(user, root, blackboard[BB_BASIC_MOB_CURRENT_TARGET], circle_distance)

/proc/bt_spacing_stop(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/goal = blackboard[AIBLK_SPACING_GOAL]
	if(goal && root.move_destination == goal)
		user.clear_ai_path()
	blackboard -= AIBLK_SPACING_GOAL
	blackboard -= AIBLK_PURSUE_RANGE
	blackboard -= AIBLK_CIRCLE_PENDING

/proc/bt_circle_target(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, minimum_distance)
	if(QDELETED(current_target))
		return
	root.advance_next_move_tick()
	if(get_dist(user, current_target) < minimum_distance)
		var/turf/give_ground = get_step_away(user, current_target)
		if(give_ground && !give_ground.is_blocked_turf(exclude_mobs = TRUE))
			user.Move(give_ground, get_dir(user, give_ground))
			user.face_atom(current_target)
			return
	user.combat_sidestep(current_target)

/datum/behavior_tree/node/action/spacing
	my_action = /bt_action/spacing

/datum/behavior_tree/node/action/spacing/melee
	my_action = /bt_action/spacing/melee

/datum/behavior_tree/node/action/spacing/ranged
	my_action = /bt_action/spacing/ranged

/datum/behavior_tree/node/action/spacing/circling_melee
	my_action = /bt_action/spacing/circling_melee

/bt_action/spacing
	var/minimum_distance = 1
	var/maximum_distance = 4
	var/view_distance = 8
	var/need_los = FALSE
	var/circles = FALSE

/bt_action/spacing/melee
	minimum_distance = 2
	maximum_distance = 2

/bt_action/spacing/ranged
	minimum_distance = 3
	maximum_distance = 6
	need_los = TRUE

/bt_action/spacing/circling_melee
	minimum_distance = 2
	maximum_distance = 2
	circles = TRUE

/bt_action/spacing/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	bt_spacing_tick(user, root, blackboard)
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(current_target) || (need_los && !can_see(user, current_target, view_distance)))
		bt_spacing_stop(user, root, blackboard)
		return NODE_FAILURE
	var/range = get_dist(user, current_target)
	var/attack_ready = ready_to_attack(user)
	if(world.time < blackboard[BB_ABILITY_COMMITTED_UNTIL])
		pursue(user, root, current_target, minimum_distance, blackboard)
		return NODE_FAILURE
	if(range < minimum_distance || !attack_ready)
		give_ground(user, root, current_target, blackboard)
		return NODE_FAILURE
	var/can_reach = need_los || user.Adjacent(current_target) || user.CanReach(current_target)
	if(!can_reach)
		minimum_distance = 1
	pursue(user, root, current_target, minimum_distance, blackboard)
	return NODE_FAILURE

/bt_action/spacing/proc/ready_to_attack(mob/living/user)
	return user.next_move < world.time

/bt_action/spacing/ranged/ready_to_attack(mob/living/user)
	for(var/datum/action/cooldown/special in user.actions)
		if(special.npc_max_range > 1 && special.IsAvailable())
			return TRUE
	return FALSE

/bt_action/spacing/proc/pursue(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, range, list/blackboard)
	if(blackboard[AIBLK_SPACING_GOAL] != current_target || !blackboard[AIBLK_PURSUE_RANGE])
		bt_spacing_stop(user, root, blackboard)
		if(get_dist(user, current_target) <= range)
			return
		blackboard[AIBLK_SPACING_GOAL] = current_target
		blackboard[AIBLK_PURSUE_RANGE] = range
	var/pursue_range = blackboard[AIBLK_PURSUE_RANGE]
	if(get_dist(user, current_target) <= pursue_range)
		bt_spacing_stop(user, root, blackboard)
		return
	if(root.move_destination == current_target && length(root.path))
		return
	if(!user.set_ai_path_to(current_target) || !length(root.path))
		return
	for(var/step_index in 1 to length(root.path))
		if(get_dist(root.path[step_index], current_target) <= pursue_range)
			if(step_index < length(root.path))
				root.path.Cut(step_index + 1)
			return

/bt_action/spacing/proc/give_ground(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	if(circles)
		if(!blackboard[AIBLK_CIRCLE_PENDING])
			bt_spacing_stop(user, root, blackboard)
			blackboard[AIBLK_CIRCLE_PENDING] = minimum_distance
			bt_spacing_tick(user, root, blackboard)
		return
	var/turf/stepping_to = blackboard[AIBLK_SPACING_GOAL]
	if(isturf(stepping_to) && root.move_destination == stepping_to && length(root.path))
		return
	bt_spacing_stop(user, root, blackboard)
	user.face_atom(current_target)
	var/turf/next_step = get_step_away(user, current_target)
	if(isnull(next_step) || next_step.is_blocked_turf(exclude_mobs = TRUE))
		var/list/all_dirs = GLOB.alldirs.Copy()
		all_dirs -= get_dir(user, next_step)
		all_dirs -= get_dir(user, current_target)
		shuffle_inplace(all_dirs)
		next_step = null
		for(var/dir in all_dirs)
			var/turf/candidate = get_step(user, dir)
			if(!isnull(candidate) && !candidate.is_blocked_turf(exclude_mobs = TRUE))
				next_step = candidate
				break
		if(!next_step)
			return
	root.path = list(next_step)
	root.move_destination = next_step
	blackboard[AIBLK_SPACING_GOAL] = next_step

/bt_action/spacing/abort(mob/living/user, list/blackboard)
	return

/datum/behavior_tree/node/action/melee/static
	my_action = /bt_action/melee/static_attack

/bt_action/melee/static_attack
	sidestep_chance = 0

/bt_action/melee/static_attack/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		if(bt_engaged(user, src))
			abort(user, blackboard)
		return NODE_FAILURE
	bt_spacing_tick(user, root, blackboard)
	if(blackboard[AIBLK_SWING_AT])
		return NODE_RUNNING
	if(user.doing || (blackboard[AIBLK_MELEE_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	var/reaction_time = user.npc_reaction_time()
	if(world.time + reaction_time < user.next_move)
		return NODE_RUNNING
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target))
		abort(user, blackboard)
		return NODE_SUCCESS
	root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, targetting_datum.find_hidden_mobs(user, current_target))
	user.face_atom(current_target)
	if(length(user.possible_a_intents))
		user.a_intent = pick(user.possible_a_intents)
	blackboard[AIBLK_SWING_TURF] = get_turf(current_target)
	blackboard[AIBLK_SWING_AT] = world.time + reaction_time
	INVOKE_ASYNC(src, PROC_REF(timed_resolve), user, current_target, reaction_time)
	return NODE_RUNNING

/bt_action/melee/static_attack/timed_resolve(mob/living/user, atom/current_target, reaction_time)
	sleep(reaction_time)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	if(!blackboard[AIBLK_SWING_AT])
		return
	if(QDELETED(current_target))
		end_swing(blackboard)
		return
	resolve_swing(user, user.ai_root, current_target, blackboard)

/bt_action/melee/static_attack/resolve_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/atom/swing_at = user.pick_swing_target(current_target, blackboard[AIBLK_SWING_TURF], blackboard[BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION])
	if(!swing_at || !user.claim_pack_swing(current_target))
		end_swing(blackboard)
		return FALSE
	swing(user, swing_at)
	if(QDELETED(user) || !user.ai_root)
		return FALSE
	blackboard[BB_SWINGS_SINCE_CIRCLING] = (blackboard[BB_SWINGS_SINCE_CIRCLING] || 0) + 1
	end_swing(blackboard)
	return TRUE

/bt_action/melee/static_attack/abort(mob/living/user, list/blackboard)
	blackboard -= AIBLK_SWING_AT
	blackboard -= AIBLK_SWING_TURF
	user.ai_root?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/datum/behavior_tree/node/action/melee/opportunistic
	my_action = /bt_action/melee/opportunistic

/datum/behavior_tree/node/action/melee/opportunistic/event_loc
	my_action = /bt_action/melee/opportunistic/event_loc

/bt_action/melee/opportunistic
	sidestep_chance = 0
	var/travel_key

/bt_action/melee/opportunistic/event_loc
	travel_key = BB_TRAVEL_DESTINATION

/bt_action/melee/opportunistic/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !user.Adjacent(current_target) || LAZYLEN(user.do_afters))
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(travel_key && blackboard[travel_key])
		root.clear_blackboard_key(travel_key)
	if(!blackboard[BB_TARGETTING_DATUM])
		CRASH("No target datum was supplied in the blackboard for [user]")
	if(blackboard[AIBLK_SWING_AT] || user.doing || !user.CanReach(current_target))
		return NODE_FAILURE
	begin_swing(user, root, current_target, blackboard)
	return NODE_FAILURE

/bt_action/melee/opportunistic/abort(mob/living/user, list/blackboard)
	blackboard -= AIBLK_SWING_AT
	blackboard -= AIBLK_SWING_TURF
	if(!blackboard[BB_HIGHEST_THREAT_MOB])
		user.ai_root?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/datum/behavior_tree/node/action/ranged
	my_action = /bt_action/ranged

/datum/behavior_tree/node/action/ranged/opportunistic
	my_action = /bt_action/ranged/opportunistic

/datum/behavior_tree/node/action/ranged/opportunistic/mirespider_lurker
	my_action = /bt_action/ranged/opportunistic/mirespider_lurker

/bt_action/ranged
	interruptible = FALSE
	var/attack_cooldown = 0.6 SECONDS

/bt_action/ranged/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		if(bt_engaged(user, src))
			abort(user, blackboard)
		return NODE_FAILURE
	bt_spacing_tick(user, root, blackboard)
	if(blackboard[AIBLK_RANGED_FIRING] || user.doing || (blackboard[AIBLK_RANGED_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target) || current_target == user)
		abort(user, blackboard)
		return NODE_SUCCESS
	var/atom/hiding_location = targetting_datum.find_hidden_mobs(user, current_target)
	root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_location)
	user.face_atom(current_target)
	fire(user, hiding_location || current_target, blackboard)
	return NODE_RUNNING

/bt_action/ranged/proc/fire(mob/living/user, atom/shoot_at, list/blackboard)
	blackboard[AIBLK_RANGED_FIRING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(ranged_attack), user, shoot_at)

/bt_action/ranged/proc/ranged_attack(mob/living/user, atom/shoot_at)
	user.RangedAttack(shoot_at)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	blackboard -= AIBLK_RANGED_FIRING
	blackboard[AIBLK_RANGED_READY_AT] = world.time + attack_cooldown

/bt_action/ranged/abort(mob/living/user, list/blackboard)
	user.ai_root?.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)

/bt_action/ranged/opportunistic
	interruptible = TRUE
	attack_cooldown = 0.4 SECONDS

/bt_action/ranged/opportunistic/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/mob/living/simple_animal/hostile/hostile_pawn = user
	if(!istype(hostile_pawn) || !hostile_pawn.ranged || hostile_pawn.ranged_cooldown > world.time)
		return NODE_FAILURE
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || user.Adjacent(current_target))
		return NODE_FAILURE
	if(blackboard[AIBLK_RANGED_FIRING] || user.doing || current_target == user)
		return NODE_FAILURE
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum?.can_attack(user, current_target))
		return NODE_FAILURE
	user.face_atom(current_target)
	fire(user, current_target, blackboard)
	return NODE_FAILURE

/bt_action/ranged/opportunistic/abort(mob/living/user, list/blackboard)
	return

/bt_action/ranged/opportunistic/mirespider_lurker
	interruptible = FALSE

/bt_action/ranged/opportunistic/mirespider_lurker/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_LURKER_COCOON_ACTIVE])
		return cocoon_tick(user, user.ai_root, blackboard)
	if(blackboard[AIBLK_TARGET_UNPLANNED])
		return NODE_FAILURE
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return NODE_FAILURE
	if(isliving(current_target))
		var/mob/living/living_target = current_target
		if(living_target.stat || living_target.getBruteLoss() > 500)
			user.ai_root.set_blackboard_key(BB_BASIC_MOB_COCOON_TARGET, living_target)
			blackboard -= AIBLK_LURKER_COCOON_DONE
			blackboard[AIBLK_LURKER_COCOON_ACTIVE] = TRUE
			return cocoon_tick(user, user.ai_root, blackboard)
	var/mob/living/simple_animal/hostile/rogue/mirespider_lurker/lurker = user
	if(istype(lurker))
		lurker.clear_followers_if_any()
	return ..()

/bt_action/ranged/opportunistic/mirespider_lurker/proc/cocoon_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(blackboard[AIBLK_LURKER_COCOONING])
		return NODE_RUNNING
	if(blackboard[AIBLK_LURKER_COCOON_DONE])
		finish_cocoon(user, root, blackboard)
		return NODE_SUCCESS
	var/mob/living/cocoon_target = blackboard[BB_BASIC_MOB_COCOON_TARGET]
	if(QDELETED(cocoon_target) || !isliving(cocoon_target))
		finish_cocoon(user, root, blackboard)
		return NODE_SUCCESS
	if(!user.CanReach(cocoon_target) || get_dist(user, cocoon_target) > 1)
		if(root.move_destination != cocoon_target || !length(root.path))
			user.set_ai_path_to(cocoon_target)
		return NODE_RUNNING
	if(root.path || root.move_destination)
		user.clear_ai_path()
	if(user.doing || (blackboard[AIBLK_LURKER_COCOON_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	if(istype(cocoon_target.loc, /obj/structure/spider/cocoon))
		finish_cocoon(user, root, blackboard)
		return NODE_SUCCESS
	if(cocoon_target.stat)
		blackboard[AIBLK_LURKER_COCOONING] = TRUE
		INVOKE_ASYNC(src, PROC_REF(spin_cocoon), user, cocoon_target)
		return NODE_RUNNING
	blackboard[AIBLK_LURKER_COCOON_READY_AT] = world.time + 1 SECONDS
	return NODE_RUNNING

/bt_action/ranged/opportunistic/mirespider_lurker/proc/spin_cocoon(mob/living/user, mob/living/cocoon_target)
	var/succeeded = FALSE
	if(do_after(user, 5 SECONDS, FALSE, cocoon_target) && !QDELETED(cocoon_target))
		succeeded = TRUE
		if(!istype(cocoon_target.loc, /obj/structure/spider/cocoon))
			var/obj/structure/spider/cocoon/cocoon = new /obj/structure/spider/cocoon(get_turf(cocoon_target))
			cocoon_target.forceMove(cocoon)
			cocoon_target.apply_status_effect(/datum/status_effect/buff/healing/spider_cocoon, 0.25)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	blackboard -= AIBLK_LURKER_COCOONING
	blackboard[AIBLK_LURKER_COCOON_READY_AT] = world.time + 1 SECONDS
	if(succeeded)
		blackboard[AIBLK_LURKER_COCOON_DONE] = TRUE

/bt_action/ranged/opportunistic/mirespider_lurker/proc/finish_cocoon(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/cocoon_target = blackboard[BB_BASIC_MOB_COCOON_TARGET]
	if(cocoon_target && root.move_destination == cocoon_target)
		user.clear_ai_path()
	root.clear_blackboard_key(BB_BASIC_MOB_COCOON_TARGET)
	blackboard -= AIBLK_LURKER_COCOON_ACTIVE
	blackboard -= AIBLK_LURKER_COCOON_DONE

/bt_action/ranged/opportunistic/mirespider_lurker/abort(mob/living/user, list/blackboard)
	if(blackboard[AIBLK_LURKER_COCOON_ACTIVE] && user.ai_root)
		finish_cocoon(user, user.ai_root, blackboard)
