GLOBAL_VAR_INIT(bt_test_sleep_xp_calls, 0)

/datum/sleep_adv/add_sleep_experience(skill, amt, silent = FALSE, _show_xp = TRUE)
	GLOB.bt_test_sleep_xp_calls++
	return ..()

/bt_action/bt_test_succeed/evaluate(mob/living/user, mob/living/target, list/blackboard)
	return NODE_SUCCESS

/datum/behavior_tree/node/action/bt_test_succeed
	my_action = /bt_action/bt_test_succeed

/datum/behavior_tree/node/decorator/observer/target_death/bt_test
	child = /datum/behavior_tree/node/action/bt_test_succeed

/datum/unit_test/bt_fix_lava_traversal

/datum/unit_test/bt_fix_lava_traversal/Run()
	var/turf/lava_turf = run_loc_floor_top_right
	lava_turf.ChangeTurf(/turf/open/lava)
	var/turf/open/lava/lava = run_loc_floor_top_right
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	TEST_ASSERT(!lava.can_traverse_safely(walker), "an ordinary mob may path over lava")
	walker.movement_type |= FLYING
	TEST_ASSERT(lava.can_traverse_safely(walker), "a flying mob still may not path over lava")
	lava.ChangeTurf(/turf/open/floor/rogue)

/datum/unit_test/bt_fix_bench_astar_direction

/datum/unit_test/bt_fix_bench_astar_direction/Run()
	var/turf/bench_turf = locate(run_loc_floor_bottom_left.x + 2, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/obj/structure/chair/bench/bench = allocate(/obj/structure/chair/bench, bench_turf)
	bench.setDir(NORTH)
	var/mob/living/carbon/human/walker = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	for(var/step_dir in GLOB.cardinals)
		var/turf/from = get_step(bench_turf, GLOB.reverse_dir[step_dir])
		walker.forceMove(from)
		var/astar_blocked = from.LinkBlockedWithAccess(bench_turf, walker, null)
		var/move_blocked = !bench.CanPass(walker, bench_turf)
		TEST_ASSERT_EQUAL(astar_blocked, move_blocked, "A* and movement disagree entering a north bench moving [dir2text(step_dir)]")

/datum/unit_test/bt_fix_swim_query_grants_no_experience

/datum/unit_test/bt_fix_swim_query_grants_no_experience/Run()
	var/turf/water_turf = run_loc_floor_top_right
	water_turf.ChangeTurf(/turf/open/water/cleanshallow/deep)
	var/turf/open/water/water = run_loc_floor_top_right
	var/mob/living/carbon/human/swimmer = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	swimmer.mind_initialize()
	var/before = GLOB.bt_test_sleep_xp_calls
	water.is_swim_exhausting(swimmer, NORTH)
	water.get_stamina_drain(swimmer, NORTH)
	TEST_ASSERT_EQUAL(GLOB.bt_test_sleep_xp_calls, before, "a swim stamina query granted swimming experience")
	water.get_stamina_drain(swimmer, NORTH, TRUE)
	TEST_ASSERT(GLOB.bt_test_sleep_xp_calls > before, "real swimming no longer grants experience")
	water.ChangeTurf(/turf/open/floor/rogue)

/datum/unit_test/bt_fix_glowshroom_query_keeps_throw

/datum/unit_test/bt_fix_glowshroom_query_keeps_throw/Run()
	var/obj/structure/glowshroom/shroom = allocate(/obj/structure/glowshroom, run_loc_floor_top_right)
	var/mob/living/carbon/human/thrown = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	thrown.throw_at(run_loc_floor_top_right, 10, 1)
	TEST_ASSERT_NOTNULL(thrown.throwing, "the mob never started its throw")
	shroom.CanAStarPass(null, NORTH, thrown)
	TEST_ASSERT_NOTNULL(thrown.throwing, "a pathfinding query ended the mob's throw")

/datum/unit_test/bt_fix_stuck_sensor_repaths
	priority = TEST_LONGER

/datum/unit_test/bt_fix_stuck_sensor_repaths/Run()
	var/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test/walker = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test, run_loc_floor_bottom_left)
	var/turf/wall = get_step(run_loc_floor_bottom_left, SOUTH)
	TEST_ASSERT(wall.density, "test needs a wall south of the room corner")
	SSai.active_mobs -= walker
	SSai.sleeping_mobs -= walker
	var/datum/behavior_tree/node/decorator/progress_validator/stuck_sensor/movement/sensor = new
	walker.ai_root.path = list(wall)
	walker.ai_root.move_destination = wall
	var/start = world.time
	while(world.time < start + 7 SECONDS && length(walker.ai_root.path))
		sensor.evaluate(walker, null, walker.ai_root.blackboard)
		if(length(walker.ai_root.path))
			walker.ai_root.path = list(wall)
		sleep(5)
	TEST_ASSERT(!length(walker.ai_root.path), "a mob stuck against a wall never repathed")
	TEST_ASSERT(world.time - start >= 5 SECONDS, "the path was cleared before the stuck sensor's limit, so something else cleared it")
	qdel(sensor)

/datum/unit_test/bt_fix_target_death_drops_old_watch

/datum/unit_test/bt_fix_target_death_drops_old_watch/Run()
	var/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test/hunter = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/old_target = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/mob/living/carbon/human/new_target = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/datum/behavior_tree/node/decorator/observer/target_death/bt_test/watch = new
	watch.evaluate(hunter, old_target, hunter.ai_root.blackboard)
	watch.evaluate(hunter, null, hunter.ai_root.blackboard)
	old_target.death()
	hunter.ai_root.target = new_target
	TEST_ASSERT_EQUAL(watch.evaluate(hunter, new_target, hunter.ai_root.blackboard), NODE_SUCCESS, "an old target's death aborted the new target")
	TEST_ASSERT_EQUAL(hunter.ai_root.target, new_target, "an old target's death cleared the new target")
	qdel(watch)

