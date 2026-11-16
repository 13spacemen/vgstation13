//Used by the Geis scripture to hold its target in place
/datum/locking_category/geis_binding

/obj/structure/destructible/clockwork/geis_binding
	name = "glowing ring"
	desc = "A flickering, glowing purple ring around a target."
	clockwork_desc = "A binding ring around a target, preventing them from taking action."
	max_integrity = 20
	light_range = 2
	light_power = 0.8
	light_color = "#AF0AAF"
	anchored = FALSE
	density = FALSE
	immune_to_servant_attacks = TRUE
	can_be_repaired = FALSE
	icon = 'icons/clockcult/clockwork_effects.dmi'
	icon_state = "geisbinding_full"
	break_message = null
	break_sound = 'sound/clockcult/repulse.ogg'
	debris = list()
	var/mob/living/bound_mob
	var/last_mob_health = 0
	var/image/top_overlay

/obj/structure/destructible/clockwork/geis_binding/New(loc)
	. = ..()
	clock_start_processing(src, 10)

/obj/structure/destructible/clockwork/geis_binding/Destroy()
	clock_stop_processing(src)
	release_mob()
	return ..()

/obj/structure/destructible/clockwork/geis_binding/process()
	var/tick_damage = 1
	if(locate(/obj/effect/clockwork/sigil/submission) in loc)
		tick_damage *= 0.5
	if(bound_mob)
		if(bound_mob.gcDestroyed || bound_mob.locked_to != src)
			bound_mob = null
			take_damage(obj_integrity, BRUTE, 0, FALSE)
			return
		if(is_servant_of_ratvar(bound_mob)) //servants are freed automatically
			take_damage(obj_integrity, BRUTE, 0, FALSE)
			return
		if(last_mob_health > bound_mob.health)
			tick_damage += last_mob_health - bound_mob.health
		last_mob_health = bound_mob.health
		hold_mob()
	else
		tick_damage = obj_integrity //nothing to hold
	take_damage(tick_damage, BRUTE, 0, FALSE)
	if(!gcDestroyed)
		playsound(src, 'sound/effects/EMPulse.ogg', min(tick_damage * 40, 100), TRUE, -4)

/obj/structure/destructible/clockwork/geis_binding/attack_hand(mob/living/user)
	return

/obj/structure/destructible/clockwork/geis_binding/attackby(obj/item/I, mob/user, params)
	if(is_servant_of_ratvar(user) && istype(I, /obj/item/clockwork/slab))
		user.visible_message("<span class='warning'>[user] starts to dispel [src]...</span>", "<span class='danger'>You start to dispel [src]...</span>")
		if(clock_do_after(user, 30, src))
			user.visible_message("<span class='warning'>[user] dispels [src]!</span>", "<span class='danger'>You dispel [src]!</span>")
			take_damage(obj_integrity, BRUTE, 0, FALSE)
		return 1
	return ..()

/obj/structure/destructible/clockwork/geis_binding/emp_act(severity)
	new /obj/effect/temp_visual/emp(loc)
	qdel(src)

/obj/structure/destructible/clockwork/geis_binding/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	playsound(src, 'sound/effects/EMPulse.ogg', 50, 1)

/obj/structure/destructible/clockwork/geis_binding/take_damage(damage_amount, damage_type = BRUTE, damage_flag = 0, sound_effect = 1, attack_dir)
	. = ..()
	if(. && !gcDestroyed)
		update_icon()

/obj/structure/destructible/clockwork/geis_binding/update_icon()
	alpha = min(255 * ((obj_integrity/max_integrity) + 0.2) , 255)

//keeps the bound mob unable to act or speak
/obj/structure/destructible/clockwork/geis_binding/proc/hold_mob()
	if(!bound_mob)
		return
	bound_mob.Stun(2)
	if(iscarbon(bound_mob))
		var/mob/living/carbon/C = bound_mob
		C.silent = max(C.silent, 3)

/obj/structure/destructible/clockwork/geis_binding/proc/bind_mob(var/mob/living/M)
	if(!istype(M) || bound_mob)
		return FALSE
	forceMove(get_turf(M))
	lock_atom(M, /datum/locking_category/geis_binding)
	if(M.locked_to != src)
		return FALSE
	bound_mob = M
	desc = "A flickering, glowing purple ring around [M]."
	clockwork_desc = "A binding ring around [M], preventing [M.p_them()] from taking action."
	icon_state = "geisbinding"
	plane = M.plane
	layer = M.layer - 0.01
	top_overlay = image('icons/clockcult/clockwork_effects.dmi', "geisbinding_top")
	top_overlay.layer = M.layer + 0.01
	overlays += top_overlay
	last_mob_health = M.health
	for(var/obj/item/I in M.held_items)
		M.drop_item(I)
	M.visible_message("<span class='warning'>A [name] appears around [M]!</span>", "<span class='warning'>A [name] appears around you!</span>")
	repair_and_interrupt()
	return TRUE

/obj/structure/destructible/clockwork/geis_binding/proc/release_mob()
	var/mob/living/M = bound_mob
	bound_mob = null
	if(!M || M.gcDestroyed)
		return
	if(M.locked_to == src)
		unlock_atom(M)
	var/obj/effect/temp_visual/ratvar/geis_binding/G = new /obj/effect/temp_visual/ratvar/geis_binding(M.loc)
	var/obj/effect/temp_visual/ratvar/geis_binding/T = new /obj/effect/temp_visual/ratvar/geis_binding/top(M.loc)
	G.alpha = alpha
	T.alpha = alpha
	animate(G, transform = matrix()*2, alpha = 0, time = 8, easing = EASE_OUT)
	animate(T, transform = matrix()*2, alpha = 0, time = 8, easing = EASE_OUT)
	M.visible_message("<span class='warning'>[src] snaps into glowing pieces and dissipates!</span>")
	M.SetStunned(0)
	if(iscarbon(M))
		var/mob/living/carbon/C = M
		C.silent = 0

/obj/structure/destructible/clockwork/geis_binding/proc/repair_and_interrupt()
	obj_integrity = max_integrity
	update_icon()
	hold_mob()
	visible_message("<span class='sevtug'>[src] flares brightly!</span>")
	var/obj/effect/temp_visual/ratvar/geis_binding/G1 = new /obj/effect/temp_visual/ratvar/geis_binding(loc)
	var/obj/effect/temp_visual/ratvar/geis_binding/G2 = new /obj/effect/temp_visual/ratvar/geis_binding(loc)
	var/obj/effect/temp_visual/ratvar/geis_binding/T1 = new /obj/effect/temp_visual/ratvar/geis_binding/top(loc)
	var/obj/effect/temp_visual/ratvar/geis_binding/T2 = new /obj/effect/temp_visual/ratvar/geis_binding/top(loc)
	animate(G1, pixel_y = pixel_y + 9, alpha = 0, time = 8, easing = EASE_IN)
	animate(G2, pixel_y = pixel_y - 9, alpha = 0, time = 8, easing = EASE_IN)
	animate(T1, pixel_y = pixel_y + 9, alpha = 0, time = 8, easing = EASE_IN)
	animate(T2, pixel_y = pixel_y - 9, alpha = 0, time = 8, easing = EASE_IN)
