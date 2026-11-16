//The base for slab-bound/based ranged abilities
//While one is active, clicking on anything with the slab calls InterceptClickOn() instead of the usual interaction.
/datum/clock_slab_ability
	var/obj/item/clockwork/slab/slab
	var/mob/living/ranged_ability_user
	var/ranged_mousepointer
	var/successful = FALSE
	var/finished = FALSE
	var/in_progress = FALSE

/datum/clock_slab_ability/Destroy()
	if(ranged_ability_user)
		remove_ranged_ability()
	if(slab && slab.slab_ability == src)
		slab.slab_ability = null
	slab = null
	return ..()

/datum/clock_slab_ability/proc/add_ranged_ability(var/mob/living/user, var/msg)
	if(!user)
		return
	ranged_ability_user = user
	if(user.client && ranged_mousepointer)
		user.client.mouse_pointer_icon = ranged_mousepointer
	if(msg)
		to_chat(user, msg)

/datum/clock_slab_ability/proc/remove_ranged_ability(var/msg)
	if(ranged_ability_user)
		if(ranged_ability_user.client)
			ranged_ability_user.client.mouse_pointer_icon = initial(ranged_ability_user.client.mouse_pointer_icon)
		if(msg)
			to_chat(ranged_ability_user, msg)
	ranged_ability_user = null
	finished = TRUE
	clock_qdel_in(src, 6)

//Returns TRUE if the click was handled and the subtype should do nothing.
/datum/clock_slab_ability/proc/InterceptClickOn(var/mob/living/caller, var/params, var/atom/target)
	if(in_progress || finished || !ranged_ability_user)
		return TRUE
	if(ranged_ability_user.incapacitated() || !slab || !(slab in ranged_ability_user.held_items) || target == slab)
		remove_ranged_ability()
		return TRUE
	return FALSE

//For the Geis scripture; binds a target to convert.
/datum/clock_slab_ability/geis
	ranged_mousepointer = 'icons/clockcult/geis_target.dmi'

/datum/clock_slab_ability/geis/InterceptClickOn(mob/living/caller, params, atom/target)
	if(..())
		return TRUE
	var/turf/T = ranged_ability_user.loc
	if(!isturf(T))
		return TRUE

	var/target_is_binding = istype(target, /obj/structure/destructible/clockwork/geis_binding)

	if((target_is_binding || isliving(target)) && ranged_ability_user.Adjacent(target))
		if(target_is_binding)
			var/obj/structure/destructible/clockwork/geis_binding/GB = target
			GB.repair_and_interrupt()
			if(GB.bound_mob)
				add_logs(ranged_ability_user, GB.bound_mob, "rebound with Geis")
			successful = TRUE
		else
			var/mob/living/L = target
			if(L.null_rod_check())
				to_chat(ranged_ability_user, "<span class='sevtug'>\"A void weapon? Really, you expect me to be able to do anything?\"</span>")
				return TRUE
			if(is_servant_of_ratvar(L))
				if(L != ranged_ability_user)
					to_chat(ranged_ability_user, "<span class='sevtug'>\"[L.p_they(TRUE)] already serve[L.p_s()] Ratvar. [text2ratvar("Perhaps [ranged_ability_user.p_theyre()] into bondage?")]\"</span>")
				return TRUE
			if(L.stat == DEAD)
				to_chat(ranged_ability_user, "<span class='sevtug'>\"[L.p_theyre(TRUE)] dead, idiot.\"</span>")
				return TRUE

			if(istype(L.locked_to, /obj/structure/destructible/clockwork/geis_binding)) //if they're already bound, just stun them
				var/obj/structure/destructible/clockwork/geis_binding/GB = L.locked_to
				GB.repair_and_interrupt()
				add_logs(ranged_ability_user, L, "rebound with Geis")
				successful = TRUE
			else
				clockwork_say(ranged_ability_user, text2ratvar("Be bound, heathen!"))
				add_logs(ranged_ability_user, L, "bound with Geis")
				playsound(target, 'sound/clockcult/blink.ogg', 50, TRUE, -4)
				if(L.locked_to)
					L.locked_to.unlock_atom(L)
				var/obj/structure/destructible/clockwork/geis_binding/binding = new(get_turf(target))
				binding.change_dir(target.dir)
				binding.bind_mob(L)
				ranged_ability_user.start_pulling(binding)
				ranged_ability_user.apply_status_effect(STATUS_EFFECT_GEISTRACKER, binding)
				successful = TRUE

		remove_ranged_ability()
	else
		..()

	return TRUE


//For the Sentinel's Compromise scripture; heals a target servant.
/datum/clock_slab_ability/compromise
	ranged_mousepointer = 'icons/clockcult/compromise_target.dmi'

