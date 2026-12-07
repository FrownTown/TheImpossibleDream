GLOBAL_VAR_INIT(bt_sync_watching, FALSE)
GLOBAL_LIST_EMPTY(bt_sync_sleeps)
GLOBAL_VAR_INIT(bt_sync_reinforcement_calls, 0)
GLOBAL_VAR_INIT(bt_sync_obstruction_attacks, 0)
GLOBAL_REAL_VAR(bt_sync_runtimes) = 0

/world/Error(exception/E, datum/e_src)
	bt_sync_runtimes++
	return ..()

/bt_action/native_call_reinforcements/perform_reinforcements(mob/living/user, list/blackboard)
	if(GLOB.bt_sync_watching)
		GLOB.bt_sync_reinforcement_calls++
	return ..()

/bt_action/native_attack_obstructions/perform_obstruction_attack(mob/living/user, atom/current_target, list/blackboard)
	if(GLOB.bt_sync_watching)
		GLOB.bt_sync_obstruction_attacks++
	return ..()

/datum/controller/subsystem/processing/ai/fire(resumed)
	if(!GLOB.bt_sync_watching)
		return ..()
	var/started = world.time
	. = ..()
	if(world.time != started)
		GLOB.bt_sync_sleeps += "SSai.fire slept [world.time - started]ds"

/mob/living/RunAI()
	if(!GLOB.bt_sync_watching || !ai_root?.sync_dispatch)
		return ..()
	var/started = world.time
	. = ..()
	if(world.time != started)
		GLOB.bt_sync_sleeps += "[type] RunAI slept [world.time - started]ds"

GLOBAL_LIST_EMPTY(bt_sync_inflight)
GLOBAL_VAR_INIT(bt_sync_inflight_peak, 0)

/mob/living/bt_search_path_detached(datum/behavior_tree/node/parallel/root/root, turf/start_turf, turf/dest_turf, stop_short)
	GLOB.bt_sync_inflight[root] += 1
	GLOB.bt_sync_inflight_peak = max(GLOB.bt_sync_inflight_peak, GLOB.bt_sync_inflight[root])
	. = ..()
	GLOB.bt_sync_inflight[root] -= 1

/datum/unit_test/bt_sync_dispatch_never_sleeps
	priority = TEST_LONGER

