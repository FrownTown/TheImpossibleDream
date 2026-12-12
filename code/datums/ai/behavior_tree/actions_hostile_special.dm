#define AIBLK_MINION_MODE 12446035
#define AIBLK_MINION_PASS 12539109
#define AIBLK_RAT_SUMMONING 5498600
#define AIBLK_ABYSSAL_RETALIATION 14689327
#define AIBLK_KICK_READY_AT 10289615
#define AIBLK_KICK_ACTIVE 8688322
#define AIBLK_COCOON_SEARCH_READY_AT 14979779
#define AIBLK_COCOON_READY_AT 7562286
#define AIBLK_COCOON_ACTIVE 5296481
#define AIBLK_COCOONING 9463524
#define AIBLK_COCOON_PERFORM_AT 2499924

#define AI_MINION_MODE_TRAVEL 1
#define AI_MINION_MODE_FOLLOW 2
#define AI_MINION_MODE_LEASHED 3

/datum/behavior_tree/node/action/minion
	my_action = /bt_action/minion

/datum/behavior_tree/node/action/minion/mirespider
	my_action = /bt_action/minion/mirespider

/bt_action/minion/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(blackboard[AIBLK_MINION_PASS] != root.think_pass)
		blackboard[AIBLK_MINION_PASS] = root.think_pass
		var/planned = plan(user, root, blackboard)
		if(planned != NODE_RUNNING)
			return planned
	switch(blackboard[AIBLK_MINION_MODE])
		if(AI_MINION_MODE_TRAVEL)
			return travel(user, root, blackboard)
		if(AI_MINION_MODE_FOLLOW, AI_MINION_MODE_LEASHED)
			return follow(user, root, blackboard)
	return NODE_FAILURE

/bt_action/minion/proc/plan(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(SHOULD_RESIST(user) || has_threat(blackboard))
		abort(user, blackboard)
		return NODE_FAILURE
	if(blackboard[BB_TRAVEL_DESTINATION])
		blackboard[AIBLK_MINION_MODE] = AI_MINION_MODE_TRAVEL
		return NODE_RUNNING
	var/mob/following = blackboard[BB_FOLLOW_TARGET]
	if(!following)
		abort(user, blackboard)
		return NODE_FAILURE
	if(get_dist(user, following) > 12)
		root.clear_blackboard_key(BB_FOLLOW_TARGET)
		abort(user, blackboard)
		return NODE_SUCCESS
	blackboard[AIBLK_MINION_MODE] = AI_MINION_MODE_FOLLOW
	return NODE_RUNNING

/bt_action/minion/proc/has_threat(list/blackboard)
	var/mob/living/threat = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(threat) || QDELETED(threat) || threat.stat == DEAD)
		threat = blackboard[BB_HIGHEST_THREAT_MOB]
	return isliving(threat) && !QDELETED(threat) && threat.stat != DEAD

/bt_action/minion/proc/lost_leader(mob/following)
	return FALSE

