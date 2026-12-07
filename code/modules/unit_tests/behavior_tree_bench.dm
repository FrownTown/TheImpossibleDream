#ifdef BT_BENCH
GLOBAL_VAR_INIT(bt_bench_fire_us, 0)
GLOBAL_VAR_INIT(bt_bench_fire_ticks, 0)

/datum/controller/subsystem/processing/ai/fire(resumed)
	rustg_time_reset("bt_bench_fire")
	. = ..()
	GLOB.bt_bench_fire_us += rustg_time_microseconds("bt_bench_fire")
	GLOB.bt_bench_fire_ticks++

GLOBAL_LIST_EMPTY(bt_bench_profile_us)
GLOBAL_LIST_EMPTY(bt_bench_profile_n)
GLOBAL_VAR_INIT(bt_bench_profiling, FALSE)
GLOBAL_VAR_INIT(bt_bench_only, null)
GLOBAL_VAR_INIT(bt_bench_split, FALSE)
GLOBAL_VAR_INIT(bt_bench_in_pass, FALSE)
GLOBAL_LIST_EMPTY(bt_bench_split_us)
GLOBAL_LIST_INIT(bt_bench_condition_leaves, typecacheof(list(
	/bt_action/check_think_valid,
	/bt_action/has_current_target,
	/bt_action/native_fleeing,
	/bt_action/native_appended,
	/bt_action/native_deadite_travelling,
	/bt_action/native_succeed,
	/bt_action/native_corpse_ready,
	/bt_action/native_food_ready,
	/bt_action/native_call_reinforcements,
	/bt_action/native_attack_obstructions,
	/bt_action/native_deadite_next_step,
)))

/proc/bt_bench_split_add(key, us)
	GLOB.bt_bench_split_us[key] += us
	GLOB.bt_bench_split_us["[key] calls"] += 1


GLOBAL_VAR_INIT(bt_bench_only_us, 0)
GLOBAL_VAR_INIT(bt_bench_only_calls, 0)
GLOBAL_VAR_INIT(bt_bench_only_max, 0)

/datum/behavior_tree/node/parallel/root/evaluate(mob/living/npc, atom/target, list/blackboard)
	if(GLOB.bt_bench_only != "root")
		return ..()
	rustg_time_reset("bt_bench_only_root")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_root")

/proc/bt_bench_add(key, us)
	GLOB.bt_bench_profile_us[key] += us
	GLOB.bt_bench_profile_n[key] += 1

/mob/living/RunAI()
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_runai")
	. = ..()
	bt_bench_add("RunAI total", rustg_time_microseconds("bt_bench_runai"))

/bt_action/native_melee/circler/evaluate(mob/living/user, atom/target, list/blackboard)
	if(GLOB.bt_bench_only != "circler")
		return ..()
	rustg_time_reset("bt_bench_only_circler")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_circler")

/mob/living/set_ai_path_to(atom/destination)
	if(GLOB.bt_bench_only != "path_to")
		return ..()
	rustg_time_reset("bt_bench_only_path_to")
	. = ..()
	GLOB.bt_bench_only_calls++
	var/took = rustg_time_microseconds("bt_bench_only_path_to")
	GLOB.bt_bench_only_max = max(GLOB.bt_bench_only_max, took)
	GLOB.bt_bench_only_us += took

/atom/movable/CanReach(atom/ultimate_target, obj/item/tool, view_only = FALSE)
	if(GLOB.bt_bench_only != "can_reach")
		return ..()
	rustg_time_reset("bt_bench_only_can_reach")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_can_reach")

/datum/behavior_tree/node/parallel/root/native_target_in_leash(atom/movement_target)
	if(GLOB.bt_bench_only != "leash")
		return ..()
	rustg_time_reset("bt_bench_only_leash")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_leash")

/mob/living/ai_target_lost_from_sight(atom/target)
	if(GLOB.bt_bench_only != "lost_sight")
		return ..()
	rustg_time_reset("bt_bench_only_lost_sight")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_lost_sight")

/datum/targetting_datum/basic/can_attack(mob/living/living_mob, atom/the_target)
	if(GLOB.bt_bench_only != "can_attack")
		return ..()
	rustg_time_reset("bt_bench_only_can_attack")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_can_attack")

