/datum/proximity_monitor/advanced/native_find_reference
	var/bt_action/native_find/finder
	var/datum/behavior_tree/node/parallel/root/target_root

/datum/proximity_monitor/advanced/native_find_reference/New(atom/center, range, ignore_if_not_on_turf, bt_action/native_find/new_finder, datum/behavior_tree/node/parallel/root/new_root)
	finder = new_finder
	target_root = new_root
	. = ..()

/datum/proximity_monitor/advanced/native_find_reference/setup_field_turf(turf/target)
	. = ..()
	if(finder && target_root)
		finder.field_turf_found(target, target_root)

/datum/proximity_monitor/advanced/native_find_reference/field_edge_crossed(atom/movable/movable, turf/location, direction)
	. = ..()
	if(finder && target_root)
		finder.field_atom_found(movable, target_root)

/datum/proximity_monitor/advanced/native_find_reference/field_turf_crossed(atom/movable/movable, turf/location)
	. = ..()
	if(finder && target_root)
		finder.field_atom_found(movable, target_root)

/datum/proximity_monitor/advanced/native_find_reference/Destroy()
	finder = null
	target_root = null
	return ..()

/bt_action/native_find/dead_bodies/bt_recorder
	var/list/events = list()
	var/datum/watch
	var/stop_after = 0

/bt_action/native_find/dead_bodies/bt_recorder/field_turf_found(turf/found_turf, datum/behavior_tree/node/parallel/root/root)
	events += "scan [found_turf.x],[found_turf.y],[found_turf.z]"
	if(stop_after && length(events) >= stop_after)
		qdel(watch)

/bt_action/native_find/dead_bodies/bt_recorder/field_atom_found(atom/movable/found, datum/behavior_tree/node/parallel/root/root)
	if(atom_allowed(found, root.pawn, root.blackboard))
		events += "claim [REF(found)]"

/bt_action/native_find/food/bt_recorder
	var/list/events = list()
	var/datum/watch
	var/stop_after = 0

/bt_action/native_find/food/bt_recorder/field_turf_found(turf/found_turf, datum/behavior_tree/node/parallel/root/root)
	events += "scan [found_turf.x],[found_turf.y],[found_turf.z]"
	if(stop_after && length(events) >= stop_after)
		qdel(watch)

/bt_action/native_find/food/bt_recorder/field_atom_found(atom/movable/found, datum/behavior_tree/node/parallel/root/root)
	if(atom_allowed(found, root.pawn, root.blackboard))
		events += "claim [REF(found)]"

/datum/unit_test/bt_find_watch_matches_field
	priority = TEST_LONGER
	var/list/recorders
	var/list/segment_counts

/datum/unit_test/bt_find_watch_matches_field/proc/mark(label)
	for(var/recorder in recorders)
		var/list/events = recorder:events
		events += "-- [label]"

/datum/unit_test/bt_find_watch_matches_field/proc/segments(list/events)
	var/list/result = list()
	var/list/current = list()
	var/label = "begin"
	for(var/event in events)
		if(copytext(event, 1, 4) == "-- ")
			result[label] = sortList(current)
			label = copytext(event, 4)
			current = list()
		else
			current += event
	result[label] = sortList(current)
	return result

/datum/unit_test/bt_find_watch_matches_field/proc/compare(kind, list/reference_events, list/watch_events, list/count_only)
	var/list/reference_segments = segments(reference_events)
	var/list/watch_segments = segments(watch_events)
	TEST_ASSERT_EQUAL(length(reference_segments), length(watch_segments), "[kind]: segment count differs")
	for(var/label in reference_segments)
		var/list/expected = reference_segments[label]
		var/list/actual = watch_segments[label]
		if(label in count_only)
			TEST_ASSERT_EQUAL(length(actual), length(expected), "[kind] [label]: event count differs")
			continue
		TEST_ASSERT(expected ~= actual, "[kind] [label]: field [length(expected)] events [jointext(expected.Copy(1, min(6, length(expected) + 1)), "; ")] | watch [length(actual)] events [jointext(actual.Copy(1, min(6, length(actual) + 1)), "; ")]")
	segment_counts += "[kind] [length(reference_events)]"

