#define BT_ARENA_SIZE 9
#define BT_ARENA_SPACING 11
#define BT_ARENA_REACH 55
#ifndef BT_ARENA_RUN
#define BT_ARENA_RUN (12 SECONDS)
#endif
#ifndef BT_ARENA_RUNS
#define BT_ARENA_RUNS 6
#endif
#ifndef BT_ARENA_RECHECK_RUNS
#define BT_ARENA_RECHECK_RUNS 18
#endif
#define BT_ARENA_Z 3.3

/datum/bt_arena_counter
	var/count = 0

/datum/bt_arena_counter/proc/on_event()
	SIGNAL_HANDLER
	count++

GLOBAL_VAR_INIT(bt_parity_spawn_controllers, FALSE)

/mob/living
	var/bt_parity_twin = FALSE
	var/list/bt_parity_behavior_counts

/proc/bt_parity_count_behavior(mob/living/pawn, behavior_type)
	if(!istype(pawn) || !pawn.bt_parity_behavior_counts)
		return
	var/key = replacetext(replacetext("[behavior_type]", "/datum/ai_behavior", ""), "/bt_behavior", "")
	pawn.bt_parity_behavior_counts[key] += 1
#ifdef BT_PARITY_TRACE
	bt_parity_report("BEHAVIOR [world.time] [pawn.ai_controller ? "controller" : "tree"] [key] target=[pawn.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)] at=[pawn.x],[pawn.y] status=[pawn.ai_current_status()]")
#endif