/bt_action/process_movement/converted/evaluate(mob/living/user, atom/target, list/blackboard)
	if(GLOB.bt_bench_only != "step")
		return ..()
	rustg_time_reset("bt_bench_only_step")
	. = ..()
	GLOB.bt_bench_only_calls++
	GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_step")

GLOBAL_LIST_EMPTY(bt_bench_spikes)

/mob/living/bt_find_path(turf/start_turf, turf/dest_turf, stop_short = 0)
	if(GLOB.bt_bench_only != "find_path")
		return ..()
	var/usage_before = world.tick_usage
	var/time_before = world.time
	var/served_before = SSnav.paths_served
	rustg_time_reset("bt_bench_only_find_path")
	. = ..()
	GLOB.bt_bench_only_calls++
	var/took = rustg_time_microseconds("bt_bench_only_find_path")
	if(took > 20000)
		GLOB.bt_bench_spikes += "[round(took / 1000)]ms tick_usage [round(usage_before)]->[round(world.tick_usage)] slept [world.time != time_before] native [SSnav.paths_served > served_before] dist [get_dist(start_turf, dest_turf)] got [length(.)]"
	GLOB.bt_bench_only_max = max(GLOB.bt_bench_only_max, took)
	GLOB.bt_bench_only_us += took

/mob/living/bt_search_path_detached(datum/behavior_tree/node/parallel/root/root, turf/start_turf, turf/dest_turf, stop_short)
	if(GLOB.bt_bench_only != "fallback")
		return ..()
	var/started = world.time
	rustg_time_reset("bt_bench_only_fallback")
	. = ..()
	if(world.time != started)
		return
	GLOB.bt_bench_only_calls++
	var/took = rustg_time_microseconds("bt_bench_only_fallback")
	GLOB.bt_bench_only_max = max(GLOB.bt_bench_only_max, took)
	GLOB.bt_bench_only_us += took

/datum/behavior_tree/node/sequence/movement_tree/converted/evaluate(mob/living/npc, atom/target, list/blackboard)
	if(GLOB.bt_bench_only == "movement")
		rustg_time_reset("bt_bench_only_move")
		. = ..()
		GLOB.bt_bench_only_calls++
		GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_move")
		return
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_move")
	. = ..()
	bt_bench_add("movement sequence", rustg_time_microseconds("bt_bench_move"))

/datum/behavior_tree/node/parallel/root/run_main_pass(mob/living/npc, atom/pass_target, list/pass_blackboard)
	if(GLOB.bt_bench_only == "think")
		rustg_time_reset("bt_bench_only_think")
		. = ..()
		GLOB.bt_bench_only_calls++
		GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_think")
		return
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_pass")
	. = ..()
	bt_bench_add("full think pass", rustg_time_microseconds("bt_bench_pass"))

/datum/behavior_tree/node/action/evaluate(mob/living/npc, atom/target, list/blackboard)
	if(GLOB.bt_bench_split)
		if(!GLOB.bt_bench_in_pass || !my_action)
			return ..()
		rustg_time_reset("bt_bench_split_leaf")
		. = ..()
		bt_bench_split_add(GLOB.bt_bench_condition_leaves[my_action.type] ? "condition" : "effect", rustg_time_microseconds("bt_bench_split_leaf"))
		return
	if(!GLOB.bt_bench_profiling)
		return ..()
	var/timer = "bt_bench_leaf_[my_action.type]"
	rustg_time_reset(timer)
	. = ..()
	bt_bench_add("leaf [replacetext("[my_action.type]", "/bt_action/", "")]", rustg_time_microseconds(timer))

/mob/living/simple_animal/Moved(atom/OldLoc, Dir)
	if(GLOB.bt_bench_only == "moved" && ai_root)
		rustg_time_reset("bt_bench_only_moved")
		. = ..()
		GLOB.bt_bench_only_calls++
		GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_moved")
		return
	if(!GLOB.bt_bench_profiling || !ai_root)
		return ..()
	rustg_time_reset("bt_bench_moved")
	. = ..()
	bt_bench_add("Moved() of AI mobs", rustg_time_microseconds("bt_bench_moved"))

