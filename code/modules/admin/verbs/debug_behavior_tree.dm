GLOBAL_LIST_EMPTY(aiblk_hash_lookup)

/proc/reverse_lookup_hash(hash_value)
	if(!isnum(hash_value))
		return "[hash_value]"

	if(!length(GLOB.aiblk_hash_lookup))
		GLOB.aiblk_hash_lookup = list(
			"[AIBLK_LAST_TARGET]" = "AIBLK_LAST_TARGET", "[AIBLK_LAST_KNOWN_TARGET_LOC]" = "AIBLK_LAST_KNOWN_TARGET_LOC",
			"[AIBLK_PURSUE_TIME]" = "AIBLK_PURSUE_TIME", "[AIBLK_SEARCH_TIME]" = "AIBLK_SEARCH_TIME",
			"[AIBLK_SEARCH_START_TIME]" = "AIBLK_SEARCH_START_TIME", "[AIBLK_PURSUE_START_TIME]" = "AIBLK_PURSUE_START_TIME",
			"[AIBLK_FLEE_DIST]" = "AIBLK_FLEE_DIST", "[AIBLK_ACTION_TIMEOUT]" = "AIBLK_ACTION_TIMEOUT",
			"[AIBLK_TARGET_LOST_TIMER]" = "AIBLK_TARGET_LOST_TIMER", "[AIBLK_HIBERNATION_TIMER]" = "AIBLK_HIBERNATION_TIMER",
			"[AIBLK_FIND_TARGET_TIMER]" = "AIBLK_FIND_TARGET_TIMER", "[AIBLK_AGGRESSORS]" = "AIBLK_AGGRESSORS",
			"[AIBLK_AGRSR_RST_TMR]" = "AIBLK_AGRSR_RST_TMR", "[AIBLK_EXHAUSTED]" = "AIBLK_EXHAUSTED",
			"[AIBLK_KEEPAWAY_DIST]" = "AIBLK_KEEPAWAY_DIST", "[AIBLK_STAND_UP_TIMER]" = "AIBLK_STAND_UP_TIMER",
			"[AIBLK_UNDER_FIRE]" = "AIBLK_UNDER_FIRE", "[AIBLK_LAST_ATTACKER]" = "AIBLK_LAST_ATTACKER",
			"[AIBLK_IN_COVER]" = "AIBLK_IN_COVER", "[AIBLK_COVER_TIMER]" = "AIBLK_COVER_TIMER",
			"[AIBLK_MOVE_ACTIVE]" = "AIBLK_MOVE_ACTIVE", "[AIBLK_CHASE_TIMEOUT]" = "AIBLK_CHASE_TIMEOUT",
			"[AIBLK_ATTACKED_OBSTACLE]" = "AIBLK_ATTACKED_OBSTACLE", "[AIBLK_AI_COMMANDER]" = "AIBLK_AI_COMMANDER",
			"[AIBLK_BUMBLE_STATE]" = "AIBLK_BUMBLE_STATE", "[AIBLK_BUMBLE_NEXT_TICK]" = "AIBLK_BUMBLE_NEXT_TICK",
			"[AIBLK_COMBAT_STYLE]" = "AIBLK_COMBAT_STYLE", "[AIBLK_GRABBING]" = "AIBLK_GRABBING",
			"[AIBLK_BURST_COUNT]" = "AIBLK_BURST_COUNT", "[AIBLK_HIGH_VALUE_TARGET]" = "AIBLK_HIGH_VALUE_TARGET",
			"[AIBLK_STRAGGLER_TARGET]" = "AIBLK_STRAGGLER_TARGET", "[AIBLK_TIME_WAIT]" = "AIBLK_TIME_WAIT",
			"[AIBLK_AGGRO_LIST]" = "AIBLK_AGGRO_LIST", "[AIBLK_TIMER_DELAY]" = "AIBLK_TIMER_DELAY",
			"[AIBLK_BURROWING]" = "AIBLK_BURROWING", "[AIBLK_IS_ACTIVE]" = "AIBLK_IS_ACTIVE",
			"[AIBLK_CHARGE_RATE]" = "AIBLK_CHARGE_RATE", "[AIBLK_CURRENT_TARGET]" = "AIBLK_CURRENT_TARGET",
			"[AIBLK_SIGHT_RANGE]" = "AIBLK_SIGHT_RANGE", "[AIBLK_AGGRO_TICK]" = "AIBLK_AGGRO_TICK",
			"[AIBLK_HAS_ATTACKED]" = "AIBLK_HAS_ATTACKED", "[AIBLK_IDLE_SOUNDS]" = "AIBLK_IDLE_SOUNDS",
			"[AIBLK_IDLE_SOUND_TIMER]" = "AIBLK_IDLE_SOUND_TIMER", "[AIBLK_THREAT_SOUND]" = "AIBLK_THREAT_SOUND",
			"[AIBLK_THREAT_MESSAGE]" = "AIBLK_THREAT_MESSAGE", "[AIBLK_AGGRO_THRESHOLD]" = "AIBLK_AGGRO_THRESHOLD",
			"[AIBLK_CRITTER_PATH]" = "AIBLK_CRITTER_PATH", "[AIBLK_ATTACK_LIST]" = "AIBLK_ATTACK_LIST",
			"[AIBLK_IDEAL_RANGE]" = "AIBLK_IDEAL_RANGE", "[AIBLK_OBJECT_HIT]" = "AIBLK_OBJECT_HIT",
			"[AIBLK_BLOODTYPE]" = "AIBLK_BLOODTYPE", "[AIBLK_BLOODCOLOR]" = "AIBLK_BLOODCOLOR",
			"[AIBLK_HARVEST_LIST]" = "AIBLK_HARVEST_LIST", "[AIBLK_DAMAGE_OVERLAY]" = "AIBLK_DAMAGE_OVERLAY",
			"[AIBLK_OVERLAY_UPDATED]" = "AIBLK_OVERLAY_UPDATED", "[AIBLK_S_ACTION]" = "AIBLK_S_ACTION",
			"[AIBLK_AGGRESSION]" = "AIBLK_AGGRESSION", "[AIBLK_PATH_BLOCKED_COUNT]" = "AIBLK_PATH_BLOCKED_COUNT",
			"[AIBLK_SQUAD_ROLE]" = "AIBLK_SQUAD_ROLE", "[AIBLK_SQUAD_MATES]" = "AIBLK_SQUAD_MATES",
			"[AIBLK_SQUAD_SIZE]" = "AIBLK_SQUAD_SIZE", "[AIBLK_CHECK_TARGET]" = "AIBLK_CHECK_TARGET",
			"[AIBLK_CHOSEN_TARGET]" = "AIBLK_CHOSEN_TARGET", "[AIBLK_COMMAND_MODE]" = "AIBLK_COMMAND_MODE",
			"[AIBLK_DEFENDING_FROM_INTERRUPT]" = "AIBLK_DEFENDING_FROM_INTERRUPT", "[AIBLK_EATING_BODY]" = "AIBLK_EATING_BODY",
			"[AIBLK_FOLLOW_TARGET]" = "AIBLK_FOLLOW_TARGET", "[AIBLK_FOOD_TARGET]" = "AIBLK_FOOD_TARGET",
			"[AIBLK_FRIEND_REF]" = "AIBLK_FRIEND_REF", "[AIBLK_IGNORED_TARGETS]" = "AIBLK_IGNORED_TARGETS",
			"[AIBLK_IS_PINNING]" = "AIBLK_IS_PINNING", "[AIBLK_LAST_TARGET_SWITCH_TIME]" = "AIBLK_LAST_TARGET_SWITCH_TIME",
			"[AIBLK_MINION_FOLLOW_TARGET]" = "AIBLK_MINION_FOLLOW_TARGET", "[AIBLK_MINION_TRAVEL_DEST]" = "AIBLK_MINION_TRAVEL_DEST",
			"[AIBLK_PERFORM_EMOTE_ID]" = "AIBLK_PERFORM_EMOTE_ID", "[AIBLK_POSSIBLE_TARGETS]" = "AIBLK_POSSIBLE_TARGETS",
			"[AIBLK_REINFORCEMENTS_COOLDOWN]" = "AIBLK_REINFORCEMENTS_COOLDOWN", "[AIBLK_REINFORCEMENTS_SAY]" = "AIBLK_REINFORCEMENTS_SAY",
			"[AIBLK_TAMED]" = "AIBLK_TAMED", "[AIBLK_USE_TARGET]" = "AIBLK_USE_TARGET",
			"[AIBLK_VALID_TARGETS]" = "AIBLK_VALID_TARGETS", "[AIBLK_VIOLATION_INTERRUPTED]" = "AIBLK_VIOLATION_INTERRUPTED",
			"[AIBLK_DRAG_START_LOC]" = "AIBLK_DRAG_START_LOC", "[AIBLK_NEXT_HUNGER_CHECK]" = "AIBLK_NEXT_HUNGER_CHECK",
			"[AIBLK_PERFORM_SPEECH_TEXT]" = "AIBLK_PERFORM_SPEECH_TEXT", "[AIBLK_TARGETED_ACTION]" = "AIBLK_TARGETED_ACTION",
			"[AIBLK_DEADITE_MIGRATION_PATH]" = "AIBLK_DEADITE_MIGRATION_PATH", "[AIBLK_SQUAD_DATUM]" = "AIBLK_SQUAD_DATUM",
			"[AIBLK_SQUAD_PRIORITY_TARGET]" = "AIBLK_SQUAD_PRIORITY_TARGET", "[AIBLK_SQUAD_KNOWN_ENEMIES]" = "AIBLK_SQUAD_KNOWN_ENEMIES",
			"[AIBLK_SQUAD_TACTICAL_TARGET]" = "AIBLK_SQUAD_TACTICAL_TARGET", "[AIBLK_SQUAD_PRIORITY_TARGET_IN_COVER]" = "AIBLK_SQUAD_PRIORITY_TARGET_IN_COVER",
			"[AIBLK_SQUAD_HUNT_TARGET]" = "AIBLK_SQUAD_HUNT_TARGET", "[AIBLK_SQUAD_SHOULD_REGROUP]" = "AIBLK_SQUAD_SHOULD_REGROUP",
			"[AIBLK_SQUAD_PATROL_TARGET]" = "AIBLK_SQUAD_PATROL_TARGET", "[AIBLK_SQUAD_HUNT_LOCATION]" = "AIBLK_SQUAD_HUNT_LOCATION",
			"[AIBLK_MONSTER_BAIT]" = "AIBLK_MONSTER_BAIT", "[AIBLK_RESTRAIN_STATE]" = "AIBLK_RESTRAIN_STATE",
			"[AIBLK_CORPSE_TARGET]" = "AIBLK_CORPSE_TARGET", "[AIBLK_COCOON_TARGET]" = "AIBLK_COCOON_TARGET",
			"[AIBLK_COCOON_CHANNEL_START]" = "AIBLK_COCOON_CHANNEL_START", "[AIBLK_FACTION_DIRECTOR]" = "AIBLK_FACTION_DIRECTOR",
			"[AIBLK_FACTION_TASK]" = "AIBLK_FACTION_TASK", "[AIBLK_FACTION_TASK_TIMEOUT]" = "AIBLK_FACTION_TASK_TIMEOUT",
			"[AIBLK_FACTION_TASK_DEST]" = "AIBLK_FACTION_TASK_DEST", "[AIBLK_FLEE_FROM]" = "AIBLK_FLEE_FROM",
			"[AIBLK_FLEE_UNTIL]" = "AIBLK_FLEE_UNTIL", "[AIBLK_NEXT_FLEE_ALLOWED]" = "AIBLK_NEXT_FLEE_ALLOWED",
			"[AIBLK_FAILED_PATH_DEST]" = "AIBLK_FAILED_PATH_DEST", "[AIBLK_FAILED_PATH_TIME]" = "AIBLK_FAILED_PATH_TIME",
			"[AIBLK_PATH_CALL_COUNT]" = "AIBLK_PATH_CALL_COUNT", "[AIBLK_LAST_PATH_CALL_TIME]" = "AIBLK_LAST_PATH_CALL_TIME",
			"[AIBLK_DEADITE_MIGRATION_TARGET]" = "AIBLK_DEADITE_MIGRATION_TARGET"
		)

	var/key_str = "[hash_value]"
	return GLOB.aiblk_hash_lookup[key_str] || key_str