/datum/behavior_tree/node/decorator/service/aggro_scan/native_find_aggro_target(mob/living/living_mob, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(!living_mob.doing)
		bt_parity_count_behavior(living_mob, /datum/ai_behavior/find_aggro_targets)
	return ..()

/bt_action/native_melee/var/bt_parity_behavior = /datum/ai_behavior/basic_melee_attack

/bt_action/native_melee/circler
	bt_parity_behavior = /datum/ai_behavior/basic_melee_attack/circler

/bt_action/native_melee/human
	bt_parity_behavior = /datum/ai_behavior/basic_melee_attack/human_npc

/bt_action/native_melee/human/begin_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	bt_parity_count_behavior(user, bt_parity_behavior)
	return ..()

#ifdef BT_PARITY_TRACE
/bt_action/native_melee/human/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	. = ..()
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(current_target && user.ai_root)
		bt_parity_report("HMELEE [world.time] [user] result=[.] dist=[get_dist(user, current_target)] reach=[user.CanReach(current_target, user.get_active_held_item())] approach=[blackboard[BB_NATIVE_MELEE_APPROACH]] swing=[blackboard[BB_NATIVE_SWING_AT]] ready=[blackboard[BB_NATIVE_MELEE_READY_AT]] path=[length(user.ai_root.path)] dest=[user.ai_root.move_destination] doing=[user.doing] at=[user.x],[user.y]")
#endif

/bt_action/native_melee/begin_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	bt_parity_count_behavior(user, bt_parity_behavior)
#ifdef BT_PARITY_TRACE
	bt_parity_report("SWING begin [user] t=[world.time] next_move=[user.next_move] react=[user.npc_reaction_time()] per=[user.STAPER] int=[user.STAINT]")
#endif
	return ..()

#ifdef BT_PARITY_TRACE
/bt_action/native_melee/evaluate(mob/living/user, atom/target, list/blackboard)
	. = ..()
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(istype(user, /mob/living/simple_animal/hostile/retaliate/rogue/revenant) && current_target)
		bt_parity_report("MELEE [world.time] result=[.] dist=[get_dist(user, current_target)] reach=[user.CanReach(current_target)] path=[length(user.ai_root.path)] dest=[user.ai_root.move_destination] at=[user.x],[user.y] tgt=[current_target.x],[current_target.y] nextmove=[user.ai_root.next_move_tick] delay=[user.ai_root.next_move_delay]")

/bt_action/native_melee/resolve_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	bt_parity_report("SWING resolve [user] t=[world.time] next_move=[user.next_move]")
	return ..()

/datum/ai_behavior/basic_melee_attack/perform(delta_time, datum/ai_controller/controller, target_key, targetting_datum_key, hiding_location_key)
	var/mob/living/swinger = controller.pawn
	bt_parity_report("SWING controller [swinger] t=[world.time] next_move=[swinger.next_move] react=[swinger.npc_reaction_time()]")
	return ..()
#endif

/bt_action/native_run_away/evaluate(mob/living/user, atom/target, list/blackboard)
	if(!user.doing)
		bt_parity_count_behavior(user, /datum/ai_behavior/run_away_from_target)
	return ..()

/bt_action/native_call_reinforcements/perform_reinforcements(mob/living/user, list/blackboard)
	bt_parity_count_behavior(user, isnull(blackboard[BB_REINFORCEMENTS_SAY]) ? /datum/ai_behavior/perform_emote : /datum/ai_behavior/perform_speech)
	bt_parity_count_behavior(user, /datum/ai_behavior/call_reinforcements)
	return ..()

/bt_action/native_attack_obstructions/perform_obstruction_attack(mob/living/user, atom/current_target, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/attack_obstructions)
	return ..()

/bt_action/native_find/dead_bodies/search(mob/living/user, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/find_and_set/dead_bodies)
	return ..()

/bt_action/native_find/food/search(mob/living/user, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/find_and_set/in_list)
	return ..()

/bt_action/native_eat/dead_body/start_eating(mob/living/user, atom/movable/food, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/eat_dead_body)
	return ..()

/bt_action/native_eat/from_ground/start_eating(mob/living/user, atom/movable/food, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/eat_food_from_ground)
	return ..()

/bt_action/native_travel/arrived(mob/living/user, list/blackboard)
	bt_parity_count_behavior(user, clear_target ? /datum/ai_behavior/travel_towards/stop_on_arrival : /datum/ai_behavior/travel_towards)
	return ..()

/bt_action/native_deadite_next_step/perform_next_step(mob/living/user, list/path, list/blackboard)
	bt_parity_count_behavior(user, /datum/ai_behavior/find_next_deadite_migration_step)
	return ..()

/datum/ai_controller/ProcessBehavior(delta_time, datum/ai_behavior/behavior)
	var/mob/living/counted_pawn = pawn
	if(!counted_pawn.doing && !running_behaviors[behavior])
		bt_parity_count_behavior(pawn, behavior.type)
	return ..()

/datum/behavior_tree/node/parallel/root/ProcessBehavior(delta_time, bt_behavior/behavior)
	if(!pawn.doing && !running_behaviors[behavior])
		bt_parity_count_behavior(pawn, behavior.type)
	return ..()

/mob/living/New(loc, ...)
	if(GLOB.bt_parity_spawn_controllers)
		bt_parity_twin = TRUE
		if(bt_tree)
			var/datum/behavior_tree/node/tree = bt_tree
			var/controller_type = initial(tree.converted_from)
			if(controller_type)
				ai_controller = controller_type
				bt_tree = null
	return ..()

/mob/living/ai_upgrade_brain(controller_type)
	if(bt_parity_twin && !ai_controller && !ai_root)
		ai_controller = controller_type
		InitializeAIController()
		return
	return ..()

/proc/bt_parity_spawn_controller(mob_type, turf/where)
	GLOB.bt_parity_spawn_controllers = TRUE
	. = new mob_type(where)
	GLOB.bt_parity_spawn_controllers = FALSE

/proc/bt_parity_value_repr(value)
	if(isdatum(value))
		var/datum/D = value
		return "[D.type]"
	if(islist(value))
		var/list/L = value
		var/list/parts = list()
		for(var/key in L)
			var/part = bt_parity_value_repr(key)
			if(!isnum(key) && !isnull(L[key]))
				part += "=[bt_parity_value_repr(L[key])]"
			parts += part
		sortTim(parts, GLOBAL_PROC_REF(cmp_text_asc))
		return "list([jointext(parts, ",")])"
	return "[value]"

/proc/bt_parity_converted_types(kind = "animal")
	var/list/types = list()
	var/root_type = /mob/living/simple_animal
	if(kind == "human")
		root_type = /mob/living/carbon/human
	for(var/mob_type in subtypesof(root_type))
		var/mob/living/candidate = mob_type
		var/tree = initial(candidate.bt_tree)
		var/datum/behavior_tree/node/tree_type = tree
		if(!tree || !initial(tree_type.converted_from))
			continue
#ifdef BT_ARENA_TREE
		if(!ispath(tree, BT_ARENA_TREE))
			continue
#endif
		if(findtext("[mob_type]", "bt_parity") || findtext("[mob_type]", "bt_temp"))
			continue
#ifdef BT_ARENA_FILTER
		var/wanted = FALSE
		for(var/fragment in BT_ARENA_FILTER)
			if(findtext("[mob_type]", fragment))
				wanted = TRUE
		if(!wanted)
			continue
#endif
		types += mob_type
	return types

/proc/bt_parity_one_per_tree(list/types)
	var/list/seen = list()
	var/list/picked = list()
	for(var/mob_type in types)
		var/mob/living/simple_animal/candidate = mob_type
		var/tree = initial(candidate.bt_tree)
		if(seen[tree])
			continue
		seen[tree] = TRUE
		picked += mob_type
	return picked

/// Two-sided exact binomial test at p < 0.01 that two event totals from equally many runs share one rate.
/proc/bt_parity_binomial_differs(count_a, count_b)
	var/total = count_a + count_b
	if(!total)
		return FALSE
	var/low = min(count_a, count_b)
	var/tail = 0
	var/term = 0.5 ** total
	for(var/k in 0 to low)
		tail += term
		term = term * (total - k) / (k + 1)
	return 2 * tail < 0.01

/proc/bt_parity_mean(list/values)
	var/total = 0
	for(var/v in values)
		total += v
	return length(values) ? total / length(values) : 0

/proc/bt_parity_variance(list/values)
	var/mean = bt_parity_mean(values)
	var/total = 0
	for(var/v in values)
		total += (v - mean) ** 2
	return length(values) > 1 ? total / (length(values) - 1) : 0

/proc/bt_parity_same(list/tree_values, list/controller_values, floor)
	var/gap = abs(bt_parity_mean(tree_values) - bt_parity_mean(controller_values))
	var/standard_error = sqrt(bt_parity_variance(tree_values) / length(tree_values) + bt_parity_variance(controller_values) / length(controller_values))
	return gap <= max(floor, BT_ARENA_Z * standard_error)

/proc/bt_parity_arena_human(turf/where, client_like = TRUE, godmode = FALSE)
	var/mob/living/carbon/human/H = new(where)
	if(godmode)
		H.status_flags |= GODMODE
	if(client_like)
		H.enable_client_mobs_in_contents()
	return H

/proc/bt_parity_hurt(mob/living/victim)
	if(QDELETED(victim))
		return 0
	. = victim.getBruteLoss() + victim.getFireLoss() + victim.getToxLoss() + victim.getOxyLoss()
	if(.)
		victim.fully_heal()

/datum/bt_scenario
	var/name
	var/one_per_tree = TRUE
	var/list/floors = list()
	/// Metrics the native human tree changes on purpose, reported but not judged against the controller.
	var/list/native_human_changes = list()
	var/list/kinds = list("animal")
	var/run_time = BT_ARENA_RUN
	var/list/tree_may_be_faster = list()

/datum/bt_scenario/proc/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	return

/datum/bt_scenario/proc/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	return

/datum/bt_scenario/proc/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	for(var/key in floors)
		if(isnull(metrics[key]))
			metrics[key] = 0

/datum/bt_scenario/proc/turf_at(datum/unit_test/test, list/corner, dx, dy)
	return bt_test_turf(test, corner[1] + dx, corner[2] + dy)

/datum/bt_scenario/proc/count_target_losses(mob/living/beast, list/arena, list/metrics)
	var/has_target = !!beast.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)
	if(arena["had_target"] && !has_target)
		metrics["target_losses"] += 1
	arena["had_target"] = has_target