/datum/behavior_tree/node/decorator/service/aggro_scan/service_tick(mob/living/npc, list/blackboard)
	if(GLOB.bt_bench_split && GLOB.bt_bench_in_pass)
		rustg_time_reset("bt_bench_split_service")
		. = ..()
		bt_bench_split_add("service", rustg_time_microseconds("bt_bench_split_service"))
		return
	if(GLOB.bt_bench_only == "scan")
		rustg_time_reset("bt_bench_only_scan")
		. = ..()
		GLOB.bt_bench_only_calls++
		GLOB.bt_bench_only_us += rustg_time_microseconds("bt_bench_only_scan")
		return
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_scan")
	. = ..()
	bt_bench_add("aggro scan service", rustg_time_microseconds("bt_bench_scan"))

/datum/behavior_tree/node/parallel/root/should_idle()
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_idle")
	. = ..()
	bt_bench_add("idle check", rustg_time_microseconds("bt_bench_idle"))

/datum/native_find_watch/on_host_moved(atom/movable/source, atom/old_loc)
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_watch_move")
	. = ..()
	bt_bench_add("field host move", rustg_time_microseconds("bt_bench_watch_move"))

/datum/native_find_watch/on_entered(turf/location, atom/movable/arrived)
	if(!GLOB.bt_bench_profiling)
		return ..()
	rustg_time_reset("bt_bench_watch_entered")
	. = ..()
	bt_bench_add("field candidate entry", rustg_time_microseconds("bt_bench_watch_entered"))

/datum/unit_test/bt_vm_profile
	priority = TEST_LONGER

/datum/unit_test/bt_vm_profile/Run()
	if(!SSnav.live || !nav_test_wait_mirror(src))
		TEST_FAIL("nav unavailable for the profile")
		return
	var/list/turf/opened = bt_parity_open(src, -50, -50, 50, -10)
	nav_test_flush()
	var/list/mobs = list()
	for(var/i in 1 to 120)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
		victim.status_flags |= GODMODE | GODMODE_TARGETABLE
		bt_parity_prepare(victim)
		mobs += victim
	for(var/i in 1 to 240)
		mobs += new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
	nav_test_flush()
	sleep(4 SECONDS)
	GLOB.bt_bench_fire_us = 0
	GLOB.bt_bench_fire_ticks = 0
	sleep(10 SECONDS)
	var/unprofiled = round(GLOB.bt_bench_fire_us / max(1, GLOB.bt_bench_fire_ticks))
	var/list/split = bt_bench_split_windows()
	var/list/isolated = list()
	for(var/part in list())
		GLOB.bt_bench_only = part
		GLOB.bt_bench_only_us = 0
		GLOB.bt_bench_only_calls = 0
		GLOB.bt_bench_only_max = 0
		GLOB.bt_bench_fire_us = 0
		GLOB.bt_bench_fire_ticks = 0
		sleep(part == "find_path" ? 30 SECONDS : 8 SECONDS)
		GLOB.bt_bench_only = null
		var/part_ticks = max(1, GLOB.bt_bench_fire_ticks)
		isolated += "[part] [round(GLOB.bt_bench_only_us / part_ticks)]us ([round(GLOB.bt_bench_only_calls / part_ticks, 0.1)] calls, worst [GLOB.bt_bench_only_max]us) of [round(GLOB.bt_bench_fire_us / part_ticks)]us"
	var/list/probe = bt_bench_path_probe(mobs)
	GLOB.bt_bench_profile_us = list()
	GLOB.bt_bench_profile_n = list()
	GLOB.bt_bench_fire_us = 0
	GLOB.bt_bench_fire_ticks = 0
	GLOB.bt_bench_profiling = TRUE
	sleep(10 SECONDS)
	GLOB.bt_bench_profiling = FALSE
	var/ticks = max(1, GLOB.bt_bench_fire_ticks)
	var/fielded = 0
	for(var/mob/living/simple_animal/volf in mobs)
		var/list/board = volf.ai_root?.blackboard
		if(board?[BB_NATIVE_SEARCH_FIELD(/bt_action/native_find/dead_bodies)] || board?[BB_NATIVE_SEARCH_FIELD(/bt_action/native_find/food)])
			fielded++
	var/list/lines = list("split: [jointext(split, " | ")]", "spikes: [length(GLOB.bt_bench_spikes) ? jointext(GLOB.bt_bench_spikes, " | ") : "none"]", "path probe: [jointext(probe, ", ")]", "isolated per tick: [jointext(isolated, ", ")]", "fire total [unprofiled]us/tick unprofiled, [round(GLOB.bt_bench_fire_us / ticks)]us/tick profiled over [ticks] ticks, [fielded] volves carrying a search field")
	for(var/key in GLOB.bt_bench_profile_us)
		var/total = GLOB.bt_bench_profile_us[key]
		var/calls = GLOB.bt_bench_profile_n[key]
		lines += "[key]: [round(total / ticks)]us/tick, [round(total / max(1, calls), 0.1)]us/call, [round(calls / ticks, 0.1)] calls/tick"
	bt_parity_report("PROFILE 240 volves:\n[jointext(lines, "\n")]")
	for(var/mob/living/M as anything in mobs)
		if(ishuman(M))
			bt_parity_cleanup(M)
		qdel(M)
	bt_parity_close(opened)