/bt_action/minion/proc/travel(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/destination = blackboard[BB_TRAVEL_DESTINATION]
	if(QDELETED(destination))
		abort(user, blackboard)
		return NODE_FAILURE
	if(get_dist(user, destination) > 0)
		if(root.move_destination != destination || !length(root.path))
			user.set_ai_path_to(destination)
		return NODE_RUNNING
	abort(user, blackboard)
	return NODE_SUCCESS

/bt_action/minion/proc/follow(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/mob/following = blackboard[BB_FOLLOW_TARGET]
	if(QDELETED(following) || (blackboard[AIBLK_MINION_MODE] == AI_MINION_MODE_LEASHED && lost_leader(following)))
		abort(user, blackboard)
		return NODE_FAILURE
	if(get_dist(user, following) > 1)
		if(root.move_destination != following || !length(root.path))
			user.set_ai_path_to(following)
	else if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/minion/abort(mob/living/user, list/blackboard)
	var/mode = blackboard[AIBLK_MINION_MODE]
	if(!mode)
		return
	blackboard -= AIBLK_MINION_MODE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(!root)
		return
	if(mode == AI_MINION_MODE_TRAVEL)
		root.clear_blackboard_key(BB_TRAVEL_DESTINATION)
	if(root.path || root.move_destination)
		user.clear_ai_path()

/bt_action/minion/mirespider/plan(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/obeys = !SHOULD_RESIST(user) && !has_threat(blackboard)
	if(blackboard[BB_TRAVEL_DESTINATION])
		blackboard[AIBLK_MINION_MODE] = AI_MINION_MODE_TRAVEL
		return NODE_RUNNING
	var/mob/following = blackboard[BB_FOLLOW_TARGET]
	if(obeys && following && get_dist(user, following) > 12)
		root.clear_blackboard_key(BB_FOLLOW_TARGET)
		abort(user, blackboard)
		return NODE_SUCCESS
	if(!following)
		abort(user, blackboard)
		return NODE_FAILURE
	if(istype(following, /mob/living/simple_animal/hostile/rogue/mirespider_lurker))
		var/mob/living/simple_animal/hostile/rogue/mirespider_lurker/lurker = following
		lurker.add_follower(user)
	if(lost_leader(following) || get_dist(user, following) > 12)
		root.clear_blackboard_key(BB_FOLLOW_TARGET)
		abort(user, blackboard)
		return NODE_SUCCESS
	blackboard[AIBLK_MINION_MODE] = obeys ? AI_MINION_MODE_FOLLOW : AI_MINION_MODE_LEASHED
	return NODE_RUNNING

/bt_action/minion/mirespider/lost_leader(mob/following)
	return following.stat == DEAD || following.ai_bb_get(BB_BASIC_MOB_CURRENT_TARGET)

/datum/behavior_tree/node/action/summon_rat
	my_action = /bt_action/summon_rat

/bt_action/summon_rat
	interruptible = FALSE
	var/summon_windup = 0.5 SECONDS

/bt_action/summon_rat/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_RAT_SUMMONING])
		return NODE_RUNNING
	if(blackboard[AIBLK_TARGET_UNPLANNED] || QDELETED(blackboard[BB_BASIC_MOB_CURRENT_TARGET]) || !blackboard[BB_RAT_SUMMON_READY])
		return NODE_FAILURE
	if(user.doing)
		return NODE_RUNNING
	if(user.buckled || user.incapacitated())
		return NODE_SUCCESS
	user.ai_root.set_blackboard_key(BB_RAT_SUMMON_READY, FALSE)
	blackboard[AIBLK_RAT_SUMMONING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(summon), user)
	return NODE_RUNNING

/bt_action/summon_rat/proc/summon(mob/living/simple_animal/summoner)
	if(do_after(summoner, summon_windup))
		summoner.visible_message(span_danger("<b>[summoner]</b> lets out a sickening screech, calling forth reinforcements!"))
		playsound(summoner, 'sound/magic/slimesquish.ogg', 75, TRUE)
		var/turf/origin = get_turf(summoner)
		var/turf/spawn_turf
		var/list/dirs = GLOB.alldirs.Copy()
		while(length(dirs))
			var/turf/candidate = get_step(origin, pick_n_take(dirs))
			if(candidate && !candidate.is_blocked_turf(exclude_mobs = TRUE))
				spawn_turf = candidate
				break
		if(!spawn_turf)
			spawn_turf = origin
		new /obj/effect/temp_visual/hunting_phantom(spawn_turf, /mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead/summoned, null, 5 SECONDS)
	else if(!QDELETED(summoner) && summoner.ai_root)
		summoner.ai_root.set_blackboard_key(BB_RAT_SUMMON_READY, TRUE)
	if(QDELETED(summoner) || !summoner.ai_root)
		return
	summoner.ai_root.blackboard -= AIBLK_RAT_SUMMONING

/proc/abyssal_target_lost(mob/living/simple_animal/hostile/rogue/dreamfiend/dreamfiend, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = dreamfiend.ai_root
	if(!root)
		return
	var/mob/lost_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	var/mob/main_target = blackboard[BB_MAIN_TARGET]
	root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	if(main_target && lost_target != main_target && main_target.stat == CONSCIOUS)
		dreamfiend.blink_to_target(lost_target)
		root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, main_target)
	else if(!main_target || main_target.stat != CONSCIOUS)
		INVOKE_ASYNC(dreamfiend, TYPE_PROC_REF(/mob/living/simple_animal/hostile/rogue/dreamfiend, return_to_abyssor))

/datum/behavior_tree/node/action/blink_if_far
	my_action = /bt_action/blink_if_far

/bt_action/blink_if_far/evaluate(mob/living/simple_animal/hostile/rogue/dreamfiend/user, atom/target, list/blackboard)
	var/mob/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(!current_target || get_dist(user, current_target) <= 5)
		return NODE_FAILURE
	return user.blink_to_target(current_target) ? NODE_SUCCESS : NODE_FAILURE

/datum/behavior_tree/node/action/melee/abyssal
	my_action = /bt_action/melee/abyssal

/bt_action/melee/abyssal/begin_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/retaliation_count = blackboard[BB_RETALIATE_ATTACKS_LEFT]
	blackboard[AIBLK_ABYSSAL_RETALIATION] = retaliation_count
	if(retaliation_count <= 0)
		root.set_blackboard_key(BB_RETALIATE_ATTACKS_LEFT, 2)
	return ..()

/bt_action/melee/abyssal/resolve_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	. = ..()
	if(QDELETED(user) || !user.ai_root)
		return
	retaliate_strike(user, user.ai_root, user.ai_root.blackboard)

/bt_action/melee/abyssal/proc/retaliate_strike(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/retaliation_count = blackboard[AIBLK_ABYSSAL_RETALIATION]
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target))
		abort(user, blackboard)
		return
	var/atom/hiding_target = targetting_datum.find_hidden_mobs(user, current_target)
	root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_target)
	if(length(user.possible_a_intents))
		user.a_intent = pick(user.possible_a_intents)
	if(hiding_target)
		user.ClickOn(hiding_target, list())
	else
		if(world.time >= blackboard[BB_RETALIATE_COOLDOWN])
			root.set_blackboard_key(BB_RETALIATE_ATTACKS_LEFT, max(retaliation_count - 1, 0))
			root.set_blackboard_key(BB_RETALIATE_COOLDOWN, world.time + 2 SECONDS)
		user.ClickOn(current_target, list())
	if(QDELETED(user) || user.ai_root != root)
		return
	if(prob(sidestep_chance))
		if(user.stat == DEAD)
			return
		user.combat_sidestep(current_target, null, sidestep_seeks_flank)
	if(retaliation_count <= 0)
		root.clear_blackboard_key(BB_BASIC_MOB_RETALIATE_LIST)
		root.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, blackboard[BB_MAIN_TARGET])

