#define BT_HUMAN_ARENA_SIZE 9

/proc/bt_parity_human_watcher(datum/unit_test/test, datum/bt_scenario/scenario, list/corner)
	return bt_parity_arena_human(scenario.turf_at(test, corner, 0, BT_HUMAN_ARENA_SIZE - 1), godmode = TRUE)

/proc/bt_parity_spawn_side(mob_type, turf/where, side)
	if(side == "controller")
		return bt_parity_spawn_controller(mob_type, where)
	return new mob_type(where)

/datum/bt_scenario/human
	one_per_tree = FALSE
	kinds = list("human")

/datum/bt_scenario/human/unarmed
	name = "human picks up a weapon"
	floors = list("armed" = 4, "steps" = 2)

/datum/bt_scenario/human/unarmed/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	arena["watcher"] = bt_parity_human_watcher(test, src, corner)
	for(var/obj/item/held in pawn.held_items)
		qdel(held)
	arena["weapon"] = new /obj/item/rogueweapon/sword(turf_at(test, corner, BT_HUMAN_ARENA_SIZE - 3, 1))

/datum/bt_scenario/human/unarmed/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	if(isnull(metrics["armed"]) && ai_npc_has_weapon(pawn))
		metrics["armed"] = elapsed
	count_steps(pawn, arena, metrics)

/datum/bt_scenario/human/unarmed/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	fill_unreached(metrics, list("armed"))
	return ..()

/datum/bt_scenario/human/cuffed
	name = "human breaks restraints"
	floors = list("freed" = 5)
	run_time = 40 SECONDS

/datum/bt_scenario/human/cuffed/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	arena["watcher"] = bt_parity_human_watcher(test, src, corner)
	var/obj/item/rope/chain/cuffs = new(pawn)
	pawn.handcuffed = cuffs
	pawn.update_handcuffed()

/datum/bt_scenario/human/cuffed/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	if(isnull(metrics["freed"]) && !pawn.handcuffed)
		metrics["freed"] = elapsed

/datum/bt_scenario/human/cuffed/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	metrics["freed"] = isnull(metrics["freed"]) ? run_time : metrics["freed"]
	return ..()

/datum/bt_scenario/human/knocked
	name = "human stands back up"
	floors = list("stood" = 3)

/datum/bt_scenario/human/knocked/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	arena["watcher"] = bt_parity_human_watcher(test, src, corner)
	pawn.set_resting(TRUE, TRUE)

/datum/bt_scenario/human/knocked/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	if(isnull(metrics["stood"]) && !pawn.resting)
		metrics["stood"] = elapsed

/datum/bt_scenario/human/knocked/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	fill_unreached(metrics, list("stood"))
	return ..()

/datum/bt_scenario/human/throwable
	name = "human throws a knife"
	floors = list("throws" = 1, "first_throw" = 4, "hits" = 1, "damage" = 15)

/datum/bt_scenario/human/throwable/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, BT_HUMAN_ARENA_SIZE - 2, BT_HUMAN_ARENA_SIZE - 2))
	var/obj/item/knife = new /obj/item/rogueweapon/huntingknife/throwingknife(get_turf(pawn))
	if(!pawn.equip_to_appropriate_slot(knife))
		pawn.put_in_inactive_hand(knife)
	hook_counters(pawn, arena)
	var/datum/bt_arena_counter/throws = new
	throws.RegisterSignal(pawn, COMSIG_MOB_THROW, TYPE_PROC_REF(/datum/bt_arena_counter, on_event))
	arena["throws"] = throws

/datum/bt_scenario/human/throwable/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	read_counters(arena, metrics, elapsed)
	var/datum/bt_arena_counter/throws = arena["throws"]
	metrics["throws"] = throws.count
	if(isnull(metrics["first_throw"]) && throws.count)
		metrics["first_throw"] = elapsed
	metrics["damage"] += bt_parity_hurt(arena["victim"])

/datum/bt_scenario/human/throwable/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	fill_unreached(metrics, list("first_throw"))
	return ..()

/datum/bt_scenario/human/pulled
	name = "human is pulled"
	floors = list("steps" = 2, "hits" = 1, "broke_free" = 4)

/datum/bt_scenario/human/pulled/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	var/mob/living/carbon/human/puller = bt_parity_arena_human(get_step(pawn, EAST), godmode = TRUE)
	arena["victim"] = puller
	hook_counters(pawn, arena)
	puller.start_pulling(pawn)