/datum/unit_test/bt_vm_profile/proc/bt_bench_split_windows()
	var/inner_bias = 0
	var/pair_cost = 0
	for(var/i in 1 to 2000)
		rustg_time_reset("bt_bench_cal_outer")
		rustg_time_reset("bt_bench_cal_inner")
		inner_bias += rustg_time_microseconds("bt_bench_cal_inner")
		pair_cost += rustg_time_microseconds("bt_bench_cal_outer")
	inner_bias /= 2000
	pair_cost /= 2000
	var/list/report = list("timer bias [round(inner_bias, 0.01)]us inner, [round(pair_cost, 0.01)]us per nested pair")
	for(var/mode in list("dm", "vm"))
		GLOB.bt_vm_native = mode == "vm"
		sleep(3 SECONDS)
		GLOB.bt_bench_split_us = list()
		GLOB.bt_bench_fire_us = 0
		GLOB.bt_bench_fire_ticks = 0
		var/steps_before = SSai.bt_vm_steps
		GLOB.bt_bench_split = TRUE
		sleep(12 SECONDS)
		GLOB.bt_bench_split = FALSE
		var/ticks = max(1, GLOB.bt_bench_fire_ticks)
		var/list/sums = GLOB.bt_bench_split_us
		var/nested = (sums["condition calls"] || 0) + (sums["effect calls"] || 0) + (sums["service calls"] || 0)
		var/condition = (sums["condition"] || 0) - (sums["condition calls"] || 0) * inner_bias
		var/effect = (sums["effect"] || 0) - (sums["effect calls"] || 0) * inner_bias
		var/service = (sums["service"] || 0) - (sums["service calls"] || 0) * inner_bias
		var/pass = (sums["pass"] || 0) - (sums["pass calls"] || 0) * inner_bias - nested * pair_cost
		var/rest = pass - condition - effect - service
		report += "[mode]: fire [round(GLOB.bt_bench_fire_us / ticks)]us/tick, passes [round(pass / ticks)]us/tick = conditions [round(condition / ticks)] ([round((sums["condition calls"] || 0) / ticks, 0.1)] calls) + effect leaves [round(effect / ticks)] ([round((sums["effect calls"] || 0) / ticks, 0.1)] calls) + services [round(service / ticks)] + composite/marshalling [round(rest / ticks)], vm steps [SSai.bt_vm_steps - steps_before]"
	GLOB.bt_vm_native = FALSE
	return report