/proc/bt_debug_short_type(path)
	var/text = "[path]"
	var/last_slash = findlasttext(text, "/")
	if(last_slash)
		text = copytext(text, last_slash + 1)
	return text

/proc/bt_debug_status_text(status)
	switch(status)
		if(AI_STATUS_ON)
			return "ON"
		if(AI_STATUS_IDLE)
			return "IDLE"
		if(AI_STATUS_OFF)
			return "OFF"
	return "NONE"

/proc/bt_debug_value_text(value, depth = 0)
	if(isnull(value))
		return "null"
	if(isweakref(value))
		var/datum/weakref/ref = value
		var/datum/resolved = ref.resolve()
		return "weakref([resolved ? bt_debug_value_text(resolved, depth + 1) : "null"])"
	if(islist(value))
		var/list/items = value
		if(depth >= 2)
			return "list([length(items)])"
		var/list/parts = list()
		var/shown = 0
		for(var/entry in items)
			if(++shown > 8)
				parts += "..."
				break
			var/part = bt_debug_value_text(entry, depth + 1)
			if(!isnum(entry) && !isnull(items[entry]))
				part += " = [bt_debug_value_text(items[entry], depth + 1)]"
			parts += part
		return "list([length(items)]): [jointext(parts, ", ")]"
	if(isatom(value))
		var/atom/thing = value
		return "[thing] ([thing.type])"
	if(isdatum(value))
		var/datum/thing = value
		return "[thing.type]"
	return "[value]"

