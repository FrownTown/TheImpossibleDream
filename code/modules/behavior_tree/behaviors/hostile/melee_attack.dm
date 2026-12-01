/bt_behavior/basic_melee_attack
	action_cooldown = 0.2 SECONDS // We gotta check unfortunately often because we're in a race condition with nextmove
	behavior_flags = AI_BEHAVIOR_REQUIRE_MOVEMENT | AI_BEHAVIOR_REQUIRE_REACH | AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	var/sidesteps_after = TRUE
	var/sidestep_chance = 15
	var/list/sidestep_offsets
	var/sidestep_seeks_flank = FALSE


/bt_behavior/basic_melee_attack/setup(datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	var/datum/targetting_datum/targetting_datum = controller.blackboard[targetting_datum_key]
	if(isnull(targetting_datum))
		CRASH("No target datum was supplied in the blackboard for [controller.pawn]")

	//Hiding location is priority
	var/atom/target = controller.blackboard[hiding_location_key] || controller.blackboard[target_key]
	if(QDELETED(target))
		return FALSE
	set_movement_target(controller, target)


/bt_behavior/basic_melee_attack/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	var/mob/living/simple_animal/basic_mob = controller.pawn
	//targetting datum will kill the action if not real anymore
	var/atom/target = controller.blackboard[target_key]
	var/datum/targetting_datum/targetting_datum = controller.blackboard[targetting_datum_key]

	if(!targetting_datum.can_attack(basic_mob, target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/hiding_target = targetting_datum.find_hidden_mobs(basic_mob, target) //If this is valid, theyre hidden in something!

	controller.set_blackboard_key(hiding_location_key, hiding_target)

	if(target == basic_mob)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	basic_mob.face_atom(target)
	var/forced_zone = controller.blackboard[BB_FORCED_ATTACK_ZONE]
	if(forced_zone)
		basic_mob.zone_selected = forced_zone
	if(!length(basic_mob.possible_a_intents))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	basic_mob.a_intent = pick(basic_mob.possible_a_intents) //randomized intent

	var/atom/swing_at = resolve_swing_target(controller, basic_mob, target, target_key, hiding_target)
	if(!swing_at)
		return AI_BEHAVIOR_DELAY
	if(world.time >= basic_mob.next_move && !basic_mob.claim_pack_swing(target))
		return AI_BEHAVIOR_DELAY
	basic_mob.ClickOn(swing_at, list())

	if(sidesteps_after && prob(sidestep_chance))
		basic_mob.combat_sidestep(target, sidestep_offsets, sidestep_seeks_flank)
	return AI_BEHAVIOR_DELAY


/bt_behavior/basic_melee_attack/circler
	sidestep_seeks_flank = TRUE


/bt_behavior/basic_melee_attack/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	if(!succeeded)
		// Don't clear target if the aggro board still tracks a valid threat — let find_aggro re-evaluate instead
		if(!controller.blackboard[BB_HIGHEST_THREAT_MOB])
			controller.clear_blackboard_key(target_key)


/bt_behavior/basic_melee_attack/proc/resolve_swing_target(datum/behavior_tree/node/parallel/root/controller, mob/living/pawn, atom/target, target_key, atom/hiding_target)
	var/turf/locked_turf = get_turf(target)
	// Hates using sleep but it works, timer spam is worse anyway
	sleep(pawn.npc_reaction_time())

	if(QDELETED(pawn) || QDELETED(target) || QDELETED(controller) || controller.pawn != pawn)
		return null

	. = pawn.pick_swing_target(target, locked_turf, hiding_target)
	if(!.)
		finish_action(controller, FALSE, target_key)


/bt_behavior/basic_ranged_attack
	action_cooldown = 0.6 SECONDS
	behavior_flags = AI_BEHAVIOR_MOVE_AND_PERFORM
	required_distance = 3


/bt_behavior/basic_ranged_attack/setup(datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	var/atom/target = controller.blackboard[hiding_location_key] || controller.blackboard[target_key]
	if(QDELETED(target) || !target) 
		return FALSE
	set_movement_target(controller, (target))



/bt_behavior/basic_ranged_attack/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	var/mob/living/simple_animal/basic_mob = controller.pawn
	//targetting datum will kill the action if not real anymore
	var/atom/target = controller.blackboard[target_key]
	var/datum/targetting_datum/targetting_datum = controller.blackboard[targetting_datum_key]


	if(!targetting_datum.can_attack(basic_mob, target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	if(target == basic_mob)
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED

	var/atom/hiding_target = targetting_datum.find_hidden_mobs(basic_mob, target) //If this is valid, theyre hidden in something!

	controller.set_blackboard_key(hiding_location_key, hiding_target)

	basic_mob.face_atom(target)
	if(hiding_target) //Shoot it!
		basic_mob.RangedAttack(hiding_target)
	else
		basic_mob.RangedAttack(target)
	return AI_BEHAVIOR_DELAY


/bt_behavior/basic_ranged_attack/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	if(!succeeded)
		controller.clear_blackboard_key(target_key)


/bt_behavior/opportunistic_ranged_attack
	behavior_flags = AI_BEHAVIOR_CAN_PLAN_DURING_EXECUTION
	required_distance = 0
	action_cooldown = 0.4 SECONDS


/bt_behavior/opportunistic_ranged_attack/setup(datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	var/atom/target = controller.blackboard[target_key]
	return !QDELETED(target)


/bt_behavior/opportunistic_ranged_attack/perform(delta_time, datum/behavior_tree/node/parallel/root/controller, target_key, targetting_datum_key, hiding_location_key)
	var/mob/living/simple_animal/hostile/basic_mob = controller.pawn
	var/atom/target = controller.blackboard[target_key]
	var/datum/targetting_datum/targetting_datum = controller.blackboard[targetting_datum_key]
	if(!istype(basic_mob) || QDELETED(target) || target == basic_mob || !targetting_datum?.can_attack(basic_mob, target))
		return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_FAILED
	basic_mob.face_atom(target)
	basic_mob.RangedAttack(target)
	return AI_BEHAVIOR_DELAY | AI_BEHAVIOR_SUCCEEDED



/bt_behavior/basic_melee_attack/bog_troll/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	if(!succeeded)
		controller.clear_blackboard_key(target_key)
		controller.pawn.icon_state = "Trollso"


/bt_behavior/basic_melee_attack/mimic/finish_action(datum/behavior_tree/node/parallel/root/controller, succeeded, target_key, targetting_datum_key, hiding_location_key)
	. = ..()
	if(!succeeded)
		controller.clear_blackboard_key(target_key)
		var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/mimic_pawn = controller.pawn
		mimic_pawn.disguise()
