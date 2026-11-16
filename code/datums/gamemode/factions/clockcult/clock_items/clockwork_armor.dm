//Clockwork armor: High melee protection but weak to lasers

#define CLOCKWORK_ARMOR_VALUES list(melee = 80, bullet = 70, laser = -25, energy = 0, bomb = 60, bio = 0, rad = 0)
#define CLOCKWORK_ARMOR_RATVAR_VALUES list(melee = 100, bullet = 100, laser = 100, energy = 100, bomb = 100, bio = 100, rad = 100)

//Shared by every piece of armor: only servants may wear it, everyone else gets punished for trying.
/obj/item/clothing/proc/clockwork_armor_rejects(var/mob/living/user)
	return istype(user) && !is_servant_of_ratvar(user)

/obj/item/clothing/proc/clockwork_armor_force_off(var/mob/living/user)
	set waitfor = FALSE
	sleep(1) //equipped happens before the item is actually on the mob, so we need to wait for it to be on before forcing it off
	if(user && loc == user)
		user.clock_drop(src, TRUE)

/obj/item/clothing/proc/clockwork_armor_nausea(var/mob/living/user)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		H.vomit()

//Helmet
/obj/item/clothing/head/helmet/clockwork
	name = "clockwork helmet"
	desc = "A heavy helmet made of brass."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "clockwork_helmet"
	item_state = "clockwork_helmet"
	w_class = W_CLASS_MEDIUM
	armor = CLOCKWORK_ARMOR_VALUES
	species_fit = list()

/obj/item/clothing/head/helmet/clockwork/New()
	. = ..()
	wear_override = new/icon("icon" = 'icons/clockcult/head.dmi', "icon_state" = "clockwork_helmet")
	ratvar_act()
	all_clockwork_objects += src

/obj/item/clothing/head/helmet/clockwork/Destroy()
	all_clockwork_objects -= src
	return ..()

/obj/item/clothing/head/helmet/clockwork/ratvar_act()
	if(ratvar_awakens)
		armor = CLOCKWORK_ARMOR_RATVAR_VALUES
		pressure_resistance = 200 * ONE_ATMOSPHERE
		max_heat_protection_temperature = FIRE_HELMET_MAX_HEAT_PROTECTION_TEMPERATURE
	else
		armor = CLOCKWORK_ARMOR_VALUES
		pressure_resistance = initial(pressure_resistance)
		max_heat_protection_temperature = initial(max_heat_protection_temperature)

/obj/item/clothing/head/helmet/clockwork/cultify()
	return

/obj/item/clothing/head/helmet/clockwork/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot == slot_head && clockwork_armor_rejects(user))
		if(!isanycultist(user))
			to_chat(user, "<span class='heavy_brass'>\"Now now, this is for my servants, not you.\"</span>")
			user.visible_message("<span class='warning'>As [user] puts [src] on, it flickers off their head!</span>")
			to_chat(user, "<span class='warning'>The helmet flickers off your head, leaving only nausea!</span>")
			clockwork_armor_nausea(user)
		else
			to_chat(user, "<span class='heavy_brass'>\"Do you have a hole in your head? You're about to.\"</span>")
			to_chat(user, "<span class='userdanger'>The helmet tries to drive a spike through your head as you scramble to remove it!</span>")
			user.emote("scream")
			user.apply_damage(30, BRUTE, LIMB_HEAD)
			user.adjustBrainLoss(30)
		clockwork_armor_force_off(user)

//Cuirass
/obj/item/clothing/suit/armor/clockwork
	name = "clockwork cuirass"
	desc = "A bulky cuirass made of brass."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "clockwork_cuirass"
	item_state = "clockwork_cuirass"
	w_class = W_CLASS_LARGE
	body_parts_covered = FULL_TORSO|LEGS
	armor = CLOCKWORK_ARMOR_VALUES
	allowed = list(/obj/item/clockwork, /obj/item/clothing/glasses/wraith_spectacles, /obj/item/clothing/glasses/judicial_visor)
	species_fit = list()

/obj/item/clothing/suit/armor/clockwork/New()
	. = ..()
	wear_override = new/icon("icon" = 'icons/clockcult/suit.dmi', "icon_state" = "clockwork_cuirass")
	ratvar_act()
	all_clockwork_objects += src

/obj/item/clothing/suit/armor/clockwork/Destroy()
	all_clockwork_objects -= src
	return ..()

/obj/item/clothing/suit/armor/clockwork/ratvar_act()
	if(ratvar_awakens)
		armor = CLOCKWORK_ARMOR_RATVAR_VALUES
		pressure_resistance = 200 * ONE_ATMOSPHERE
		max_heat_protection_temperature = FIRESUIT_MAX_HEAT_PROTECTION_TEMPERATURE
	else
		armor = CLOCKWORK_ARMOR_VALUES
		pressure_resistance = initial(pressure_resistance)
		max_heat_protection_temperature = initial(max_heat_protection_temperature)

/obj/item/clothing/suit/armor/clockwork/cultify()
	return

