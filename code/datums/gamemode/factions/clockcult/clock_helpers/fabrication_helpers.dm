//For the clockwork fabricator, this proc exists to make it easy to customize what the fabricator does when hitting something.

//if a valid target, returns an associated list in this format;
//list("operation_time" = 15, "new_obj_type" = /obj/structure/window/reinforced/clockwork, "power_cost" = 5, "spawn_dir" = dir, "dir_in_new" = TRUE)
//if "clockworkify" is TRUE in that list, the target's own clockworkify() is used to convert it, and new_obj_type is only used to name the result
//otherwise, return literally any non-list thing but preferably FALSE
//returning TRUE won't produce the "cannot be fabricated" message and will still prevent fabrication

/atom/proc/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/atom/proc/consume_visual(obj/item/clockwork/replica_fabricator/fabricator, power_amount)
	if(fabricator.can_use_power(power_amount))
		var/obj/effect/temp_visual/ratvar/beam/itemconsume/B = new /obj/effect/temp_visual/ratvar/beam/itemconsume(get_turf(src))
		B.pixel_x = pixel_x
		B.pixel_y = pixel_y

//Turf conversion
/turf/simulated/wall/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent) //two sheets of metal for the girder, two for the plating
	return list("operation_time" = 50, "new_obj_type" = /turf/simulated/wall/mineral/clockwork, "power_cost" = POWER_WALL_TOTAL - (POWER_METAL * 4), "spawn_dir" = SOUTH, "clockworkify" = TRUE)

/turf/simulated/wall/mineral/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent) //two sheets of metal
	return list("operation_time" = 50, "new_obj_type" = /turf/simulated/wall/mineral/clockwork, "power_cost" = POWER_WALL_TOTAL - (POWER_METAL * 2), "spawn_dir" = SOUTH, "clockworkify" = TRUE)

/turf/simulated/wall/cult/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent) //no metal
	return list("operation_time" = 80, "new_obj_type" = /turf/simulated/wall/mineral/clockwork, "power_cost" = POWER_WALL_TOTAL, "spawn_dir" = SOUTH, "clockworkify" = TRUE)

/turf/simulated/wall/r_wall/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/turf/simulated/wall/invulnerable/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/turf/simulated/wall/mineral/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 50, "new_obj_type" = /turf/simulated/floor/mineral/clockwork, "power_cost" = -POWER_WALL_MINUS_FLOOR, "spawn_dir" = SOUTH)

/turf/simulated/floor/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 30, "new_obj_type" = /turf/simulated/floor/mineral/clockwork, "power_cost" = POWER_FLOOR, "spawn_dir" = SOUTH, "clockworkify" = TRUE)

/turf/simulated/floor/asteroid/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/turf/simulated/floor/engine/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/turf/simulated/floor/mineral/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	if(locate(/obj/structure/table) in src)
		return FALSE
	if(locate(/obj/structure/falsewall) in contents)
		to_chat(user, "<span class='warning'>There is a false wall in the way, preventing you from fabricating a clockwork wall on [src].</span>")
		return TRUE
	if(has_dense_content())
		to_chat(user, "<span class='warning'>Something is in the way, preventing you from fabricating a clockwork wall on [src].</span>")
		return TRUE
	var/operation_time = 100
	if(!ratvar_awakens && fabricator.speed_multiplier > 0) //if ratvar isn't awake, this always takes 10 seconds
		operation_time /= fabricator.speed_multiplier
	return list("operation_time" = operation_time, "new_obj_type" = /turf/simulated/wall/mineral/clockwork, "power_cost" = POWER_WALL_MINUS_FLOOR, "spawn_dir" = SOUTH)

//Metal conversion
/obj/item/stack/tile/metal/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	var/amount_temp = amount
	var/no_delete = FALSE
	if(amount_temp < 2)
		to_chat(user, "<span class='warning'>You need at least <b>2</b> floor tiles to convert into power.</span>")
		return TRUE
	if(amount_temp % 2)
		amount_temp--
		no_delete = TRUE
		use(amount_temp)
	amount_temp *= 12.5 //each tile is 12.5 power so this is 2 tiles to 25 power
	consume_visual(fabricator, amount_temp)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = -amount_temp, "spawn_dir" = SOUTH, "no_target_deletion" = no_delete)

/obj/item/stack/rods/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	var/power_amount = -(amount*POWER_ROD)
	consume_visual(fabricator, power_amount)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = power_amount, "spawn_dir" = SOUTH)

/obj/item/stack/sheet/metal/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	var/power_amount = -(amount*POWER_METAL)
	consume_visual(fabricator, power_amount)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = power_amount, "spawn_dir" = SOUTH)

/obj/item/stack/sheet/plasteel/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	var/power_amount = -(amount*POWER_PLASTEEL)
	consume_visual(fabricator, power_amount)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = power_amount, "spawn_dir" = SOUTH)

