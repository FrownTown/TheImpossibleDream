/datum/ai_behavior/find_and_set/better_weapon

/datum/ai_behavior/find_and_set/better_weapon/search_tactic(datum/ai_controller/controller, locate_path, search_range)
	var/mob/living/carbon/human/living_pawn = controller.pawn
	return living_pawn.npc_find_better_weapon(controller.blackboard[BB_WEAPON_TYPE], search_range)

/datum/ai_behavior/find_and_set/better_weapon/atom_allowed(atom/movable/checking, locate_path, atom/pawn)
	var/mob/living/carbon/human/living_pawn = pawn
	if(!living_pawn?.ai_controller)
		return FALSE
	return living_pawn.npc_weapon_wanted(checking, living_pawn.ai_controller.blackboard[BB_WEAPON_TYPE])
