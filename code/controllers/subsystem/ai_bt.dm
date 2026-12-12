GLOBAL_LIST_EMPTY(ai_init_queue)
GLOBAL_LIST_EMPTY(npc_list)

PROCESSING_SUBSYSTEM_DEF(ai)
	name = "AI (behavior trees)"
	priority = SS_PRIORITY_AI
	flags = SS_KEEP_TIMING
	runlevels = RUNLEVEL_GAME
	wait = 1

	var/list/active_mobs = list()
	var/list/sleeping_mobs = list()
	var/list/unregister_queue = list()
	var/list/sleep_queue = list()

	var/alist/claimed_turfs
	var/path_searches = 0

/datum/controller/subsystem/processing/ai/Initialize()
	. = ..()
	claimed_turfs = alist()

	for(var/mob/living/M as anything in GLOB.ai_init_queue)
		if(!QDELETED(M))
			Register(M)
	GLOB.ai_init_queue.Cut()

/datum/controller/subsystem/processing/ai/proc/Register(mob/living/M)
	if(!initialized)
		GLOB.ai_init_queue |= M
		return

	if(M?.ai_root?.converted_from)
		M.ai_root.start_brain()
		return

	if(M && M.ai_root && !sleeping_mobs[M]) // Only register if it's not already sleeping.
		if(!M.ai_root.blackboard)
			M.ai_root.blackboard = new
		active_mobs[M] = TRUE
		SSspatial_grid.remove_ai_sleeper(M)
		M.ai_root.next_think_tick = M.ai_root.converted_from ? max(SSai_controllers.next_fire, world.time) : world.time + M.ai_root.next_think_delay
		M.ai_root.next_move_tick = world.time + M.ai_root.next_move_delay
		GLOB.npc_list |= M

/datum/controller/subsystem/processing/ai/proc/status_changed(mob/living/M, new_status)
	switch(new_status)
		if(AI_STATUS_ON)
			sleeping_mobs -= M
			SSspatial_grid.remove_ai_sleeper(M)
			if(!active_mobs[M])
				active_mobs[M] = TRUE
				GLOB.npc_list |= M
				M.ai_root.next_think_tick = max(SSai_controllers.next_fire, world.time)
				M.ai_root.next_move_tick = world.time
		if(AI_STATUS_IDLE)
			active_mobs -= M
			sleeping_mobs[M] = TRUE
		if(AI_STATUS_OFF)
			M.ai_root.cancel_actions()
			active_mobs -= M
			sleeping_mobs -= M
			SSspatial_grid.remove_ai_sleeper(M)

/datum/controller/subsystem/processing/ai/proc/Unregister(mob/living/M)
	if(!M)
		return
	GLOB.ai_init_queue -= M
	if(M.ai_root?.converted_from)
		M.ai_root.stop_brain()

	active_mobs -= M
	sleeping_mobs -= M
	SSspatial_grid.remove_ai_sleeper(M)
	GLOB.npc_list -= M
	if(!M.ai_root)
		return
	if(M.ai_root.move_destination)
		M.clear_ai_path()
	QDEL_NULL(M.ai_root)

/datum/controller/subsystem/processing/ai/proc/WakeUp(mob/living/M, forced = FALSE)
	if(!M || !M.ai_root || M.ai_root.converted_from)
		return
	if(forced)
		M.ai_root.ai_flags &= ~AI_FLAG_FORCESLEEP
	if(M.ai_root.ai_flags & AI_FLAG_FORCESLEEP)
		return
	if(!sleeping_mobs[M])
		return
	sleeping_mobs -= M
	SSspatial_grid.remove_ai_sleeper(M)

	active_mobs[M] = TRUE
	if(M.ai_root.blackboard)
		M.ai_root.blackboard -= AIBLK_HIBERNATION_TIMER
	M.ai_root.next_think_tick = SSai_controllers.next_fire > world.time ? SSai_controllers.next_fire : world.time
	M.ai_root.next_sleep_tick = world.time + M.ai_root.next_sleep_delay

/datum/controller/subsystem/processing/ai/proc/GoToSleep(mob/living/M, forced = FALSE)
	if(!active_mobs[M])
		return
	if(forced)
		M.ai_root.ai_flags |= AI_FLAG_FORCESLEEP
	if(M.ai_root.converted_from || M.ai_root.next_sleep_tick < world.time)
		sleeping_mobs[M] = TRUE
		active_mobs -= M
		SSspatial_grid.add_ai_sleeper(M)

