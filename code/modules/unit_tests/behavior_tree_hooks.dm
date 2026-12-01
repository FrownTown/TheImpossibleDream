/datum/unit_test/bt_hook_calm_down_clears_brain

/datum/unit_test/bt_hook_calm_down_clears_brain/Run()
	var/mob/living/carbon/human/petter = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/volf = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(volf.ai_root?.converted_from, "volf spawned without its converted tree")
	volf.tame = TRUE
	volf.friends |= petter
	volf.add_enemy(victim)
	volf.ai_bb_set(BB_BASIC_MOB_CURRENT_TARGET, victim)
	volf.ai_bb_insert_lazylist(BB_BASIC_MOB_RETALIATE_LIST, victim)
	petter.used_intent = new /datum/intent/unarmed/help(petter)
	volf.attack_hand(petter)
	TEST_ASSERT_NULL(volf.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET), "petting a tame volf calm did not clear its brain target")
	TEST_ASSERT(!length(volf.ai_bb_get(BB_BASIC_MOB_RETALIATE_LIST)), "petting a tame volf calm did not clear its retaliate list")

/datum/unit_test/bt_hook_faction_change_drops_target

/datum/unit_test/bt_hook_faction_change_drops_target/Run()
	var/mob/living/carbon/human/turncoat = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/volf = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, run_loc_floor_bottom_left)
	volf.ai_bb_set(BB_BASIC_MOB_CURRENT_TARGET, turncoat)
	turncoat.faction |= volf.faction
	turncoat.notify_faction_change()
	TEST_ASSERT_NULL(volf.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET), "volf kept targeting a mob that joined its faction")

/datum/unit_test/bt_human_pursues_last_known
	priority = TEST_LONGER

/datum/unit_test/bt_human_pursues_last_known/Run()
	var/list/turf/opened = list()
	for(var/dx in -40 to -28)
		for(var/dy in 8 to 12)
			var/turf/T = bt_test_turf(src, dx, dy)
			T.ChangeTurf(/turf/open/floor/rogue)
			opened += T
	var/mob/living/carbon/human/species/human/northern/highwayman/bandit = new(bt_test_turf(src, -38, 10))
	var/mob/living/carbon/human/victim = bt_parity_arena_human(bt_test_turf(src, -32, 10))
	var/turf/victim_spot = get_turf(victim)
	var/start = world.time
	while(world.time < start + 10 SECONDS && bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim)
		sleep(world.tick_lag)
	if(bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim)
		TEST_FAIL("bandit never targeted the victim")
	else
		sleep(1.5 SECONDS)
		victim_spot = get_turf(victim)
		bandit.forceMove(bt_test_turf(src, -38, 10))
		victim.forceMove(bt_test_turf(src, 30, 30))
		var/reached = 0
		var/searched = 0
		var/list/trace = list()
		start = world.time
		while(world.time < start + 25 SECONDS)
			if(!reached && get_dist(bandit, victim_spot) <= 1)
				reached = world.time - start
			if(!searched && bandit.ai_bb_get("human_npc_search_from"))
				searched = world.time - start
			if(!((world.time - start) % 10))
				var/list/names = list()
				for(var/bt_behavior/B as anything in bandit.ai_root?.current_behaviors)
					names += "[B.type]"
				trace += "t=[(world.time - start) / 10] at [bandit.x - victim_spot.x],[bandit.y - victim_spot.y] target=[bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)] known=[bandit.ai_bb_get("human_npc_last_known_loc") ? "yes" : "no"] lost=[bandit.ai_bb_get("human_npc_lost_at")] move=[bandit.ai_root?.current_movement_target] behaviors=[jointext(names, ",")]"
			sleep(world.tick_lag)
		TEST_ASSERT(reached, "bandit never went to where it last saw the victim: [jointext(trace, " | ")]")
		TEST_ASSERT(searched, "bandit never started searching the area")
	victim.clear_important_client_contents()
	qdel(bandit)
	qdel(victim)
	for(var/turf/T as anything in opened)
		T.ChangeTurf(/turf/closed/basic)

/datum/unit_test/bt_human_loses_target_behind_wall
	priority = TEST_LONGER

/datum/unit_test/bt_human_loses_target_behind_wall/Run()
	var/list/turf/opened = list()
	for(var/dx in -40 to -28)
		for(var/dy in 14 to 22)
			var/turf/T = bt_test_turf(src, dx, dy)
			T.ChangeTurf(dx == -32 ? /turf/closed/basic : /turf/open/floor/rogue)
			opened += T
	var/mob/living/carbon/human/species/human/northern/highwayman/bandit = new(bt_test_turf(src, -38, 20))
	var/mob/living/carbon/human/victim = bt_parity_arena_human(bt_test_turf(src, -34, 15))
	var/start = world.time
	while(world.time < start + 10 SECONDS && bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim)
		sleep(world.tick_lag)
	if(bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim)
		TEST_FAIL("bandit never targeted the victim")
	else
		sleep(1 SECONDS)
		bandit.forceMove(bt_test_turf(src, -38, 20))
		var/turf/hidden_spot = bt_test_turf(src, -30, 20)
		victim.forceMove(hidden_spot)
		TEST_ASSERT(los_blocked(bandit, victim, TRUE), "test wall does not block line of sight")
		TEST_ASSERT(get_dist(bandit, victim) <= 12, "victim left the aggro leash, test would not prove the sight rule")
		var/dropped = 0
		start = world.time
		while(world.time < start + 12 SECONDS)
			if(!los_blocked(bandit, victim, TRUE))
				break
			if(!dropped && bandit.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim)
				dropped = world.time - start
			sleep(world.tick_lag)
		TEST_ASSERT(dropped, "bandit kept tracking a target it could not see")
		TEST_ASSERT(dropped >= 4 SECONDS, "bandit dropped the target before the 4 second persistence")
	victim.clear_important_client_contents()
	qdel(bandit)
	qdel(victim)
	for(var/turf/T as anything in opened)
		T.ChangeTurf(/turf/closed/basic)