/datum/behavior_tree_view
	var/mob/living/target
	var/datum/behavior_tree/node/parallel/root/root
	var/client/viewer
	var/obj/effect/outline_image
	var/image/outline_holder
	var/list/selected_mobs = list()
	var/selecting_mode = FALSE
	var/turf/drag_start
	var/drag_finished_at = -1

/datum/behavior_tree_view/New(client/C)
	viewer = C
	selected_mobs = list()

/datum/behavior_tree_view/Destroy()
	cleanup()
	viewer = null
	return ..()

/datum/behavior_tree_view/proc/set_target(mob/living/M)
	if(outline_holder && viewer)
		viewer.images -= outline_holder
	if(outline_holder)
		outline_holder.vis_contents.Cut()
		outline_holder = null
	if(outline_image)
		qdel(outline_image)
		outline_image = null
	if(target)
		UnregisterSignal(target, COMSIG_PARENT_QDELETING)

	target = istype(M) && !QDELETED(M) ? M : null
	if(!target)
		root = null
		return

	root = target.ai_root
	RegisterSignal(target, COMSIG_PARENT_QDELETING, PROC_REF(on_target_deleted))
	outline_holder = image(icon = 'icons/mob/roguehud64.dmi', loc = target, icon_state = "blank")
	outline_holder.override = TRUE
	outline_image = new
	outline_image.appearance = target.appearance
	outline_image.vis_flags |= VIS_INHERIT_DIR
	outline_image.filters = filter(type = "outline", size = 2, color = "#00ffff")
	outline_holder.vis_contents += outline_image
	if(viewer)
		viewer.images += outline_holder

