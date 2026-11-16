//A structure with integrity that can be attacked and destroyed, leaving debris behind. Base of all clockwork structures.
/obj/structure/destructible
	var/obj_integrity
	var/max_integrity = 100
	var/break_message = "<span class='warning'>The strange, admin-y structure breaks!</span>" //The message shown when a structure breaks
	var/break_sound = 'sound/effects/Glassbr1.ogg' //The sound played when a structure breaks
	var/list/debris = null //Parts left behind when a structure breaks, takes the form of list(path = amount_to_spawn)
	var/resistance_flags = 0

/obj/structure/destructible/New()
	..()
	obj_integrity = max_integrity

/obj/structure/destructible/proc/play_attack_sound(var/damage_amount, var/damage_type = BRUTE, var/damage_flag = 0)
	if(damage_type == BURN)
		playsound(src, 'sound/items/Welder.ogg', 60, 1)
	else if(damage_amount)
		playsound(src, 'sound/weapons/smash.ogg', 50, 1)
	else
		playsound(src, 'sound/weapons/tap.ogg', 50, 1)

//returns the damage dealt
/obj/structure/destructible/take_damage(var/damage_amount, var/damage_type = BRUTE, var/damage_flag = 0, var/sound_effect = 1, var/attack_dir)
	if(gcDestroyed || !obj_integrity)
		return 0
	if(damage_type != BRUTE && damage_type != BURN)
		return 0
	if(sound_effect)
		play_attack_sound(damage_amount, damage_type, damage_flag)
	if(resistance_flags & CLOCK_INDESTRUCTIBLE)
		return 0
	if(damage_amount <= 0)
		return 0
	. = damage_amount
	obj_integrity = max(obj_integrity - damage_amount, 0)
	if(obj_integrity <= 0)
		deconstruct(FALSE)

/obj/structure/destructible/proc/deconstruct(var/disassembled = TRUE)
	if(!disassembled)
		if(break_message)
			visible_message(break_message)
		if(break_sound)
			playsound(src, break_sound, 50, 1)
		if(islist(debris))
			for(var/I in debris)
				for(var/i in 1 to debris[I])
					new I (get_turf(src))
	qdel(src)

/obj/structure/destructible/proc/examine_status(var/mob/user)
	var/healthpercent = (obj_integrity/max_integrity) * 100
	switch(healthpercent)
		if(100 to INFINITY)
			return "It seems pristine and undamaged."
		if(50 to 100)
			return "It looks slightly damaged."
		if(25 to 50)
			return "It appears heavily damaged."
		if(0 to 25)
			return "<span class='warning'>It is falling apart!</span>"

/obj/structure/destructible/examine(var/mob/user)
	..()
	if(!(resistance_flags & CLOCK_INDESTRUCTIBLE))
		var/examine_status = examine_status(user)
		if(examine_status)
			to_chat(user, examine_status)

/obj/structure/destructible/proc/hulk_damage()
	return 150

/obj/structure/destructible/proc/attack_hulk(var/mob/living/carbon/human/user)
	user.do_attack_animation(src, user)
	user.visible_message("<span class='danger'>[user] smashes [src]!</span>")
	take_damage(hulk_damage(), BRUTE, "melee", 0)
	return TRUE

/obj/structure/destructible/proc/attack_generic(var/mob/user, var/damage_amount = 0, var/damage_type = BRUTE, var/damage_flag = 0, var/sound_effect = 1)
	user.do_attack_animation(src, user)
	user.delayNextAttack(8)
	return take_damage(damage_amount, damage_type, damage_flag, sound_effect, get_dir(src, user))

/obj/structure/destructible/proc/attacked_by(var/obj/item/I, var/mob/living/user)
	user.do_attack_animation(src, I)
	user.delayNextAttack(8)
	if(I.force)
		visible_message("<span class='danger'>[user] has hit [src] with [I]!</span>")
	return take_damage(I.force, I.damtype, "melee", 1, get_dir(src, user))

/obj/structure/destructible/proc/mech_melee_attack(var/obj/mecha/M)
	return take_damage(M.force, BRUTE, "melee", 1)

/obj/structure/destructible/attackby(var/obj/item/I, var/mob/user, var/params)
	if(user.a_intent == I_HURT || I.force)
		return attacked_by(I, user)
	return ..()

/obj/structure/destructible/attack_hand(var/mob/living/user)
	if(ishuman(user) && (M_HULK in user.mutations) && user.a_intent == I_HURT)
		return attack_hulk(user)
	return ..()

/obj/structure/destructible/attack_animal(var/mob/living/simple_animal/M)
	if(!M.melee_damage_upper)
		return
	M.visible_message("<span class='danger'>[M] [M.attacktext] [src]!</span>")
	return attack_generic(M, rand(M.melee_damage_lower, M.melee_damage_upper), M.melee_damage_type)

/obj/structure/destructible/attack_alien(var/mob/living/user)
	user.visible_message("<span class='danger'>[user] slashes at [src]!</span>")
	return attack_generic(user, 15, BRUTE)

/obj/structure/destructible/bullet_act(var/obj/item/projectile/Proj)
	. = ..()
	if(Proj.damage)
		visible_message("<span class='danger'>[src] is hit by \a [Proj]!</span>")
		take_damage(Proj.damage, Proj.damage_type, "bullet", 1)

/obj/structure/destructible/hitby(var/atom/movable/AM)
	. = ..()
	if(.)
		return
	var/tforce = 0
	if(ismob(AM))
		tforce = 10
	else if(isitem(AM))
		var/obj/item/I = AM
		tforce = I.throwforce
	visible_message("<span class='danger'>[src] is hit by [AM].</span>")
	take_damage(tforce, BRUTE, "melee", 1)

/obj/structure/destructible/ex_act(var/severity)
	switch(severity)
		if(1)
			take_damage(max(max_integrity, 250), BRUTE, "bomb", 0)
		if(2)
			take_damage(rand(100, 250), BRUTE, "bomb", 0)
		if(3)
			take_damage(rand(10, 90), BRUTE, "bomb", 0)

/obj/structure/destructible/blob_act()
	take_damage(40, BRUTE, "melee", 1)

/obj/structure/destructible/proc/can_be_unfasten_wrench(var/mob/user, var/silent)
	return SUCCESSFUL_UNFASTEN

/obj/structure/destructible/proc/default_unfasten_wrench(var/mob/user, var/obj/item/I, var/time = 20)
	var/can_be_unfasten = can_be_unfasten_wrench(user)
	if(!can_be_unfasten || can_be_unfasten == FAILED_UNFASTEN)
		return can_be_unfasten
	if(time)
		to_chat(user, "<span class='notice'>You begin [anchored ? "un" : ""]securing [src]...</span>")
	playsound(src, 'sound/items/Ratchet.ogg', 50, 1)
	var/prev_anchored = anchored
	if(!time || do_after(user, src, time))
		if(anchored != prev_anchored)
			return FAILED_UNFASTEN
		anchored = !anchored
		to_chat(user, "<span class='notice'>You [anchored ? "" : "un"]secure [src].</span>")
		playsound(src, 'sound/items/Deconstruct.ogg', 50, 1)
		return SUCCESSFUL_UNFASTEN
	return FAILED_UNFASTEN