/datum/unit_test/bt_fix_use_ability_key

/datum/unit_test/bt_fix_use_ability_key/Run()
	var/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test/user = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, get_step(run_loc_floor_bottom_left, EAST))
	var/datum/action/cooldown/spell/telegraphed_strike/mob_ability/elemental_slam/stomp/stomp = new(user)
	stomp.Grant(user)
	user.ai_root.blackboard[AIBLK_TARGETED_ACTION] = stomp
	var/bt_action/use_ability/action = new
	TEST_ASSERT_EQUAL(action.evaluate(user, target, user.ai_root.blackboard), NODE_SUCCESS, "use_ability ignored an ability stored under its key")
	qdel(action)

/datum/unit_test/bt_fix_mirespider_follows_human

/datum/unit_test/bt_fix_mirespider_follows_human/Run()
	var/mob/living/simple_animal/hostile/retaliate/rogue/mirespider/spider = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/mirespider, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/summoner = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	TEST_ASSERT(spider.ai_root?.planner, "mirespider spawned without a planner")
	spider.ai_bb_set(BB_FOLLOW_TARGET, summoner)
	var/datum/behavior_tree/node/subtree/being_a_minion/mirespider/minion = GET_BT_SUBTREE(/datum/behavior_tree/node/subtree/being_a_minion/mirespider)
	try
		minion.SelectBehaviors(spider.ai_root, 1)
	catch(var/exception/planning_error)
		TEST_FAIL("a mirespider following a human runtimed while planning: [planning_error.name]")

GLOBAL_LIST_EMPTY(bt_fix_dropped_keys)

/datum/ai_behavior/bt_fix_dropped

/datum/ai_behavior/bt_fix_dropped/finish_action(datum/ai_controller/controller, succeeded, key)
	GLOB.bt_fix_dropped_keys += "controller:[key]"
	return ..()

/bt_behavior/bt_fix_dropped

/bt_behavior/bt_fix_dropped/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, key)
	GLOB.bt_fix_dropped_keys += "tree:[key]"
	return ..()

/datum/unit_test/bt_fix_dropped_behavior_keeps_arguments

/datum/unit_test/bt_fix_dropped_behavior_keeps_arguments/Run()
	GLOB.bt_fix_dropped_keys = list()
	var/mob/living/carbon/human/controller_mob = bt_parity_spawn_controller(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/tree_mob = new /mob/living/carbon/human/species/goblin/npc(run_loc_floor_top_right)
	var/datum/ai_controller/controller = controller_mob.ai_controller
	var/datum/behavior_tree/node/parallel/root/root = tree_mob.ai_root
	TEST_ASSERT(controller && root?.planner, "the goblin twins did not get a controller and a planner")
	controller.queue_behavior(/datum/ai_behavior/bt_fix_dropped, "dropped_key")
	controller.failed_planning_cooldown = 0
	controller.SelectBehaviors(0.5)
	root.queue_behavior(/bt_behavior/bt_fix_dropped, "dropped_key")
	root.failed_planning_cooldown = 0
	root.SelectBehaviors(0.5)
	TEST_ASSERT("controller:dropped_key" in GLOB.bt_fix_dropped_keys, "a behaviour dropped by the controller's plan finished without its stored arguments: [jointext(GLOB.bt_fix_dropped_keys, ", ")]")
	TEST_ASSERT("tree:dropped_key" in GLOB.bt_fix_dropped_keys, "a behaviour dropped by the planner's plan finished without its stored arguments: [jointext(GLOB.bt_fix_dropped_keys, ", ")]")
	qdel(controller_mob)
	qdel(tree_mob)

/datum/unit_test/bt_fix_wield_offhand_twohander

/datum/unit_test/bt_fix_wield_offhand_twohander/Run()
	var/mob/living/carbon/human/controller_mob = bt_parity_spawn_controller(/mob/living/carbon/human/species/goblin/npc, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/tree_mob = new /mob/living/carbon/human/species/goblin/npc(run_loc_floor_top_right)
	TEST_ASSERT(controller_mob.ai_controller && tree_mob.ai_root?.planner, "the goblin twins did not get a controller and a planner")
	var/list/staves = list()
	for(var/mob/living/carbon/human/pawn as anything in list(controller_mob, tree_mob))
		for(var/obj/item/held as anything in pawn.held_items)
			if(held)
				qdel(held)
		var/obj/item/rogueweapon/woodstaff/quarterstaff/staff = new(pawn.loc)
		staves += staff
		TEST_ASSERT(pawn.put_in_inactive_hand(staff), "[pawn] could not hold the staff in its off hand")
		TEST_ASSERT(!pawn.get_active_held_item(), "[pawn] still holds something in its active hand")
	var/datum/ai_behavior/wield_weapon/controller_wield = GET_AI_BEHAVIOR(/datum/ai_behavior/wield_weapon)
	controller_wield.perform(0.5, controller_mob.ai_controller)
	var/bt_behavior/wield_weapon/tree_wield = GET_BT_BEHAVIOR(/bt_behavior/wield_weapon)
	tree_wield.perform(0.5, tree_mob.ai_root)
	var/obj/item/controller_staff = staves[1]
	var/obj/item/tree_staff = staves[2]
	TEST_ASSERT(controller_staff.wielded, "the controller's wield behaviour left an off-hand two-hander unwielded")
	TEST_ASSERT(tree_staff.wielded, "the planner's wield behaviour left an off-hand two-hander unwielded")
	qdel(controller_mob)
	qdel(tree_mob)
