// ==============================================================================
// ROGUETOWN BEHAVIOR TREES
// ==============================================================================

// ------------------------------------------------------------------------------
// NODE ACTIONS
// ------------------------------------------------------------------------------

/datum/behavior_tree/node/action/pick_best_target

	my_action = /bt_action/pick_best_target

/datum/behavior_tree/node/action/switch_to_aggressor

	my_action = /bt_action/switch_to_aggressor

/datum/behavior_tree/node/action/set_movement_target

	my_action = /bt_action/set_movement_target

/datum/behavior_tree/node/action/check_path_progress

	my_action = /bt_action/check_path_progress

/datum/behavior_tree/node/action/face_target

	my_action = /bt_action/face_target

/datum/behavior_tree/node/action/do_melee_attack

	my_action = /bt_action/do_melee_attack

/datum/behavior_tree/node/action/do_ranged_attack

	my_action = /bt_action/do_ranged_attack

/datum/behavior_tree/node/action/clear_target

	my_action = /bt_action/clear_target

/datum/behavior_tree/node/action/has_valid_target

	my_action = /bt_action/has_valid_target

/datum/behavior_tree/node/action/maintain_distance

	my_action = /bt_action/maintain_distance

/datum/behavior_tree/node/action/flee_target

	my_action = /bt_action/flee_target

/datum/behavior_tree/node/action/target_in_range

	my_action = /bt_action/target_in_range

/datum/behavior_tree/node/action/idle_wander

	my_action = /bt_action/idle_wander

/datum/behavior_tree/node/action/idle_chatter
	my_action = /bt_action/idle_chatter

/datum/behavior_tree/node/action/try_ranged_attack
	my_action = /bt_action/do_ranged_attack/passthrough

/datum/behavior_tree/node/action/keep_distance
	my_action = /bt_action/keep_distance

/datum/behavior_tree/node/action/move_to_target

	my_action = /bt_action/move_to_target

/datum/behavior_tree/node/action/move_to_destination

	my_action = /bt_action/move_to_destination

/datum/behavior_tree/node/action/find_food

	my_action = /bt_action/find_food

/datum/behavior_tree/node/action/eat_food

	my_action = /bt_action/eat_food

/datum/behavior_tree/node/action/check_hunger

	my_action = /bt_action/check_hunger

/datum/behavior_tree/node/action/eat_dead_body

	my_action = /bt_action/eat_dead_body

/datum/behavior_tree/node/action/find_dead_body

	my_action = /bt_action/find_dead_body

/datum/behavior_tree/node/action/destroy_path

	my_action = /bt_action/destroy_path

// ------------------------------------------------------------------------------
// SERVICES & OBSERVERS
// ------------------------------------------------------------------------------

/datum/behavior_tree/node/decorator/service/target_scanner/hostile
	search_objects = FALSE
	scan_range = 7

/datum/behavior_tree/node/decorator/service/target_scanner/hungry
	search_objects = TRUE
	scan_range = 7

/datum/behavior_tree/node/decorator/service/aggressor_manager

/datum/behavior_tree/node/decorator/observer/aggressor_reaction
	observed_signal = COMSIG_AI_ATTACKED

/datum/behavior_tree/node/decorator/observer/pain_crit

/datum/behavior_tree/node/action/flee_while_injured
	my_action = /bt_action/flee_target/injured

/datum/behavior_tree/node/decorator/observer/self_preservation/injury_flee_wrapper
	reaction = TRUE
	child = /datum/behavior_tree/node/action/flee_while_injured

/datum/behavior_tree/node/decorator/service/lamia_sneak
	interval = 3 SECONDS

/datum/behavior_tree/node/decorator/service/lamia_sneak/service_tick(mob/living/npc, list/blackboard)
	var/mob/living/simple_animal/hostile/retaliate/rogue/lamia/L = npc
	if(!istype(L)) return
	if(L.sneaking || world.time < L.sneak_cooldown) return
	var/turf/T = get_turf(L)
	if(!T) return
	if(T.get_lumcount() < SHADOW_SPECIES_LIGHT_THRESHOLD)
		L.sneak_now()

// ------------------------------------------------------------------------------
// SUB-TREES (SEQUENCES & SELECTORS)
// ------------------------------------------------------------------------------

// TARGET ACQUISITION
/datum/behavior_tree/node/selector/acquire_target
	my_nodes = list(
		/datum/behavior_tree/node/decorator/progress_validator/target_persistence/simple_has_target_wrapped,
		/datum/behavior_tree/node/action/switch_to_aggressor,
		/datum/behavior_tree/node/action/pick_best_target
	)

/datum/behavior_tree/node/decorator/progress_validator/target_persistence/simple_has_target_wrapped
	child = /datum/behavior_tree/node/action/has_valid_target
	persistence_time = 4 SECONDS

// ATTACK SEQUENCE
/datum/behavior_tree/node/sequence/attack_sequence
	my_nodes = list(
		/datum/behavior_tree/node/action/face_target,
		/datum/behavior_tree/node/action/target_in_range,
		/datum/behavior_tree/node/action/do_melee_attack
	)

// ENGAGE TARGET
/datum/behavior_tree/node/selector/engage_target
	my_nodes = list(
		/datum/behavior_tree/node/action/keep_distance,
		/datum/behavior_tree/node/sequence/attack_sequence,
		/datum/behavior_tree/node/action/try_ranged_attack,
		/datum/behavior_tree/node/action/move_to_target,
		/datum/behavior_tree/node/sequence/simple_pursue_search
	)

// Pursue/Search Sequence
/datum/behavior_tree/node/sequence/simple_pursue_search
	my_nodes = list(
		/datum/behavior_tree/node/decorator/timeout/simple_pursue_last_known,
		/datum/behavior_tree/node/decorator/timeout/simple_search_area_wrapped
	)

