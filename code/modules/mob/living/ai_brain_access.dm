/mob/proc/ai_perform_emote(emote_text)
	var/custom = findtext(emote_text, " ") || !length(GLOB.emote_list[LOWER_TEXT(emote_text)])
	emote(emote_text, intentional = custom)

/mob/proc/ai_answer_reinforcements(mob/howler, atom/threat)
	ai_bb_insert_lazylist(BB_BASIC_MOB_RETALIATE_LIST, threat)
	ai_bb_set(BB_BASIC_MOB_REINFORCEMENT_TARGET, howler)
	if(!ismob(threat))
		return
	var/datum/component/ai_aggro_system/aggro_comp = GetComponent(/datum/component/ai_aggro_system)
	if(!aggro_comp)
		return
	aggro_comp.add_threat_to_mob_capped(threat, AGGRO_CALL_FOR_HELP_THREAT, AGGRO_CALL_FOR_HELP_THREAT)
	ai_wake_for_combat()

/mob/proc/has_ai_brain()
	return ai_controller || ai_root

/mob/proc/ai_blackboard()
	if(ai_controller)
		return ai_controller.blackboard
	if(ai_root)
		return ai_root.blackboard

/mob/proc/ai_bb_get(key)
	if(ai_controller)
		return ai_controller.blackboard[key]
	if(ai_root)
		return ai_root.blackboard[key]

/mob/proc/ai_bb_set(key, thing)
	if(ai_controller)
		ai_controller.set_blackboard_key(key, thing)
	else if(ai_root)
		ai_root.set_blackboard_key(key, thing)

/mob/proc/ai_bb_clear(key)
	if(ai_controller)
		ai_controller.clear_blackboard_key(key)
	else if(ai_root)
		ai_root.clear_blackboard_key(key)

/mob/proc/ai_bb_insert_lazylist(key, thing)
	if(ai_controller)
		ai_controller.insert_blackboard_key_lazylist(key, thing)
	else if(ai_root)
		ai_root.insert_blackboard_key_lazylist(key, thing)

/mob/proc/ai_cancel_actions()
	if(ai_controller)
		ai_controller.CancelActions()
	else if(ai_root)
		ai_root.cancel_actions()

/mob/proc/ai_wake_for_combat()
	if(ai_controller)
		ai_controller.wake_for_combat()
	else if(ai_root)
		ai_root.wake_for_combat()

/mob/proc/ai_recalculate_idle()
	if(ai_controller)
		ai_controller.recalculate_idle()
	else if(ai_root?.ai_status)
		ai_root.recalculate_idle()

/mob/proc/ai_advance_movement_cooldown()
	if(ai_controller)
		ai_controller.advance_movement_cooldown()
	else if(ai_root)
		ai_root.advance_next_move_tick()

/mob/proc/ai_remove_brain()
	if(ai_controller)
		QDEL_NULL(ai_controller)
	if(ai_root)
		SSai.Unregister(src)

/mob/living/ai_remove_brain()
	bt_tree = null
	return ..()

/mob/proc/ai_life_suspended()
	if(ai_controller)
		return ai_controller.ai_status == AI_STATUS_OFF
	if(ai_root?.ai_status)
		return ai_root.ai_status == AI_STATUS_OFF
	return FALSE

/mob/proc/ai_current_status()
	if(ai_controller)
		return ai_controller.ai_status
	if(ai_root)
		return ai_root.ai_status

/mob/proc/ai_brain_is(controller_type)
	if(ai_controller)
		return istype(ai_controller, controller_type)
	if(ai_root?.converted_from)
		return ispath(ai_root.converted_from, controller_type)
	return FALSE

/mob/living/carbon/human/proc/upgrade_ai_tree(tree_type)
	if(HAS_TRAIT(src, TRAIT_AI_DISABLED))
		return
	if(istype(ai_root?.possessed_tree, tree_type))
		return
	bt_tree = tree_type
	init_ai_root(tree_type)

/mob/proc/ai_calm_down()
	if(ai_root && !ai_root.converted_from)
		ai_root.blackboard -= AIBLK_AGGRESSORS
		var/mob/living/living_self = src
		if(istype(living_self))
			living_self.bt_lose_target()
		return
	if(!has_ai_brain())
		return
	ai_bb_clear(BB_BASIC_MOB_RETALIATE_LIST)
	ai_bb_clear(BB_BASIC_MOB_CURRENT_TARGET)
	ai_bb_clear(BB_HIGHEST_THREAT_MOB)
	var/list/board = ai_blackboard()
	if(length(board[BB_MOB_AGGRO_TABLE]))
		board[BB_MOB_AGGRO_TABLE] = list()
	ai_cancel_actions()

/mob/proc/ai_set_status(new_status)
	if(ai_controller)
		ai_controller.set_ai_status(new_status)
	else if(ai_root?.ai_status)
		ai_root.set_ai_status(new_status)

/mob/proc/ai_reset_status()
	if(ai_controller)
		ai_controller.reset_ai_status()
	else if(ai_root?.ai_status)
		ai_root.reset_ai_status()

/proc/ai_tree_for_controller(controller_type)
	var/static/alist/trees_by_controller
	if(!trees_by_controller)
		trees_by_controller = alist()
		for(var/datum/behavior_tree/node/tree_type as anything in subtypesof(/datum/behavior_tree/node))
			var/controller = initial(tree_type.converted_from)
			if(controller && !trees_by_controller[controller])
				trees_by_controller[controller] = tree_type
	return trees_by_controller[controller_type]

/mob/proc/ai_give_brain(controller_type)
	ai_controller = controller_type
	InitializeAIController()

/mob/living/ai_give_brain(controller_type)
	var/tree = ai_tree_for_controller(controller_type)
	if(!tree)
		return ..()
	bt_tree = tree
	init_ai_root(tree)

/mob/proc/ai_append_subtree(subtree_type)
	if(ai_controller)
		var/list/paths = list()
		for(var/datum/ai_planning_subtree/tree as anything in ai_controller.planning_subtrees)
			paths |= tree.type
		paths |= subtree_type
		ai_controller.replace_planning_subtrees(paths)
	else if(ai_root)
		LAZYSET(ai_root.blackboard[AIBLK_APPENDED], subtree_type, TRUE)