/datum/unit_test/bt_vm_profile/proc/bt_bench_path_probe(list/mobs)
	var/grid_us = 0
	var/avoid_us = 0
	var/native_us = 0
	var/samples = 0
	var/blockers_seen = 0
	for(var/mob/living/simple_animal/volf in mobs)
		var/atom/goal = volf.ai_root?.blackboard?[BB_BASIC_MOB_CURRENT_TARGET]
		var/turf/start = get_turf(volf)
		if(!goal || !start || get_dist(volf, goal) < 3)
			continue
		rustg_time_reset("bt_probe")
		var/list/nearby = SSspatial_grid.living_mobs_in_square(start, 15)
		grid_us += rustg_time_microseconds("bt_probe")
		rustg_time_reset("bt_probe")
		var/list/avoid = list()
		for(var/mob/living/blocker as anything in nearby)
			if(blocker == volf || blocker.loc == get_turf(goal) || !isturf(blocker.loc))
				continue
			if(!blocker.CanPass(volf, start))
				avoid += list(blocker.x, blocker.y, blocker.z)
		avoid_us += rustg_time_microseconds("bt_probe")
		blockers_seen += length(nearby)
		rustg_time_reset("bt_probe")
		nav_native_path(volf, goal, BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, 1, null)
		native_us += rustg_time_microseconds("bt_probe")
		samples++
		if(samples >= 60)
			break
	samples = max(1, samples)
	return list("[samples] samples", "grid query [round(grid_us / samples)]us", "avoid loop [round(avoid_us / samples)]us over [round(blockers_seen / samples)] mobs", "whole nav_native_path [round(native_us / samples)]us")

/datum/unit_test/bt_vm_benchmark
	priority = TEST_LONGER

/datum/unit_test/bt_vm_benchmark/Run()
	if(!SSnav.live || !bt_vm_ready() || !nav_test_wait_mirror(src))
		TEST_FAIL("ImpossibleRust VM unavailable for the benchmark")
		return
	for(var/population in list(60, 240))
		bt_bench_population(population)

