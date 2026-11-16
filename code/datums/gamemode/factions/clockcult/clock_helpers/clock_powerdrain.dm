//horrifying power drain proc made for clockcult's power drain in lieu of six istypes or six for(x in view) loops
/atom/movable/proc/power_drain(clockcult_user)
	var/obj/item/weapon/cell/cell = get_cell()
	if(cell)
		return cell.power_drain(clockcult_user)
	return 0

/obj/item/weapon/melee/baton/power_drain(clockcult_user)	//balance memes
	return 0

/obj/item/weapon/gun/power_drain(clockcult_user)	//balance memes
	return 0

/obj/machinery/power/apc/power_drain(clockcult_user)
	if(cell && cell.charge)
		spark(src, 2)
		. = min(cell.charge, MIN_CLOCKCULT_POWER*3)
		cell.use(.) //Better than a power sink!
		if(!cell.charge && !shorted)
			shorted = 1
			visible_message("<span class='warning'>The [name]'s screen blurs with static.</span>")
		update()
		update_icon()

/obj/machinery/power/battery/power_drain(clockcult_user)
	if(charge > 0)
		. = min(charge, MIN_CLOCKCULT_POWER*3)
		charge = max(0, charge - . * 50)
		if(!charge)
			spark(src, 5)
			visible_message("<span class='warning'>[src] lets out a flurry of sparks as its charge runs dry!</span>")
		update_icon()

/obj/item/weapon/cell/power_drain(clockcult_user)
	if(charge)
		. = min(charge, MIN_CLOCKCULT_POWER*3)
		use(.)
		update_icon()

/mob/living/silicon/robot/power_drain(clockcult_user)
	var/obj/item/weapon/cell/C = get_cell()
	if((!clockcult_user || !is_servant_of_ratvar(src)) && C && C.charge)
		. = min(C.charge, MIN_CLOCKCULT_POWER*4)
		C.use(.)
		spark(src, 3)

/obj/mecha/power_drain(clockcult_user)
	if((!clockcult_user || (occupant && !is_servant_of_ratvar(occupant))) && cell && cell.charge)
		. = min(cell.charge, MIN_CLOCKCULT_POWER*4)
		cell.use(.)
		spark(src, 3)