/datum/bt_scenario/proc/count_steps(mob/living/simple_animal/beast, list/arena, list/metrics)
	if(beast.x != arena["last_x"] || beast.y != arena["last_y"])
		metrics["steps"] += 1
		arena["last_x"] = beast.x
		arena["last_y"] = beast.y

/datum/bt_scenario/proc/hook_counters(mob/living/simple_animal/beast, list/arena)
	var/datum/bt_arena_counter/attacks = new
	attacks.RegisterSignal(beast, COMSIG_HOSTILE_PRE_ATTACKINGTARGET, TYPE_PROC_REF(/datum/bt_arena_counter, on_event))
	var/datum/bt_arena_counter/abilities = new
	abilities.RegisterSignal(beast, COMSIG_MOB_ABILITY_STARTED, TYPE_PROC_REF(/datum/bt_arena_counter, on_event))
	arena["attacks"] = attacks
	arena["abilities"] = abilities
	var/datum/bt_arena_counter/hits = new
	var/mob/living/victim = arena["victim"]
	if(victim)
		// Plain humans only relay attacks with this element, so human weapon hits were never counted.
		victim.AddElement(/datum/element/relay_attackers)
		hits.RegisterSignal(victim, COMSIG_ATOM_WAS_ATTACKED, TYPE_PROC_REF(/datum/bt_arena_counter, on_event))
	arena["hits"] = hits

/datum/bt_scenario/proc/read_counters(list/arena, list/metrics, elapsed)
	var/datum/bt_arena_counter/attacks = arena["attacks"]
	var/datum/bt_arena_counter/abilities = arena["abilities"]
	var/datum/bt_arena_counter/hits = arena["hits"]
	metrics["attacks"] = attacks?.count || 0
	metrics["abilities"] = abilities?.count || 0
	metrics["hits"] = hits?.count || 0
	if(isnull(metrics["first_attack"]) && metrics["attacks"])
		metrics["first_attack"] = elapsed

/datum/bt_scenario/proc/fill_unreached(list/metrics, list/keys)
	for(var/key in keys)
		if(isnull(metrics[key]))
			metrics[key] = BT_ARENA_RUN

/datum/bt_scenario/combat
	name = "combat"
	one_per_tree = FALSE
	floors = list("first_target" = 3, "first_attack" = 4, "attacks" = 1, "hits" = 1, "damage" = 15, "steps" = 2, "mean_distance" = 0.5, "abilities" = 1, "target_losses" = 1)
	kinds = list("animal", "human")

/datum/bt_scenario/combat/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, BT_ARENA_SIZE - 2, BT_ARENA_SIZE - 2))
	hook_counters(beast, arena)

/datum/bt_scenario/combat/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/mob/living/victim = arena["victim"]
	if(isnull(metrics["first_target"]) && beast.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET))
		metrics["first_target"] = elapsed
	count_target_losses(beast, arena, metrics)
	metrics["damage"] += bt_parity_hurt(victim)
	metrics["distance_sum"] += get_dist(beast, victim)
	metrics["samples"] += 1
	count_steps(beast, arena, metrics)
	read_counters(arena, metrics, elapsed)

/datum/bt_scenario/combat/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_target", "first_attack"))
	metrics["mean_distance"] = metrics["samples"] ? metrics["distance_sum"] / metrics["samples"] : 0
	return ..()

/datum/bt_scenario/combat/wounded
	name = "wounded (fleeing)"
	one_per_tree = TRUE

/datum/bt_scenario/combat/wounded/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	. = ..()
	beast.adjustBruteLoss(beast.maxHealth * 0.7)

/datum/bt_scenario/eating
	name = "eating"
	floors = list("corpse_eaten" = 5, "food_eaten" = 5, "steps" = 2)

/datum/bt_scenario/eating/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["watcher"] = bt_parity_arena_human(turf_at(test, corner, 0, BT_ARENA_SIZE - 1), godmode = TRUE)
	var/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test/corpse = new(turf_at(test, corner, BT_ARENA_SIZE - 2, BT_ARENA_SIZE - 2))
	corpse.death()
	arena["corpse"] = corpse
	var/list/foods = beast.ai_bb_get(BB_BASIC_FOODS)
	for(var/candidate in foods)
		if(ispath(candidate, /obj/item))
			arena["food"] = new candidate(turf_at(test, corner, BT_ARENA_SIZE - 2, 1))
			break