/datum/behavior_tree/node/action/simple_animal_pursue_last_known_action
	my_action = /bt_action/simple_animal_pursue_last_known

/datum/behavior_tree/node/action/simple_animal_search_area_action
	my_action = /bt_action/simple_animal_search_area

/datum/behavior_tree/node/decorator/timeout/simple_pursue_last_known
	child = /datum/behavior_tree/node/action/simple_animal_pursue_last_known_action
	limit = 10 SECONDS

/datum/behavior_tree/node/decorator/timeout/simple_search_area_wrapped
	child = /datum/behavior_tree/node/action/simple_animal_search_area_action
	limit = 10 SECONDS

// COMBAT LOOP
/datum/behavior_tree/node/sequence/combat
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/selector/engage_target
	)

// IDLE LOOP
/datum/behavior_tree/node/sequence/idle
	my_nodes = list(
		/datum/behavior_tree/node/action/idle_chatter,
		/datum/behavior_tree/node/action/idle_wander
	)

// SCAVENGE LOOP
/datum/behavior_tree/node/sequence/scavenge
	my_nodes = list(
		/datum/behavior_tree/node/action/check_hunger,
		/datum/behavior_tree/node/action/find_food,
		/datum/behavior_tree/node/action/eat_food
	)

/datum/behavior_tree/node/sequence/corpse_scavenge
	my_nodes = list(
		/datum/behavior_tree/node/action/find_dead_body,
		/datum/behavior_tree/node/action/eat_dead_body
	)

// ------------------------------------------------------------------------------
// SPECIALIZED SEQUENCES
// ------------------------------------------------------------------------------

/datum/behavior_tree/node/selector/attack_choice_direbear
	my_nodes = list(
		/datum/behavior_tree/node/action/use_ability,
		/datum/behavior_tree/node/action/do_melee_attack
	)

/datum/behavior_tree/node/sequence/attack_sequence_direbear
	my_nodes = list(
		/datum/behavior_tree/node/action/target_in_range,
		/datum/behavior_tree/node/selector/attack_choice_direbear
	)

/datum/behavior_tree/node/selector/engage_target_direbear
	my_nodes = list(
		/datum/behavior_tree/node/sequence/attack_sequence_direbear,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_direbear
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_direbear_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_direbear_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_direbear

/datum/behavior_tree/node/selector/engage_target_ranged
	my_nodes = list(
		/datum/behavior_tree/node/action/do_ranged_attack,
		/datum/behavior_tree/node/sequence/attack_sequence, // Fallback
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_ranged
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_ranged_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_ranged_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_ranged

/datum/behavior_tree/node/sequence/idle_mimic
	my_nodes = list(
		/datum/behavior_tree/node/action/mimic_disguise,
		/datum/behavior_tree/node/action/pick_best_target
	)

/datum/behavior_tree/node/sequence/combat_mimic
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/action/mimic_undisguise,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_mimic_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_mimic_wrapped
	child = /datum/behavior_tree/node/selector/engage_target

/datum/behavior_tree/node/action/maintain_distance_hold2
	my_action = /bt_action/maintain_distance/hold2

/datum/behavior_tree/node/action/target_in_range_reach2
	my_action = /bt_action/target_in_range/reach2

/datum/behavior_tree/node/sequence/attack_sequence_spacing
	my_nodes = list(
		/datum/behavior_tree/node/action/maintain_distance_hold2,
		/datum/behavior_tree/node/action/target_in_range_reach2,
		/datum/behavior_tree/node/action/do_melee_attack
	)

/datum/behavior_tree/node/selector/engage_target_skeleton
	my_nodes = list(
		/datum/behavior_tree/node/sequence/attack_sequence,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/selector/engage_target_skeleton_spear
	my_nodes = list(
		/datum/behavior_tree/node/sequence/attack_sequence_spacing,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_skeleton
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_skeleton_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_skeleton_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_skeleton

/datum/behavior_tree/node/sequence/combat_skeleton_spear
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_skeleton_spear_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_skeleton_spear_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_skeleton_spear

/datum/behavior_tree/node/selector/engage_target_orc
	my_nodes = list(
		/datum/behavior_tree/node/sequence/attack_sequence,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_orc
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/action/call_reinforcements,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_orc_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_orc_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_orc

/datum/behavior_tree/node/selector/engage_target_orc_spear
	my_nodes = list(
		/datum/behavior_tree/node/sequence/attack_sequence_spacing,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_orc_spear
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_orc_spear_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_orc_spear_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_orc_spear

/datum/behavior_tree/node/sequence/combat_volf
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/converted_call_reinforcements,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/circler,
	)

// ------------------------------------------------------------------------------
// HOSTILE TREES
// ------------------------------------------------------------------------------

// GENERIC HOSTILE
/datum/behavior_tree/node/selector/generic_hostile_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/hostile_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/hostile_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/hostile_chatter

/datum/behavior_tree/node/decorator/service/chatter/hostile_chatter
	child = /datum/behavior_tree/node/selector/generic_hostile_tree_logic

/datum/behavior_tree/node/selector/generic_hostile_tree_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/self_preservation/flee_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/idle
	)

/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper
	reaction = TRUE
	child = /datum/behavior_tree/node/action/clear_target // Force re-eval

/datum/behavior_tree/node/decorator/observer/self_preservation/flee_wrapper
	reaction = TRUE
	child = /datum/behavior_tree/node/action/flee_target // Run away!

/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper
	reaction = TRUE
	child = /datum/behavior_tree/node/action/destroy_path

// GENERIC HUNGRY HOSTILE
/datum/behavior_tree/node/selector/generic_hungry_hostile_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hungry
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/hungry_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/hungry_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/hungry_chatter

/datum/behavior_tree/node/decorator/service/chatter/hungry_chatter
	child = /datum/behavior_tree/node/selector/generic_hungry_logic

/datum/behavior_tree/node/selector/generic_hungry_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/corpse_scavenge,
		/datum/behavior_tree/node/sequence/idle
	)

// GENERIC FRIENDLY (Just needs aggressor manager maybe? Or minimal scanner)
// Friendly usually means "defends owner" or "flees" or "wanders"
/datum/behavior_tree/node/selector/generic_friendly_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile // Scan for threats
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/friendly_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/friendly_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/friendly_chatter

/datum/behavior_tree/node/decorator/service/chatter/friendly_chatter
	child = /datum/behavior_tree/node/selector/generic_friendly_logic

/datum/behavior_tree/node/selector/generic_friendly_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/idle
	)

// ------------------------------------------------------------------------------
// SPECIALIZED TREES (WRAPPED)
// ------------------------------------------------------------------------------

// DIREBEAR

/datum/behavior_tree/node/decorator/service/aggressor_manager/direbear_wrapper
	child = /datum/behavior_tree/node/selector/direbear_logic

/datum/behavior_tree/node/selector/direbear_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_direbear,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/idle
	)

// DEEPONE MELEE
/datum/behavior_tree/node/selector/deepone_melee_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/deepone_melee_logic
	converted_from = /datum/ai_controller/deepone
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/deepone_melee_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_bash_melee,
		/datum/behavior_tree/node/selector/appended_tails,
	)

