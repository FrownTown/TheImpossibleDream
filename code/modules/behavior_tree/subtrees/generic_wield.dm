/datum/behavior_tree/node/subtree/generic_wield/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, seconds_per_tick)
	var/mob/living/living_pawn = controller.pawn
	if(living_pawn.npc_wield_wanted())
		controller.queue_behavior(/bt_behavior/wield_weapon)


/bt_behavior/wield_weapon/perform(seconds_per_tick, datum/behavior_tree/node/parallel/root/controller)
	var/mob/living/living_pawn = controller.pawn
	living_pawn.npc_wield()
	return AI_BEHAVIOR_INSTANT | AI_BEHAVIOR_SUCCEEDED