/datum/bt_scenario/eating/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/atom/movable/corpse = arena["corpse"]
	if(isnull(metrics["corpse_eaten"]) && (QDELETED(corpse) || !isturf(corpse.loc)))
		metrics["corpse_eaten"] = elapsed
	var/atom/movable/food = arena["food"]
	if(food && isnull(metrics["food_eaten"]) && (QDELETED(food) || !isturf(food.loc)))
		metrics["food_eaten"] = elapsed
	count_steps(beast, arena, metrics)

/datum/bt_scenario/eating/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("corpse_eaten", "food_eaten"))
	return ..()

/datum/bt_scenario/summon_follow
	name = "summon follows its summoner"
	kinds = list("animal", "human")
	floors = list("mean_distance" = 0.5, "steps" = 2, "attacks" = 1)

/datum/bt_scenario/summon_follow/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	var/mob/living/carbon/human/summoner = bt_parity_arena_human(turf_at(test, corner, 3, 3), godmode = TRUE)
	arena["watcher"] = summoner
	beast.AddComponent(/datum/component/conjured_minion, summoner)
	hook_counters(beast, arena)
	var/list/walk = list()
	for(var/i in 1 to 6)
		walk += list(EAST, EAST, EAST, NORTH, NORTH, NORTH, WEST, WEST, WEST, SOUTH, SOUTH, SOUTH)
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(bt_parity_walk), summoner, walk, 3)

/datum/bt_scenario/summon_follow/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	metrics["distance_sum"] += get_dist(beast, arena["watcher"])
	metrics["samples"] += 1
	count_steps(beast, arena, metrics)
	read_counters(arena, metrics, elapsed)

/datum/bt_scenario/summon_follow/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	metrics["mean_distance"] = metrics["samples"] ? metrics["distance_sum"] / metrics["samples"] : 0
	return ..()

/datum/bt_scenario/summon_order
	var/order

/datum/bt_scenario/summon_order/attack
	name = "summon ordered to attack"
	order = "attack"
	floors = list("first_attack" = 4, "attacks" = 1, "damage" = 15, "steps" = 2)

/datum/bt_scenario/summon_order/goto_turf
	name = "summon ordered to a spot"
	order = "goto"
	floors = list("arrived" = 4, "steps" = 2)

/datum/bt_scenario/summon_order/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	var/mob/living/carbon/human/summoner = bt_parity_arena_human(turf_at(test, corner, 0, BT_ARENA_SIZE - 1), godmode = TRUE)
	arena["watcher"] = summoner
	beast.AddComponent(/datum/component/conjured_minion, summoner)
	beast.faction |= "bt_parity_minions"
	hook_counters(beast, arena)
	var/datum/action/cooldown/spell/minion_order/spell = new(summoner)
	spell.Grant(summoner)
	arena["spell"] = spell
	var/turf/destination = turf_at(test, corner, BT_ARENA_SIZE - 2, 1)
	arena["destination"] = destination
	if(order == "attack")
		var/mob/living/carbon/human/target = bt_parity_arena_human(turf_at(test, corner, BT_ARENA_SIZE - 2, BT_ARENA_SIZE - 2), client_like = FALSE)
		arena["victim"] = target
		spell.process_minions(order_type = "attack", target = target, faction_tag = "bt_parity_minions")
	else
		spell.process_minions(order_type = "goto", target_location = destination, faction_tag = "bt_parity_minions")

/datum/bt_scenario/summon_order/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	read_counters(arena, metrics, elapsed)
	metrics["damage"] += bt_parity_hurt(arena["victim"])
	if(isnull(metrics["arrived"]) && get_dist(beast, arena["destination"]) <= 1)
		metrics["arrived"] = elapsed
	count_steps(beast, arena, metrics)

/datum/bt_scenario/summon_order/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_attack", "arrived"))
	qdel(arena["spell"])
	return ..()

/datum/bt_scenario/raised_target
	name = "commanded target (necromancer raise)"
	floors = list("first_attack" = 4, "attacks" = 1, "damage" = 15, "steps" = 2)

/datum/bt_scenario/raised_target/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["watcher"] = bt_parity_arena_human(turf_at(test, corner, 0, BT_ARENA_SIZE - 1), godmode = TRUE)
	var/mob/living/carbon/human/target = bt_parity_arena_human(turf_at(test, corner, BT_ARENA_SIZE - 2, BT_ARENA_SIZE - 2), client_like = FALSE)
	arena["victim"] = target
	hook_counters(beast, arena)
	beast.ai_bb_set(BB_BASIC_MOB_CURRENT_TARGET, target)
	beast.ai_bb_set(BB_HIGHEST_THREAT_MOB, target)

/datum/bt_scenario/raised_target/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	read_counters(arena, metrics, elapsed)
	metrics["damage"] += bt_parity_hurt(arena["victim"])
	count_steps(beast, arena, metrics)

/datum/bt_scenario/raised_target/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_attack"))
	return ..()

/datum/bt_scenario/migration
	floors = list("arrived" = 4, "closest" = 1, "steps" = 2)
	tree_may_be_faster = list("arrived")

/datum/bt_scenario/migration/wander
	name = "animal migration"

/datum/bt_scenario/migration/deadite
	name = "deadite migration"