// DEEPONE RANGED

/datum/behavior_tree/node/decorator/service/aggressor_manager/deepone_ranged_wrapper
	child = /datum/behavior_tree/node/selector/deepone_ranged_logic

/datum/behavior_tree/node/selector/deepone_ranged_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_ranged,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// HAUNT

/datum/behavior_tree/node/decorator/service/aggressor_manager/haunt_wrapper
	child = /datum/behavior_tree/node/selector/haunt_logic

/datum/behavior_tree/node/selector/haunt_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// MIMIC

/datum/behavior_tree/node/decorator/service/aggressor_manager/mimic_wrapper
	child = /datum/behavior_tree/node/selector/mimic_logic

/datum/behavior_tree/node/selector/mimic_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_mimic,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/idle_mimic
	)

// DREAMFIEND
// SKELETON
/datum/behavior_tree/node/selector/skeleton_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/skeleton_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/skeleton_wrapper
	child = /datum/behavior_tree/node/selector/skeleton_logic

/datum/behavior_tree/node/selector/skeleton_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion_follow,
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat_skeleton,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// SKELETON SPEAR

/datum/behavior_tree/node/decorator/service/aggressor_manager/skeleton_spear_wrapper
	child = /datum/behavior_tree/node/selector/skeleton_spear_logic


// ORC
/datum/behavior_tree/node/selector/orc_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/orc_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/orc_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/orc_chatter

/datum/behavior_tree/node/decorator/service/chatter/orc_chatter
	child = /datum/behavior_tree/node/selector/orc_logic

/datum/behavior_tree/node/selector/orc_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat_orc,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// ORC SPEAR/ELITE
/datum/behavior_tree/node/selector/orc_spear_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/orc_spear_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/orc_spear_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/orc_spear_chatter

/datum/behavior_tree/node/decorator/service/chatter/orc_spear_chatter
	child = /datum/behavior_tree/node/selector/orc_spear_logic

/datum/behavior_tree/node/selector/orc_spear_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat_orc_spear,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// VOLF
/datum/behavior_tree/node/selector/volf_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/volf_logic
	converted_from = /datum/ai_controller/volf
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	interesting_dist = AI_DEFAULT_INTERESTING_DIST
	max_target_distance = 14
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/volf_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/sequence/combat_volf,
		/datum/behavior_tree/node/sequence/converted_corpse_scavenge,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/appended_tails
	my_nodes = list(
		/datum/behavior_tree/node/sequence/appended_travel,
		/datum/behavior_tree/node/sequence/appended_travel/and_clear_target,
		/datum/behavior_tree/node/sequence/appended_travel/reinforce,
		/datum/behavior_tree/node/sequence/appended_travel/wander,
		/datum/behavior_tree/node/sequence/appended_deadite_migration,
	)

/datum/behavior_tree/node/sequence/combat_bash_melee
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/combat_melee
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/combat_circling
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee/circler,
	)

/datum/behavior_tree/node/selector/goat_tough_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/goat_tough_logic
	converted_from = /datum/ai_controller/goat_tough
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/goat_tough_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_circling,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/spider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/spider_logic
	converted_from = /datum/ai_controller/spider
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		BB_BASIC_MOB_TAMED = FALSE,
	)

/datum/behavior_tree/node/selector/spider_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_melee,
		/datum/behavior_tree/node/sequence/converted_corpse_scavenge,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mole_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/mole_logic
	converted_from = /datum/ai_controller/mole
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/mole_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_bash_melee,
		/datum/behavior_tree/node/sequence/converted_corpse_scavenge/mole,
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mudcrab_tree
	converted_from = /datum/ai_controller/mudcrab
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)
	my_nodes = list(
		/datum/behavior_tree/node/selector/appended_tails,
	)

// BIGRAT
/datum/behavior_tree/node/selector/bigrat_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hungry
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/bigrat_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/bigrat_wrapper
	child = /datum/behavior_tree/node/decorator/service/health_monitor/bigrat_health_wrapper

