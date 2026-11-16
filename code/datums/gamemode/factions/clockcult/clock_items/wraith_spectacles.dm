//Wraith spectacles: Grants x-ray and night vision at the eventual cost of the wearer's sight if worn too long. Nar-Sian cultists are instantly blinded.
/obj/item/clothing/glasses/wraith_spectacles
	name = "antique spectacles"
	desc = "Unnerving glasses with opaque yellow lenses."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "wraith_specs"
	item_state = "glasses"
	species_fit = list()
	actions_types = list(/datum/action/item_action/clock_toggle_spectacles)
	var/up = FALSE //if the spectacles are pushed up, doing nothing

/datum/action/item_action/clock_toggle_spectacles
	name = "Toggle Wraith Spectacles"

/obj/item/clothing/glasses/wraith_spectacles/New()
	. = ..()
	all_clockwork_objects += src
	update_worn_icon()

/obj/item/clothing/glasses/wraith_spectacles/Destroy()
	all_clockwork_objects -= src
	return ..()

/obj/item/clothing/glasses/wraith_spectacles/cultify()
	return

/obj/item/clothing/glasses/wraith_spectacles/proc/update_worn_icon()
	icon_state = "wraith_specs[up ? "up" : ""]"
	wear_override = new/icon("icon" = 'icons/clockcult/eyes.dmi', "icon_state" = icon_state)
	if(ismob(loc))
		var/mob/M = loc
		M.update_inv_glasses()

/obj/item/clothing/glasses/wraith_spectacles/attack_self(mob/user)
	up = !up
	to_chat(user, "<span class='notice'>You push [src] [up ? "up, away from" : "down, over"] your eyes.</span>")
	update_worn_icon()
	if(ishuman(loc))
		var/mob/living/carbon/human/H = loc
		if(src == H.glasses)
			set_vision_vars(H)
			if(!up)
				start_seeing(H, "You push the spectacles down")

/obj/item/clothing/glasses/wraith_spectacles/proc/blind_cultist(mob/living/victim)
	if(isanycultist(victim))
		to_chat(victim, "<span class='heavy_brass'>\"It looks like Nar-Sie's dogs really don't value their eyes.\"</span>")
		to_chat(victim, "<span class='userdanger'>Your eyes explode with horrific pain!</span>")
		victim.emote("scream")
		victim.sdisabilities |= BLIND
		victim.eye_blurry = max(victim.eye_blurry, 30)
		victim.eye_blind = max(victim.eye_blind, 30)
		return TRUE
	return FALSE

/obj/item/clothing/glasses/wraith_spectacles/proc/set_vision_vars(var/mob/living/carbon/human/H)
	vision_flags = 0
	darkness_view = 0
	see_invisible = 0
	if(!up && istype(H) && H.glasses == src && is_servant_of_ratvar(H))
		vision_flags = SEE_MOBS | SEE_TURFS | SEE_OBJS
		darkness_view = 8
		see_invisible = SEE_INVISIBLE_MINIMUM
	if(istype(H))
		H.update_perception()

/obj/item/clothing/glasses/wraith_spectacles/proc/start_seeing(var/mob/living/carbon/human/user, var/action_text)
	if(user.sdisabilities & BLIND)
		to_chat(user, "<span class='heavy_brass'>\"You're blind, idiot. Stop embarrassing yourself.\"</span>" )
		return
	if(blind_cultist(user)) //Cultists instantly go blind
		return
	if(is_servant_of_ratvar(user))
		to_chat(user, "<span class='heavy_brass'>[action_text], and all is revealed to you.[ratvar_awakens ? "" : " Your eyes begin to itch - you cannot do this for long."]</span>")
		var/datum/clock_status/wraith_spectacles/WS = user.has_status_effect(STATUS_EFFECT_WRAITHSPECS)
		if(WS)
			WS.apply_eye_damage(user)
		else
			user.apply_status_effect(STATUS_EFFECT_WRAITHSPECS)
	else
		to_chat(user, "<span class='heavy_brass'>[action_text], but you can't see anything special through the glass.</span>")

/obj/item/clothing/glasses/wraith_spectacles/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot != slot_glasses)
		return
	set_vision_vars(user)
	if(up || !ishuman(user))
		return
	start_seeing(user, "You put on the spectacles")

/obj/item/clothing/glasses/wraith_spectacles/unequipped(mob/user, var/from_slot = null)
	. = ..()
	vision_flags = 0
	darkness_view = 0
	see_invisible = 0
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.update_perception()

//The effect that causes/repairs the damage the spectacles cause.
/datum/clock_status/wraith_spectacles
	tick_interval = 20 //remains until eye damage done reaches 0 while the glasses are not worn
	var/eye_damage_done = 0
	var/nearsight_breakpoint = 30
	var/blind_breakpoint = 45
	var/made_nearsighted = FALSE
	var/made_blind = FALSE

/datum/clock_status/wraith_spectacles/on_apply()
	if(ishuman(owner))
		apply_eye_damage(owner)
		return TRUE
	return FALSE

/datum/clock_status/wraith_spectacles/on_remove()
	cure_eyes()

/datum/clock_status/wraith_spectacles/proc/cure_eyes()
	if(made_nearsighted && eye_damage_done < nearsight_breakpoint)
		owner.disabilities &= ~NEARSIGHTED
		made_nearsighted = FALSE
	if(made_blind && eye_damage_done < blind_breakpoint)
		owner.sdisabilities &= ~BLIND
		made_blind = FALSE

/datum/clock_status/wraith_spectacles/tick()
	if(!ishuman(owner))
		qdel(src)
		return
	var/mob/living/carbon/human/H = owner
	var/obj/item/clothing/glasses/wraith_spectacles/WS = H.glasses
	if(istype(WS) && !WS.up && !ratvar_awakens)
		apply_eye_damage(H)
	else
		if(ratvar_awakens)
			eye_damage_done = 0
		else if(prob(50) && eye_damage_done)
			eye_damage_done--
		cure_eyes()
		if(!eye_damage_done)
			qdel(src)

/datum/clock_status/wraith_spectacles/proc/apply_eye_damage(mob/living/carbon/human/H)
	if(H.sdisabilities & BLIND)
		return
	eye_damage_done++
	if(eye_damage_done >= 20)
		H.eye_blurry = max(H.eye_blurry, 2)
	if(eye_damage_done >= nearsight_breakpoint && !(H.disabilities & NEARSIGHTED))
		H.disabilities |= NEARSIGHTED
		made_nearsighted = TRUE
		to_chat(H, "<span class='nzcrentr'>Your vision doubles, then trebles. Darkness begins to close in. You can't keep this up!</span>")
	if(eye_damage_done >= blind_breakpoint)
		H.sdisabilities |= BLIND
		made_blind = TRUE
		to_chat(H, "<span class='nzcrentr_large'>A piercing white light floods your vision. Suddenly, all goes dark!</span>")
	if(prob(min(20, 5 + eye_damage_done)))
		to_chat(H, "<span class='nzcrentr_small'><i>Your eyes continue to burn.</i></span>")