/datum/bt_scenario/migration/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["watcher"] = bt_parity_arena_human(turf_at(test, corner, 0, BT_ARENA_SIZE - 1), godmode = TRUE)
	var/turf/waypoint = turf_at(test, corner, BT_ARENA_SIZE - 2, 1)
	var/turf/destination = turf_at(test, corner, BT_ARENA_SIZE - 2, BT_ARENA_SIZE - 2)
	arena["destination"] = destination
	if(istype(src, /datum/bt_scenario/migration/wander))
		beast.ai_bb_set(BB_WANDER_POINT, destination)
		beast.ai_append_subtree(/datum/ai_planning_subtree/travel_to_point/and_clear_target/wander)
	else
		beast.ai_append_subtree(/datum/ai_planning_subtree/deadite_migration)
		beast.ai_bb_set("deadite_migration_path", list(WEAKREF(waypoint), WEAKREF(destination)))
		beast.ai_bb_set("deadite_migration_target", waypoint)
		beast.ai_bb_set("deadite_travel_target", waypoint)

/datum/bt_scenario/migration/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/distance = get_dist(beast, arena["destination"])
	if(isnull(metrics["closest"]) || distance < metrics["closest"])
		metrics["closest"] = distance
	if(isnull(metrics["arrived"]) && distance <= 1)
		metrics["arrived"] = elapsed
	count_steps(beast, arena, metrics)

/datum/bt_scenario/migration/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("arrived"))
	return ..()

/datum/unit_test/bt_parity_all_controllers
	priority = TEST_LONGER
	var/current_step
	var/kind = "animal"

/datum/unit_test/bt_parity_all_controllers/Run()
#ifndef BT_PARITY_FULL
	TEST_NOTICE(src, "skipped: build with BT_PARITY_FULL to run the full side-by-side parity suite")
#else
#ifdef BT_PARITY_LEGACY_PATHS
	var/native_was = bt_parity_set_native_paths(FALSE)
#else
	// Live servers route both brains through the Rust nav, so parity is judged on it rather than the DM pathfinder.
	if(!SSnav.live || !nav_test_wait_mirror(src))
		TEST_FAIL("ImpossibleRust nav is required for parity runs (build with BT_PARITY_LEGACY_PATHS to judge on the DM pathfinder)")
		return
	var/native_was = bt_parity_set_native_paths(TRUE)
	var/served_before = SSnav.paths_served
	var/fallback_before = SSnav.paths_fallback
#endif
#ifdef BT_HUMAN_NATIVE
	GLOB.bt_human_native = TRUE
#endif
	try
		run_scenarios()
	catch(var/exception/e)
		TEST_FAIL("runtime in the parity run during [current_step]: [e.name] ([e.file]:[e.line])")
	GLOB.bt_human_native = FALSE
#ifndef BT_PARITY_LEGACY_PATHS
	bt_parity_report("nav: [SSnav.paths_served - served_before] paths served by the Rust nav, [SSnav.paths_fallback - fallback_before] fell back to the DM pathfinder")
#ifdef BT_PARITY_PATH_MODE
	if(SSnav.paths_served == served_before)
		TEST_FAIL("path mode served no paths from the Rust nav, so pathing was never exercised")
#endif
#endif
	bt_parity_set_native_paths(native_was)
#endif

/datum/unit_test/bt_parity_all_controllers/proc/run_scenarios()
	var/list/all_types = bt_parity_converted_types(kind)
	var/list/per_tree = bt_parity_one_per_tree(all_types)
	var/list/corners = list()
	for(var/y0 = -BT_ARENA_REACH; y0 + BT_ARENA_SIZE <= BT_ARENA_REACH; y0 += BT_ARENA_SPACING)
		for(var/x0 = -BT_ARENA_REACH; x0 + BT_ARENA_SIZE <= BT_ARENA_REACH; x0 += BT_ARENA_SPACING)
			if(x0 < 8 && x0 + BT_ARENA_SIZE > -3 && y0 < 8 && y0 + BT_ARENA_SIZE > -3)
				continue
			corners += list(list(x0, y0))
	var/list/turf/opened = list()
	for(var/list/corner as anything in corners)
		var/list/turf/arena_turfs = block(bt_test_turf(src, corner[1], corner[2]), bt_test_turf(src, corner[1] + BT_ARENA_SIZE - 1, corner[2] + BT_ARENA_SIZE - 1))
		for(var/turf/T as anything in arena_turfs)
			T.ChangeTurf(/turf/open/floor/rogue)
		opened += arena_turfs
	nav_test_flush()

	var/list/failures = list()
	var/scenario_count = 0
	for(var/scenario_type in subtypesof(/datum/bt_scenario))
		var/datum/bt_scenario/scenario = new scenario_type
		if(!scenario.name || !(kind in scenario.kinds))
			continue
#ifdef BT_ARENA_SCENARIOS
		if(!(scenario.name in BT_ARENA_SCENARIOS))
			continue
#endif
		scenario_count++
		var/list/types = scenario.one_per_tree ? per_tree : all_types
#ifdef BT_ARENA_PAIRS
		var/list/pair_types = list()
		for(var/mob_type in types)
			if("[scenario.name]|[mob_type]" in BT_ARENA_PAIRS)
				pair_types += mob_type
		types = pair_types
		if(!length(types))
			continue
