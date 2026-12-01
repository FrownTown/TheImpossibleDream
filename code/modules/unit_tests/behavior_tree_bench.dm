#ifdef BT_BENCH
GLOBAL_VAR_INIT(bt_bench_fire_us, 0)
GLOBAL_VAR_INIT(bt_bench_fire_ticks, 0)

/datum/controller/subsystem/processing/ai/fire(resumed)
	rustg_time_reset("bt_bench_fire")
	. = ..()
	GLOB.bt_bench_fire_us += rustg_time_microseconds("bt_bench_fire")
	GLOB.bt_bench_fire_ticks++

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
		victim.status_flags |= GODMODE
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
#endif