/obj/item/clothing/suit/armor/clockwork/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot == slot_wear_suit && clockwork_armor_rejects(user))
		if(!isanycultist(user))
			to_chat(user, "<span class='heavy_brass'>\"Now now, this is for my servants, not you.\"</span>")
			user.visible_message("<span class='warning'>As [user] puts [src] on, it flickers off their body!</span>")
			to_chat(user, "<span class='warning'>The cuirass flickers off your body, leaving only nausea!</span>")
			clockwork_armor_nausea(user)
		else
			to_chat(user, "<span class='heavy_brass'>\"I think this armor is too hot for you to handle.\"</span>")
			to_chat(user, "<span class='userdanger'>The cuirass emits a burst of flame as you scramble to get it off!</span>")
			user.emote("scream")
			user.apply_damage(15, BURN, LIMB_CHEST)
			user.clock_ignite(2)
		clockwork_armor_force_off(user)

//Gauntlets
/obj/item/clothing/gloves/clockwork_gauntlets
	name = "clockwork gauntlets"
	desc = "Heavy, shock-resistant gauntlets with brass reinforcement."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "clockwork_gauntlets"
	item_state = "clockwork_gauntlets"
	body_parts_covered = ARMS|HANDS
	siemens_coefficient = 0
	permeability_coefficient = 0.05
	armor = CLOCKWORK_ARMOR_VALUES
	species_fit = list()

/obj/item/clothing/gloves/clockwork_gauntlets/New()
	. = ..()
	wear_override = new/icon("icon" = 'icons/clockcult/hands.dmi', "icon_state" = "clockwork_gauntlets")
	ratvar_act()
	all_clockwork_objects += src

/obj/item/clothing/gloves/clockwork_gauntlets/Destroy()
	all_clockwork_objects -= src
	return ..()

/obj/item/clothing/gloves/clockwork_gauntlets/ratvar_act()
	if(ratvar_awakens)
		armor = CLOCKWORK_ARMOR_RATVAR_VALUES
		pressure_resistance = 200 * ONE_ATMOSPHERE
		max_heat_protection_temperature = FIRESUIT_MAX_HEAT_PROTECTION_TEMPERATURE
	else
		armor = CLOCKWORK_ARMOR_VALUES
		pressure_resistance = initial(pressure_resistance)
		max_heat_protection_temperature = initial(max_heat_protection_temperature)

/obj/item/clothing/gloves/clockwork_gauntlets/cultify()
	return

/obj/item/clothing/gloves/clockwork_gauntlets/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot == slot_gloves && clockwork_armor_rejects(user))
		if(!isanycultist(user))
			to_chat(user, "<span class='heavy_brass'>\"Now now, this is for my servants, not you.\"</span>")
			user.visible_message("<span class='warning'>As [user] puts [src] on, it flickers off their arms!</span>")
			to_chat(user, "<span class='warning'>The gauntlets flicker off your arms, leaving only nausea!</span>")
			clockwork_armor_nausea(user)
		else
			to_chat(user, "<span class='heavy_brass'>\"Did you like having arms?\"</span>")
			to_chat(user, "<span class='userdanger'>The gauntlets suddenly squeeze tight, crushing your arms before you manage to get them off!</span>")
			user.emote("scream")
			user.apply_damage(7, BRUTE, LIMB_LEFT_ARM)
			user.apply_damage(7, BRUTE, LIMB_RIGHT_ARM)
		clockwork_armor_force_off(user)

//Treads
/obj/item/clothing/shoes/clockwork_treads
	name = "clockwork treads"
	desc = "Industrial boots made of brass. They're very heavy."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "clockwork_treads"
	item_state = "clockwork_treads"
	w_class = W_CLASS_MEDIUM
	species_fit = list()

/obj/item/clothing/shoes/clockwork_treads/New()
	. = ..()
	wear_override = new/icon("icon" = 'icons/clockcult/feet.dmi', "icon_state" = "clockwork_treads")
	ratvar_act()
	all_clockwork_objects += src

/obj/item/clothing/shoes/clockwork_treads/Destroy()
	all_clockwork_objects -= src
	return ..()

/obj/item/clothing/shoes/clockwork_treads/ratvar_act()
	if(ratvar_awakens)
		clothing_flags |= NOSLIP
	else
		clothing_flags &= ~NOSLIP

/obj/item/clothing/shoes/clockwork_treads/cultify()
	return

/obj/item/clothing/shoes/clockwork_treads/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot == slot_shoes && clockwork_armor_rejects(user))
		if(!isanycultist(user))
			to_chat(user, "<span class='heavy_brass'>\"Now now, this is for my servants, not you.\"</span>")
			user.visible_message("<span class='warning'>As [user] puts [src] on, it flickers off their feet!</span>")
			to_chat(user, "<span class='warning'>The treads flicker off your feet, leaving only nausea!</span>")
			clockwork_armor_nausea(user)
		else
			to_chat(user, "<span class='heavy_brass'>\"Let's see if you can dance with these.\"</span>")
			to_chat(user, "<span class='userdanger'>The treads turn searing hot as you scramble to get them off!</span>")
			user.emote("scream")
			user.apply_damage(7, BURN, LIMB_LEFT_LEG)
			user.apply_damage(7, BURN, LIMB_RIGHT_LEG)
		clockwork_armor_force_off(user)

#undef CLOCKWORK_ARMOR_VALUES
#undef CLOCKWORK_ARMOR_RATVAR_VALUES