#endif
		var/list/results = list()
		run_runs(scenario, types, BT_ARENA_RUNS, results, corners, opened, failures)
		var/list/flagged = list()
		for(var/mob_type in results)
			var/list/verdict = judge(scenario, results[mob_type])
			if(length(verdict[2]))
				flagged += mob_type
		if(length(flagged))
			run_runs(scenario, flagged, BT_ARENA_RECHECK_RUNS, results, corners, opened, failures)
		for(var/mob_type in results)
			var/expected = (mob_type in flagged) ? BT_ARENA_RUNS + BT_ARENA_RECHECK_RUNS : BT_ARENA_RUNS
			var/list/tree_runs = results[mob_type]["tree"]
			var/list/controller_runs = results[mob_type]["controller"]
			if(length(tree_runs) != expected || length(controller_runs) != expected)
				failures += "[scenario.name]: [mob_type]: incomplete runs ([length(tree_runs)] tree, [length(controller_runs)] controller, [expected] expected)"
				continue
			var/list/verdict = judge(scenario, results[mob_type], final = TRUE)
			var/report = "[scenario.name]: [mob_type][(mob_type in flagged) ? " (rechecked over [expected] runs)" : ""]: [verdict[1]]"
			bt_parity_report("[report][length(verdict[2]) ? " DIFFERS: [jointext(verdict[2], ", ")]" : ""]")
			if(length(verdict[2]))
				failures += "[report] -- differs in [jointext(verdict[2], ", ")]"

	for(var/turf/T as anything in opened)
		T.ChangeTurf(/turf/closed/basic)
	TEST_ASSERT(!length(failures), "[length(failures)] tree/controller differences across [scenario_count] scenarios ([BT_ARENA_RUNS] runs each side):\n[jointext(failures, "\n")]")

/datum/unit_test/bt_parity_all_controllers/proc/run_runs(datum/bt_scenario/scenario, list/types, runs, list/results, list/corners, list/turf/opened, list/failures)
#ifdef BT_ARENA_SEEDED
	run_runs_seeded(scenario, types, runs, results, corners, opened, failures)
	return
#endif
	var/per_batch = round(length(corners) / 2)
	for(var/run in 1 to runs)
		for(var/batch_start = 1; batch_start <= length(types); batch_start += per_batch)
			var/list/batch = types.Copy(batch_start, min(batch_start + per_batch, length(types) + 1))
			var/list/arenas = list()
			var/slot = 0
			for(var/mob_type in batch)
				var/list/sides = (run % 2) ? list("tree", "controller") : list("controller", "tree")
				for(var/side in sides)
					slot++
					var/list/arena = open_arena(scenario, mob_type, side, corners[slot], results, failures)
					if(arena)
						arenas += list(arena)
			current_step = "[scenario.name]: run [run], batch from [batch_start]"
			sample_arenas(scenario, arenas)
			current_step = "[scenario.name]: clearing run [run], batch from [batch_start]"
			close_arenas(scenario, arenas, opened)

/// Spawns one twin into an arena and runs the scenario's setup; returns the arena list, or null when setup failed.
/datum/unit_test/bt_parity_all_controllers/proc/open_arena(datum/bt_scenario/scenario, mob_type, side, list/corner, list/results, list/failures, record_side = side)
	var/mob/living/simple_animal/beast
	current_step = "[scenario.name]: setting up [mob_type] ([side])"
	var/list/arena = list()
	try
		if(side == "controller")
			beast = bt_parity_spawn_controller(mob_type, bt_test_turf(src, corner[1] + 1, corner[2] + 1))
		else
			beast = new mob_type(bt_test_turf(src, corner[1] + 1, corner[2] + 1))
		if(side == "controller" && !beast.ai_controller)
			CRASH("controller spawn of [mob_type] has no controller")
#ifdef BT_PARITY_REFERENCE_SUBTREES
		// A native slice is judged against the controller cut down to the subtrees that slice has ported.
		if(side == "controller")
			beast.ai_controller.replace_planning_subtrees(BT_PARITY_REFERENCE_SUBTREES)
#endif
		arena["last_x"] = beast.x
		arena["last_y"] = beast.y
		arena["side"] = side
		arena["mob_type"] = mob_type
		beast.bt_parity_behavior_counts = list()
		scenario.setup(src, beast, corner, arena)
	catch(var/exception/setup_error)
		failures |= "[scenario.name]: [mob_type] ([side]) could not be set up: [setup_error.name]"
		return null
	var/list/metrics = list()
	if(!results[mob_type])
		results[mob_type] = list("tree" = list(), "controller" = list())
	var/list/side_results = results[mob_type][record_side]
	side_results += list(metrics)
	arena["beast"] = beast
	arena["metrics"] = metrics
	arena["track"] = list()
	return arena

/datum/unit_test/bt_parity_all_controllers/proc/sample_arenas(datum/bt_scenario/scenario, list/arenas, tick_seed)
	var/start = world.time
	while(world.time < start + scenario.run_time)
		// Re-seeding every tick stops other subsystems' draws, which fall on different ticks in each half, from shifting the whole stream.
		if(tick_seed)
			rand_seed(tick_seed + (world.time - start) / world.tick_lag)
		for(var/list/arena as anything in arenas)
			var/mob/living/simple_animal/beast = arena["beast"]
			if(QDELETED(beast))
				continue
			scenario.sample(beast, arena, arena["metrics"], world.time - start)
			if(!arena["held_start"] && world.time - start >= 1.5 SECONDS)
				arena["held_start"] = bt_parity_held_types(beast)
			var/list/track = arena["track"]
#ifdef BT_ARENA_SEEDED_PROBE
			// A draw per sample shows whether the shared random stream itself drifted before the positions did.
			track += "[beast.x],[beast.y],[beast.dir] r[rand(1, 999999)]"
#else
			track += "[beast.x],[beast.y],[beast.dir]"
#endif
		sleep(world.tick_lag)

/datum/unit_test/bt_parity_all_controllers/proc/close_arenas(datum/bt_scenario/scenario, list/arenas, list/turf/opened)
	for(var/list/arena as anything in arenas)
		scenario.finish(arena["beast"], arena, arena["metrics"])
		var/mob/living/counted = arena["beast"]
		var/list/run_metrics = arena["metrics"]
		run_metrics["behaviors"] = counted?.bt_parity_behavior_counts?.Copy() || list()
		run_metrics["track"] = arena["track"]
		run_metrics["held"] = arena["held_start"]
