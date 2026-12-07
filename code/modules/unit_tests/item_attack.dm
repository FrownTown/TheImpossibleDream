GLOBAL_VAR_INIT(item_attack_slow_victim_entered, FALSE)

/mob/living/carbon/human/item_attack_slow_victim

/mob/living/carbon/human/item_attack_slow_victim/attacked_by(obj/item/I, mob/living/user)
	GLOB.item_attack_slow_victim_entered = TRUE
	sleep(5)
	return TRUE

/datum/unit_test/item_attack_deleted_attacker

/datum/unit_test/item_attack_deleted_attacker/Run()
	GLOB.item_attack_slow_victim_entered = FALSE
	var/mob/living/carbon/human/attacker = new /mob/living/carbon/human(run_loc_floor_bottom_left)
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/item_attack_slow_victim, get_step(run_loc_floor_bottom_left, EAST))
	var/obj/item/rogueweapon/sword/sword = new(attacker.loc)
	attacker.put_in_active_hand(sword)
	attacker.used_intent = attacker.a_intent
	victim.Unconscious(20 SECONDS)
	var/runtimes_before = bt_sync_runtimes
	INVOKE_ASYNC(sword, TYPE_PROC_REF(/obj/item, attack), victim, attacker)
	var/waited = 0
	while(!GLOB.item_attack_slow_victim_entered && waited < 20)
		sleep(1)
		waited++
	TEST_ASSERT(GLOB.item_attack_slow_victim_entered, "the swing never reached attacked_by, so the test proves nothing")
	qdel(attacker)
	sleep(1 SECONDS)
	TEST_ASSERT_EQUAL(bt_sync_runtimes - runtimes_before, 0, "a swing whose attacker was deleted while attacked_by slept raised runtime errors")
	if(!QDELETED(sword))
		qdel(sword)

GLOBAL_VAR_INIT(item_attack_embed_arm_hit, FALSE)

/datum/wound/item_attack_embed_test
	name = "test embed"
	embed_chance = 100

/obj/item/bodypart/r_arm/item_attack_embed_test

/obj/item/bodypart/r_arm/item_attack_embed_test/bodypart_attacked_by(bclass = BCLASS_BLUNT, dam, mob/living/user, zone_precise = src.body_zone, silent = FALSE, crit_message = FALSE, armor, was_blunted = FALSE, raw_damage = 0, armor_block = 0, obj/item/weapon, no_crit = FALSE, no_debuff = FALSE)
	..()
	GLOB.item_attack_embed_arm_hit = TRUE
	var/static/datum/wound/item_attack_embed_test/wound = new
	return wound

/datum/unit_test/item_attack_embed_deleted
	var/swing_done = FALSE

/datum/unit_test/item_attack_embed_deleted/proc/swing(obj/item/weapon, mob/living/victim, mob/living/attacker)
	weapon.attack(victim, attacker)
	swing_done = TRUE

/datum/unit_test/item_attack_embed_deleted/Run()
	var/runtimes_before = bt_sync_runtimes
	// The post-embed blood branch is a roughly even coin flip, so enough swings make reaching it near certain.
	for(var/attempt in 1 to 12)
		GLOB.item_attack_embed_arm_hit = FALSE
		swing_done = FALSE
		var/mob/living/carbon/human/attacker = new /mob/living/carbon/human(run_loc_floor_bottom_left)
		var/mob/living/carbon/human/victim = new /mob/living/carbon/human(get_step(run_loc_floor_bottom_left, EAST))
		var/obj/item/bodypart/old_arm = victim.get_bodypart(BODY_ZONE_R_ARM)
		var/obj/item/bodypart/r_arm/item_attack_embed_test/arm = new
		arm.replace_limb(victim, TRUE)
		if(old_arm)
			qdel(old_arm)
		var/obj/item/rogueweapon/huntingknife/knife = new(attacker.loc)
		TEST_ASSERT(can_embed(knife), "test knife cannot embed")
		attacker.put_in_active_hand(knife)
		attacker.used_intent = attacker.a_intent
		attacker.zone_selected = BODY_ZONE_R_ARM
		victim.Unconscious(20 SECONDS)
		INVOKE_ASYNC(src, PROC_REF(swing), knife, victim, attacker)
		for(var/i in 1 to 20)
			if(GLOB.item_attack_embed_arm_hit || swing_done)
				break
			sleep(1)
		TEST_ASSERT(GLOB.item_attack_embed_arm_hit, "the knife never hit the test arm")
		TEST_ASSERT(!swing_done, "the swing returned without waiting on the embed")
		qdel(attacker)
		sleep(1.5 SECONDS)
		for(var/datum/thing as anything in list(attacker, victim, knife))
			if(!QDELETED(thing))
				qdel(thing)
	TEST_ASSERT_EQUAL(bt_sync_runtimes - runtimes_before, 0, "runtime errors after the attacker was deleted during the embed wait")
