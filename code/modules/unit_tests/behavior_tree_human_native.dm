/datum/unit_test/bt_human_native_pursues_lost_target
	priority = TEST_LONGER

/datum/unit_test/bt_human_native_pursues_lost_target/Run()
	var/list/turf/opened = bt_parity_open(src, -20, -20, -8, -8)
	nav_test_flush()
	var/human_native_was = GLOB.bt_human_native
	GLOB.bt_human_native = TRUE
	var/mob/living/carbon/human/goblin = new /mob/living/carbon/human/species/goblin/npc(bt_test_turf(src, -18, -18))
	GLOB.bt_human_native = human_native_was
	TEST_ASSERT(istype(goblin.ai_root?.native_tree, /datum/behavior_tree/node/selector/human_npc_tree), "the goblin did not get the native human tree")
	// Godmode victims are never attacked, so this one is mortal and healed every tick until it vanishes.
	var/mob/living/carbon/human/victim = bt_parity_arena_human(bt_test_turf(src, -13, -13))
	goblin.ai_wake_for_combat()
	var/waited = 0
	while(goblin.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET) != victim && waited < 60 SECONDS)
		bt_parity_hurt(victim)
		sleep(1)
		waited++
	TEST_ASSERT_EQUAL(goblin.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET), victim, "the goblin never targeted the victim")
	for(var/tick in 1 to 10)
		bt_parity_hurt(victim)
		sleep(1)
	var/turf/last_seen = get_turf(victim)
	victim.forceMove(locate(2, 2, victim.z))
	var/lost_after = null
	var/arrived_after = null
	var/searched_steps = 0
	var/forgot_after = null
	var/turf/previous = null
	for(var/tick in 1 to 400)
		sleep(1)
		if(isnull(lost_after) && !goblin.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET))
			lost_after = tick
		if(!isnull(lost_after) && isnull(arrived_after) && get_turf(goblin) == last_seen)
			arrived_after = tick
			previous = get_turf(goblin)
		if(!isnull(arrived_after) && get_turf(goblin) != previous)
			searched_steps++
			previous = get_turf(goblin)
		if(!isnull(lost_after) && isnull(forgot_after) && !goblin.ai_bb_get("human_npc_last_known_loc"))
			forgot_after = tick
			break
	bt_parity_report("human pursuit: lost [lost_after]ds after the vanish, reached the last-seen tile at [arrived_after]ds, [searched_steps] search steps, forgot at [forgot_after]ds")
	TEST_ASSERT(!isnull(lost_after), "the goblin never lost the vanished target")
	TEST_ASSERT(!isnull(arrived_after) && arrived_after - lost_after <= 10 SECONDS, "the goblin never reached the last-seen tile within the pursuit window")
	TEST_ASSERT(searched_steps, "the goblin never searched around the last-seen tile")
	TEST_ASSERT(!isnull(forgot_after) && forgot_after - lost_after <= 21 SECONDS, "the goblin never forgot the lost target after searching")
	qdel(goblin)
	victim.clear_important_client_contents()
	qdel(victim)
	bt_parity_close(opened)
