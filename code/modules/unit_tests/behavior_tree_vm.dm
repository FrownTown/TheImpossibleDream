/datum/unit_test/bt_vm_native_parity
	priority = TEST_LONGER

/proc/bt_vm_test_open_lane(datum/unit_test/test, origin_x, origin_y, list/opened)
	for(var/offset_x in 0 to 9)
		for(var/offset_y in 0 to 4)
			var/turf/lane_turf = bt_test_turf(test, origin_x + offset_x, origin_y + offset_y)
			lane_turf.ChangeTurf(/turf/open/floor/rogue)
			opened += lane_turf

/datum/unit_test/bt_vm_native_parity/Run()
	if(!SSnav.live)
		TEST_NOTICE(src, "skipped: ImpossibleRust not loaded")
		return
	if(!bt_vm_ready())
		TEST_NOTICE(src, "skipped: ImpossibleRust has no behavior-tree VM exports")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/was_native = GLOB.bt_vm_native
	GLOB.bt_vm_native = TRUE
	var/list/turf/opened = list()
	bt_vm_test_open_lane(src, 20, 20, opened)
	bt_vm_test_open_lane(src, 20, 40, opened)
	nav_test_flush()

	var/list/volves = list(
		"dm" = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test, bt_test_turf(src, 21, 22)),
		"native" = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test, bt_test_turf(src, 21, 42)),
	)
	var/list/victims = list(
		"dm" = allocate(/mob/living/carbon/human, bt_test_turf(src, 27, 22)),
		"native" = allocate(/mob/living/carbon/human, bt_test_turf(src, 27, 42)),
	)
	var/mob/living/simple_animal/hostile/retaliate/rogue/bt_verdant_test/dm_volf = volves["dm"]
	dm_volf.ai_root.bt_vm_disabled = TRUE
	var/list/start_turfs = list()
	var/list/start_brute = list()
	var/list/acquired = list()
	var/list/moved = list()
	var/list/first_hit = list()
	for(var/key in volves)
		var/mob/living/simple_animal/volf = volves[key]
		var/mob/living/carbon/human/victim = victims[key]
		volf.ai_root.ai_flags |= AI_FLAG_PERSISTENT
		SSai.WakeUp(volf, forced = TRUE)
		start_turfs[key] = get_turf(volf)
		start_brute[key] = victim.getBruteLoss()
		acquired[key] = FALSE
		moved[key] = FALSE
		first_hit[key] = 0

	var/start_steps = SSai.bt_vm_steps
	var/start_time = world.time
	var/deadline = start_time + 20 SECONDS
	while(world.time < deadline)
		var/finished = TRUE
		for(var/key in volves)
			var/mob/living/simple_animal/volf = volves[key]
			var/mob/living/carbon/human/victim = victims[key]
			if(volf.ai_root?.target == victim)
				acquired[key] = TRUE
			if(get_turf(volf) != start_turfs[key])
				moved[key] = TRUE
			if(!first_hit[key] && victim.getBruteLoss() > start_brute[key])
				first_hit[key] = world.time - start_time
			if(!acquired[key] || !moved[key] || !first_hit[key])
				finished = FALSE
		if(finished)
			break
		sleep(2)

	var/mob/living/simple_animal/native_volf = volves["native"]
	var/native_id = native_volf.ai_root?.bt_vm_id
	var/dm_id = dm_volf.ai_root?.bt_vm_id
	GLOB.bt_vm_native = was_native
	nav_test_close_arena(opened)
	TEST_NOTICE(src, "bt vm parity: dm first hit [first_hit["dm"]]ds, native first hit [first_hit["native"]]ds, [SSai.bt_vm_steps - start_steps] VM steps")
	TEST_ASSERT(native_id, "native volf never registered with the behavior-tree VM")
	TEST_ASSERT(!dm_id, "dm volf was registered with the behavior-tree VM")
	TEST_ASSERT(SSai.bt_vm_steps > start_steps, "the behavior-tree VM never stepped a pass")
	TEST_ASSERT(acquired["dm"] && moved["dm"] && first_hit["dm"], "dm control volf failed (target [acquired["dm"]], moved [moved["dm"]], hit [first_hit["dm"]])")
	TEST_ASSERT_EQUAL(acquired["native"], acquired["dm"], "native volf target acquisition differs from dm")
	TEST_ASSERT_EQUAL(moved["native"], moved["dm"], "native volf movement differs from dm")
	TEST_ASSERT(!!first_hit["native"] == !!first_hit["dm"], "native volf attacks differ from dm (native hit at [first_hit["native"]], dm hit at [first_hit["dm"]])")

#ifdef BT_PARITY_VM
/datum/controller/subsystem/processing/ai/Initialize()
	. = ..()
	GLOB.bt_vm_native = TRUE
#endif

/datum/unit_test/bt_vm_runs_native_volf
	priority = TEST_LONGER

/datum/unit_test/bt_vm_runs_native_volf/Run()
	if(!SSnav.live || !bt_vm_ready())
		TEST_NOTICE(src, "skipped: ImpossibleRust behavior-tree VM unavailable")
		return
	if(!nav_test_wait_mirror(src))
		TEST_FAIL("nav mirror never finished loading")
		return
	var/was_native = GLOB.bt_vm_native
	GLOB.bt_vm_native = TRUE
	var/list/turf/opened = list()
	bt_vm_test_open_lane(src, 20, 20, opened)
	nav_test_flush()
	var/mob/living/simple_animal/hostile/retaliate/rogue/wolf/volf = allocate(/mob/living/simple_animal/hostile/retaliate/rogue/wolf, bt_test_turf(src, 21, 22))
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human, bt_test_turf(src, 27, 22))
	bt_parity_prepare(victim)
	var/start_steps = SSai.bt_vm_steps
	var/start_brute = victim.getBruteLoss()
	var/start = world.time
	var/hurt = FALSE
	while(world.time < start + 15 SECONDS && !hurt)
		hurt = victim.getBruteLoss() > start_brute
		sleep(2)
	var/registered = volf.ai_root?.bt_vm_id
	var/disabled = volf.ai_root?.bt_vm_disabled
	bt_parity_cleanup(victim)
	GLOB.bt_vm_native = was_native
	nav_test_close_arena(opened)
	TEST_ASSERT(registered && !disabled, "the volf tree did not run on the behavior-tree VM (id [registered], disabled [disabled])")
	TEST_ASSERT(SSai.bt_vm_steps > start_steps, "the behavior-tree VM never stepped the volf")
	TEST_ASSERT(hurt, "the VM-driven volf never hurt its victim")
