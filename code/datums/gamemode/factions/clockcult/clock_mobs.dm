//The base for clockwork mobs
/mob/living/simple_animal/hostile/clockwork
	faction = "ratvar"
	gender = NEUTER
	icon = 'icons/clockcult/clockwork_mobs.dmi'
	minbodytemp = 0
	maxbodytemp = INFINITY
	min_oxy = 0
	max_oxy = 0
	min_tox = 0
	max_tox = 0
	min_co2 = 0
	max_co2 = 0
	min_n2 = 0
	max_n2 = 0
	speak_emote = list("clanks", "clinks", "clunks", "clangs")
	light_color = "#E42742"
	universal_speak = 1
	universal_understand = 1
	mob_property_flags = MOB_CONSTRUCT
	meat_type = null
	var/playstyle_string = "<span class='heavy_brass'>You are a bug, yell at whoever spawned you!</span>"

/mob/living/simple_animal/hostile/clockwork/Login()
	..()
	add_servant_of_ratvar(src, TRUE)
	to_chat(src, playstyle_string)

/mob/living/simple_animal/hostile/clockwork/death(var/gibbed = FALSE)
	..(TRUE)
	playsound(src, 'sound/clockcult/anima_fragment_death.ogg', 50, 1)
	if(!gcDestroyed)
		qdel(src)

/mob/living/simple_animal/hostile/clockwork/ratvar_act()
	rejuvenate()

/mob/living/simple_animal/hostile/clockwork/electrocute_act()
	return 0 //ouch, my metal-unlikely-to-be-damaged-by-electricity-body

/mob/living/simple_animal/hostile/clockwork/cultify()
	return

/mob/living/simple_animal/hostile/clockwork/examine(mob/user)
	var/t_He = p_they(TRUE)
	var/t_s = p_s()
	var/msg = "<span class='brass'>*---------*\nThis is [bicon(src)] \a <b>[src]</b>!\n"
	msg += "[desc]\n"
	if(health < maxHealth)
		msg += "<span class='warning'>"
		if(health >= maxHealth/2)
			msg += "[t_He] look[t_s] slightly dented.\n"
		else
			msg += "<b>[t_He] look[t_s] severely dented!</b>\n"
		msg += "</span>"
	msg += "*---------*</span>"

	to_chat(user, msg)
