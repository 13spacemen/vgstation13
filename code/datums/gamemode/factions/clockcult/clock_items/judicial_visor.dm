//Judicial visor: Grants the ability to smite an area and knocking down the unfaithful nearby every thirty seconds.
/obj/item/clothing/glasses/judicial_visor
	name = "judicial visor"
	desc = "A strange purple-lensed visor. Looking at it inspires an odd sense of guilt."
	icon = 'icons/clockcult/clockwork_garb.dmi'
	icon_state = "judicial_visor_0"
	item_state = "sunglasses"
	eyeprot = 1
	species_fit = list()
	actions_types = list(/datum/action/item_action/clock_toggle_visor)
	var/active = FALSE //If the visor is online
	var/recharging = FALSE //If the visor is currently recharging
	var/obj/item/clockwork/judicial_reticule/reticule //the targeting reticule in the wearer's hand, if any
	var/recharge_cooldown = 300 //divided by 10 if ratvar is alive

/datum/action/item_action/clock_toggle_visor
	name = "Create Judicial Marker"
	desc = "Allows you to smite an area."

/obj/item/clothing/glasses/judicial_visor/New()
	. = ..()
	all_clockwork_objects += src
	update_worn_icon()

/obj/item/clothing/glasses/judicial_visor/Destroy()
	all_clockwork_objects -= src
	remove_reticule()
	return ..()

/obj/item/clothing/glasses/judicial_visor/cultify()
	return

/obj/item/clothing/glasses/judicial_visor/proc/update_worn_icon()
	icon_state = "judicial_visor_[active && !recharging]"
	wear_override = new/icon("icon" = 'icons/clockcult/eyes.dmi', "icon_state" = icon_state)
	if(ismob(loc))
		var/mob/M = loc
		M.update_inv_glasses()

/obj/item/clothing/glasses/judicial_visor/proc/remove_reticule()
	if(reticule && !reticule.gcDestroyed)
		qdel(reticule)
	reticule = null

/obj/item/clothing/glasses/judicial_visor/item_action_slot_check(slot, mob/user)
	if(slot != slot_glasses)
		return 0
	return ..()

/obj/item/clothing/glasses/judicial_visor/equipped(var/mob/living/user, var/slot, hand_index = 0)
	..()
	if(slot != slot_glasses)
		update_status(FALSE)
		remove_reticule()
		return 0
	if(is_servant_of_ratvar(user))
		update_status(TRUE)
	else
		update_status(FALSE)
	if(isanycultist(user)) //Cultists spontaneously combust
		to_chat(user, "<span class='heavy_brass'>\"Consider yourself judged, whelp.\"</span>")
		to_chat(user, "<span class='userdanger'>You suddenly catch fire!</span>")
		user.clock_ignite(5)
	return 1

/obj/item/clothing/glasses/judicial_visor/unequipped(mob/user, var/from_slot = null)
	. = ..()
	update_status(FALSE)
	remove_reticule()

/obj/item/clothing/glasses/judicial_visor/attack_self(mob/user)
	if(!is_servant_of_ratvar(user) || src != user.get_item_by_slot(slot_glasses))
		return
	if(reticule)
		to_chat(user, "<span class='brass'>You dispel the power of [src].</span>")
		remove_reticule()
		return
	if(recharging)
		to_chat(user, "<span class='warning'>[src] is still recharging!</span>")
		return
	if(user.incapacitated())
		return
	reticule = new(user)
	reticule.visor = src
	if(!user.put_in_hands(reticule))
		to_chat(user, "<span class='warning'>You need a free hand to direct [src]'s power!</span>")
		remove_reticule()
		return
	to_chat(user, "<span class='brass'><i>You harness [src]'s power.</i> <b>Click a target to place a judicial marker! Use the reticule in your hand to cancel.</b></span>")

/obj/item/clothing/glasses/judicial_visor/proc/update_status(change_to)
	if(recharging || !isliving(loc))
		active = FALSE
		update_worn_icon()
		return 0
	if(active == change_to)
		return 0
	var/mob/living/L = loc
	active = change_to
	update_worn_icon()
	if(!is_servant_of_ratvar(L) || L.stat)
		return 0
	if(active)
		to_chat(L, "<span class='notice'>As you put on [src], its lens begins to glow, information flashing before your eyes.</span>")
		to_chat(L, "<span class='heavy_brass'>Judicial visor active. Use the action button to gain the ability to smite the unworthy.</span>")
	else
		to_chat(L, "<span class='notice'>As you take off [src], its lens darkens once more.</span>")
	return 1

/obj/item/clothing/glasses/judicial_visor/proc/start_recharge(mob/living/user, var/multiplier = 1)
	recharging = TRUE
	update_worn_icon()
	clock_timer(clock_callback(src, .proc/recharge_visor, user), (ratvar_awakens ? recharge_cooldown * 0.1 : recharge_cooldown) * multiplier) //Cooldown is reduced by 10x if Ratvar is up

/obj/item/clothing/glasses/judicial_visor/proc/recharge_visor(mob/living/user)
	recharging = FALSE
	if(user && src == user.get_item_by_slot(slot_glasses))
		to_chat(user, "<span class='brass'>Your [name] hums. It is ready.</span>")
		active = is_servant_of_ratvar(user) ? TRUE : FALSE
	else
		active = FALSE
	update_worn_icon()

//The reticule a visor wearer holds while aiming.
/obj/item/clockwork/judicial_reticule
	name = "judicial reticule"
	desc = "The focused power of a judicial visor."
	clockwork_desc = "Click a target within sight to place a judicial marker. Use it in your hand to dispel it."
	icon = 'icons/clockcult/visor_reticule.dmi'
	abstract = TRUE
	cant_drop = TRUE
	w_class = W_CLASS_GIANT
	var/obj/item/clothing/glasses/judicial_visor/visor

