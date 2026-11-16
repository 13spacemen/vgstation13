//Ratvar himself. Impossible to damage by most standard means, He will dominate the station and all upon it.
/obj/structure/destructible/clockwork/massive/ratvar
	name = "Ratvar, the Clockwork Justiciar"
	desc = "<span class='userdanger'>What is what is what are what real what is all a lie all a lie it's all a lie why how can what is</span>"
	clockwork_desc = "<span class='large_brass'><b><i>Ratvar, the Clockwork Justiciar, your master eternal.</i></b></span>"
	icon = 'icons/clockcult/512x512.dmi'
	icon_state = "ratvar"
	pixel_x = -235
	pixel_y = -248
	resistance_flags = CLOCK_INDESTRUCTIBLE | 0 | 0 | 0 | 0
	appearance_flags = 0
	light_power = 0.7
	light_range = 15
	light_color = "#BE8700"
	var/atom/prey //Whatever Ratvar is chasing
	var/clashing = FALSE //If Ratvar is FUCKING FIGHTING WITH NAR-SIE
	var/convert_range = 10

/obj/structure/destructible/clockwork/massive/ratvar/New()
	. = ..()
	ratvar_awakens++
	for(var/obj/O in all_clockwork_objects)
		O.ratvar_act()
	clock_start_processing(src, 20)
	if(emergency_shuttle)
		emergency_shuttle.incall()
		emergency_shuttle.can_recall = 0
	clock_send_to_players("<span class='ratvar'>\"[text2ratvar("ONCE AGAIN MY LIGHT SHALL SHINE ACROSS THIS PATHETIC REALM")]!!\"</span>")
	clock_sound_to_players('sound/clockcult/ratvar_reveal.ogg')
	var/mutable_appearance/alert_overlay = mutable_appearance('icons/clockcult/clockwork_effects.dmi', "ratvar_alert")
	var/area/A = get_area(src)
	clock_notify_ghosts("The Justiciar's light calls to you! Reach out to Ratvar in [A.name] to be granted a shell to spread his glory!", null, source = src, alert_overlay = alert_overlay)

/obj/structure/destructible/clockwork/massive/ratvar/Destroy()
	ratvar_awakens--
	for(var/obj/O in all_clockwork_objects)
		O.ratvar_act()
	clock_stop_processing(src)
	clock_send_to_players("<span class='heavy_brass'><font size=6>\"NO! I will not... be...</font> <font size=5>banished...</font> <font size=4>again...\"</font></span>")
	return ..()

/obj/structure/destructible/clockwork/massive/ratvar/attack_ghost(mob/dead/observer/O)
	var/alertresult = alert(O, "Embrace the Justiciar's light? You can no longer be cloned!",,"Yes", "No")
	if(alertresult == "No" || QDELETED(O) || !istype(O) || !O.key)
		return FALSE
	if(jobban_isbanned(O, CLOCKCULTIST) || isantagbanned(O))
		to_chat(O, "<span class='warning'>You are banned from serving Ratvar.</span>")
		return FALSE
	var/mob/living/silicon/robot/mommi/cogscarab/ratvar/R = new/mob/living/silicon/robot/mommi/cogscarab/ratvar(get_turf(src))
	R.visible_message("<span class='heavy_brass'>[R] forms, and its eyes blink open, glowing bright red!</span>")
	R.key = O.key

/obj/structure/destructible/clockwork/massive/ratvar/to_bump(atom/A)
	var/turf/T = get_turf(A)
	if(T == loc)
		T = get_step(T, dir) //please don't run into a window like a bird, ratvar
	forceMove(T)

/obj/structure/destructible/clockwork/massive/ratvar/Process_Spacemove()
	return clashing