/bt_action/melee/abyssal/abort(mob/living/user, list/blackboard)
	..()
	abyssal_target_lost(user, blackboard)

/datum/behavior_tree/node/action/kick
	my_action = /bt_action/kick

/bt_action/kick/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/current_target = blackboard[BB_BASIC_MOB_CURRENT_TARGET]
	if(blackboard[AIBLK_TARGET_UNPLANNED] || QDELETED(current_target))
		abort(user, blackboard)
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	blackboard[AIBLK_KICK_ACTIVE] = TRUE
	var/atom/approach = blackboard[BB_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION] || current_target
	if(get_dist(user, approach) > 1 || !user.CanReach(approach))
		if(root.move_destination != approach || !length(root.path))
			user.set_ai_path_to(approach)
		return NODE_RUNNING
	if(root.path || root.move_destination)
		user.clear_ai_path()
	if(user.doing || (blackboard[AIBLK_KICK_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	blackboard[AIBLK_KICK_READY_AT] = world.time + 20 SECONDS
	if(!ishuman(current_target))
		blackboard -= AIBLK_KICK_ACTIVE
		return NODE_SUCCESS
	var/datum/targetting_datum/targetting_datum = blackboard[BB_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target))
		abort(user, blackboard)
		return NODE_SUCCESS
	blackboard -= AIBLK_KICK_ACTIVE
	INVOKE_ASYNC(src, PROC_REF(kick), user, current_target)
	return NODE_SUCCESS

/bt_action/kick/proc/kick(mob/living/user, mob/living/carbon/human/target)
	user.do_attack_animation(target, ATTACK_EFFECT_DISARM)
	playsound(target, 'sound/combat/hits/kick/kick.ogg', 100, TRUE, -1)
	var/turf/target_oldturf = target.loc
	var/shove_dir = get_dir(user.loc, target_oldturf)
	var/turf/target_shove_turf = get_step(target.loc, shove_dir)
	var/mob/living/target_collateral_mob
	var/obj/structure/table/target_table
	var/shove_blocked = FALSE
	var/stander = TRUE
	if(!(target.mobility_flags & MOBILITY_STAND))
		stander = FALSE
	target_collateral_mob = locate(/mob/living) in target_shove_turf.contents
	if(target_collateral_mob)
		if(stander)
			shove_blocked = TRUE
	else
		target.Move(target_shove_turf, shove_dir)
		if(get_turf(target) == target_oldturf)
			if(stander)
				target_table = has_table_surface(target_shove_turf.contents)
				shove_blocked = TRUE
		else
			if((stander && target.stamina >= target.max_stamina) || target.IsOffBalanced())
				target.Knockdown(target.IsOffBalanced() ? SHOVE_KNOCKDOWN_SOLID : 100)
				target.drop_all_held_items()
				target.visible_message(span_danger("[user.name] charges [target.name], knocking them down!"),
				span_danger("I'm knocked down from a devastating leg swipe by the [user.name]!"), span_hear("I hear aggressive clacking followed by a loud thud!"), COMBAT_MESSAGE_RANGE, user)
				log_combat(user, target, "kicked", "knocking them down")
	if(shove_blocked && !target.is_shove_knockdown_blocked() && !target.buckled)
		var/directional_blocked = FALSE
		if(shove_dir in GLOB.cardinals)
			var/turf/target_turf = get_turf(target)
			for(var/obj/border in target_turf)
				if(border.flags_1 & ON_BORDER_1 && border.dir == shove_dir && border.density)
					directional_blocked = TRUE
					break
			if(target_turf != target_shove_turf)
				for(var/obj/border in target_shove_turf)
					if(border.flags_1 & ON_BORDER_1 && border.dir == turn(shove_dir, 180) && border.density)
						directional_blocked = TRUE
						break
		if((!target_table && !target_collateral_mob) || directional_blocked)
			target.Knockdown(SHOVE_KNOCKDOWN_SOLID)
			target.drop_all_held_items()
			target.visible_message(span_danger("[user.name] charges [target.name], knocking them down!"),
			span_danger("I'm knocked down from a devastating leg swipe by the [user.name]!"), span_hear("I hear aggressive clacking followed by a loud thud!"), COMBAT_MESSAGE_RANGE, user)
			log_combat(user, target, "kicked", "knocking them down")
		else if(target_table)
			target.Knockdown(SHOVE_KNOCKDOWN_TABLE)
			target.drop_all_held_items()
			target.visible_message(span_danger("[user.name] charges [target.name] onto \the [target_table]!"),
			span_danger("I'm knocked down from a devastating leg swipe by the [user.name]!"), span_hear("I hear aggressive clacking followed by a loud thud!"), COMBAT_MESSAGE_RANGE, user)
			target.throw_at(target_table, 1, 1, null, FALSE)
			log_combat(user, target, "kicked", "onto [target_table] (table)")
		else if(target_collateral_mob)
			target.Knockdown(SHOVE_KNOCKDOWN_HUMAN)
			target.drop_all_held_items()
			target_collateral_mob.Knockdown(SHOVE_KNOCKDOWN_COLLATERAL)
			target.visible_message(span_danger("[user.name] charges [target.name] into [target_collateral_mob.name]!"),
			span_danger("I'm knocked down from a devastating leg swipe by the [user.name]!"), span_hear("I hear aggressive clacking followed by a loud thud!"), COMBAT_MESSAGE_RANGE, user)
			log_combat(user, target, "kicked", "into [target_collateral_mob.name]")
	else
		target.visible_message(span_danger("[user.name] charges [target.name]!"),
		span_danger("I'm knocked down from a devastating leg swipe by the [user.name]!"), span_hear("I hear aggressive clacking followed by a loud thud!"), COMBAT_MESSAGE_RANGE, user)
		log_combat(user, target, "kicked")
	var/obj/item/bodypart/affecting = target.get_bodypart(BODY_ZONE_CHEST)
	var/armor_block = target.run_armor_check(BODY_ZONE_CHEST, "blunt", blade_dulling = BCLASS_BLUNT)
	var/damage = 50
	if(!target.apply_damage(target.armor_reduced_damage(damage, armor_block, null), UNARMED_ATTACK, affecting, 0))
		target.next_attack_msg += VISMSG_ARMOR_BLOCKED
	else
		affecting.bodypart_attacked_by(BCLASS_BLUNT, damage, user, BODY_ZONE_CHEST)
	playsound(target, 'sound/combat/hits/kick/kick.ogg', 100, TRUE, -1)
	target.lastattacker = user.real_name
	target.lastattackerckey = user.ckey
	target.lastattacker_weakref = WEAKREF(user)
	if(target.mind)
		target.mind.attackedme[user.real_name] = world.time
	user.stamina_add(15)
	target.forcesay(GLOB.hit_appends)

/bt_action/kick/abort(mob/living/user, list/blackboard)
	if(!blackboard[AIBLK_KICK_ACTIVE])
		return
	blackboard -= AIBLK_KICK_ACTIVE
	if(user.ai_root?.path || user.ai_root?.move_destination)
		user.clear_ai_path()
	abyssal_target_lost(user, blackboard)

/datum/behavior_tree/node/decorator/service/find_cocoon_target
	interval = 0
	var/vision_range = 6

/datum/behavior_tree/node/decorator/service/find_cocoon_target/evaluate(mob/living/npc, atom/target, list/blackboard)
	service_tick(npc, blackboard)
	return child.evaluate(npc, target, blackboard)

/datum/behavior_tree/node/decorator/service/find_cocoon_target/service_tick(mob/living/npc, list/blackboard)
	if(!QDELETED(blackboard[BB_BASIC_MOB_COCOON_TARGET]))
		return FALSE
	if(npc.doing || (blackboard[AIBLK_COCOON_SEARCH_READY_AT] || 0) > world.time)
		return FALSE
	var/mob/living/found = search(npc)
	if(!found)
		blackboard[AIBLK_COCOON_SEARCH_READY_AT] = world.time + 60 SECONDS
		return FALSE
	var/datum/behavior_tree/node/parallel/root/root = npc.ai_root
	root.set_blackboard_key(BB_BASIC_MOB_COCOON_TARGET, found)
	blackboard[AIBLK_COCOON_READY_AT] = next_plan_pass(world.time + world.tick_lag)
	blackboard[AIBLK_COCOON_SEARCH_READY_AT] = world.time + 20 SECONDS
	root.cancel_actions()
	return FALSE

/datum/behavior_tree/node/decorator/service/find_cocoon_target/proc/search(mob/living/npc)
	var/list/found = list()
	for(var/mob/living/carbon/candidate in oview(vision_range, npc))
		if(istype(candidate.loc, /obj/structure/spider/cocoon))
			continue
		if(candidate.stat == DEAD)
			continue
		if(npc.faction_check_mob(candidate, FALSE))
			continue
		if(!candidate.stat && candidate.getBruteLoss() <= 500)
			continue
		found |= candidate
	if(length(found))
		return pick(found)

/datum/behavior_tree/node/action/cocoon_target
	my_action = /bt_action/converted_cocoon_target

/bt_action/converted_cocoon_target
	interruptible = FALSE

/bt_action/converted_cocoon_target/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_COCOONING])
		return NODE_RUNNING
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/mob/living/victim = blackboard[BB_BASIC_MOB_COCOON_TARGET]
	if(!blackboard[AIBLK_COCOON_ACTIVE])
		if(QDELETED(victim))
			root.clear_blackboard_key(BB_BASIC_MOB_COCOON_TARGET)
			return NODE_FAILURE
		if((blackboard[AIBLK_COCOON_READY_AT] || 0) > world.time)
			return NODE_FAILURE
		if(ismob(victim) && user.faction_check_mob(victim, FALSE))
			root.clear_blackboard_key(BB_BASIC_MOB_COCOON_TARGET)
			return NODE_FAILURE
		if(user.doing)
			return NODE_FAILURE
		if(!isliving(victim))
			return NODE_SUCCESS
		blackboard[AIBLK_COCOON_ACTIVE] = TRUE
	if(QDELETED(victim) || !isliving(victim))
		finish(user, root, blackboard)
		return NODE_SUCCESS
	if(get_dist(user, victim) > 1 || !user.CanReach(victim))
		if(root.move_destination != victim || !length(root.path))
			user.set_ai_path_to(victim)
		return NODE_RUNNING
	if(root.path || root.move_destination)
		user.clear_ai_path()
	if(user.doing || (blackboard[AIBLK_COCOON_PERFORM_AT] || 0) > world.time)
		return NODE_RUNNING
	if(istype(victim.loc, /obj/structure/spider/cocoon))
		finish(user, root, blackboard)
		return NODE_SUCCESS
	if(!victim.stat)
		blackboard[AIBLK_COCOON_PERFORM_AT] = world.time + 1 SECONDS
		return NODE_RUNNING
	blackboard[AIBLK_COCOONING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(wrap), user, victim)
	return NODE_RUNNING