/datum/behavior_tree/node/decorator/service/health_monitor/bigrat_health_wrapper
	threshold = 0.3
	child = /datum/behavior_tree/node/decorator/service/chatter/bigrat_chatter

/datum/behavior_tree/node/decorator/service/chatter/bigrat_chatter
	child = /datum/behavior_tree/node/selector/bigrat_logic

/datum/behavior_tree/node/selector/bigrat_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/self_preservation/injury_flee_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/sequence/corpse_scavenge,
		/datum/behavior_tree/node/sequence/idle
	)

// SUMMONS (Colossus, Behemoth, etc)
// Assuming they use target scanner too (to find stuff to smash/kill)

/datum/behavior_tree/node/selector/leyline_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/leyline_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/leyline_wrapper
	child = /datum/behavior_tree/node/selector/leyline_logic

/datum/behavior_tree/node/selector/leyline_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_leyline,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

/datum/behavior_tree/node/selector/engage_target_leyline
	my_nodes = list(
		/datum/behavior_tree/node/action/leyline_teleport,
		/datum/behavior_tree/node/sequence/attack_sequence,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_leyline
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_leyline_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_leyline_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_leyline

/datum/behavior_tree/node/selector/obelisk_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/obelisk_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/obelisk_wrapper
	child = /datum/behavior_tree/node/selector/obelisk_logic

/datum/behavior_tree/node/selector/obelisk_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat_obelisk,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

/datum/behavior_tree/node/selector/engage_target_obelisk
	my_nodes = list(
		/datum/behavior_tree/node/action/obelisk_activate,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_obelisk
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_obelisk_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_obelisk_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_obelisk

// CHICKEN
// MIRESPIDER

/datum/behavior_tree/node/decorator/service/aggressor_manager/mirespider_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/mirespider_chatter

/datum/behavior_tree/node/decorator/service/chatter/mirespider_chatter
	child = /datum/behavior_tree/node/selector/mirespider_logic

/datum/behavior_tree/node/action/follow_lurker
	my_action = /bt_action/follow_target/mirespider

/datum/behavior_tree/node/selector/mirespider_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/scavenge,
		/datum/behavior_tree/node/action/follow_lurker,
		/datum/behavior_tree/node/sequence/idle
	)

// MIRESPIDER LURKER
/datum/behavior_tree/node/action/find_cocoon_target
	my_action = /bt_action/find_cocoon_target

/datum/behavior_tree/node/action/mark_cocoon_target
	my_action = /bt_action/mark_cocoon_target

/datum/behavior_tree/node/sequence/cocoon_current_target_sequence
	my_nodes = list(
		/datum/behavior_tree/node/action/mark_cocoon_target,
		/datum/behavior_tree/node/action/cocoon_target
	)

/datum/behavior_tree/node/sequence/cocoon_sequence
	my_nodes = list(
		/datum/behavior_tree/node/action/find_cocoon_target,
		/datum/behavior_tree/node/action/cocoon_target
	)

/datum/behavior_tree/node/selector/engage_target_mirespider_lurker
	my_nodes = list(
		/datum/behavior_tree/node/sequence/cocoon_current_target_sequence,
		/datum/behavior_tree/node/action/do_ranged_attack,
		/datum/behavior_tree/node/sequence/attack_sequence,
		/datum/behavior_tree/node/action/move_to_target
	)

/datum/behavior_tree/node/sequence/combat_mirespider_lurker
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/decorator/observer/target_death/engage_mirespider_lurker_wrapped
	)

/datum/behavior_tree/node/decorator/observer/target_death/engage_mirespider_lurker_wrapped
	child = /datum/behavior_tree/node/selector/engage_target_mirespider_lurker

/datum/behavior_tree/node/decorator/service/lurker_clear_followers
	interval = 2 SECONDS

/datum/behavior_tree/node/decorator/service/lurker_clear_followers/service_tick(mob/living/npc, list/blackboard)
	var/mob/living/simple_animal/hostile/rogue/mirespider_lurker/L = npc
	if(!istype(L)) return
	if(npc.ai_root.target)
		L.clear_followers_if_any()


/datum/behavior_tree/node/decorator/service/aggressor_manager/mirespider_lurker_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/mirespider_lurker_chatter

/datum/behavior_tree/node/decorator/service/chatter/mirespider_lurker_chatter
	child = /datum/behavior_tree/node/decorator/service/lurker_clear_followers/mirespider_lurker_clear_wrapper

/datum/behavior_tree/node/decorator/service/lurker_clear_followers/mirespider_lurker_clear_wrapper
	child = /datum/behavior_tree/node/selector/mirespider_lurker_logic

/datum/behavior_tree/node/selector/mirespider_lurker_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/aggressor_reaction/reaction_wrapper,
		/datum/behavior_tree/node/sequence/cocoon_sequence,
		/datum/behavior_tree/node/sequence/combat_mirespider_lurker,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// MIRESPIDER PARALYTIC

/datum/behavior_tree/node/decorator/service/aggressor_manager/mirespider_paralytic_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/mirespider_paralytic_chatter

/datum/behavior_tree/node/decorator/service/chatter/mirespider_paralytic_chatter
	child = /datum/behavior_tree/node/selector/mirespider_paralytic_logic

/datum/behavior_tree/node/selector/mirespider_paralytic_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/observer/path_blocked/smash_wrapper,
		/datum/behavior_tree/node/sequence/cocoon_sequence,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// MOSSBACK

/datum/behavior_tree/node/decorator/service/aggressor_manager/mossback_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/mossback_chatter

/datum/behavior_tree/node/decorator/service/chatter/mossback_chatter
	child = /datum/behavior_tree/node/selector/mossback_logic