/datum/controller/subsystem/processing/ai/fire(resumed)
	var/current_time = world.time

	for(var/mob/living/M as anything in active_mobs)
		if(QDELETED(M) || M.stat == DEAD || M.client)
			unregister_queue |= M
			continue

		var/turf/T = get_turf(M)
		if(!T)
			unregister_queue |= M
			continue

		// Check if enough time has passed for the mob to think/move again.
		if(current_time >= M.ai_root.next_think_tick || M.ai_root.running_node || (length(M.ai_root.path) && current_time >= M.ai_root.next_move_tick))
			if(M.ai_root.converted_from)
				var/datum/behavior_tree/node/action/running = M.ai_root.running_node
				if((!running || (istype(running) && running.my_action.idle)) && M.ai_root.should_idle())
					M.ai_root.set_ai_status(AI_STATUS_IDLE)
					continue
			else if(!(M.ai_root.ai_flags & (AI_FLAG_PERSISTENT|AI_FLAG_ASSUMEDIRECTCONTROL|AI_FLAG_FORCESLEEP)))
				if(!SSspatial_grid.client_mob_in_square(T, AI_HIBERNATION_RANGE))
					if(M.ai_root.blackboard)
						if(!M.ai_root.blackboard[AIBLK_HIBERNATION_TIMER])
							M.ai_root.blackboard[AIBLK_HIBERNATION_TIMER] = current_time + AI_HIBERNATION_DELAY

						if(current_time >= M.ai_root.blackboard[AIBLK_HIBERNATION_TIMER])
							sleep_queue |= M
							continue
				else if(M.ai_root.blackboard?[AIBLK_HIBERNATION_TIMER])
					M.ai_root.blackboard -= AIBLK_HIBERNATION_TIMER

			if(M.ai_root.run_started && current_time - M.ai_root.run_started < 5 SECONDS)
				continue
			if(M.ai_root.sync_dispatch)
				M.RunAI()
			else
				INVOKE_ASYNC(M, TYPE_PROC_REF(/mob/living, RunAI))

	run_deferred_passes()

	for(var/mob/living/M as anything in unregister_queue)
		Unregister(M)

	for(var/mob/living/M as anything in sleep_queue)
		GoToSleep(M)

	unregister_queue.len = 0
	sleep_queue.len = 0

/datum/controller/subsystem/processing/ai/proc/run_deferred_passes()
	return

/datum/controller/subsystem/processing/ai/proc/wake_sleepers_near(mob/living/mover)
	var/list/sleepers = SSspatial_grid.ai_sleepers_in_square(get_turf(mover), AI_HIBERNATION_RANGE)
	if(!sleepers)
		return
	var/mover_is_ai = (mover.ai_root || mover.ai_controller) ? TRUE : FALSE
	for(var/mob/living/sleeper as anything in sleepers)
		if(sleeper == mover || !sleeper.ai_root)
			continue
		if(sleeper.ai_root.converted_from)
			continue
		if(mover_is_ai && mover.faction_check_mob(sleeper))
			continue
		if(los_blocked(mover, sleeper))
			continue
		WakeUp(sleeper)
// PATHFINDING CLAIM SYSTEM
// Each AI mob claims the tile its path ends on; AI pathing stops short of tiles other mobs have claimed so attackers spread around a target.
/datum/controller/subsystem/processing/ai/proc/claim_turf(turf/T, mob/living/claimer)
	if(!T || !claimer)
		return
	if(claimer.ai_claimed_turf == T)
		return
	release_claim(claimer)
	var/datum/weakref/previous_ref = claimed_turfs[T]
	var/mob/living/previous = previous_ref?.resolve()
	if(previous && previous != claimer)
		previous.ai_claimed_turf = null
	claimed_turfs[T] = WEAKREF(claimer)
	claimer.ai_claimed_turf = T
	nav_mirror_claim(T, claimer)

/datum/controller/subsystem/processing/ai/proc/release_claim(mob/living/claimer)
	var/turf/T = claimer?.ai_claimed_turf
	if(!T)
		return
	claimer.ai_claimed_turf = null
	var/datum/weakref/owner_ref = claimed_turfs[T]
	var/mob/living/owner = owner_ref?.resolve()
	if(!owner || owner == claimer)
		claimed_turfs -= T
	nav_mirror_release_claim(claimer)

/datum/controller/subsystem/processing/ai/proc/turf_claimed_by(turf/T, mob/living/exclude)
	if(!T)
		return null
	var/datum/weakref/weakclaimer = claimed_turfs[T]
	if(!weakclaimer)
		return null
	var/mob/living/hardclaimer = weakclaimer.resolve()
	if(hardclaimer && hardclaimer != exclude && !QDELETED(hardclaimer))
		return hardclaimer
	return null

/// The tile this mob's current path ends on, as claimed in SSai.claimed_turfs.
/mob/living/var/turf/ai_claimed_turf
/mob/living/var/ai_claim_id
GLOBAL_VAR_INIT(ai_claim_ids, 0)

/// A stable number for this mob's claims in the Rust nav.
/mob/living/proc/ai_claim_number()
	if(!ai_claim_id)
		GLOB.ai_claim_ids++
		ai_claim_id = GLOB.ai_claim_ids
	return ai_claim_id

/// Claims the tile a freshly adopted path ends on.
/mob/living/proc/ai_claim_path_end(list/path)
	if(length(path))
		SSai.claim_turf(path[length(path)], src)

/mob/living/var/datum/spatial_grid_cell/bt_sleep_cell

/// Per-tick cache of this mob's visibility scans (see ai_visibility_scan).
/mob/var/ai_view_cache_time = 0
/mob/var/list/ai_view_cache

/mob/living/Moved(atom/OldLoc, Dir)
	. = ..()
	if(bt_sleep_cell)
		SSspatial_grid.update_ai_sleeper(src)
	if(SSspatial_grid.ai_sleeper_count)
		SSai.wake_sleepers_near(src)