/obj/item/clockwork/judicial_reticule/Destroy()
	if(visor && visor.reticule == src)
		visor.reticule = null
	visor = null
	return ..()

/obj/item/clockwork/judicial_reticule/attack_self(mob/user)
	to_chat(user, "<span class='brass'>You dispel the power of [visor ? visor : "the visor"].</span>")
	qdel(src)

/obj/item/clockwork/judicial_reticule/dropped(mob/user)
	..()
	if(!gcDestroyed)
		qdel(src)

/obj/item/clockwork/judicial_reticule/preattack(atom/target, mob/user, proximity_flag, click_parameters)
	place_marker(target, user)
	return 1

/obj/item/clockwork/judicial_reticule/afterattack(atom/target, mob/user, proximity_flag, click_parameters)
	if(!proximity_flag)
		place_marker(target, user)

/obj/item/clockwork/judicial_reticule/proc/place_marker(atom/target, mob/living/user)
	if(gcDestroyed || !visor || !istype(user))
		return
	if(user.incapacitated() || visor != user.get_item_by_slot(slot_glasses) || !is_servant_of_ratvar(user))
		qdel(src)
		return
	if(!isturf(user.loc) || !target || !(get_turf(target) in view(7, get_turf(user))))
		return
	var/obj/item/clothing/glasses/judicial_visor/our_visor = visor
	for(var/obj/item/clothing/glasses/judicial_visor/V in get_contents_in_object(user))
		if(V == our_visor)
			continue
		V.start_recharge(user, 2) //To prevent exploiting multiple visors to bypass the cooldown
	clockwork_say(user, text2ratvar("Kneel, heathens!"))
	user.visible_message("<span class='warning'>[user]'s judicial visor fires a stream of energy at [target], creating a strange mark!</span>", "<span class='heavy_brass'>You direct [our_visor]'s power to [target]. You must wait for some time before doing this again.</span>")
	var/turf/targetturf = get_turf(target)
	new/obj/effect/clockwork/judicial_marker(targetturf, user)
	log_attack("[key_name(user)] created a judicial marker at [formatJumpTo(targetturf)]")
	our_visor.start_recharge(user)
	qdel(src)

//Judicial marker: Created by the judicial visor. Immediately applies Belligerent and briefly knocks down, then after 3 seconds does large damage and briefly knocks down again
/obj/effect/clockwork/judicial_marker
	name = "judicial marker"
	desc = "You get the feeling that you shouldn't be standing here."
	clockwork_desc = "A sigil that will soon erupt and smite any unenlightened nearby."
	icon = 'icons/clockcult/96x96.dmi'
	pixel_x = -32
	pixel_y = -32
	layer = BELOW_MOB_LAYER
	var/mob/user

/obj/effect/clockwork/judicial_marker/New(loc, caster)
	. = ..()
	set_light(1.4, 2, "#FE9C11")
	user = caster
	clock_async(src, .proc/judicialblast)

/obj/effect/clockwork/judicial_marker/proc/judicialblast()
	playsound(src, 'sound/weapons/marauder.ogg', 50, 1, 1, 1)
	flick("judicial_marker", src)
	for(var/mob/living/carbon/C in range(1, src))
		var/datum/clock_status/belligerent/B = C.apply_status_effect(STATUS_EFFECT_BELLIGERENT)
		if(!QDELETED(B))
			B.end_time = world.time + 30
			C.Knockdown(1) //knocks down for half a second if affected
	sleep(16)
	name = "judicial blast"
	layer = ABOVE_ALL_MOB_LAYER
	flick("judicial_explosion", src)
	set_light(1.4, 2, "#B451A1")
	sleep(13)
	name = "judicial explosion"
	var/targetsjudged = 0
	playsound(src, 'sound/effects/explosionfar.ogg', 100, 1, 1, 1)
	set_light(0)
	for(var/mob/living/L in range(1, src))
		if(is_servant_of_ratvar(L))
			continue
		if(L.null_rod_check())
			var/obj/item/I = L.null_rod_check()
			L.visible_message("<span class='warning'>Strange energy flows into [L]'s [I.name]!</span>", \
			"<span class='userdanger'>Your [I.name] shields you from [src]!</span>")
			continue
		L.Knockdown(1) //knocks down briefly when exploding
		if(!isanycultist(L))
			L.visible_message("<span class='warning'>[L] is struck by a judicial explosion!</span>", \
			"<span class='userdanger'>[!issilicon(L) ? "An unseen force slams you into the ground!" : "ERROR: Motor servos disabled by external source!"]</span>")
		else
			L.visible_message("<span class='warning'>[L] is struck by a judicial explosion!</span>", \
			"<span class='heavy_brass'>\"Keep an eye out, filth.\"</span>\n<span class='userdanger'>A burst of heat crushes you against the ground!</span>")
			L.adjust_fire_stacks(2) //sets cultist targets on fire
			L.clock_ignite()
			L.adjustFireLoss(5)
		targetsjudged++
		if(!QDELETED(L))
			L.adjustBruteLoss(20) //does a decent amount of damage
		add_logs(user, L, "struck with a judicial blast")
	to_chat(user, "<span class='brass'><b>[targetsjudged ? "Successfully judged <span class='neovgre'>[targetsjudged]</span>":"Judged no"] heretic[targetsjudged == 1 ? "":"s"].</b></span>")
	sleep(3) //so the animation completes properly
	qdel(src)

/obj/effect/clockwork/judicial_marker/ex_act(severity)
	return