/datum/behavior_tree_view/proc/on_target_deleted(datum/source)
	SIGNAL_HANDLER
	set_target(null)

/datum/behavior_tree_view/ui_state(mob/user)
	return ADMIN_STATE(R_DEBUG)

/datum/behavior_tree_view/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "BehaviorTreeDebug")
		ui.open()

/datum/behavior_tree_view/ui_static_data(mob/user)
	var/list/data = list()
	data["spawn_categories"] = get_spawn_categories()
	return data

/datum/behavior_tree_view/ui_data(mob/user)
	var/list/data = list()

	data["selected_count"] = length(selected_mobs)
	var/list/selected_list = list()
	for(var/mob/living/M as anything in selected_mobs)
		selected_list += M.name
	data["selected_mobs"] = selected_list
	data["selecting"] = selecting_mode
	data["mob_name"] = target ? target.name : ""
	data["blackboard"] = list()
	data["tree"] = null
	data["ai_state"] = null

	root = target?.ai_root
	if(QDELETED(root))
		root = null

	if(target?.ai_controller)
		data["has_ai"] = TRUE
		data["mode"] = "controller"
		fill_controller_data(data, target.ai_controller)
		return data

	if(!target || !root)
		data["has_ai"] = FALSE
		data["mode"] = "none"
		return data

	data["has_ai"] = TRUE
	if(root.planner)
		data["mode"] = "planner"
		fill_planner_data(data)
		return data

	data["mode"] = "verdant"
	fill_verdant_data(data)
	return data

/datum/behavior_tree_view/proc/fill_verdant_data(list/data)
	var/list/ai_state = list()
	ai_state["has_target"] = root.target ? TRUE : FALSE
	ai_state["target_name"] = root.target ? "[root.target]" : "none"
	ai_state["target_stat"] = root.target && isliving(root.target) ? "[root.target:stat]" : "N/A"
	ai_state["has_move_destination"] = root.move_destination ? TRUE : FALSE
	ai_state["move_destination"] = root.move_destination ? "[root.move_destination]" : "none"
	ai_state["destination_same_as_target"] = (root.move_destination == root.target) ? TRUE : FALSE
	ai_state["path_length"] = length(root.path)
	ai_state["has_running_node"] = root.running_node ? TRUE : FALSE
	ai_state["running_node_type"] = root.running_node ? "[root.running_node.type]" : "none"
	ai_state["active_node_text"] = root.active_node_text ? "[root.active_node_text]" : "none"
	ai_state["next_think_tick"] = root.next_think_tick
	ai_state["next_move_tick"] = root.next_move_tick
	ai_state["world_time"] = world.time
	ai_state["can_think"] = (world.time >= root.next_think_tick) ? TRUE : FALSE
	ai_state["can_move"] = (world.time >= root.next_move_tick) ? TRUE : FALSE
	if(root.target)
		ai_state["distance_to_target"] = get_dist(target, root.target)
		ai_state["adjacent_to_target"] = target.Adjacent(root.target) ? TRUE : FALSE
	data["ai_state"] = ai_state
	data["blackboard"] = get_blackboard_rows(root.blackboard)
	data["tree"] = get_node_data(root)

/datum/behavior_tree_view/proc/fill_planner_data(list/data)
	var/list/ai_state = list()
	var/datum/behavior_tree/node/planner/planner = root.planner
	ai_state["planner_type"] = "[planner.type]"
	ai_state["status"] = bt_debug_status_text(root.ai_status)
	ai_state["paused"] = root.paused_until > world.time ? TRUE : FALSE
	ai_state["world_time"] = world.time
	fill_target_state(ai_state, root.blackboard[BB_BASIC_MOB_CURRENT_TARGET])
	ai_state["has_movement_target"] = root.current_movement_target ? TRUE : FALSE
	ai_state["movement_target"] = root.current_movement_target ? "[root.current_movement_target]" : "none"
	ai_state["movement_target_source"] = root.movement_target_source ? replacetext("[root.movement_target_source]", "/bt_behavior/", "") : "none"
	ai_state["moving_towards"] = root.moving_towards ? "[root.moving_towards]" : "none"
	ai_state["path_length"] = length(root.movement_path)
	ai_state["movement_type"] = root.ai_movement ? "[root.ai_movement.type]" : "none"
	ai_state["idle_behavior"] = planner.idle_behavior ? "[planner.idle_behavior:type]" : "none"
	ai_state["planning_cooldown"] = max(0, root.failed_planning_cooldown - world.time) / 10
	ai_state["behaviors"] = get_behavior_rows(root.current_behaviors, root.behavior_cooldowns, root.running_behaviors, "/bt_behavior/")
	data["ai_state"] = ai_state
	data["blackboard"] = get_blackboard_rows(root.blackboard)
	data["tree"] = get_planner_tree(ai_state["behaviors"])