/datum/clock_slab_ability/compromise/InterceptClickOn(mob/living/caller, params, atom/target)
	if(..())
		return TRUE

	var/turf/T = ranged_ability_user.loc
	if(!isturf(T))
		return TRUE

	if(isliving(target) && (target in view(7, get_turf(ranged_ability_user))))
		var/mob/living/L = target
		if(!is_servant_of_ratvar(L))
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L] does not yet serve Ratvar.\"</span>")
			return TRUE
		if(L.stat == DEAD)
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L.p_they(TRUE)] [L.p_are()] dead. [text2ratvar("Oh, child. To have your life cut short...")]\"</span>")
			return TRUE

		var/brutedamage = L.getBruteLoss()
		var/burndamage = L.getFireLoss()
		var/oxydamage = L.getOxyLoss()
		var/totaldamage = brutedamage + burndamage + oxydamage
		if(!totaldamage && (!L.reagents || !L.reagents.has_reagent("holywater")))
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L] is unhurt and untainted.\"</span>")
			return TRUE

		successful = TRUE

		to_chat(ranged_ability_user, "<span class='brass'>You bathe [L == ranged_ability_user ? "yourself":"[L]"] in Inath-neq's power!</span>")
		var/targetturf = get_turf(L)
		var/has_holy_water = (L.reagents && L.reagents.has_reagent("holywater"))
		var/healseverity = max(round(totaldamage*0.05, 1), 1) //shows the general severity of the damage you just healed, 1 glow per 20
		for(var/i in 1 to healseverity)
			new /obj/effect/temp_visual/heal(targetturf, "#1E8CE1")
		if(totaldamage)
			L.adjustBruteLoss(-brutedamage)
			L.adjustFireLoss(-burndamage)
			L.adjustOxyLoss(-oxydamage)
			L.adjustToxLoss(totaldamage * 0.5, TRUE, TRUE)
			clockwork_say(ranged_ability_user, text2ratvar("[has_holy_water ? "Heal tainted" : "Mend wounded"] flesh!"))
			add_logs(ranged_ability_user, L, "healed with Sentinel's Compromise")
			L.visible_message("<span class='warning'>A blue light washes over [L], [has_holy_water ? "causing [L.p_them()] to briefly glow as it mends" : " mending"] [L.p_their()] bruises and burns!</span>", \
			"<span class='heavy_brass'>You feel Inath-neq's power healing your wounds[has_holy_water ? " and purging the darkness within you" : ""], but a deep nausea overcomes you!</span>")
		else
			clockwork_say(ranged_ability_user, text2ratvar("Purge foul darkness!"))
			add_logs(ranged_ability_user, L, "purged of holy water with Sentinel's Compromise")
			L.visible_message("<span class='warning'>A blue light washes over [L], causing [L.p_them()] to briefly glow!</span>", \
			"<span class='heavy_brass'>You feel Inath-neq's power purging the darkness within you!</span>")
		playsound(targetturf, 'sound/clockcult/staff_healing.ogg', 50, 1)

		if(has_holy_water)
			L.reagents.del_reagent("holywater")

		remove_ranged_ability()

	return TRUE

//For the cyborg Linked Vanguard scripture, grants you and a nearby ally Vanguard
/datum/clock_slab_ability/vanguard
	ranged_mousepointer = 'icons/clockcult/vanguard_target.dmi'

/datum/clock_slab_ability/vanguard/InterceptClickOn(mob/living/caller, params, atom/target)
	if(..())
		return TRUE

	var/turf/T = ranged_ability_user.loc
	if(!isturf(T))
		return TRUE

	if(isliving(target) && (target in view(7, get_turf(ranged_ability_user))))
		var/mob/living/L = target
		if(!is_servant_of_ratvar(L))
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L] does not yet serve Ratvar.\"</span>")
			return TRUE
		if(L.stat == DEAD)
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L.p_they(TRUE)] [L.p_are()] dead. [text2ratvar("Oh, child. To have your life cut short...")]\"</span>")
			return TRUE
		if(L.has_status_effect(STATUS_EFFECT_VANGUARD))
			to_chat(ranged_ability_user, "<span class='inathneq'>\"[L.p_they(TRUE)] [L.p_are()] already shielded by a Vanguard.\"</span>")
			return TRUE

		successful = TRUE

		if(L == ranged_ability_user)
			for(var/mob/living/LT in range(7, T))
				if(LT.stat == DEAD || !is_servant_of_ratvar(LT) || LT == ranged_ability_user || !(LT in view(7, get_turf(ranged_ability_user))) || \
				(LT.has_status_effect(STATUS_EFFECT_VANGUARD)))
					continue
				L = LT
				break

		L.apply_status_effect(STATUS_EFFECT_VANGUARD)
		ranged_ability_user.apply_status_effect(STATUS_EFFECT_VANGUARD)

		clockwork_say(ranged_ability_user, text2ratvar("Shield us from darkness!"))

		remove_ranged_ability()

	return TRUE

//For the cyborg Judicial Marker scripture, places a judicial marker
/datum/clock_slab_ability/judicial
	ranged_mousepointer = 'icons/clockcult/visor_reticule.dmi'

/datum/clock_slab_ability/judicial/InterceptClickOn(mob/living/caller, params, atom/target)
	if(..())
		return TRUE

	var/turf/T = ranged_ability_user.loc
	if(!isturf(T))
		return TRUE

	if(target in view(7, get_turf(ranged_ability_user)))
		successful = TRUE

		clockwork_say(ranged_ability_user, text2ratvar("Kneel, heathens!"))
		ranged_ability_user.visible_message("<span class='warning'>[ranged_ability_user]'s eyes fire a stream of energy at [target], creating a strange mark!</span>", \
		"<span class='heavy_brass'>You direct the judicial force to [target].</span>")
		var/turf/targetturf = get_turf(target)
		new/obj/effect/clockwork/judicial_marker(targetturf, ranged_ability_user)
		add_logs(ranged_ability_user, targetturf, "created a judicial marker")
		remove_ranged_ability()

	return TRUE