/obj/structure/destructible/clockwork/massive/ratvar/process()
	clock_narsie_target = locate() in narsie_list
	if(clashing) //I'm a bit occupied right now, thanks
		return
	for(var/I in circlerangeturfs(src, convert_range))
		var/turf/T = I
		T.ratvar_act()
	for(var/I in circleviewturfs(src, round(convert_range * 0.5)))
		var/turf/T = I
		T.ratvar_act(TRUE)
	var/dir_to_step_in = pick(cardinal)
	var/list/meals = list()
	for(var/mob/living/L in living_mob_list) //we want to know who's alive so we don't lose and retarget a single person
		if(L.z == z && !is_servant_of_ratvar(L) && L.mind)
			meals += L
	if(clock_narsie_target && clock_narsie_target.z == z)
		meals = list(clock_narsie_target) //if you're in the way, handy for him, but ratvar only cares about nar-sie!
		prey = clock_narsie_target
		if(get_dist(src, prey) <= 10)
			clash()
			return
	if(!prey)
		if(!prey && LAZYLEN(meals))
			prey = pick(meals)
			var/mob/living/L = prey
			to_chat(prey, "<span class='heavy_brass'><font size=5>\"You will do, heretic.\"</font></span>\n\
			<span class='userdanger'>You feel something massive turn its crushing focus to you...</span>")
			L.playsound_local(get_turf(L), 'sound/clockcult/ratvar_reveal.ogg', 100, FALSE)
	else
		if((!istype(prey, /obj/machinery/singularity/narsie) && prob(10) && LAZYLEN(meals) > 1) || prey.z != z || !(prey in meals))
			if(is_servant_of_ratvar(prey))
				to_chat(prey, "<span class='heavy_brass'><font size=5>\"Serve me well.\"</font></span>\n\
				<span class='big_brass'>You feel great joy as your god turns His eye to another heretic...</span>")
			else
				to_chat(prey, "<span class='heavy_brass'><font size=5>\"No matter. I will find you later, heretic.\"</font></span>\n\
				<span class='userdanger'>You feel tremendous relief as the crushing focus relents...</span>")
			prey = null
		else
			dir_to_step_in = get_dir(src, prey) //Unlike Nar-Sie, Ratvar ruthlessly chases down his target
	step(src, dir_to_step_in)

/obj/structure/destructible/clockwork/massive/ratvar/proc/clash()
	if(clashing || prey != clock_narsie_target)
		return
	clashing = TRUE
	clock_narsie_target.clashing = TRUE
	to_chat(world, "<span class='heavy_brass'><font size=5>\"[pick("BLOOD GOD!!!", "NAR-SIE!!!", "AT LAST, YOUR TIME HAS COME!")]\"</font></span>")
	to_chat(world, "<span class='cult'><font size=5>\"<b>Ratvar?! How?!</b>\"</font></span>")
	clash_of_the_titans(clock_narsie_target) //IT'S TIME FOR THE BATTLE OF THE AGES
	return TRUE

//Put me in Reebe, will you? Ratvar has found and is going to fucking murder Nar-Sie
/obj/structure/destructible/clockwork/massive/ratvar/proc/clash_of_the_titans(obj/machinery/singularity/narsie/narsie)
	var/winner = "Undeclared"
	var/base_victory_chance = 1
	while(src && narsie)
		clock_sound_to_players('sound/clockcult/ratvar_attack.ogg')
		sleep(5.2)
		for(var/mob/M in mob_list)
			if(!isnewplayer(M))
				M.clock_flash_colour("#966400")
				shake_camera(M, 4, 3)
		var/ratvar_chance = min(clock_count_servants(), 50)
		var/narsie_chance = min(clock_count_cultists(), 50)
		ratvar_chance = rand(base_victory_chance, ratvar_chance)
		narsie_chance = rand(base_victory_chance, narsie_chance)
		if(ratvar_chance > narsie_chance)
			winner = "Ratvar"
			break
		sleep(rand(2,5))
		clock_sound_to_players('sound/clockcult/narsie_attack.ogg')
		sleep(7.4)
		for(var/mob/M in mob_list)
			if(!isnewplayer(M))
				M.clock_flash_colour("#C80000")
				shake_camera(M, 4, 3)
		if(narsie_chance > ratvar_chance)
			winner = "Nar-Sie"
			break
		base_victory_chance *= 2 //The clash has a higher chance of resolving each time both gods attack one another
	switch(winner)
		if("Ratvar")
			clock_send_to_players("<span class='heavy_brass'><font size=5>\"[pick("DIE! DIE! DIE!", "FILTH!!!", "SUFFER!!!", text2ratvar("ROT FOR CENTURIES AS I HAVE!!"))]\"</font></span>\n\
			<span class='cult'><font size=5>\"<b>[pick("Nooooo...", "Not die. To y-", "Die. Ratv-", "Sas tyen re-")]\"</b></font></span>") //nar-sie get out
			clock_sound_to_players('sound/clockcult/anima_fragment_attack.ogg')
			clock_sound_to_players('sound/clockcult/demon_dies.ogg', 50)
			clashing = FALSE
			qdel(narsie)
		if("Nar-Sie")
			clock_send_to_players("<span class='cult'><font size=5>\"<b>[pick("Ha.", "Ra'sha fonn dest.", "You fool. To come here.")]</b>\"</font></span>") //Broken English
			clock_sound_to_players('sound/clockcult/demon_attack1.ogg')
			clock_sound_to_players('sound/clockcult/anima_fragment_death.ogg', 50)
			narsie.clashing = FALSE
			qdel(src)