// WOLF UNDEAD
/datum/behavior_tree/node/selector/wolf_undead_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/wolf_undead_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/wolf_undead_wrapper
	child = /datum/behavior_tree/node/selector/wolf_undead_logic

/datum/behavior_tree/node/selector/wolf_undead_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/combat,
		/datum/behavior_tree/node/action/deadite_migrate,
		/datum/behavior_tree/node/decorator/retry/move_to_dest_retry,
		/datum/behavior_tree/node/sequence/idle
	)

// LAMIA
/datum/behavior_tree/node/selector/lamia_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/lamia_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/lamia_wrapper
	child = /datum/behavior_tree/node/decorator/service/chatter/lamia_chatter

/datum/behavior_tree/node/decorator/service/chatter/lamia_chatter
	child = /datum/behavior_tree/node/decorator/service/lamia_sneak/lamia_sneak_wrapper

/datum/behavior_tree/node/decorator/service/lamia_sneak/lamia_sneak_wrapper
	child = /datum/behavior_tree/node/selector/generic_hostile_tree_logic

// INSANE CLOWN
/datum/behavior_tree/node/selector/insane_clown_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scanner/hostile
	child = /datum/behavior_tree/node/decorator/service/aggressor_manager/clown_wrapper

/datum/behavior_tree/node/decorator/service/aggressor_manager/clown_wrapper
	child = /datum/behavior_tree/node/selector/insane_clown_logic

/datum/behavior_tree/node/selector/insane_clown_logic
	my_nodes = list(
		/datum/behavior_tree/node/selector/acquire_target,
		/datum/behavior_tree/node/sequence/idle
	)

// ------------------------------------------------------------------------------
// HELPER NODES
// ------------------------------------------------------------------------------

/datum/behavior_tree/node/action/simple_animal_pursue_last_known_action
	my_action = /bt_action/simple_animal_pursue_last_known

/datum/behavior_tree/node/action/simple_animal_search_area_action
	my_action = /bt_action/simple_animal_search_area

/datum/behavior_tree/node/action/minion_follow
	my_action = /bt_action/minion_follow

/datum/behavior_tree/node/action/deadite_migrate
	my_action = /bt_action/deadite_migrate

/datum/behavior_tree/node/action/leyline_teleport
	my_action = /bt_action/leyline_teleport

/datum/behavior_tree/node/action/obelisk_activate
	my_action = /bt_action/obelisk_activate

/datum/behavior_tree/node/action/mimic_disguise
	my_action = /bt_action/mimic_disguise

/datum/behavior_tree/node/action/mimic_undisguise
	my_action = /bt_action/mimic_undisguise

/datum/behavior_tree/node/action/use_ability
	my_action = /bt_action/use_ability

/datum/behavior_tree/node/action/call_reinforcements
	my_action = /bt_action/call_reinforcements

/datum/behavior_tree/node/decorator/retry/move_to_dest_retry
	child = /datum/behavior_tree/node/action/move_to_destination
	cooldown = 5 SECONDS
	max_failures = 1

/datum/behavior_tree/node/decorator/fall_through

/datum/behavior_tree/node/decorator/fall_through/evaluate(mob/living/npc, atom/target, list/blackboard)
	child.evaluate(npc, target, blackboard)
	return NODE_FAILURE

/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_after_1
	child = /datum/behavior_tree/node/selector/assassin_after_1_logic

/datum/behavior_tree/node/sequence/assassin_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/abyssal,
	)

/datum/behavior_tree/node/selector/assassin_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/assassin_after_1_x_bash_combat,
	)

/datum/behavior_tree/node/selector/assassin_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/assassin_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/assassin_logic,
	)
	converted_from = /datum/ai_controller/assassin
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_RETALIATE_ATTACKS_LEFT = 0,
		BB_BASIC_MOB_RETALIATE_LIST = list(),
		BB_RETALIATE_COOLDOWN = 0,
		BB_MAIN_TARGET = null,
	)

/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_ancient_after_1
	child = /datum/behavior_tree/node/selector/assassin_ancient_after_1_logic

/datum/behavior_tree/node/sequence/assassin_ancient_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/abyssal,
	)

/datum/behavior_tree/node/selector/assassin_ancient_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/assassin_ancient_after_1_x_bash_combat,
		/datum/behavior_tree/node/action/kick,
	)

/datum/behavior_tree/node/selector/assassin_ancient_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/retaliate_scan/assassin_ancient_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/assassin_ancient_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/assassin_ancient_logic,
	)
	converted_from = /datum/ai_controller/assassin/ancient
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_RETALIATE_ATTACKS_LEFT = 0,
		BB_BASIC_MOB_RETALIATE_LIST = list(),
		BB_RETALIATE_COOLDOWN = 0,
		BB_MAIN_TARGET = null,
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_after_2
	child = /datum/behavior_tree/node/selector/dreamfiend_unbound_after_2_logic

/datum/behavior_tree/node/sequence/dreamfiend_unbound_after_2_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_after_2_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/dreamfiend_unbound_after_2_x_combat_0,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_after_2,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/dreamfiend_unbound_logic,
	)
	converted_from = /datum/ai_controller/dreamfiend_unbound
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_BASIC_MOB_RETALIATE_LIST = list(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_ancient_after_2
	child = /datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_after_2_logic

/datum/behavior_tree/node/sequence/dreamfiend_unbound_ancient_after_2_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_after_2_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/dreamfiend_unbound_ancient_after_2_x_combat_0,
		/datum/behavior_tree/node/action/kick,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/blink_if_far,
		/datum/behavior_tree/node/decorator/service/aggro_scan/dreamfiend_unbound_ancient_after_2,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/dreamfiend_unbound_ancient_logic,
	)
	converted_from = /datum/ai_controller/dreamfiend_unbound_ancient
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		BB_BASIC_MOB_RETALIATE_LIST = list(),
	)