/datum/unit_test/bt_sync_dispatch_never_sleeps/Run()
	if(!SSnav.live || !bt_vm_ready() || !nav_test_wait_mirror(src))
		TEST_FAIL("ImpossibleRust nav and VM are required")
		return
	var/list/turf/opened = bt_parity_open(src, -30, -40, 30, -20)
	for(var/turf/T as anything in block(bt_test_turf(src, 0, -40), bt_test_turf(src, 0, -20)))
		T.ChangeTurf(/turf/closed/indestructible)
	var/turf/door_turf = bt_test_turf(src, 0, -30)
	door_turf.ChangeTurf(/turf/open/floor/rogue)
	var/obj/structure/mineral_door/wood/door = new(door_turf)
	door.locked = TRUE
	nav_test_flush()
	var/list/mob/living/carbon/human/near_victims = list()
	var/list/mob/living/carbon/human/far_victims = list()
	for(var/i in 1 to 10)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(-28, -2), rand(-38, -22)))
		near_victims += victim
	for(var/i in 1 to 20)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(2, 28), rand(-38, -22)))
		far_victims += victim
	var/list/mob/living/carbon/human/victims = near_victims + far_victims
	for(var/mob/living/carbon/human/victim as anything in victims)
		victim.status_flags |= GODMODE | GODMODE_TARGETABLE
		bt_parity_prepare(victim)
	var/list/mob/living/simple_animal/volves = list()
	for(var/i in 1 to 80)
		var/mob/living/simple_animal/volf = new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(bt_test_turf(src, rand(-28, -2), rand(-38, -22)))
		volves += volf
		if(i <= 10)
			volf.ai_bb_set(BB_REINFORCEMENTS_SAY, "Awoo!")
		SSai.WakeUp(volf, forced = TRUE)
		var/datum/component/ai_aggro_system/aggro = volf.GetComponent(/datum/component/ai_aggro_system)
		aggro.add_threat_to_mob(i % 4 ? pick(far_victims) : pick(near_victims), 100)
	nav_test_flush()
	GLOB.bt_sync_inflight = list()
	GLOB.bt_sync_inflight_peak = 0
	var/native_was = SSnav.native_paths
	var/vm_was = GLOB.bt_vm_native
	var/list/legs = list()
	for(var/native in list(TRUE, FALSE))
		for(var/vm in list(FALSE, TRUE))
			SSnav.native_paths = native
			GLOB.bt_vm_native = vm
			var/label = "[native ? "native nav" : "legacy nav"], VM [vm ? "on" : "off"]"
			var/searches_before = SSai.path_searches
			var/fallback_before = SSnav.paths_fallback
			var/vm_steps_before = SSai.bt_vm_steps
			for(var/mob/living/simple_animal/volf as anything in volves)
				volf.ai_root?.blackboard -= BB_BASIC_MOB_REINFORCEMENTS_COOLDOWN
			GLOB.bt_sync_reinforcement_calls = 0
			GLOB.bt_sync_obstruction_attacks = 0
			GLOB.bt_sync_sleeps = list()
			GLOB.bt_sync_watching = TRUE
			sleep(12 SECONDS)
			GLOB.bt_sync_watching = FALSE
			var/searches = SSai.path_searches - searches_before
			var/fallbacks = SSnav.paths_fallback - fallback_before
			var/vm_steps = SSai.bt_vm_steps - vm_steps_before
			legs += "[label]: [searches] searches, [fallbacks] native misses, [vm_steps] vm steps, [GLOB.bt_sync_reinforcement_calls] reinforcement calls, [GLOB.bt_sync_obstruction_attacks] obstruction attacks, door [QDELETED(door) ? "broken" : "standing [door.obj_integrity]"], [length(GLOB.bt_sync_sleeps)] sleeps"
			if(!GLOB.bt_sync_reinforcement_calls)
				TEST_FAIL("[label]: no volf called for reinforcements")
			if(vm && !vm_steps)
				TEST_FAIL("[label]: the VM never stepped")
			if(!vm && vm_steps)
				TEST_FAIL("[label]: the VM stepped while disabled")
			if(!searches)
				TEST_FAIL("[label]: no path searches, the scenario never reached the pathfinder")
			if(!native && searches < 20)
				TEST_FAIL("[label]: only [searches] searches reached the detached legacy search")
			if(length(GLOB.bt_sync_sleeps))
				TEST_FAIL("[label]: sync dispatch slept: [jointext(GLOB.bt_sync_sleeps.Copy(1, min(length(GLOB.bt_sync_sleeps), 10) + 1), "; ")]")
	SSnav.native_paths = native_was
	GLOB.bt_vm_native = vm_was
	if(GLOB.bt_sync_inflight_peak > 1)
		TEST_FAIL("a volf had [GLOB.bt_sync_inflight_peak] detached path searches in flight at once")
	var/runtimes_before = bt_sync_runtimes
	var/list/held_slots = list()
	var/list/held_tokens = list()
	var/slot = SSpathfinder.mobs.getfree(src)
	while(slot)
		held_slots += slot
		held_tokens += SSpathfinder.mobs.slot_token(slot)
		slot = SSpathfinder.mobs.getfree(src)
	var/turf/far_goal = bt_test_turf(src, 28, -22)
	var/burned = 0
	if(length(held_slots) < 2)
		TEST_FAIL("only [length(held_slots)] pathfinder slots free, cannot queue a search inside getfree")
	else
		SSpathfinder.mobs.found(held_slots[1], held_tokens[1])
		held_slots.Cut(1, 2)
		held_tokens.Cut(1, 2)
		while(!TICK_CHECK)
			burned++
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(get_path_to), volves[1], far_goal, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, 1, TYPE_PROC_REF(/turf, reachableTurftest), null, null, FALSE)
	for(var/mob/living/simple_animal/volf as anything in volves)
		INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(get_path_to), volf, far_goal, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, 1, TYPE_PROC_REF(/turf, reachableTurftest), null, null, FALSE)
	for(var/mob/living/simple_animal/volf as anything in volves)
		qdel(volf)
	for(var/i in 1 to length(held_slots))
		SSpathfinder.mobs.found(held_slots[i], held_tokens[i])
	for(var/mob/living/carbon/human/victim as anything in victims)
		bt_parity_cleanup(victim)
		qdel(victim)
	sleep(5 SECONDS)
	var/teardown_runtimes = bt_sync_runtimes - runtimes_before
	bt_parity_report("sync sleep: [jointext(legs, " | ")] | peak [GLOB.bt_sync_inflight_peak] searches in flight per volf, [length(held_slots)] pool slots held, [burned] loops to overrun the tick, teardown runtimes [teardown_runtimes]")
	if(teardown_runtimes)
		TEST_FAIL("[teardown_runtimes] runtimes while path searches queued by deleted volves drained")
	bt_parity_close(opened)

