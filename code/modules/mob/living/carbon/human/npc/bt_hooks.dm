/mob/living/carbon/human/InitializeAIController()
	if(bt_tree && !ai_controller)
		init_ai_root(bt_tree)
		return
	return ..()

/mob/living/carbon/human/Destroy()
	if(ai_root)
		SSai.Unregister(src)
	return ..()