/datum/behavior_tree_view/proc/fill_controller_data(list/data, datum/ai_controller/controller)
	var/list/ai_state = list()
	ai_state["planner_type"] = "[controller.type]"
	ai_state["status"] = bt_debug_status_text(controller.ai_status)
	ai_state["paused"] = controller.paused_until > world.time ? TRUE : FALSE
	ai_state["world_time"] = world.time
	fill_target_state(ai_state, controller.blackboard[BB_BASIC_MOB_CURRENT_TARGET])
	ai_state["has_movement_target"] = controller.current_movement_target ? TRUE : FALSE
	ai_state["movement_target"] = controller.current_movement_target ? "[controller.current_movement_target]" : "none"
	ai_state["movement_target_source"] = controller.movement_target_source ? replacetext("[controller.movement_target_source]", "/datum/ai_behavior/", "") : "none"
	ai_state["moving_towards"] = "n/a"
	ai_state["path_length"] = length(controller.movement_path)
	ai_state["movement_type"] = controller.ai_movement ? "[controller.ai_movement.type]" : "none"
	ai_state["idle_behavior"] = controller.idle_behavior ? "[controller.idle_behavior.type]" : "none"
	ai_state["planning_cooldown"] = 0
	ai_state["behaviors"] = get_behavior_rows(controller.current_behaviors, controller.behavior_cooldowns, controller.running_behaviors, "/datum/ai_behavior/")
	data["ai_state"] = ai_state
	data["blackboard"] = get_blackboard_rows(controller.blackboard)

	var/list/node = list()
	node["type"] = "[controller.type]"
	node["name"] = bt_debug_short_type(controller.type)
	node["state"] = LAZYLEN(controller.current_behaviors) ? NODE_RUNNING : -1
	node["diagnostics"] = list("controller_type" = "[controller.type]", "ai_status" = ai_state["status"])
	var/list/children = list()
	var/index = 0
	for(var/datum/subtree as anything in controller.planning_subtrees)
		index++
		children += list(list(
			"type" = "[subtree.type]",
			"name" = replacetext("[subtree.type]", "/datum/ai_planning_subtree/", ""),
			"state" = -1,
			"children" = list(),
			"diagnostics" = list("subtree_type" = "[subtree.type]", "order" = index),
		))
	node["children"] = children
	data["tree"] = node

/datum/behavior_tree_view/proc/fill_target_state(list/ai_state, atom/current_target)
	if(!isatom(current_target) || QDELETED(current_target))
		current_target = null
	ai_state["has_target"] = current_target ? TRUE : FALSE
	ai_state["target_name"] = current_target ? "[current_target]" : "none"
	ai_state["target_stat"] = isliving(current_target) ? "[current_target:stat]" : "N/A"
	if(current_target)
		ai_state["distance_to_target"] = get_dist(target, current_target)
		ai_state["adjacent_to_target"] = target.Adjacent(current_target) ? TRUE : FALSE

/datum/behavior_tree_view/proc/get_blackboard_rows(list/board)
	var/list/rows = list()
	for(var/key in board)
		rows += list(list("key" = reverse_lookup_hash(key), "value" = bt_debug_value_text(board[key])))
	return rows

/datum/behavior_tree_view/proc/get_behavior_rows(list/current, list/cooldowns, list/running, prefix)
	var/list/rows = list()
	for(var/datum/behavior as anything in current)
		var/ready_at = cooldowns?[behavior] || 0
		rows += list(list(
			"name" = replacetext("[behavior.type]", prefix, ""),
			"type" = "[behavior.type]",
			"executing" = running?[behavior] ? TRUE : FALSE,
			"cooldown" = max(0, ready_at - world.time) / 10,
		))
	return rows