/datum/bt_scenario/human/pulled/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	read_counters(arena, metrics, elapsed)
	count_steps(pawn, arena, metrics)
	if(isnull(metrics["broke_free"]) && !pawn.pulledby)
		metrics["broke_free"] = elapsed

/datum/bt_scenario/human/pulled/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	fill_unreached(metrics, list("broke_free"))
	return ..()

/datum/bt_scenario/human/call_for_help
	name = "human calls for help"
	floors = list("ally_target" = 3, "first_target" = 3)

/datum/bt_scenario/human/call_for_help/setup(datum/unit_test/test, mob/living/carbon/human/pawn, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, 3, 1))
	arena["ally"] = bt_parity_spawn_side(arena["mob_type"], turf_at(test, corner, 1, BT_HUMAN_ARENA_SIZE - 2), arena["side"])

/datum/bt_scenario/human/call_for_help/sample(mob/living/carbon/human/pawn, list/arena, list/metrics, elapsed)
	if(isnull(metrics["first_target"]) && pawn.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET))
		metrics["first_target"] = elapsed
	var/mob/living/ally = arena["ally"]
	if(isnull(metrics["ally_target"]) && !QDELETED(ally) && ally.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET))
		metrics["ally_target"] = elapsed
	bt_parity_hurt(arena["victim"])

/datum/bt_scenario/human/call_for_help/finish(mob/living/carbon/human/pawn, list/arena, list/metrics)
	fill_unreached(metrics, list("ally_target", "first_target"))
	return ..()

/datum/unit_test/bt_parity_all_controllers/humans
	kind = "human"

/datum/unit_test/bt_parity_human_starting_state

/datum/unit_test/bt_parity_human_starting_state/Run()
	var/list/differences = list()
	var/list/types = bt_parity_converted_types("human")
	if(!length(types))
		TEST_FAIL("no human types run on planner trees")
		return
	var/list/spawned = list()
	for(var/mob_type in types)
		var/mob/living/carbon/human/controller_mob = bt_parity_spawn_controller(mob_type, run_loc_floor_bottom_left)
		var/mob/living/carbon/human/tree_mob = new mob_type(run_loc_floor_top_right)
		spawned += controller_mob
		spawned += tree_mob
		if(!controller_mob.ai_controller || !tree_mob.ai_root?.planner)
			differences += "[mob_type]: spawned without the expected AI (controller [controller_mob.ai_controller], tree [tree_mob.ai_root?.planner])"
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
			for(var/component_type in list(/datum/component/ai_inventory_manager, /datum/component/combat_vocalizer))
				if(!controller_mob.GetComponent(component_type) != !tree_mob.GetComponent(component_type))
					differences += "[mob_type]: [component_type] on the controller [!!controller_mob.GetComponent(component_type)], on the tree [!!tree_mob.GetComponent(component_type)]"
			if(controller_mob.ai_controller.can_move() != tree_mob.ai_root.can_move())
				differences += "[mob_type]: can_move differs"
	sleep(3 SECONDS)
	for(var/mob/living/spawned_mob as anything in spawned)
		qdel(spawned_mob)
	TEST_ASSERT(!length(differences), "[length(differences)] starting differences:\n[jointext(differences, "\n")]")

/datum/unit_test/bt_no_human_controllers_left

/datum/unit_test/bt_no_human_controllers_left/Run()
	for(var/mob_type in subtypesof(/mob/living/carbon))
		var/mob/living/carbon/candidate = mob_type
		if(initial(candidate.ai_controller))
			TEST_FAIL("[mob_type] still uses [initial(candidate.ai_controller)]")

/datum/unit_test/bt_human_brain_lifecycle

