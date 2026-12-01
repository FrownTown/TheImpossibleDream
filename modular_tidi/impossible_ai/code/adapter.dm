/proc/bt_path_to(caller, end, dist, maxnodes, maxnodedepth = 30, mintargetdist, adjacent = TYPE_PROC_REF(/turf, reachableTurftest), id = null, turf/exclude = null, allow_multiz = TRUE)
	var/list/native = nav_native_path(caller, end, maxnodes, maxnodedepth, mintargetdist, id)
	if(islist(native))
		SSnav.paths_served++
		return native
	if(SSnav?.native_paths)
		SSnav.paths_fallback++
	return get_path_to(caller, end, dist, maxnodes, maxnodedepth, mintargetdist, adjacent, id, exclude, allow_multiz)

/proc/nav_native_path(mob/living/caller, end, maxnodes, maxnodedepth, mintargetdist, id)
	if(!SSnav?.native_paths || !SSnav.mirror_loaded || !isliving(caller))
		return null
	var/turf/start = get_turf(caller)
	var/turf/goal = get_turf(end)
	if(!start || !goal || start == goal || start.z != goal.z)
		return null
	var/budget = maxnodes || maxnodedepth
	if(budget && start.Distance_cardinal_3d(goal, caller) > budget)
		return list()
	var/max_cost = 25 * ((budget || 60) + 1) + 100
	var/list/avoid = list()
	for(var/mob/living/blocker as anything in SSspatial_grid.living_mobs_in_square(start, min(budget || 15, 15)))
		if(blocker == caller || blocker.loc == goal || !isturf(blocker.loc))
			continue
		if(!blocker.CanPass(caller, start))
			avoid += list(blocker.x, blocker.y, blocker.z)
	var/list/raw = call_ext(IMPOSSIBLE_RUST, "byond:nav_find_path")(start.x, start.y, start.z, goal.x, goal.y, goal.z, max_cost, caller.nav_path_profile(), avoid)
	if(!islist(raw))
		impossible_ai_check(raw, "nav_find_path")
		return null
	if(!length(raw))
		return null
	var/list/path = list()
	for(var/i = 1, i + 2 <= length(raw), i += 3)
		var/turf/step_turf = locate(raw[i], raw[i + 1], raw[i + 2])
		if(!step_turf)
			return null
		path += step_turf
		if(mintargetdist && length(path) > 1 && step_turf.Distance_cardinal_3d(goal, caller) <= mintargetdist)
			break
	if(budget && length(path) > budget)
		return null
	if(!nav_path_valid(path, caller, id))
		return null
	return path

/proc/nav_path_valid(list/path, mob/living/caller, id)
	for(var/i in 2 to length(path))
		var/turf/from = path[i - 1]
		var/turf/into = path[i]
		var/step_dir = get_dir(from, into)
		if(!(step_dir in GLOB.cardinals))
			return FALSE
		var/obj/structure/stairs/source_stairs = locate() in from
		if(source_stairs && source_stairs.get_transit_destination(step_dir) != into)
			return FALSE
		if(into.density || !into.can_traverse_safely(caller))
			return FALSE
		if(istype(into, /turf/open/water))
			var/turf/open/water/water_turf = into
			if(water_turf.is_swim_exhausting(caller, step_dir))
				return FALSE
		var/reverse = GLOB.reverse_dir[step_dir]
		for(var/obj/thing in into)
			if(!thing.CanAStarPass(id, reverse, caller))
				return FALSE
		for(var/obj/thing in from)
			if(!thing.CanAStarPass(id, step_dir, caller))
				return FALSE
		if(i <= 3)
			for(var/mob/living/blocker in into)
				if(blocker != caller && !blocker.CanPass(caller, from))
					return FALSE
	return TRUE