#ifdef BT_PARITY_TRACE
		var/list/trace_parts = list()
		for(var/trace_key in run_metrics["behaviors"])
			trace_parts += "[trace_key]=[run_metrics["behaviors"][trace_key]]"
		bt_parity_report("TRACE [scenario.name] [arena["mob_type"]] [arena["side"]] brain=[counted?.ai_controller?.type || counted?.ai_root?.planner?.type || counted?.ai_root?.tree_typepath] held=[counted?.get_active_held_item()]/[counted?.get_inactive_held_item()] [jointext(trace_parts, " ")]")
#endif
		for(var/key in list("victim", "watcher", "ally"))
			var/mob/living/carbon/human/H = arena[key]
			if(H && !QDELETED(H))
				H.clear_important_client_contents()
	for(var/turf/T as anything in opened)
		for(var/atom/movable/AM in T)
			qdel(AM)
	sleep(1)

#ifdef BT_PARITY_PATH_MODE
// Live NPCs mostly fight players, whose client puts hybrid pathing on A*; arena victims have none, so both brains are forced onto paths.
/datum/ai_movement/hybrid_pathing
	always_advanced = TRUE

/datum/behavior_tree/node/parallel/root/native_basic_movement_allowed(atom/goal)
	return FALSE
#endif

/mob/living/var/bt_parity_creation_seed
GLOBAL_VAR_INIT(bt_parity_seeding, FALSE)

// NPCs roll race, stats and loadout from an after_creation timer, so seeded pairs re-seed as that callback starts to roll the same mob.
/datum/callback/Invoke(...)
	if(GLOB.bt_parity_seeding)
		bt_parity_seed_creation(object, delegate)
	return ..()

/datum/callback/InvokeAsync(...)
	if(GLOB.bt_parity_seeding)
		bt_parity_seed_creation(object, delegate)
	return ..()

/proc/bt_parity_seed_creation(datum/object, delegate)
	var/mob/living/created = object
	if(istype(created) && created.bt_parity_creation_seed && findtext("[delegate]", "after_creation"))
		rand_seed(created.bt_parity_creation_seed)

/// Held item types as text; mobs without hands return 0 rather than null from the held-item procs.
/proc/bt_parity_held_types(mob/living/holder)
	var/obj/item/active = holder?.get_active_held_item()
	var/obj/item/inactive = holder?.get_inactive_held_item()
	return "[istype(active) ? active.type : ""]/[istype(inactive) ? inactive.type : ""]"

/// Text to a stable seed, so a scenario, mob type and run always replay the same random sequence.
/proc/bt_parity_seed(text)
	// DM numbers are single floats, so every intermediate stays under 2^24 to keep the low digits.
	var/hash = 5381
	for(var/i in 1 to length(text))
		hash = (hash * 31 + text2ascii(text, i)) % 65521
	return hash

/// Runs each pair alone and in turn from the same seed, so most chance cancels out of the comparison and the report shows where the twins first part.
/datum/unit_test/bt_parity_all_controllers/proc/run_runs_seeded(datum/bt_scenario/scenario, list/types, runs, list/results, list/corners, list/turf/opened, list/failures)
	GLOB.bt_parity_seeding = TRUE
	for(var/run in 1 to runs)
		for(var/mob_type in types)
			var/list/side_lists = results[mob_type]
			var/list/done = side_lists ? side_lists["controller"] : null
			// Seeding on the runs already recorded keeps recheck runs from replaying the first pass.
			var/seed = bt_parity_seed("[scenario.name]|[mob_type]|[length(done)]")
			var/list/pair = list()
			for(var/side in list("controller", "tree"))
				// Both halves start one tick before a controller planning pass, so plan cadence lines up between them.
				while(SSai_controllers.next_fire > world.time + world.tick_lag)
					sleep(world.tick_lag)
				rand_seed(seed)
#ifdef BT_ARENA_SEEDED_SELFCHECK
				var/list/arena = open_arena(scenario, mob_type, "controller", corners[1], results, failures, record_side = side)
#else
				var/list/arena = open_arena(scenario, mob_type, side, corners[1], results, failures)
#endif
				if(!arena)
					continue
				var/mob/living/seeded_beast = arena["beast"]
				seeded_beast.bt_parity_creation_seed = seed + 2
				current_step = "[scenario.name]: seeded run [run], [mob_type] ([side])"
				rand_seed(seed + 1)
#ifdef BT_ARENA_SEEDED_PROBE
				var/list/phases = list()
				for(var/datum/controller/subsystem/subsystem as anything in Master.subsystems)
					if(subsystem.can_fire && !(subsystem.flags & SS_NO_FIRE))
						phases += "[subsystem.name]=[subsystem.next_fire - world.time]"
				bt_parity_report("PHASES [side] [jointext(phases, " ")]")
#endif
				sample_arenas(scenario, list(arena), seed + 1)
				close_arenas(scenario, list(arena), opened)
				pair += list(arena["metrics"])
			if(length(pair) == 2)
				bt_parity_report("SEEDED [scenario.name] [mob_type] run [run] seed [seed]: [bt_parity_divergence(pair[1], pair[2])]")
	GLOB.bt_parity_seeding = FALSE