GLOBAL_VAR_INIT(bt_sync_human_swings, 0)

/bt_action/native_melee/human/resolve_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	if(GLOB.bt_sync_watching)
		GLOB.bt_sync_human_swings++
	return ..()

/datum/unit_test/bt_sync_human_native_never_sleeps
	priority = TEST_LONGER

/datum/unit_test/bt_sync_human_native_never_sleeps/Run()
	var/list/turf/opened = bt_parity_open(src, -30, -40, 30, -20)
	var/human_native_was = GLOB.bt_human_native
	GLOB.bt_human_native = TRUE
	var/list/mob/living/carbon/human/victims = list()
	for(var/i in 1 to 10)
		var/mob/living/carbon/human/victim = new(bt_test_turf(src, rand(-28, 28), rand(-38, -22)))
		victims += victim
		bt_parity_prepare(victim)
	var/list/mob/living/carbon/human/goblins = list()
	for(var/i in 1 to 20)
		var/mob/living/carbon/human/goblin = new /mob/living/carbon/human/species/goblin/npc(bt_test_turf(src, rand(-28, 28), rand(-38, -22)))
		goblins += goblin
		TEST_ASSERT(istype(goblin.ai_root?.native_tree, /datum/behavior_tree/node/selector/human_npc_tree), "[goblin] did not get the native human tree")
		goblin.ai_wake_for_combat()
	GLOB.bt_human_native = human_native_was
	GLOB.bt_sync_human_swings = 0
	GLOB.bt_sync_sleeps = list()
	var/runtimes_before = bt_sync_runtimes
	GLOB.bt_sync_watching = TRUE
	for(var/tick in 1 to 12)
		for(var/mob/living/carbon/human/victim as anything in victims)
			bt_parity_hurt(victim)
		sleep(1 SECONDS)
	GLOB.bt_sync_watching = FALSE
	var/runtimes = bt_sync_runtimes - runtimes_before
	bt_parity_report("human sync sleep: [GLOB.bt_sync_human_swings] swings resolved, [length(GLOB.bt_sync_sleeps)] sleeps, [runtimes] runtimes")
	TEST_ASSERT(GLOB.bt_sync_human_swings, "no native human swing resolved, so the scenario never reached melee")
	TEST_ASSERT(!length(GLOB.bt_sync_sleeps), "native human tree slept in sync dispatch: [jointext(GLOB.bt_sync_sleeps.Copy(1, min(length(GLOB.bt_sync_sleeps), 10) + 1), "; ")]")
	TEST_ASSERT_EQUAL(runtimes, 0, "runtime errors while native human NPCs fought")
	for(var/mob/living/carbon/human/goblin as anything in goblins)
		qdel(goblin)
	for(var/mob/living/carbon/human/victim as anything in victims)
		bt_parity_cleanup(victim)
		qdel(victim)
	bt_parity_close(opened)