/datum/unit_test/bt_human_brain_lifecycle/Run()
	var/mob/living/carbon/human/species/human/northern/bum/bum = allocate(/mob/living/carbon/human/species/human/northern/bum, run_loc_floor_bottom_left)
	TEST_ASSERT(istype(bum.ai_root?.planner, /datum/behavior_tree/node/planner/human_npc), "bum spawned without a human_npc planner")
	TEST_ASSERT_NOTNULL(bum.GetComponent(/datum/component/ai_inventory_manager), "bum has no inventory manager")
	bum.upgrade_ai_controller(/datum/ai_controller/human_npc/archer)
	TEST_ASSERT(istype(bum.ai_root?.planner, /datum/behavior_tree/node/planner/human_npc/archer), "upgrade did not switch to the archer planner")
	TEST_ASSERT_NOTNULL(bum.GetComponent(/datum/component/ai_inventory_manager), "inventory manager lost on upgrade")
	TEST_ASSERT_NOTNULL(bum.GetComponent(/datum/component/combat_vocalizer), "combat vocalizer lost on upgrade")
	bum.upgrade_ai_controller(/datum/ai_controller/human_npc)
	TEST_ASSERT(istype(bum.ai_root?.planner, /datum/behavior_tree/node/planner/human_npc/archer), "downgrading to a parent controller replaced the brain, the controller keeps it")
	var/mob/living/carbon/human/puller = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	puller.forceMove(get_step(bum, EAST))
	TEST_ASSERT(bum.ai_root.can_move(), "unpulled bum cannot move")
	puller.start_pulling(bum)
	TEST_ASSERT(!bum.ai_root.can_move(), "pulled bum can still move")
	puller.stop_pulling()
	bum.ai_remove_brain()
	TEST_ASSERT(isnull(bum.ai_root), "brain not removed")
	TEST_ASSERT(isnull(bum.GetComponent(/datum/component/ai_inventory_manager)), "inventory manager left behind after the brain was removed")

	var/mob/living/carbon/human/corpse = allocate(/mob/living/carbon/human, run_loc_floor_bottom_left)
	corpse.make_deadite()
	TEST_ASSERT(istype(corpse.ai_root?.planner, /datum/behavior_tree/node/planner/human_npc), "deadite raised without a human_npc planner")

/datum/unit_test/bt_technique_cd_reaches_both_brains

/datum/unit_test/bt_technique_cd_reaches_both_brains/Run()
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human, run_loc_floor_top_right)
	var/mob/living/carbon/human/user = allocate(/mob/living/carbon/human/species/human/northern/bum, run_loc_floor_bottom_left)
	var/mob/living/carbon/human/tree_ally = allocate(/mob/living/carbon/human/species/human/northern/bum, get_step(run_loc_floor_bottom_left, NORTH))
	var/mob/living/carbon/human/controller_ally = bt_parity_spawn_controller(/mob/living/carbon/human/species/human/northern/bum, get_step(run_loc_floor_bottom_left, EAST))
	TEST_ASSERT(tree_ally.ai_root?.planner && controller_ally.ai_controller, "allies spawned without the expected brains")
	for(var/mob/living/ally in list(tree_ally, controller_ally))
		ally.ai_bb_set(BB_BASIC_MOB_CURRENT_TARGET, target)
	var/cd_end = world.time + 100
	propagate_technique_cd(user, target, BB_HUMAN_NPC_JUMP_COOLDOWN, cd_end)
	TEST_ASSERT_EQUAL(tree_ally.ai_bb_get(BB_HUMAN_NPC_JUMP_COOLDOWN), cd_end, "tree-driven ally did not inherit the technique cooldown")
	TEST_ASSERT_EQUAL(controller_ally.ai_bb_get(BB_HUMAN_NPC_JUMP_COOLDOWN), cd_end, "controller-driven ally did not inherit the technique cooldown")
	qdel(controller_ally)

#undef BT_HUMAN_ARENA_SIZE

/datum/bt_scenario/lost_sight
	name = "chase after losing sight"
	kinds = list("human")
	run_time = 25 SECONDS
	floors = list("first_target" = 3, "lost_target" = 5, "reached_last_seen" = 10, "steps" = 3, "search_steps" = 2)
	// Native humans keep the controller's hold, then pursue and search like the planner (user decision 2026-12-06).
	native_human_changes = list("reached_last_seen", "steps", "search_steps")

/datum/bt_scenario/lost_sight/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, 5, 5))
	hook_counters(beast, arena)