/datum/unit_test/bt_find_watch_matches_field/Run()
	recorders = list()
	segment_counts = list()
	var/list/turf/opened = bt_parity_open(src, -50, -50, 50, -10)
	var/covered_before = GLOB.native_find_turfs.retained_count()
	var/corpses_before = native_find_corpse_watches
	var/list/foods_before = native_find_food_types.Copy()
	var/mob/living/simple_animal/host = new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(bt_test_turf(src, 0, -30))
	host.ai_root.set_ai_status(AI_STATUS_OFF)
	var/datum/behavior_tree/node/parallel/root/root = host.ai_root
	var/list/foods = root.blackboard[BB_BASIC_FOODS]
	var/food_type
	for(var/candidate in foods)
		if(ispath(candidate, /obj/item) && foods[candidate])
			food_type = candidate
			break
	TEST_ASSERT(food_type, "volf has no item food to test with")
	var/corpse_range = max(10, ROUND_UP(max(getviewsize(world.view)) / 2))
	var/food_range = max(8, ROUND_UP(max(getviewsize(world.view)) / 2))
	var/bt_action/native_find/dead_bodies/bt_recorder/corpse_reference = new
	var/bt_action/native_find/dead_bodies/bt_recorder/corpse_watch = new
	var/bt_action/native_find/food/bt_recorder/food_reference = new
	var/bt_action/native_find/food/bt_recorder/food_watch = new
	recorders = list(corpse_reference, corpse_watch, food_reference, food_watch)
	corpse_reference.watch = new /datum/proximity_monitor/advanced/native_find_reference(host, corpse_range, TRUE, corpse_reference, root)
	corpse_watch.watch = new /datum/native_find_watch(host, corpse_range, corpse_watch, root)
	food_reference.watch = new /datum/proximity_monitor/advanced/native_find_reference(host, food_range, TRUE, food_reference, root)
	food_watch.watch = new /datum/native_find_watch(host, food_range, food_watch, root)
	var/mob/living/simple_animal/corpse = new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(bt_test_turf(src, 40, -45))
	corpse.death()
	var/mob/living/simple_animal/alive = new /mob/living/simple_animal/hostile/retaliate/rogue/wolf(bt_test_turf(src, 41, -45))
	alive.ai_root?.set_ai_status(AI_STATUS_OFF)
	var/obj/item/food = new food_type(bt_test_turf(src, 42, -45))
	var/obj/structure/closet/crate = new(bt_test_turf(src, 43, -45))

	mark("corpse at the edge")
	corpse.forceMove(bt_test_turf(src, corpse_range, -30))
	mark("corpse beyond the edge")
	corpse.forceMove(bt_test_turf(src, corpse_range + 1, -30))
	mark("corpse inside")
	corpse.forceMove(bt_test_turf(src, -(corpse_range - 1), -30 - (corpse_range - 1)))
	mark("food inside and at the food edge")
	food.forceMove(bt_test_turf(src, 2, -27))
	food.forceMove(bt_test_turf(src, food_range, -30 + food_range))
	food.forceMove(bt_test_turf(src, food_range + 1, -30))
	mark("live mob and created item")
	alive.forceMove(bt_test_turf(src, 1, -29))
	new food_type(bt_test_turf(src, -1, -31))
	mark("food list replaced")
	var/list/original_foods = root.blackboard[BB_BASIC_FOODS]
	root.set_blackboard_key(BB_BASIC_FOODS, typecacheof(list(/obj/item/natural/stone)))
	var/obj/item/natural/stone/stone = new(bt_test_turf(src, 44, -45))
	stone.forceMove(bt_test_turf(src, 3, -28))
	food.forceMove(bt_test_turf(src, 2, -27))
	root.set_blackboard_key(BB_BASIC_FOODS, original_foods)
	stone.forceMove(bt_test_turf(src, 3, -27))
	food.forceMove(bt_test_turf(src, 1, -27))
	mark("first step")
	host.forceMove(bt_test_turf(src, 1, -30))
	mark("east")
	host.forceMove(bt_test_turf(src, 2, -30))
	mark("diagonal")
	host.forceMove(bt_test_turf(src, 3, -29))
	mark("south")
	host.forceMove(bt_test_turf(src, 3, -30))
	mark("two west")
	host.forceMove(bt_test_turf(src, 1, -30))
	mark("teleport")
	host.forceMove(bt_test_turf(src, 31, -30))
	mark("into a crate")
	host.forceMove(crate)
	corpse.forceMove(bt_test_turf(src, 40, -30))
	mark("out of the crate")
	host.forceMove(bt_test_turf(src, 30, -30))
	corpse.forceMove(bt_test_turf(src, 38, -30))
	mark("world edge")
	host.forceMove(locate(3, host.y, host.z))
	mark("back from the edge")
	host.forceMove(bt_test_turf(src, 0, -30))
	var/z_tested = world.maxz > host.z
	if(z_tested)
		mark("z change")
		host.forceMove(locate(host.x, host.y, host.z + 1))
		mark("z return")
		host.forceMove(bt_test_turf(src, 0, -30))
	mark("deleted mid-scan")
	corpse_reference.stop_after = length(corpse_reference.events) + 7
	corpse_watch.stop_after = length(corpse_watch.events) + 7
	host.forceMove(bt_test_turf(src, 20, -30))
	TEST_ASSERT(QDELETED(corpse_watch.watch), "corpse watch survived deletion mid-scan")
	mark("after deletion")
	corpse.forceMove(bt_test_turf(src, 21, -30))
	host.forceMove(bt_test_turf(src, 21, -31))

	compare("corpse", corpse_reference.events, corpse_watch.events, list("deleted mid-scan"))
	compare("food", food_reference.events, food_watch.events, list())
	TEST_ASSERT(length(corpse_watch.events) > 100, "the script produced too few corpse events to mean anything")
	var/corpse_claims = 0
	for(var/event in corpse_watch.events)
		if(findtext(event, "claim ") == 1)
			corpse_claims++
	var/food_claims = 0
	for(var/event in food_watch.events)
		if(findtext(event, "claim ") == 1)
			food_claims++
	TEST_ASSERT(corpse_claims >= 3, "only [corpse_claims] corpse entry claims, the entry path was barely exercised")
	TEST_ASSERT(food_claims >= 4, "only [food_claims] food entry claims, the entry path was barely exercised")
	segment_counts += "[corpse_claims] corpse claims, [food_claims] food claims, z segment [z_tested ? "ran" : "skipped"]"
	qdel(food_reference.watch)
	qdel(food_watch.watch)
	qdel(corpse_reference.watch)
	var/datum/native_find_watch/stale_watch = food_watch.watch
	TEST_ASSERT_EQUAL(GLOB.native_find_turfs.retained_count(), covered_before, "turf coverage leaked")
	TEST_ASSERT_EQUAL(native_find_corpse_watches, corpses_before, "corpse watch count leaked")
	TEST_ASSERT(length(native_find_food_types) == length(foods_before), "food union leaked [length(native_find_food_types) - length(foods_before)] types")
	for(var/list/watches in native_find_watches_by_z)
		TEST_ASSERT(!(stale_watch in watches), "deleted watch still registered by z")
	TEST_NOTICE(src, "events compared: [jointext(segment_counts, ", ")]")
	qdel(host)
	qdel(corpse)
	qdel(alive)
	qdel(stone)
	bt_parity_close(opened)