//Brass directly to power
/obj/item/stack/sheet/brass/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	var/power_amount = -(amount*POWER_FLOOR)
	consume_visual(fabricator, power_amount)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = power_amount, "spawn_dir" = SOUTH)

//Airlock conversion
/obj/machinery/door/airlock/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 60, "new_obj_type" = /obj/machinery/door/airlock/clockwork, "power_cost" = POWER_WALL_TOTAL, "spawn_dir" = dir, "clockworkify" = TRUE)

/obj/machinery/door/airlock/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

//Table conversion
/obj/structure/table/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 20, "new_obj_type" = /obj/structure/table/reinforced/clockwork, "power_cost" = POWER_STANDARD - (POWER_METAL * 2), "spawn_dir" = SOUTH, "clockworkify" = TRUE)

/obj/structure/table/reinforced/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

//Window conversion
/obj/structure/window/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	for(var/obj/structure/grille/G in get_turf(src))
		clock_async(fabricator, /obj/item/clockwork/replica_fabricator/proc/fabricate, G, user, TRUE, TRUE)
	return list("operation_time" = 15, "new_obj_type" = /obj/structure/window/reinforced/clockwork, "power_cost" = POWER_FLOOR, "spawn_dir" = dir, "clockworkify" = TRUE)

/obj/structure/window/full/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	. = ..()
	if(islist(.))
		var/list/L = .
		L["operation_time"] = 30
		L["power_cost"] = POWER_STANDARD

/obj/structure/window/reinforced/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

/obj/structure/window/full/reinforced/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

//Windoor conversion
/obj/machinery/door/window/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 30, "new_obj_type" = /obj/machinery/door/window/clockwork, "power_cost" = POWER_STANDARD, "spawn_dir" = dir, "clockworkify" = TRUE)

/obj/machinery/door/window/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

//Grille conversion
/obj/structure/grille/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 15, "new_obj_type" = /obj/structure/grille/replicant, "power_cost" = 0, "spawn_dir" = dir, "clockworkify" = TRUE)

/obj/structure/grille/replicant/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return FALSE

//Girder conversion
/obj/structure/girder/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 20, "new_obj_type" = /obj/structure/destructible/clockwork/wall_gear, "power_cost" = POWER_GEAR - (POWER_METAL * 2), "spawn_dir" = SOUTH)

/obj/structure/girder/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	return list("operation_time" = 20, "new_obj_type" = /obj/structure/destructible/clockwork/wall_gear, "power_cost" = 0, "spawn_dir" = SOUTH)

//Hitting a clockwork structure will try to repair it.
/obj/structure/destructible/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	. = TRUE
	var/list/repair_values = list()
	if(!fabricator.fabricator_repair_checks(repair_values, src, user))
		return
	user.visible_message("<span class='notice'>[user]'s [fabricator.name] starts covering [src] in glowing orange energy...</span>", \
	"<span class='alloy'>You start repairing [src]...</span>")
	fabricator.repairing = src
	while(fabricator && user && src)
		if(!clock_do_after(user, repair_values["healing_for_cycle"] * fabricator.speed_multiplier, src, \
			extra_checks = clock_callback(fabricator, /obj/item/clockwork/replica_fabricator.proc/fabricator_repair_checks, repair_values, src, user, TRUE)))
			break
		obj_integrity = clamp(obj_integrity + repair_values["healing_for_cycle"], 0, max_integrity)
		fabricator.modify_stored_power(-repair_values["power_required"])
		playsound(src, 'sound/machines/click.ogg', 50, 1)

	if(fabricator)
		fabricator.repairing = null
		if(user)
			user.visible_message("<span class='notice'>[user]'s [fabricator.name] stops covering [src] with glowing orange energy.</span>", \
			"<span class='alloy'>You finish repairing [src]. It is now at <b>[obj_integrity]/[max_integrity]</b> integrity.</span>")

//Hitting a sigil of transmission will try to charge from it.
/obj/effect/clockwork/sigil/transmission/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	. = TRUE
	var/list/charge_values = list()
	if(!fabricator.sigil_charge_checks(charge_values, src, user))
		return
	user.visible_message("<span class='notice'>[user]'s [fabricator.name] starts draining glowing orange energy from [src]...</span>", \
	"<span class='alloy'>You start recharging your [fabricator.name]...</span>")
	fabricator.recharging = src
	while(fabricator && user && src)
		if(!clock_do_after(user, 10, src, clock_callback(fabricator, /obj/item/clockwork/replica_fabricator.proc/sigil_charge_checks, charge_values, src, user, TRUE)))
			break
		modify_charge(charge_values["power_gain"])
		fabricator.modify_stored_power(charge_values["power_gain"])
		playsound(src, 'sound/clockcult/light_flicker.ogg', charge_values["power_gain"] * 0.1, 1)

	if(fabricator)
		fabricator.recharging = null
		if(user)
			user.visible_message("<span class='notice'>[user]'s [fabricator.name] stops draining glowing orange energy from [src].</span>", \
			"<span class='alloy'>You finish recharging your [fabricator.name]. It now contains <b>[DisplayPower(fabricator.get_power())]/[DisplayPower(fabricator.get_max_power())]</b> power.</span>")

