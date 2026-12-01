#define NAV_ARENA 24

/proc/nav_test_wait_mirror(datum/unit_test/test)
	var/start = world.time
	while(!SSnav.mirror_loaded && world.time < start + 30 SECONDS)
		sleep(1)
	return SSnav.mirror_loaded

/proc/nav_test_flush()
	SSnav.flush_dirty()

/proc/nav_test_open_arena(datum/unit_test/test, origin_x, origin_y)
	var/list/turf/opened = list()
	for(var/dx in 0 to NAV_ARENA - 1)
		for(var/dy in 0 to NAV_ARENA - 1)
			var/turf/T = bt_test_turf(test, origin_x + dx, origin_y + dy)
			T.ChangeTurf(/turf/open/floor/rogue)
			opened += T
	return opened

/proc/nav_test_close_arena(list/turf/opened)
	for(var/turf/T as anything in opened)
		for(var/atom/movable/thing in T)
			qdel(thing)
		T.ChangeTurf(/turf/closed/basic)

/datum/unit_test/bt_nav_mirror_sync

/datum/unit_test/bt_nav_mirror_sync/Run()
	if(!SSnav.live)
		TEST_NOTICE(src, "skipped: ImpossibleRust not loaded")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/list/turf/opened = nav_test_open_arena(src, -40, 10)
	var/turf/door_turf = bt_test_turf(src, -38, 12)
	var/obj/structure/mineral_door/door = new /obj/structure/mineral_door/wood(door_turf)
	new /obj/structure/table/wood(bt_test_turf(src, -37, 12))
	new /obj/structure/roguewindow(bt_test_turf(src, -36, 12))
	bt_test_turf(src, -35, 12).ChangeTurf(/turf/open/lava)
	bt_test_turf(src, -34, 12).ChangeTurf(/turf/closed/basic)
	nav_test_flush()
	for(var/dx in -40 to -33)
		var/turf/T = bt_test_turf(src, dx, 12)
		var/mirror_code = nav_mirror_cell(T)
		TEST_ASSERT_EQUAL(mirror_code, T.nav_cell_code(), "mirror out of sync at [T.type] ([dx],6)")
	TEST_ASSERT_EQUAL(door_turf.nav_cell_code() & 7, 1, "closed unlocked door not projected as a door")
	TEST_ASSERT_EQUAL(bt_test_turf(src, -37, 12).nav_cell_code() & 7, 3, "table not projected as climbable")
	TEST_ASSERT_EQUAL(bt_test_turf(src, -36, 12).nav_cell_code() & 7, 5, "closed window not projected as dense")
	TEST_ASSERT_EQUAL(bt_test_turf(src, -35, 12).nav_cell_code() & 7, 6, "lava not projected as unsafe")
	door.force_open()
	nav_test_flush()
	TEST_ASSERT_EQUAL(nav_mirror_cell(door_turf) & 7, 0, "opened door still blocks the mirror")
	nav_test_close_arena(opened)

/datum/unit_test/bt_nav_reachability_sweep
	priority = TEST_LONGER

/proc/nav_test_route_features(list/route)
	var/list/features = list()
	for(var/turf/step as anything in route)
		if(!istype(step, /turf/open/floor/rogue))
			features |= "[step.type]"
		for(var/obj/thing in step)
			features |= "[thing.type]"
	return length(features) ? jointext(features, "+") : "plain floor"

/proc/nav_test_why_missed(mob/living/walker, turf/goal)
	var/list/longer = nav_native_path(walker, goal, 200, 200, 0, null)
	if(isnull(longer))
		var/turf/start = get_turf(walker)
		var/list/raw = call_ext("ImpossibleRust", "byond:nav_find_path")(start.x, start.y, start.z, goal.x, goal.y, goal.z, 25 * 201 + 100, walker.nav_path_profile(), list())
		if(!islist(raw) || !length(raw))
			return "dll found no route (profile [walker.nav_path_profile()])"
		var/list/path = list()
		for(var/i = 1, i + 2 <= length(raw), i += 3)
			path += locate(raw[i], raw[i + 1], raw[i + 2])
		return "dm validation rejected a [length(path)]-step route ([nav_test_explain_path(walker, path)])"
	if(!length(longer))
		return "native budget refusal"
	return "native route [length(longer)] long"