/datum/behavior_tree_view/proc/get_planner_tree(list/behavior_rows)
	var/datum/behavior_tree/node/planner/planner = root.planner
	var/list/node = list()
	node["type"] = "[planner.type]"
	node["name"] = bt_debug_short_type(planner.type)
	node["state"] = length(behavior_rows) ? NODE_RUNNING : (root.ai_status == AI_STATUS_ON ? NODE_SUCCESS : -1)

	var/list/diag = list()
	diag["planner_type"] = "[planner.type]"
	diag["ai_status"] = bt_debug_status_text(root.ai_status)
	diag["current_behaviors"] = length(behavior_rows)
	diag["subtrees"] = length(planner.my_nodes)
	for(var/list/row as anything in behavior_rows)
		var/cooldown = row["cooldown"]
		diag["behavior: [row["name"]]"] = "[row["executing"] ? "executing" : "queued"], [cooldown > 0 ? "cooldown [cooldown]s" : "ready"]"
	node["diagnostics"] = diag

	var/list/children = list()
	var/index = 0
	for(var/datum/behavior_tree/node/subtree/subtree as anything in planner.my_nodes)
		index++
		children += list(list(
			"type" = "[subtree.type]",
			"name" = replacetext("[subtree.type]", "/datum/behavior_tree/node/subtree/", ""),
			"state" = -1,
			"children" = list(),
			"diagnostics" = list("subtree_type" = "[subtree.type]", "order" = index),
		))

	var/list/behavior_nodes = list()
	for(var/list/row as anything in behavior_rows)
		var/cooldown = row["cooldown"]
		var/bt_behavior/behavior = text2path(row["type"])
		behavior_nodes += list(list(
			"type" = row["type"],
			"name" = row["name"],
			"state" = row["executing"] ? NODE_RUNNING : (cooldown > 0 ? -1 : NODE_SUCCESS),
			"children" = list(),
			"diagnostics" = list(
				"behavior_type" = row["type"],
				"executing" = row["executing"],
				"cooldown_remaining" = "[cooldown]s",
				"required_distance" = behavior ? initial(behavior.required_distance) : "N/A",
				"is_movement_source" = (root.movement_target_source == behavior) ? TRUE : FALSE,
			),
		))
	children += list(list(
		"type" = "current_behaviors",
		"name" = "current behaviors ([length(behavior_rows)])",
		"state" = length(behavior_rows) ? NODE_RUNNING : -1,
		"children" = behavior_nodes,
		"diagnostics" = list(),
	))

	if(planner.idle_behavior)
		var/idle_type = "[planner.idle_behavior:type]"
		children += list(list(
			"type" = idle_type,
			"name" = "idle: [replacetext(idle_type, "/bt_idle_behavior/", "")]",
			"state" = (!length(behavior_rows) && root.ai_status != AI_STATUS_OFF) ? NODE_RUNNING : -1,
			"children" = list(),
			"diagnostics" = list("idle_behavior_type" = idle_type),
		))

	node["children"] = children
	return node

/datum/behavior_tree_view/proc/get_spawn_categories()
	var/static/list/categories
	if(categories)
		return categories

	var/list/humanoids = list()
	for(var/mob/living/carbon/human/path as anything in subtypesof(/mob/living/carbon/human))
		if(!ispath(initial(path.bt_tree), /datum/behavior_tree/node/planner))
			continue
		if(findtext("[path]", "bt_parity") || findtext("[path]", "bt_temp"))
			continue
		humanoids[spawn_entry_name(path, humanoids)] = "[path]"

	var/list/creatures = list()
	for(var/mob/living/simple_animal/path as anything in subtypesof(/mob/living/simple_animal))
		if(!initial(path.bt_tree))
			continue
		if(findtext("[path]", "bt_parity") || findtext("[path]", "bt_temp"))
			continue
		creatures[spawn_entry_name(path, creatures)] = "[path]"

	categories = list()
	categories["Humanoids"] = sortTim(humanoids, GLOBAL_PROC_REF(cmp_text_asc))
	categories["Creatures"] = sortTim(creatures, GLOBAL_PROC_REF(cmp_text_asc))
	return categories

/datum/behavior_tree_view/proc/spawn_entry_name(path, list/existing)
	var/mob/living/typed = path
	var/display = replacetext(replacetext("[initial(typed.name)]", "\improper", ""), "\proper", "")
	var/list/segments = splittext("[path]", "/")
	var/suffix = length(segments) >= 2 ? "[segments[length(segments) - 1]]/[segments[length(segments)]]" : "[path]"
	var/label = "[display] ([suffix])"
	if(existing[label])
		label = "[display] ([path])"
	return label