//Fabricator mob heal proc, to avoid as much copypaste as possible.
/mob/living/proc/fabricator_heal(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator)
	var/list/repair_values = list()
	if(!fabricator.fabricator_repair_checks(repair_values, src, user))
		return
	user.visible_message("<span class='notice'>[user]'s [fabricator.name] starts coverin[src == user ? "g [user.p_them()]" : "g [src]"] in glowing orange energy...</span>", \
	"<span class='alloy'>You start repairin[src == user ? "g yourself" : "g [src]"]...</span>")
	fabricator.repairing = src
	while(fabricator && user && src)
		if(!clock_do_after(user, repair_values["healing_for_cycle"] * fabricator.speed_multiplier, src, \
			extra_checks = clock_callback(fabricator, /obj/item/clockwork/replica_fabricator.proc/fabricator_repair_checks, repair_values, src, user, TRUE)))
			break
		fabricator_heal_tick(repair_values["healing_for_cycle"])
		fabricator.modify_stored_power(-repair_values["power_required"])
		playsound(src, 'sound/machines/click.ogg', 50, 1)

	if(fabricator)
		fabricator.repairing = null

	return TRUE

/mob/living/proc/fabricator_heal_tick(amount)
	var/static/list/damage_heal_order = list(BRUTE, BURN, TOX, OXY)
	heal_ordered_damage(amount, damage_heal_order)

/mob/living/simple_animal/fabricator_heal_tick(amount)
	adjustHealth(-amount)

//Hitting a ratvar'd silicon will also try to repair it.
/mob/living/silicon/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	. = TRUE
	if(health == maxHealth) //if we're at maximum health, replace the turf under us
		return FALSE
	else if(fabricator_heal(user, fabricator) && user)
		user.visible_message("<span class='notice'>[user]'s [fabricator.name] stops coverin[src == user ? "g [user.p_them()]" : "g [src]"] with glowing orange energy.</span>", \
		"<span class='alloy'>You finish repairin[src == user ? "g yourself. You are":"g [src]. [p_they(TRUE)] [p_are()]"] now at <b>[abs((-100) - health)]/[abs((-100) - maxHealth)]</b> health.</span>")

//Same with clockwork mobs.
/mob/living/simple_animal/hostile/clockwork/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent)
	. = TRUE
	if(health == maxHealth) //if we're at maximum health, replace the turf under us
		return FALSE
	else if(fabricator_heal(user, fabricator) && user)
		user.visible_message("<span class='notice'>[user]'s [fabricator.name] stops coverin[src == user ? "g [user.p_them()]" : "g [src]"] with glowing orange energy.</span>", \
		"<span class='alloy'>You finish repairin[src == user ? "g yourself. You are":"g [src]. [p_they(TRUE)] [p_are()]"] now at <b>[health]/[maxHealth]</b> health.</span>")

//Convert shards and gear bits directly to power
/obj/item/clockwork/alloy_shards/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent, power_amount)
	if(!power_amount)
		power_amount = -POWER_STANDARD
	consume_visual(fabricator, power_amount)
	if(!silent) //looper no looping
		for(var/obj/item/clockwork/alloy_shards/S in get_turf(src)) //convert all other shards in the turf if we can
			if(S == src)
				continue //we want the shards to be fabricated after the main shard, thus this delay
			clock_timer(clock_callback(fabricator, /obj/item/clockwork/replica_fabricator.proc/fabricate, S, user, TRUE), 0)
	return list("operation_time" = 0, "new_obj_type" = null, "power_cost" = power_amount, "spawn_dir" = SOUTH)

/obj/item/clockwork/alloy_shards/medium/gear_bit/large/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent, power_amount)
	if(!power_amount)
		power_amount = -(CLOCKCULT_POWER_UNIT*0.08)
	return ..()

/obj/item/clockwork/alloy_shards/large/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent, power_amount)
	if(!power_amount)
		power_amount = -(CLOCKCULT_POWER_UNIT*0.06)
	return ..()

/obj/item/clockwork/alloy_shards/medium/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent, power_amount)
	if(!power_amount)
		power_amount = -(CLOCKCULT_POWER_UNIT*0.04)
	return ..()

/obj/item/clockwork/alloy_shards/small/fabrication_vals(mob/living/user, obj/item/clockwork/replica_fabricator/fabricator, silent, power_amount)
	if(!power_amount)
		power_amount = -(CLOCKCULT_POWER_UNIT*0.02)
	return ..()