/proc/nav_test_explain_path(mob/living/walker, list/path)
	for(var/i in 2 to length(path))
		var/turf/from = path[i - 1]
		var/turf/into = path[i]
		if(!from.reachableTurftest(walker, into, null))
			var/list/blockers = list()
			for(var/atom/movable/thing in into)
				if(thing.density)
					blockers += "[thing.type]"
			for(var/atom/movable/thing in from)
				if(thing.density)
					blockers += "from:[thing.type]"
			return "[length(path)] steps, step [i] [from.x],[from.y]->[into.x],[into.y] rejected, [into.type], dense: [jointext(blockers, ";")]"
	return "[length(path)] steps, every step passes reachableTurftest"

/datum/unit_test/bt_nav_reachability_sweep/Run()
	if(!SSnav.live)
		TEST_NOTICE(src, "skipped: ImpossibleRust not loaded")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/was_native = SSnav.native_paths
	SSnav.native_paths = TRUE
	var/list/turf/opened = nav_test_open_arena(src, -40, 10)
	var/list/turf/free = list()
	for(var/turf/T as anything in opened)
		var/roll = rand(1, 100)
		switch(roll)
			if(1 to 14)
				T.ChangeTurf(/turf/closed/basic)
			if(15 to 17)
				new /obj/structure/mineral_door/wood(T)
			if(18 to 19)
				var/obj/structure/mineral_door/wood/locked_door = new(T)
				locked_door.locked = TRUE
			if(20 to 22)
				new /obj/structure/table/wood(T)
			if(23 to 24)
				new /obj/structure/roguewindow(T)
			if(25)
				T.ChangeTurf(/turf/open/lava)
			else
				free += T
	nav_test_flush()
	var/list/callers = list(
		"simple" = new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(free[1]),
		"human" = new /mob/living/carbon/human(free[2]),
	)
	for(var/key in callers)
		var/mob/living/M = callers[key]
		M.ai_remove_brain()
	var/list/counts = list()
	var/list/failures = list()
	var/native_cost = 0
	var/reference_cost = 0
	var/timed = 0
	for(var/key in callers)
		var/mob/living/walker_mob = callers[key]
		for(var/other_key in callers)
			if(other_key != key)
				var/mob/living/idle_mob = callers[other_key]
				idle_mob.forceMove(bt_test_turf(src, 30, 30))
		for(var/i in 1 to 400)
			var/turf/start = pick(free)
			var/turf/goal = pick(free)
			if(start == goal)
				continue
			walker_mob.forceMove(start)
			var/started_at = world.time
			var/usage_before = TICK_USAGE_REAL
			var/list/native = nav_native_path(walker_mob, goal, 31, 31, 0, null)
			var/usage_middle = TICK_USAGE_REAL
			var/list/reference = get_path_to(walker_mob, goal, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 31, 31, 0, id = null)
			var/usage_after = TICK_USAGE_REAL
			if(world.time == started_at)
				native_cost += usage_middle - usage_before
				reference_cost += usage_after - usage_middle
				timed++
			var/native_found = length(native) > 0
			var/reference_found = length(reference) > 0
			if(isnull(native))
				counts[reference_found ? "[key] fallback to a path" : "[key] fallback to none"] += 1
				if(reference_found)
					counts["[key] missed: [nav_test_why_missed(walker_mob, goal)] via [nav_test_route_features(reference)]"] += 1
			else if(native_found == reference_found)
				counts["[key] agree"] += 1
			else if(native_found)
				counts["[key] native only"] += 1
				failures += "[key]: native found a path get_path_to rejects from [start.x],[start.y] to [goal.x],[goal.y] ([nav_test_explain_path(walker_mob, native)])"
			else
				counts["[key] reference only"] += 1
	var/list/summary = list()
	for(var/key in counts)
		summary += "[key]=[counts[key]]"
	if(timed)
		summary += "timed=[timed] native_ms=[round(TICK_DELTA_TO_MS(native_cost) / timed, 0.001)] get_path_to_ms=[round(TICK_DELTA_TO_MS(reference_cost) / timed, 0.001)]"
	bt_parity_report("nav sweep: [jointext(summary, ", ")]")
	TEST_ASSERT(!length(failures), "[length(failures)] invalid native paths ([jointext(summary, ", ")]):\n[jointext(failures, "\n")]")
	var/agree = counts["simple agree"] + counts["human agree"]
	var/missed = counts["simple fallback to a path"] + counts["human fallback to a path"]
	TEST_ASSERT(missed * 20 <= agree, "native missed too many reachable goals ([jointext(summary, ", ")])")
	for(var/key in callers)
		qdel(callers[key])
	nav_test_close_arena(opened)
	SSnav.native_paths = was_native