/datum/behavior_tree/node/sequence/boar_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/boar_food_3
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/boar_lead_1
	child = /datum/behavior_tree/node/selector/boar_inner

/datum/behavior_tree/node/selector/boar_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/boar_combat_2,
		/datum/behavior_tree/node/sequence/boar_food_3,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/boar_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/boar_lead_1
	converted_from = /datum/ai_controller/boar
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/boar_undead_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/boar_undead_lead_1
	child = /datum/behavior_tree/node/selector/boar_undead_inner

/datum/behavior_tree/node/selector/boar_undead_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/boar_undead_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/boar_undead_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/boar_undead_lead_1
	converted_from = /datum/ai_controller/boar/undead
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/reiver_rider_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_rider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/reiver_rider_inner
	converted_from = /datum/ai_controller/reiver_rider
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/reiver_rider_lance_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_rider_lance_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/reiver_rider_lance_inner
	converted_from = /datum/ai_controller/reiver_rider/lance
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/reiver_crossbow_after_1
	child = /datum/behavior_tree/node/selector/reiver_crossbow_after_1_logic

/datum/behavior_tree/node/selector/reiver_crossbow_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
	)

/datum/behavior_tree/node/selector/reiver_crossbow_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/reiver_crossbow_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/reiver_crossbow_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/reiver_crossbow_logic,
	)
	converted_from = /datum/ai_controller/reiver_crossbow
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/deepone_ranged_inner
	my_nodes = list(
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/ranged,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/deepone_ranged_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/deepone_ranged_inner
	converted_from = /datum/ai_controller/deepone_ranged
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/deepone_hound_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/deepone_hound_lead_1
	child = /datum/behavior_tree/node/selector/deepone_hound_inner

/datum/behavior_tree/node/selector/deepone_hound_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/deepone_hound_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/deepone_hound_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/deepone_hound_lead_1
	converted_from = /datum/ai_controller/deepone_hound
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/direbear_combat_4
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/direbear_dead_bodies_6
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/direbear_food_7
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/direbear_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/direbear_combat_4,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/sequence/direbear_dead_bodies_6,
		/datum/behavior_tree/node/sequence/direbear_food_7,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/direbear_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/direbear_inner
	converted_from = /datum/ai_controller/direbear
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/selector/dragon_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/dragon_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/dragon_inner
	converted_from = /datum/ai_controller/dragon
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/elemental_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/elemental_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/elemental_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/elemental_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/elemental_inner
	converted_from = /datum/ai_controller/elemental
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/fae_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/fae_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/fae_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_inner
	converted_from = /datum/ai_controller/fae
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/fae_skirmisher_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_skirmisher_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_skirmisher_inner
	converted_from = /datum/ai_controller/fae/skirmisher
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/fae_skirmisher_melee_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/circling_melee,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fae_skirmisher_melee_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/fae_skirmisher_melee_inner
	converted_from = /datum/ai_controller/fae/skirmisher/melee
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/rat/fretensis_after_1
	child = /datum/behavior_tree/node/selector/fretensis_after_1_logic

/datum/behavior_tree/node/sequence/fretensis_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/fretensis_after_1_x_dead_bodies_eat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_dead_bodies_find_2
	child = /datum/behavior_tree/node/action/find/dead_bodies

/datum/behavior_tree/node/sequence/fretensis_after_1_x_food_eat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_food_find_4
	child = /datum/behavior_tree/node/action/find/food/rat

/datum/behavior_tree/node/selector/fretensis_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_combat_0,
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_dead_bodies_eat_1,
		/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_dead_bodies_find_2,
		/datum/behavior_tree/node/sequence/fretensis_after_1_x_food_eat_3,
		/datum/behavior_tree/node/decorator/fall_through/fretensis_after_1_x_food_find_4,
	)

/datum/behavior_tree/node/selector/fretensis_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/rat/fretensis_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/fretensis_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/fretensis_logic,
	)
	converted_from = /datum/ai_controller/fretensis
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/haunt_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/haunt_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/haunt_bash_combat,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/haunt_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/haunt_inner
	converted_from = /datum/ai_controller/haunt
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/headless_after_1
	child = /datum/behavior_tree/node/selector/headless_after_1_logic

/datum/behavior_tree/node/decorator/fall_through/headless_after_1_x_food_find
	child = /datum/behavior_tree/node/action/find/food

/datum/behavior_tree/node/sequence/headless_after_1_x_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/headless_after_1_x_dead_bodies_3
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/selector/headless_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/decorator/fall_through/headless_after_1_x_food_find,
		/datum/behavior_tree/node/sequence/headless_after_1_x_combat_2,
		/datum/behavior_tree/node/sequence/headless_after_1_x_dead_bodies_3,
	)

/datum/behavior_tree/node/selector/headless_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/headless_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/headless_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/headless_logic,
	)
	converted_from = /datum/ai_controller/headless
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/infernal_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/infernal_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/infernal_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/infernal_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/infernal_inner
	converted_from = /datum/ai_controller/infernal
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/infernal_harasser_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing/ranged,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/infernal_harasser_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/infernal_harasser_inner
	converted_from = /datum/ai_controller/infernal/harasser
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mimic_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/mimic,
	)

/datum/behavior_tree/node/sequence/mimic_dead_bodies_1
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies/mimic,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body/mimic,
	)