/datum/unit_test/bt_vm_benchmark/proc/bt_bench_population(population)
	var/list/turf/opened = bt_parity_open(src, -50, -50, 50, -10)
	nav_test_flush()
	var/list/mobs = list()
	for(var/i in 1 to population / 2)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
		victim.status_flags |= GODMODE | GODMODE_TARGETABLE
		bt_parity_prepare(victim)
		mobs += victim
	var/list/volves = list()
	for(var/i in 1 to population)
		var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/volf = new(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
		volves += volf
		mobs += volf
	nav_test_flush()
	sleep(3 SECONDS)
	var/list/results = list("dm async" = list(), "dm sync" = list(), "vm per-mob" = list(), "vm batched" = list())
	for(var/mode in list("dm async", "dm sync", "vm per-mob", "vm batched", "dm async", "dm sync", "vm per-mob", "vm batched"))
		GLOB.bt_vm_native = findtext(mode, "vm") == 1
		var/sync = mode == "dm sync" || mode == "vm batched"
		for(var/mob/living/simple_animal/volf as anything in volves)
			if(volf.ai_root)
				volf.ai_root.sync_dispatch = sync
		sleep(1 SECONDS)
		GLOB.bt_bench_fire_us = 0
		GLOB.bt_bench_fire_ticks = 0
		var/steps_before = SSai.bt_vm_steps
		sleep(10 SECONDS)
		var/list/window = results[mode]
		window += list(list(GLOB.bt_bench_fire_us / max(1, GLOB.bt_bench_fire_ticks), SSai.bt_vm_steps - steps_before))
	GLOB.bt_vm_native = FALSE
	for(var/mob/living/simple_animal/volf as anything in volves)
		if(volf.ai_root)
			volf.ai_root.sync_dispatch = TRUE
	var/registered = 0
	for(var/mob/living/simple_animal/volf as anything in volves)
		if(volf.ai_root?.bt_vm_id && !volf.ai_root.bt_vm_disabled)
			registered++
	var/list/lines = list()
	for(var/mode in results)
		var/list/windows = results[mode]
		var/total = 0
		var/list/parts = list()
		for(var/list/window as anything in windows)
			total += window[1]
			parts += "[round(window[1])]us/tick ([window[2]] vm steps)"
		lines += "[mode]: mean [round(total / length(windows))]us/tick, [round(total / length(windows) / population, 0.01)]us/volf ([jointext(parts, ", ")])"
	bt_parity_report("BENCH [population] volves, [registered] on the VM: [jointext(lines, " | ")]")
	TEST_NOTICE(src, "BENCH [population] volves: [jointext(lines, " | ")]")
	for(var/mob/living/M as anything in mobs)
		if(ishuman(M))
			bt_parity_cleanup(M)
		qdel(M)
	bt_parity_close(opened)

GLOBAL_LIST_EMPTY(bt_bench_ss_us)
GLOBAL_VAR_INIT(bt_bench_human_split, FALSE)
GLOBAL_VAR_INIT(bt_bench_human_depth, 0)
GLOBAL_LIST_EMPTY(bt_bench_human_us)

/proc/bt_bench_human_add(key, us)
	GLOB.bt_bench_human_us[key] += us
	GLOB.bt_bench_human_us["[key] calls"] += 1

/datum/controller/subsystem/ai_controllers/fire(resumed)
	rustg_time_reset("bt_bench_ss_planning")
	. = ..()
	GLOB.bt_bench_ss_us["planning"] += rustg_time_microseconds("bt_bench_ss_planning")

/datum/controller/subsystem/processing/ai_behaviors/fire(resumed)
	rustg_time_reset("bt_bench_ss_behaviors")
	. = ..()
	GLOB.bt_bench_ss_us["behaviours"] += rustg_time_microseconds("bt_bench_ss_behaviors")

/datum/controller/subsystem/processing/ai_movement/fire(resumed)
	rustg_time_reset("bt_bench_ss_movement")
	. = ..()
	GLOB.bt_bench_ss_us["movement"] += rustg_time_microseconds("bt_bench_ss_movement")

/datum/behavior_tree/node/parallel/root/plan_tick(delta_time)
	if(!GLOB.bt_bench_human_split)
		return ..()
	GLOB.bt_bench_human_depth = 0
	rustg_time_reset("bt_bench_h_plan")
	. = ..()
	bt_bench_human_add("plan", rustg_time_microseconds("bt_bench_h_plan"))
	GLOB.bt_bench_human_us["plan nested"] += GLOB.bt_bench_human_depth

/datum/behavior_tree/node/subtree/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	if(!GLOB.bt_bench_human_split)
		return ..()
	var/timer = "bt_bench_h_subtree_[type]"
	rustg_time_reset(timer)
	. = ..()
	GLOB.bt_bench_human_depth++
	bt_bench_human_add("subtree [replacetext("[type]", "/datum/behavior_tree/node/subtree/", "")]", rustg_time_microseconds(timer))

/bt_behavior/setup(datum/behavior_tree/node/parallel/root/controller, ...)
	if(!GLOB.bt_bench_human_split)
		return ..()
	var/timer = "bt_bench_h_setup_[type]"
	rustg_time_reset(timer)
	. = ..()
	bt_bench_human_add("setup", rustg_time_microseconds(timer))

/datum/behavior_tree/node/parallel/root/process_tick(delta_time)
	if(!GLOB.bt_bench_human_split)
		return ..()
	GLOB.bt_bench_human_depth = 0
	rustg_time_reset("bt_bench_h_process")
	. = ..()
	bt_bench_human_add("process", rustg_time_microseconds("bt_bench_h_process"))
	GLOB.bt_bench_human_us["process nested"] += GLOB.bt_bench_human_depth

/bt_behavior/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, ...)
	if(!GLOB.bt_bench_human_split)
		return ..()
	var/timer = "bt_bench_h_perform_[type]"
	rustg_time_reset(timer)
	. = ..()
	GLOB.bt_bench_human_depth++
	bt_bench_human_add("perform [replacetext("[type]", "/bt_behavior/", "")]", rustg_time_microseconds(timer))

/datum/unit_test/bt_human_profile
	priority = TEST_LONGER

/datum/unit_test/bt_human_profile/Run()
	if(!SSnav.live || !nav_test_wait_mirror(src))
		TEST_FAIL("nav unavailable for the profile")
		return
	for(var/population in list(120, 240))
		bt_bench_human_population(population)

