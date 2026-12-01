/datum/unit_test/bt_native_pack_answers_call
	priority = TEST_LONGER

/datum/unit_test/bt_native_pack_answers_call/Run()
	var/list/turf/opened = bt_parity_open(src, 5, 25, 40, 35)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, bt_test_turf(src, 23, 30))
	bt_parity_prepare(victim)
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/howler = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, bt_test_turf(src, 20, 30))
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/packmate = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, bt_test_turf(src, 12, 30))
	packmate.Immobilize(30 SECONDS)
	var/datum/component/ai_aggro_system/aggro = howler.GetComponent(/datum/component/ai_aggro_system)
	aggro.add_threat_to_mob(victim, 100)
	var/answered_at = 0
	var/start = world.time
	while(world.time < start + 8 SECONDS)
		if(packmate.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) == victim)
			answered_at = world.time - start
			break
		sleep(1)
	bt_parity_cleanup(victim)
	bt_parity_close(opened)
	TEST_ASSERT(answered_at, "a pack-mate 11 tiles from the victim never answered the call for help")

/datum/unit_test/bt_native_wander_migration_moves
	priority = TEST_LONGER

/datum/unit_test/bt_native_wander_migration_moves/Run()
	var/list/turf/opened = bt_parity_open(src, 5, 28, 45, 32)
	var/list/watchers = list()
	for(var/watch_x in list(6, 18, 30, 42))
		var/mob/living/carbon/human/watcher = allocate(/mob/living/carbon/human, bt_test_turf(src, watch_x, 32))
		watcher.status_flags |= GODMODE
		watcher.faction |= FACTION_WOLFS
		bt_parity_prepare(watcher)
		watchers += watcher
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/wanderer = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, bt_test_turf(src, 7, 30))
	var/turf/destination = bt_test_turf(src, 40, 30)
	wanderer.ai_append_subtree(/datum/ai_planning_subtree/travel_to_point/and_clear_target/wander)
	wanderer.ai_bb_set(BB_WANDER_POINT, destination)
	var/start_distance = get_dist(wanderer, destination)
	sleep(15 SECONDS)
	var/end_distance = get_dist(wanderer, destination)
	for(var/mob/living/carbon/human/watcher as anything in watchers)
		bt_parity_cleanup(watcher)
	bt_parity_close(opened)
	TEST_ASSERT(start_distance - end_distance >= 15, "a volf migrating to a wander point [start_distance] tiles away only closed [start_distance - end_distance] tiles in 15 s")

/datum/unit_test/bt_native_volf_eats_ground_food
	priority = TEST_LONGER

/datum/unit_test/bt_native_volf_eats_ground_food/Run()
	var/list/turf/opened = bt_parity_open(src, 5, 28, 20, 32)
	var/mob/living/carbon/human/watcher = allocate(/mob/living/carbon/human, bt_test_turf(src, 6, 32))
	watcher.status_flags |= GODMODE
	watcher.faction |= FACTION_WOLFS
	bt_parity_prepare(watcher)
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/eater = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, bt_test_turf(src, 8, 30))
	var/obj/item/natural/bone/meal = new(bt_test_turf(src, 13, 30))
	var/start = world.time
	while(world.time < start + 20 SECONDS && !QDELETED(meal))
		sleep(5)
	var/eaten = QDELETED(meal)
	if(!eaten)
		qdel(meal)
	bt_parity_cleanup(watcher)
	bt_parity_close(opened)
	TEST_ASSERT(eaten, "a volf never ate a bone lying 5 tiles away (food target [eater.ai_bb_get(BB_BASIC_MOB_FOOD_TARGET)])")
