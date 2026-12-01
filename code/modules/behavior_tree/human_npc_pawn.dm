/datum/behavior_tree/node/planner/human_npc/TryPossessPawn(mob/living/new_pawn)
	. = ..()
	new_pawn.AddComponent(/datum/component/ai_inventory_manager)
	new_pawn.AddElement(/datum/element/interrupt_on_damage)
	new_pawn.AddComponent(/datum/component/combat_vocalizer)

/datum/behavior_tree/node/planner/human_npc/UnpossessPawn(mob/living/old_pawn)
	old_pawn.RemoveElement(/datum/element/interrupt_on_damage)
	qdel(old_pawn.GetComponent(/datum/component/ai_inventory_manager))
	qdel(old_pawn.GetComponent(/datum/component/combat_vocalizer))
	return ..()

/datum/behavior_tree/node/planner/human_npc/can_move(mob/living/moving_pawn)
	. = ..()
	if(!.)
		return FALSE
	if(moving_pawn.pulledby)
		return FALSE