/datum/behavior_tree_view/proc/get_action_diagnostics(bt_action/action, mob/living/user)
	var/list/diag = list()

	if(!action || !user || !user.ai_root)
		return diag

	var/current_target = user.ai_root.target
	var/list/blackboard = user.ai_root.blackboard

	if(istype(action, /bt_action/has_valid_target))
		diag["target_exists"] = current_target ? TRUE : FALSE
		diag["target_name"] = current_target ? "[current_target]" : "none"
		diag["target_stat"] = (current_target && isliving(current_target)) ? "[current_target:stat]" : "N/A"
		diag["target_alive"] = (current_target && isliving(current_target) && current_target:stat != DEAD) ? TRUE : FALSE

	else if(istype(action, /bt_action/pick_best_target))
		var/list/candidates = blackboard ? blackboard[AIBLK_POSSIBLE_TARGETS] : null
		diag["candidates_exist"] = (candidates && length(candidates)) ? TRUE : FALSE
		diag["candidate_count"] = candidates ? length(candidates) : 0
		if(candidates && length(candidates))
			var/list/candidate_names = list()
			for(var/atom/A in candidates)
				candidate_names += "[A]"
			diag["candidate_list"] = candidate_names

	else if(istype(action, /bt_action/target_in_range))
		var/bt_action/target_in_range/tir = action
		diag["has_target"] = current_target ? TRUE : FALSE
		if(current_target)
			diag["distance"] = get_dist(user, current_target)
			diag["required_range"] = tir.range
			diag["in_range"] = (get_dist(user, current_target) <= tir.range) ? TRUE : FALSE

	else if(istype(action, /bt_action/move_to_target))
		diag["has_target"] = current_target ? TRUE : FALSE
		if(current_target)
			diag["distance"] = get_dist(user, current_target)
			diag["adjacent"] = user.Adjacent(current_target) ? TRUE : FALSE
			diag["has_path"] = length(user.ai_root.path) > 0 ? TRUE : FALSE
			diag["move_destination"] = user.ai_root.move_destination ? "[user.ai_root.move_destination]" : "none"

	else if(istype(action, /bt_action/move_to_destination))
		var/atom/dest = user.ai_root.move_destination
		diag["has_destination"] = dest ? TRUE : FALSE
		diag["destination"] = dest ? "[dest]" : "none"
		diag["destination_is_target"] = (dest == current_target) ? TRUE : FALSE
		if(dest)
			diag["distance"] = get_dist(user, dest)
			diag["has_path"] = length(user.ai_root.path) > 0 ? TRUE : FALSE
			diag["path_length"] = length(user.ai_root.path)

	else if(istype(action, /bt_action/check_think_valid))
		diag["user_stat"] = user.stat
		diag["is_dead"] = (user.stat == DEAD) ? TRUE : FALSE
		diag["world_time"] = world.time
		diag["next_think_tick"] = user.ai_root.next_think_tick
		diag["can_think"] = (world.time >= user.ai_root.next_think_tick) ? TRUE : FALSE
		diag["incapacitated"] = user.incapacitated(ignore_restraints = 1) ? TRUE : FALSE

	else if(istype(action, /bt_action/check_move_valid))
		diag["world_time"] = world.time
		diag["next_move_tick"] = user.ai_root.next_move_tick
		diag["can_move"] = (world.time >= user.ai_root.next_move_tick) ? TRUE : FALSE

	else if(istype(action, /bt_action/check_has_path))
		diag["has_path"] = length(user.ai_root.path) > 0 ? TRUE : FALSE
		diag["path_length"] = length(user.ai_root.path)

	diag["action_type"] = "[action.type]"

	return diag

/datum/behavior_tree_view/proc/get_node_data(datum/behavior_tree/node/N)
	if(!N)
		return null

	var/list/node_data = list()
	node_data["type"] = "[N.type]"
	node_data["state"] = N.node_state
	node_data["children"] = list()
	node_data["diagnostics"] = list()
	node_data["name"] = bt_debug_short_type(N.type)

	if(istype(N, /datum/behavior_tree/node/action))
		var/datum/behavior_tree/node/action/A = N
		if(A.my_action)
			node_data["name"] = bt_debug_short_type(A.my_action.type)
			node_data["diagnostics"] = get_action_diagnostics(A.my_action, target)

	else if(istype(N, /datum/behavior_tree/node/selector))
		var/datum/behavior_tree/node/selector/S = N
		for(var/datum/behavior_tree/node/child in S.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/sequence))
		var/datum/behavior_tree/node/sequence/S = N
		for(var/datum/behavior_tree/node/child in S.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/decorator))
		var/datum/behavior_tree/node/decorator/D = N
		if(D.child)
			var/child_data = get_node_data(D.child)
			if(child_data)
				node_data["children"] += list(child_data)

	else if(istype(N, /datum/behavior_tree/node/parallel))
		var/datum/behavior_tree/node/parallel/P = N
		for(var/datum/behavior_tree/node/child in P.my_nodes)
			var/child_data = get_node_data(child)
			if(child_data)
				node_data["children"] += list(child_data)

	return node_data

/datum/behavior_tree_view/ui_close(mob/user)
	. = ..()
	cleanup()

/datum/behavior_tree_view/proc/cleanup()
	set_target(null)
	clear_selections()
	stop_selecting()

/datum/behavior_tree_view/proc/start_selecting()
	if(!viewer)
		return
	viewer.click_intercept = src
	viewer.mouse_pointer_icon = 'icons/effects/mousemice/human_looking.dmi'
	selecting_mode = TRUE
	RegisterSignal(viewer, COMSIG_CLIENT_MOUSEDOWN, PROC_REF(on_mouse_down), override = TRUE)
	RegisterSignal(viewer, COMSIG_CLIENT_MOUSEUP, PROC_REF(on_mouse_up), override = TRUE)

/datum/behavior_tree_view/proc/stop_selecting()
	selecting_mode = FALSE
	drag_start = null
	if(!viewer)
		return
	UnregisterSignal(viewer, list(COMSIG_CLIENT_MOUSEDOWN, COMSIG_CLIENT_MOUSEUP))
	if(viewer.click_intercept == src)
		viewer.click_intercept = null
		viewer.mouse_pointer_icon = null
		viewer.mob?.update_mouse_pointer()