/datum/behavior_tree/node/selector/mimic_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mimic_bash_combat,
		/datum/behavior_tree/node/sequence/mimic_dead_bodies_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mimic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/mimic
	child = /datum/behavior_tree/node/selector/mimic_inner
	converted_from = /datum/ai_controller/mimic
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/minotaur_food_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/minotaur_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/spacing,
		/datum/behavior_tree/node/action/melee/static,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/minotaur_food_5,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/minotaur_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/minotaur_inner
	converted_from = /datum/ai_controller/minotaur
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mirespider_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/mirespider_food_2
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/mirespider_lead_1
	child = /datum/behavior_tree/node/selector/mirespider_inner

/datum/behavior_tree/node/selector/mirespider_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mirespider_bash_combat,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/mirespider_food_2,
		/datum/behavior_tree/node/action/minion/mirespider,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan
	child = /datum/behavior_tree/node/decorator/service/aggro_scan/mirespider_lead_1
	converted_from = /datum/ai_controller/mirespider
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_lurker_after_3
	child = /datum/behavior_tree/node/selector/mirespider_lurker_after_3_logic

/datum/behavior_tree/node/sequence/mirespider_lurker_after_3_x_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_after_3_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/cocoon_target,
		/datum/behavior_tree/node/sequence/mirespider_lurker_after_3_x_combat_1,
		/datum/behavior_tree/node/action/self_recovery,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ranged/opportunistic/mirespider_lurker,
		/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_lurker_after_3,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_lurker_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/mirespider_lurker_inner
	converted_from = /datum/ai_controller/mirespider_lurker
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/mirespider_paralytic_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_paralytic_lead_1
	child = /datum/behavior_tree/node/selector/mirespider_paralytic_inner

/datum/behavior_tree/node/selector/mirespider_paralytic_inner
	my_nodes = list(
		/datum/behavior_tree/node/action/cocoon_target,
		/datum/behavior_tree/node/sequence/mirespider_paralytic_combat_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mirespider_paralytic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/find_cocoon_target/mirespider_paralytic_lead_1
	converted_from = /datum/ai_controller/mirespider_paralytic
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/mossback_after_1
	child = /datum/behavior_tree/node/selector/mossback_after_1_logic

/datum/behavior_tree/node/sequence/mossback_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/mossback_after_1_x_food_1
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/mossback_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/mossback_after_1_x_bash_combat,
		/datum/behavior_tree/node/sequence/mossback_after_1_x_food_1,
	)

/datum/behavior_tree/node/selector/mossback_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/mossback_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/mossback_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/mossback_logic,
	)
	converted_from = /datum/ai_controller/mossback
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/primordial_after_1
	child = /datum/behavior_tree/node/selector/primordial_after_1_logic

/datum/behavior_tree/node/sequence/primordial_after_1_x_combat_4
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/primordial_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ranged/opportunistic,
		/datum/behavior_tree/node/sequence/primordial_after_1_x_combat_4,
		/datum/behavior_tree/node/action/self_recovery,
	)

/datum/behavior_tree/node/selector/primordial_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/primordial_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/primordial_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/primordial_logic,
	)
	converted_from = /datum/ai_controller/primordial
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/rat_undead_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_lead_1
	child = /datum/behavior_tree/node/selector/rat_undead_inner

/datum/behavior_tree/node/selector/rat_undead_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/summon_rat,
		/datum/behavior_tree/node/sequence/rat_undead_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/rat_undead_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_lead_1
	converted_from = /datum/ai_controller/rat/undead
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		BB_RAT_SUMMON_READY = TRUE,
	)

/datum/behavior_tree/node/sequence/rat_undead_summoned_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_summoned_lead_1
	child = /datum/behavior_tree/node/selector/rat_undead_summoned_inner

/datum/behavior_tree/node/selector/rat_undead_summoned_inner
	my_nodes = list(
		/datum/behavior_tree/node/sequence/rat_undead_summoned_bash_combat,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/rat_undead_summoned_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/rat_undead_summoned_lead_1
	converted_from = /datum/ai_controller/rat/undead/summoned
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
		BB_RAT_SUMMON_READY = TRUE,
	)

/datum/behavior_tree/node/decorator/service/target_scan/rat/big_rat_after_1
	child = /datum/behavior_tree/node/selector/big_rat_after_1_logic

/datum/behavior_tree/node/sequence/big_rat_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/big_rat_after_1_x_dead_bodies_eat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_dead_bodies_find_2
	child = /datum/behavior_tree/node/action/find/dead_bodies

/datum/behavior_tree/node/sequence/big_rat_after_1_x_food_eat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_food_find_4
	child = /datum/behavior_tree/node/action/find/food/rat

/datum/behavior_tree/node/selector/big_rat_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_combat_0,
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_dead_bodies_eat_1,
		/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_dead_bodies_find_2,
		/datum/behavior_tree/node/sequence/big_rat_after_1_x_food_eat_3,
		/datum/behavior_tree/node/decorator/fall_through/big_rat_after_1_x_food_find_4,
	)

/datum/behavior_tree/node/selector/big_rat_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/decorator/service/target_scan/rat/big_rat_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/big_rat_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/big_rat_logic,
	)
	converted_from = /datum/ai_controller/big_rat
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/simple_skeleton_after_1
	child = /datum/behavior_tree/node/selector/simple_skeleton_after_1_logic

/datum/behavior_tree/node/sequence/simple_skeleton_after_1_x_combat_0
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/simple_skeleton_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/simple_skeleton_after_1_x_combat_0,
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
	)

/datum/behavior_tree/node/selector/simple_skeleton_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/simple_skeleton_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/simple_skeleton_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/simple_skeleton_logic,
	)
	converted_from = /datum/ai_controller/simple_skeleton
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_spear_after_1
	child = /datum/behavior_tree/node/selector/skeleton_spear_after_1_logic

