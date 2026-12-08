/bt_behavior/find_and_set/better_weapon

/bt_behavior/find_and_set/better_weapon/search_tactic(datum/behavior_tree/node/parallel/root/controller, locate_path, search_range)
	var/mob/living/carbon/human/living_pawn = controller.pawn
	return living_pawn.npc_find_better_weapon(controller.blackboard[BB_WEAPON_TYPE], search_range)

/bt_behavior/find_and_set/better_weapon/atom_allowed(atom/movable/checking, locate_path, atom/pawn)
	var/mob/living/carbon/human/living_pawn = pawn
	if(!living_pawn?.has_ai_brain())
		return FALSE
	return living_pawn.npc_weapon_wanted(checking, living_pawn.ai_root.blackboard[BB_WEAPON_TYPE])