/datum/bt_scenario/lost_sight/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/mob/living/victim = arena["victim"]
	var/atom/target = beast.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)
	if(isnull(metrics["first_target"]) && target)
		metrics["first_target"] = elapsed
	count_steps(beast, arena, metrics)
	if(!arena["vanished_at"])
		bt_parity_hurt(victim)
		if(elapsed >= 4 SECONDS && !QDELETED(victim))
			arena["last_seen"] = get_turf(victim)
			arena["vanished_at"] = elapsed
			victim.forceMove(locate(2, 2, victim.z))
		return
	var/since = elapsed - arena["vanished_at"]
	if(isnull(metrics["lost_target"]) && !target)
		metrics["lost_target"] = since
	if(isnull(metrics["reached_last_seen"]) && get_turf(beast) == arena["last_seen"])
		metrics["reached_last_seen"] = since
		arena["steps_at_arrival"] = metrics["steps"]
	if(!isnull(metrics["reached_last_seen"]))
		metrics["search_steps"] = metrics["steps"] - arena["steps_at_arrival"]

/datum/bt_scenario/lost_sight/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_target", "lost_target", "reached_last_seen"))
	var/mob/living/carbon/human/victim = arena["victim"]
	if(!QDELETED(victim))
		victim.clear_important_client_contents()
		qdel(victim)
	return ..()

/datum/bt_scenario/group_fight
	name = "group fight"
	kinds = list("human")
	floors = list("first_target" = 3, "first_attack" = 4, "attacks" = 1, "damage" = 15, "steps" = 2, "mean_distance" = 0.5, "target_losses" = 1)

/datum/bt_scenario/group_fight/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, 7, 7))
	for(var/offset in list(list(1, 3), list(3, 1)))
		var/turf/ally_turf = turf_at(test, corner, offset[1], offset[2])
		if(arena["side"] == "controller")
#ifdef BT_PARITY_REFERENCE_SUBTREES
			var/mob/living/ally = bt_parity_spawn_controller(arena["mob_type"], ally_turf)
			ally.ai_controller?.replace_planning_subtrees(BT_PARITY_REFERENCE_SUBTREES)
#else
			bt_parity_spawn_controller(arena["mob_type"], ally_turf)
#endif
		else
			var/ally_type = arena["mob_type"]
			new ally_type(ally_turf)
	hook_counters(beast, arena)

/datum/bt_scenario/group_fight/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/mob/living/victim = arena["victim"]
	if(isnull(metrics["first_target"]) && beast.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET))
		metrics["first_target"] = elapsed
	count_target_losses(beast, arena, metrics)
	metrics["damage"] += bt_parity_hurt(victim)
	metrics["distance_sum"] += get_dist(beast, victim)
	metrics["samples"] += 1
	count_steps(beast, arena, metrics)
	read_counters(arena, metrics, elapsed)

/datum/bt_scenario/group_fight/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_target", "first_attack"))
	metrics["mean_distance"] = metrics["samples"] ? metrics["distance_sum"] / metrics["samples"] : 0
	return ..()

/datum/bt_scenario/two_victims
	name = "two victims"
	kinds = list("human")
	floors = list("first_target" = 3, "first_attack" = 4, "attacks" = 1, "target_switches" = 1, "steps" = 2)

/datum/bt_scenario/two_victims/setup(datum/unit_test/test, mob/living/simple_animal/beast, list/corner, list/arena)
	arena["victim"] = bt_parity_arena_human(turf_at(test, corner, 5, 5))
	arena["second_victim"] = bt_parity_arena_human(turf_at(test, corner, 7, 2))
	hook_counters(beast, arena)

/datum/bt_scenario/two_victims/sample(mob/living/simple_animal/beast, list/arena, list/metrics, elapsed)
	var/atom/target = beast.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)
	if(isnull(metrics["first_target"]) && target)
		metrics["first_target"] = elapsed
	if(target && arena["last_target"] && target != arena["last_target"])
		metrics["target_switches"] += 1
	if(target)
		arena["last_target"] = target
	bt_parity_hurt(arena["victim"])
	bt_parity_hurt(arena["second_victim"])
	count_steps(beast, arena, metrics)
	read_counters(arena, metrics, elapsed)

/datum/bt_scenario/two_victims/finish(mob/living/simple_animal/beast, list/arena, list/metrics)
	fill_unreached(metrics, list("first_target", "first_attack"))
	if(isnull(metrics["target_switches"]))
		metrics["target_switches"] = 0
	var/mob/living/carbon/human/second = arena["second_victim"]
	if(!QDELETED(second))
		second.clear_important_client_contents()
	return ..()
