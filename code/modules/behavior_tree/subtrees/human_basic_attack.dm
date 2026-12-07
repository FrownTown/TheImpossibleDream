/datum/behavior_tree/node/subtree/basic_melee_attack_subtree/human_npc
	melee_attack_behavior = /bt_behavior/basic_melee_attack/human_npc
	end_planning = TRUE

/datum/behavior_tree/node/subtree/basic_melee_attack_subtree/human_npc/SelectBehaviors(datum/behavior_tree/node/parallel/root/controller, delta_time)
	var/mob/living/carbon/human/pawn = controller.pawn
	if(istype(pawn))
		// If we're disarmed and a weapon is reachable nearby, skip melee planning so find_weapon
		// can run (it's the next subtree). Otherwise we'd just punch the target empty-handed forever.
		if(!ai_npc_has_weapon(pawn))
			for(var/obj/item/rogueweapon/nearby_weapon in view(7, pawn))
				if(!isturf(nearby_weapon.loc))
					continue
				return
	return ..()

/bt_behavior/basic_melee_attack/human_npc
	action_cooldown = 0.2 SECONDS
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION

/bt_behavior/basic_melee_attack/human_npc/setup(datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	if(!.)
		return FALSE
	var/mob/living/carbon/human/pawn = controller.pawn
	return pawn.npc_melee_prepare(controller.blackboard[target_key])

/bt_behavior/basic_melee_attack/human_npc/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	var/mob/living/carbon/human/pawn = controller.pawn
	var/atom/target = controller.blackboard[target_key]
	var/list/modifiers = pawn.npc_melee_pre_swing(target, controller.blackboard[targetting_datum_key], hiding_location_key)
	if(isnull(modifiers))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(!islist(modifiers))
		return AI_BEHAVIOR_DELAY

	var/atom/swing_at = resolve_swing_target(controller, pawn, target, target_key, controller.blackboard[hiding_location_key])
	if(!swing_at)
		return AI_BEHAVIOR_DELAY

	controller.ai_interact(swing_at, TRUE, TRUE, modifiers)
	pawn.npc_melee_post_swing(target, modifiers, sidesteps_after, sidestep_chance, sidestep_offsets, sidestep_seeks_flank)
	return AI_BEHAVIOR_DELAY

/bt_behavior/basic_melee_attack/human_npc/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	var/mob/living/carbon/human/pawn = controller.pawn
	SEND_SIGNAL(pawn, COMSIG_COMBAT_TARGET_SET, FALSE)