/datum/behavior_tree/node/selector/skeleton_spear_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/action/melee/static,
	)

/datum/behavior_tree/node/selector/skeleton_spear_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_spear_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_spear_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_spear_logic,
	)
	converted_from = /datum/ai_controller/skeleton_spear
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_ranged_after_1
	child = /datum/behavior_tree/node/selector/skeleton_ranged_after_1_logic

/datum/behavior_tree/node/selector/skeleton_ranged_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/aggro_scan/skeleton_ranged_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_ranged_logic,
	)
	converted_from = /datum/ai_controller/skeleton_ranged
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/simple_skeleton_event_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/simple_skeleton_event_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/simple_skeleton_event_inner
	converted_from = /datum/ai_controller/simple_skeleton/event
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/skeleton_spear_event_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic/event_loc,
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/melee,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_spear_event_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/skeleton_spear_event_inner
	converted_from = /datum/ai_controller/skeleton_spear/event
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/skeleton_ranged_event_after_1
	child = /datum/behavior_tree/node/selector/skeleton_ranged_event_after_1_logic

/datum/behavior_tree/node/selector/skeleton_ranged_event_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/travel/and_clear_target,
		/datum/behavior_tree/node/action/spacing/ranged,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_event_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/ranged,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/skeleton_ranged_event_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/skeleton_ranged_event_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/skeleton_ranged_event_logic,
	)
	converted_from = /datum/ai_controller/skeleton_ranged/event
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/spirit_vengeance_combat_1
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/spirit_vengeance_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/sequence/spirit_vengeance_combat_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/spirit_vengeance_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/spirit_vengeance_logic,
	)
	converted_from = /datum/ai_controller/spirit_vengeance
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/sequence/troll_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/troll_dead_bodies_4
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/troll_food_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/troll_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/sequence/troll_combat_2,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/troll_dead_bodies_4,
		/datum/behavior_tree/node/sequence/troll_food_5,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/troll_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/troll_inner
	converted_from = /datum/ai_controller/troll
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/troll_cave_combat_3
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/sequence/troll_cave_dead_bodies_5
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/troll_cave_food_6
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/selector/troll_cave_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/melee/opportunistic,
		/datum/behavior_tree/node/action/ability/continue_planning,
		/datum/behavior_tree/node/sequence/troll_cave_combat_3,
		/datum/behavior_tree/node/action/self_recovery,
		/datum/behavior_tree/node/sequence/troll_cave_dead_bodies_5,
		/datum/behavior_tree/node/sequence/troll_cave_food_6,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/troll_cave_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/troll_cave_inner
	converted_from = /datum/ai_controller/troll_cave
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/sequence/undead_troll_combat_2
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_troll_lead_1
	child = /datum/behavior_tree/node/selector/undead_troll_inner

/datum/behavior_tree/node/selector/undead_troll_inner
	my_nodes = list(
		/datum/behavior_tree/node/decorator/fall_through/obstruction_bash,
		/datum/behavior_tree/node/action/ability,
		/datum/behavior_tree/node/sequence/undead_troll_combat_2,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/undead_troll_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/decorator/service/target_scan/closest/undead_troll_lead_1
	converted_from = /datum/ai_controller/undead_troll
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 10
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic/allow_items(),
	)

/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_after_1
	child = /datum/behavior_tree/node/selector/undead_after_1_logic

/datum/behavior_tree/node/sequence/undead_after_1_x_bash_combat
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee,
	)

/datum/behavior_tree/node/selector/undead_after_1_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/undead_after_1_x_bash_combat,
	)

/datum/behavior_tree/node/selector/undead_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/minion,
		/datum/behavior_tree/node/decorator/service/target_scan/closest/undead_after_1,
		/datum/behavior_tree/node/selector/appended_tails,
	)

/datum/behavior_tree/node/selector/undead_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	converted_from = /datum/ai_controller/undead
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_wolf_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	converted_from = /datum/ai_controller/undead/wolf
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_fox_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	converted_from = /datum/ai_controller/undead/fox
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/undead_cabbit_tree
	my_nodes = list(
		/datum/behavior_tree/node/selector/undead_logic,
	)
	converted_from = /datum/ai_controller/undead/cabbit
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/decorator/fall_through/obstruction_bash
	child = /datum/behavior_tree/node/sequence/obstruction_bash

/datum/behavior_tree/node/sequence/obstruction_bash
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/attack_obstructions,
	)

/bt_action/find/food/rat
	search_range = 3

/datum/behavior_tree/node/action/find/food/rat
	my_action = /bt_action/find/food/rat

/datum/behavior_tree/node/selector/dragger_tree
	parent_type = /datum/behavior_tree/node/decorator/service/target_scan/closest
	child = /datum/behavior_tree/node/selector/haunt_inner
	converted_from = /datum/ai_controller/dragger
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan/nearest
	child = /datum/behavior_tree/node/selector/generic_logic
	converted_from = /datum/ai_controller/generic
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	can_climb_structures = FALSE
	idle_walk_chance = 5
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/action/self_recovery/animal,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)

/datum/behavior_tree/node/selector/generic_goat_tree
	parent_type = /datum/behavior_tree/node/decorator/service/retaliate_scan
	child = /datum/behavior_tree/node/selector/generic_goat_logic
	converted_from = /datum/ai_controller/generic/goat
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/converted
	idle_walk_chance = 5
	initial_blackboard = list(
		BB_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
	)

/datum/behavior_tree/node/selector/generic_goat_logic
	my_nodes = list(
		/datum/behavior_tree/node/sequence/forage,
		/datum/behavior_tree/node/selector/appended_tails,
		/datum/behavior_tree/node/action/idle_walk,
	)