/// Describes where two seeded runs first differ: loadout, then the tick their positions part.
/proc/bt_parity_divergence(list/first, list/second)
	if(first["held"] != second["held"])
		return "different loadout at 1.5s ([first["held"]] vs [second["held"]])"
	var/list/track_a = first["track"]
	var/list/track_b = second["track"]
	for(var/i in 1 to min(length(track_a), length(track_b)))
		if(track_a[i] != track_b[i])
			var/context = i > 1 ? " after [track_a[i - 1]] / [track_b[i - 1]]" : ""
			return "samples part at [i] ([(i - 1) * world.tick_lag]ds): [track_a[i]] vs [track_b[i]][context]"
	return "identical over [min(length(track_a), length(track_b))] samples"

/datum/unit_test/bt_parity_all_controllers/proc/judge(datum/bt_scenario/scenario, list/side_runs, final = FALSE)
	var/list/tree_runs = side_runs["tree"]
	var/list/controller_runs = side_runs["controller"]
	var/list/line = list()
	var/list/differs = list()
	for(var/metric in scenario.floors)
		var/list/tree_values = list()
		var/list/controller_values = list()
		for(var/list/metrics as anything in tree_runs)
			tree_values += metrics[metric]
		for(var/list/metrics as anything in controller_runs)
			controller_values += metrics[metric]
		line += "[metric] [round(bt_parity_mean(tree_values), 0.1)]/[round(bt_parity_mean(controller_values), 0.1)] (sd [round(sqrt(bt_parity_variance(tree_values)), 0.1)]/[round(sqrt(bt_parity_variance(controller_values)), 0.1)])"
#ifdef BT_HUMAN_NATIVE
		if(metric in scenario.native_human_changes)
			continue
#endif
		if(metric in scenario.tree_may_be_faster)
			if(bt_parity_mean(tree_values) > bt_parity_mean(controller_values) && !bt_parity_same(tree_values, controller_values, scenario.floors[metric]))
				differs += metric
		else if(!bt_parity_same(tree_values, controller_values, scenario.floors[metric]))
			differs += metric
	var/list/behavior_keys = list()
	for(var/list/metrics as anything in tree_runs + controller_runs)
		behavior_keys |= metrics["behaviors"]
	for(var/behavior_key in behavior_keys)
		var/list/tree_values = list()
		var/list/controller_values = list()
		for(var/list/metrics as anything in tree_runs)
			var/list/counts = metrics["behaviors"]
			tree_values += counts[behavior_key] || 0
		for(var/list/metrics as anything in controller_runs)
			var/list/counts = metrics["behaviors"]
			controller_values += counts[behavior_key] || 0
		var/tree_total = 0
		var/controller_total = 0
		for(var/v in tree_values)
			tree_total += v
		for(var/v in controller_values)
			controller_total += v
		line += "[behavior_key] [round(bt_parity_mean(tree_values), 0.1)]/[round(bt_parity_mean(controller_values), 0.1)]"
		// A behaviour missing on one side triggers a recheck at 3 events, but the final verdict only fails it when that split is unlikely under one shared rate.
		var/one_sided = (!tree_total || !controller_total) && (final ? bt_parity_binomial_differs(tree_total, controller_total) : max(tree_total, controller_total) >= 3)
		if(one_sided || !bt_parity_same(tree_values, controller_values, max(2, 0.25 * max(bt_parity_mean(tree_values), bt_parity_mean(controller_values)))))
			differs += "behavior [behavior_key]"
	return list(jointext(line, ", "), differs)

/datum/unit_test/bt_parity_starting_blackboards

/datum/unit_test/bt_parity_starting_blackboards/Run()
	var/list/differences = list()
	for(var/mob_type in bt_parity_converted_types())
		var/mob/living/simple_animal/controller_mob = bt_parity_spawn_controller(mob_type, run_loc_floor_bottom_left)
		var/mob/living/simple_animal/tree_mob = new mob_type(run_loc_floor_top_right)
		if(!controller_mob.ai_controller || !tree_mob.ai_root || tree_mob.ai_controller)
			differences += "[mob_type]: spawned without the expected AI (controller [controller_mob.ai_controller], tree [tree_mob.ai_root?.tree_typepath])"
		else
			var/list/controller_board = controller_mob.ai_controller.blackboard
			var/list/tree_board = tree_mob.ai_root.blackboard
			for(var/key in controller_board | tree_board)
				var/controller_value = bt_parity_value_repr(controller_board[key])
				var/tree_value = bt_parity_value_repr(tree_board[key])
				if(controller_value != tree_value)
					differences += "[mob_type]: [key] is [controller_value] on the controller, [tree_value] on the tree"
			if(controller_mob.ai_controller.ai_status != tree_mob.ai_root.ai_status)
				differences += "[mob_type]: starts [controller_mob.ai_controller.ai_status] on the controller, [tree_mob.ai_root.ai_status] on the tree"
		qdel(controller_mob)
		qdel(tree_mob)
	TEST_ASSERT(!length(differences), "[length(differences)] starting differences:\n[jointext(differences, "\n")]")

/datum/unit_test/bt_no_simple_controllers_left

/datum/unit_test/bt_no_simple_controllers_left/Run()
	for(var/mob_type in subtypesof(/mob/living/simple_animal))
		var/mob/living/simple_animal/candidate = mob_type
		if(findtext("[mob_type]", "bt_parity") || findtext("[mob_type]", "bt_temp"))
			continue
		if(initial(candidate.ai_controller))
			TEST_FAIL("[mob_type] still uses [initial(candidate.ai_controller)]")

#undef BT_ARENA_SIZE
#undef BT_ARENA_SPACING
#undef BT_ARENA_REACH
#undef BT_ARENA_RUN
#undef BT_ARENA_RUNS
#undef BT_ARENA_Z