/datum/behavior_tree_view/proc/clear_selections()
	for(var/mob/living/M as anything in selected_mobs)
		UnregisterSignal(M, COMSIG_PARENT_QDELETING)
		var/image/sel_img = selected_mobs[M]
		if(viewer)
			viewer.images -= sel_img
	selected_mobs = list()

/datum/behavior_tree_view/proc/add_to_selection(mob/living/M)
	if(selected_mobs[M])
		return
	var/image/sel_img = new /image
	sel_img.override = TRUE
	sel_img.appearance = M.appearance
	sel_img.loc = M
	sel_img.filters += filter(type = "outline", size = 2, color = "#ffff00")
	selected_mobs[M] = sel_img
	RegisterSignal(M, COMSIG_PARENT_QDELETING, PROC_REF(on_selected_deleted))
	if(viewer)
		viewer.images += sel_img

/datum/behavior_tree_view/proc/remove_from_selection(mob/living/M)
	var/image/sel_img = selected_mobs[M]
	if(!sel_img)
		return
	selected_mobs -= M
	UnregisterSignal(M, COMSIG_PARENT_QDELETING)
	if(viewer)
		viewer.images -= sel_img

/datum/behavior_tree_view/proc/on_selected_deleted(datum/source)
	SIGNAL_HANDLER
	remove_from_selection(source)
	SStgui.update_uis(src)

/datum/behavior_tree_view/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("start_selecting")
			start_selecting()
			. = TRUE

		if("clear_selection")
			clear_selections()
			. = TRUE

		if("spawn_mob")
			var/path_string = params["path"]
			var/mob_path = text2path(path_string)
			if(!ispath(mob_path, /mob/living))
				to_chat(viewer.mob, span_warning("Path is not a mob: [path_string]"))
				return TRUE
			var/turf/spawn_loc = get_turf(viewer.mob)
			if(!spawn_loc)
				return TRUE
			var/mob/living/new_mob = new mob_path(spawn_loc)
			log_admin("[key_name(viewer)] spawned [mob_path] at [AREACOORD(spawn_loc)] from the behavior tree debugger.")
			to_chat(viewer.mob, span_notice("Spawned [new_mob.name] at your location"))
			. = TRUE

		if("delete_selected")
			var/count = 0
			for(var/mob/living/M as anything in selected_mobs)
				if(M.client)
					continue
				qdel(M)
				count++
			clear_selections()
			to_chat(viewer.mob, span_notice("Deleted [count] selected mobs"))
			. = TRUE

/datum/behavior_tree_view/proc/InterceptClickOn(mob/user, params, atom/target_atom)
	var/list/modifiers = params2list(params)
	if(modifiers["right"])
		stop_selecting()
		SStgui.update_uis(src)
		return TRUE

	if(istype(target_atom, /atom/movable/screen))
		return FALSE

	if(modifiers["shift"] && drag_finished_at == world.time)
		return TRUE

	var/mob/living/clicked_mob = null
	if(isliving(target_atom))
		clicked_mob = target_atom
	else
		var/turf/T = get_turf(target_atom)
		if(T)
			clicked_mob = locate(/mob/living) in T

	if(!clicked_mob)
		to_chat(user, span_warning("No mob found at that location."))
		return TRUE

	if(modifiers["ctrl"])
		if(selected_mobs[clicked_mob])
			remove_from_selection(clicked_mob)
		else
			add_to_selection(clicked_mob)
		SStgui.update_uis(src)
		return TRUE

	set_target(clicked_mob)
	stop_selecting()
	SStgui.update_uis(src)
	to_chat(user, span_notice("Now debugging behavior tree for: [clicked_mob.name]"))
	return TRUE

/datum/behavior_tree_view/proc/on_mouse_down(client/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	var/list/modifiers = params2list(params)
	if(!modifiers["shift"] || !modifiers["left"])
		return NONE
	drag_start = get_turf(object)
	if(!drag_start)
		return NONE
	return COMPONENT_CLIENT_MOUSEDOWN_INTERCEPT

/datum/behavior_tree_view/proc/on_mouse_up(client/source, atom/object, location, control, params)
	SIGNAL_HANDLER
	if(!drag_start)
		return NONE

	var/turf/drag_end = get_turf(object)
	if(!drag_end || drag_end.z != drag_start.z)
		drag_start = null
		return NONE

	clear_selections()
	for(var/turf/T as anything in block(locate(min(drag_start.x, drag_end.x), min(drag_start.y, drag_end.y), drag_start.z), locate(max(drag_start.x, drag_end.x), max(drag_start.y, drag_end.y), drag_start.z)))
		for(var/mob/living/M in T)
			add_to_selection(M)

	drag_start = null
	drag_finished_at = world.time
	SStgui.update_uis(src)
	to_chat(source, span_notice("Selected [length(selected_mobs)] mobs"))
	return COMPONENT_CLIENT_MOUSEUP_INTERCEPT

/client/proc/debug_behavior_tree()
	set name = "Debug Behavior Tree"
	set category = "Debug"
	if(!check_rights(R_DEBUG))
		return
	var/datum/behavior_tree_view/BTV = new(src)
	BTV.ui_interact(mob)