/datum/unit_test/bt_nav_mob_plug_detour

/datum/unit_test/bt_nav_mob_plug_detour/Run()
	if(!SSnav.live)
		TEST_NOTICE(src, "skipped: ImpossibleRust not loaded")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/was_native = SSnav.native_paths
	SSnav.native_paths = TRUE
	var/list/turf/opened = list()
	for(var/dx in -40 to -28)
		for(var/dy in 10 to 12)
			var/turf/T = bt_test_turf(src, dx, dy)
			T.ChangeTurf(dy == 11 || (dy == 12 && dx >= -36 && dx <= -32) ? /turf/open/floor/rogue : /turf/closed/basic)
			opened += T
	nav_test_flush()
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/walker = new(bt_test_turf(src, -40, 11))
	walker.ai_remove_brain()
	var/mob/living/carbon/human/plug = new(bt_test_turf(src, -39, 11))
	var/list/path = bt_path_to(walker, bt_test_turf(src, -28, 11), TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 31, 31, 0, id = null)
	TEST_ASSERT(!length(path), "found a path through a mob that fully plugs the corridor")
	plug.forceMove(bt_test_turf(src, -34, 11))
	path = bt_path_to(walker, bt_test_turf(src, -28, 11), TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 31, 31, 0, id = null)
	TEST_ASSERT(length(path), "no path around a mob plugging the corridor")
	TEST_ASSERT(!(bt_test_turf(src, -34, 11) in path), "path walks through the mob")
	plug.forceMove(bt_test_turf(src, -34, 12))
	var/served = SSnav.paths_served
	path = bt_path_to(walker, bt_test_turf(src, -28, 11), TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), 31, 31, 0, id = null)
	TEST_ASSERT(length(path), "no path down a clear corridor")
	TEST_ASSERT_EQUAL(SSnav.paths_served, served + 1, "clear corridor path did not come from the native pathfinder")
	qdel(walker)
	qdel(plug)
	nav_test_close_arena(opened)
	SSnav.native_paths = was_native

/datum/unit_test/bt_nav_planner_walks_native
	priority = TEST_LONGER

/datum/unit_test/bt_nav_planner_walks_native/Run()
	if(!SSnav.live)
		TEST_NOTICE(src, "skipped: ImpossibleRust not loaded")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/was_native = SSnav.native_paths
	SSnav.native_paths = TRUE
	var/list/turf/opened = nav_test_open_arena(src, -40, 10)
	for(var/dy in 10 to 22)
		bt_test_turf(src, -30, dy).ChangeTurf(/turf/closed/basic)
	nav_test_flush()
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/volf = new(bt_test_turf(src, -38, 16))
	var/mob/living/carbon/human/watcher = bt_parity_arena_human(bt_test_turf(src, -40, 10), godmode = TRUE)
	var/turf/destination = bt_test_turf(src, -22, 16)
	volf.ai_bb_set(BB_TRAVEL_DESTINATION, destination)
	volf.ai_append_subtree(/datum/ai_planning_subtree/travel_to_point/and_clear_target)
	var/served = SSnav.paths_served
	var/start = world.time
	var/reached = FALSE
	while(world.time < start + 30 SECONDS)
		if(get_dist(volf, destination) <= 1)
			reached = TRUE
			break
		sleep(1)
	TEST_ASSERT(reached, "volf never reached a spot behind a wall")
	TEST_ASSERT(SSnav.paths_served > served, "volf never used a native path")
	watcher.clear_important_client_contents()
	qdel(volf)
	qdel(watcher)
	nav_test_close_arena(opened)
	SSnav.native_paths = was_native

#undef NAV_ARENA