/bt_action/converted_cocoon_target/proc/wrap(mob/living/user, mob/living/victim)
	var/wrapped = FALSE
	if(do_after(user, 5 SECONDS, FALSE, victim))
		wrapped = TRUE
		if(!istype(victim.loc, /obj/structure/spider/cocoon))
			var/obj/structure/spider/cocoon/cocoon = new(get_turf(victim))
			victim.forceMove(cocoon)
			victim.apply_status_effect(/datum/status_effect/buff/healing/spider_cocoon, 0.25)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	blackboard -= AIBLK_COCOONING
	blackboard[AIBLK_COCOON_PERFORM_AT] = world.time + 1 SECONDS
	if(wrapped)
		finish(user, user.ai_root, blackboard)

/bt_action/converted_cocoon_target/proc/finish(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	blackboard -= AIBLK_COCOON_ACTIVE
	root.clear_blackboard_key(BB_BASIC_MOB_COCOON_TARGET)
	if(root.path || root.move_destination)
		user.clear_ai_path()

/bt_action/converted_cocoon_target/abort(mob/living/user, list/blackboard)
	if(!blackboard[AIBLK_COCOON_ACTIVE] || !user.ai_root)
		return
	finish(user, user.ai_root, blackboard)

/datum/behavior_tree/node/action/melee/mimic
	my_action = /bt_action/melee/mimic

/bt_action/melee/mimic/abort(mob/living/user, list/blackboard)
	..()
	if(!user.ai_root)
		return
	user.ai_root.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/mimic_pawn = user
	if(istype(mimic_pawn))
		mimic_pawn.disguise()

/datum/behavior_tree/node/action/find/dead_bodies/mimic
	my_action = /bt_action/find/dead_bodies/mimic

/bt_action/find/dead_bodies/mimic
	search_range = 2

/bt_action/find/dead_bodies/mimic/found_atom(mob/living/user, atom/found, list/blackboard)
	..()
	user.icon_state = "mimicopen"

/datum/behavior_tree/node/action/eat/dead_body/mimic
	my_action = /bt_action/eat/dead_body/mimic

/bt_action/eat/dead_body/mimic/abort(mob/living/user, list/blackboard)
	..()
	var/mob/living/simple_animal/hostile/hostile_pawn = user
	if(istype(hostile_pawn) && !hostile_pawn.stat)
		INVOKE_ASYNC(hostile_pawn, TYPE_PROC_REF(/mob/living/simple_animal/hostile, Aggro))

/datum/behavior_tree/node/sequence/converted_corpse_scavenge/mimic
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies/mimic,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body/mimic,
	)

#undef AI_MINION_MODE_TRAVEL
#undef AI_MINION_MODE_FOLLOW
#undef AI_MINION_MODE_LEASHED