/datum/unit_test/bt_human_profile/proc/bt_bench_human_population(population)
	var/list/turf/opened = bt_parity_open(src, -50, -50, 50, -10)
	nav_test_flush()
	var/list/mobs = list()
	for(var/i in 1 to population / 2)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
		victim.status_flags |= GODMODE | GODMODE_TARGETABLE
		bt_parity_prepare(victim)
		mobs += victim
	var/list/goblins = list()
	for(var/i in 1 to population)
		var/mob/living/carbon/human/species/goblin/npc/goblin = new(bt_test_turf(src, rand(-48, 48), rand(-48, -12)))
		goblins += goblin
		mobs += goblin
	nav_test_flush()
	sleep(6 SECONDS)
	var/inner_bias = 0
	var/pair_cost = 0
	for(var/i in 1 to 2000)
		rustg_time_reset("bt_bench_cal_outer")
		rustg_time_reset("bt_bench_cal_inner")
		inner_bias += rustg_time_microseconds("bt_bench_cal_inner")
		pair_cost += rustg_time_microseconds("bt_bench_cal_outer")
	inner_bias /= 2000
	pair_cost /= 2000
	GLOB.bt_bench_ss_us = list()
	GLOB.bt_bench_fire_us = 0
	GLOB.bt_bench_fire_ticks = 0
	sleep(10 SECONDS)
	var/ticks = max(1, GLOB.bt_bench_fire_ticks)
	var/list/ss = GLOB.bt_bench_ss_us
	var/planning_total = (ss["planning"] || 0) / ticks
	var/behaviours_total = (ss["behaviours"] || 0) / ticks
	var/movement_total = (ss["movement"] || 0) / ticks
	var/ssai_total = GLOB.bt_bench_fire_us / ticks
	var/list/lines = list("unprofiled per tick: planning [round(planning_total)]us, behaviours [round(behaviours_total)]us, ai movement [round(movement_total)]us, SSai [round(ssai_total)]us, total [round(planning_total + behaviours_total + movement_total + ssai_total)]us")
	var/active = 0
	for(var/mob/living/carbon/human/goblin as anything in goblins)
		if(goblin.ai_root?.ai_status == AI_STATUS_ON)
			active++
	GLOB.bt_bench_human_us = list()
	GLOB.bt_bench_fire_ticks = 0
	GLOB.bt_bench_human_split = TRUE
	sleep(12 SECONDS)
	GLOB.bt_bench_human_split = FALSE
	ticks = max(1, GLOB.bt_bench_fire_ticks)
	var/list/sums = GLOB.bt_bench_human_us
	var/subtree_us = 0
	var/subtree_calls = 0
	var/perform_us = 0
	var/perform_calls = 0
	var/list/parts = list()
	for(var/key in sums)
		if(findtext(key, " calls") || findtext(key, " nested"))
			continue
		var/calls = sums["[key] calls"] || 0
		var/net = sums[key] - calls * inner_bias
		if(findtext(key, "subtree ") == 1)
			subtree_us += net
			subtree_calls += calls
		else if(findtext(key, "perform ") == 1)
			perform_us += net
			perform_calls += calls
		if(key != "plan" && key != "process")
			parts[key] = net
	var/setup_us = (sums["setup"] || 0) - (sums["setup calls"] || 0) * inner_bias
	var/plan_us = (sums["plan"] || 0) - (sums["plan calls"] || 0) * inner_bias - ((sums["plan nested"] || 0) + (sums["setup calls"] || 0)) * pair_cost
	var/process_us = (sums["process"] || 0) - (sums["process calls"] || 0) * inner_bias - (sums["process nested"] || 0) * pair_cost
	lines += "[active]/[population] goblins active; split per tick: planning [round(plan_us / ticks)]us ([round((sums["plan calls"] || 0) / ticks, 0.1)] plans) = subtree logic [round((subtree_us - setup_us) / ticks)]us over [round(subtree_calls / ticks, 0.1)] subtree calls + behaviour setup [round(setup_us / ticks)]us + walk [round((plan_us - subtree_us) / ticks)]us; executing [round(process_us / ticks)]us = performs [round(perform_us / ticks)]us ([round(perform_calls / ticks, 0.1)] calls) + process logic [round((process_us - perform_us) / ticks)]us"
	sortTim(parts, GLOBAL_PROC_REF(cmp_numeric_dsc), associative = TRUE)
	var/shown = 0
	for(var/key in parts)
		lines += "  [key]: [round(parts[key] / ticks)]us/tick, [round((sums["[key] calls"] || 0) / ticks, 0.1)] calls/tick"
		if(++shown >= 25)
			break
	bt_parity_report("HUMAN PROFILE [population] goblins: [jointext(lines, " || ")]")
	for(var/mob/living/M as anything in mobs)
		if(M in goblins)
			qdel(M)
		else
			bt_parity_cleanup(M)
			qdel(M)
	bt_parity_close(opened)
	sleep(2 SECONDS)
#endif
