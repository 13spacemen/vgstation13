//Ratvarian spear: A relatively fragile spear from the Celestial Derelict. Deals extreme damage to silicons and enemy cultists, but doesn't last long when summoned.
/obj/item/clockwork/ratvarian_spear
	name = "ratvarian spear"
	desc = "A razor-sharp spear made of brass. It thrums with barely-contained energy."
	clockwork_desc = "A powerful spear of Ratvarian making. It's more effective against enemy cultists and silicons."
	icon = 'icons/clockcult/clockwork_objects.dmi'
	icon_state = "ratvarian_spear"
	item_state = "ratvarian_spear"
	inhand_states = list("left_hand" = 'icons/clockcult/clockwork_lefthand.dmi', "right_hand" = 'icons/clockcult/clockwork_righthand.dmi')
	force = 15 //Extra damage is dealt to targets in attack()
	throwforce = 25
	armor_penetration = 10
	sharpness = 1.5
	sharpness_flags = SHARP_TIP | SHARP_BLADE
	attack_verb = list("stabbed", "poked", "slashed")
	hitsound = 'sound/weapons/bladeslice.ogg'
	w_class = W_CLASS_LARGE
	var/bonus_burn = 5
	var/break_at = 0 //world.time at which the spear breaks down, if any

/obj/item/clockwork/ratvarian_spear/Destroy()
	break_at = 0
	return ..()

/obj/item/clockwork/ratvarian_spear/ratvar_act()
	if(ratvar_awakens) //If Ratvar is alive, the spear is extremely powerful
		force = 20
		bonus_burn = 10
		throwforce = 40
		armor_penetration = 50
		clockwork_desc = initial(clockwork_desc)
		break_at = 0
	else
		force = initial(force)
		bonus_burn = initial(bonus_burn)
		throwforce = initial(throwforce)
		armor_penetration = initial(armor_penetration)
		clockwork_desc = "A powerful spear of Ratvarian making. It's more effective against enemy cultists and silicons, though it won't last for long."
		break_at = 0
		break_at = world.time + RATVARIAN_SPEAR_DURATION
		clock_timer(clock_callback(src, .proc/timed_break), RATVARIAN_SPEAR_DURATION + 1)

/obj/item/clockwork/ratvarian_spear/cyborg/ratvar_act() //doesn't break!
	..()
	clockwork_desc = "A powerful spear of Ratvarian making. It's more effective against enemy cultists and silicons."
	break_at = 0

/obj/item/clockwork/ratvarian_spear/examine(mob/user)
	..()
	if(is_servant_of_ratvar(user) || isobserver(user))
		to_chat(user, "<span class='inathneq_small'>Attacks on living non-Servants will generate <b>[bonus_burn]</b> units of vitality.</span>")
		if(!isrobot(user))
			to_chat(user, "<span class='brass'>Throwing the spear will do massive damage, break the spear, and knock down the target.</span>")

/obj/item/clockwork/ratvarian_spear/attack(mob/living/target, mob/living/carbon/human/user)
	. = ..()
	if(!QDELETED(target) && target.stat != DEAD && !target.null_rod_check() && !is_servant_of_ratvar(target)) //we do bonus damage on attacks unless they're a servant, have a null rod, or are dead
		var/bonus_damage = bonus_burn //normally a total of 20 damage, 30 with ratvar
		if(issilicon(target))
			target.visible_message("<span class='warning'>[target] shudders violently at [src]'s touch!</span>", "<span class='userdanger'>ERROR: Temperature rising!</span>")
			bonus_damage *= 5 //total 40 damage on borgs, 70 with ratvar
		else if(isanycultist(target) || isconstruct(target))
			to_chat(target, "<span class='userdanger'>Your body flares with agony at [src]'s presence!</span>")
			bonus_damage *= 3 //total 30 damage on cultists, 50 with ratvar
		target.adjustFireLoss(bonus_damage)
		clockwork_vitality += bonus_damage //adds the damage done to existing vitality

/obj/item/clockwork/ratvarian_spear/throw_impact(atom/target, speed, mob/user)
	var/turf/T = get_turf(target)
	if(isliving(target))
		var/mob/living/L = target
		if(is_servant_of_ratvar(L))
			if(L.put_in_active_hand(src))
				L.visible_message("<span class='warning'>[L] catches [src] out of the air!</span>")
			else
				L.visible_message("<span class='warning'>[src] bounces off of [L], as if repelled by an unseen force!</span>")
		else
			..()
			if(!L.null_rod_check())
				if(issilicon(L) || isanycultist(L))
					L.Knockdown(5)
				else
					L.Knockdown(2)
				L.adjustFireLoss(bonus_burn * 3)
				clockwork_vitality += bonus_burn * 3 //normally a total of 40 damage, 70 with ratvar
			break_spear(T)
	else
		..()

/obj/item/clockwork/ratvarian_spear/proc/timed_break()
	if(break_at && world.time >= break_at && !ratvar_awakens)
		break_spear()

/obj/item/clockwork/ratvarian_spear/proc/break_spear(turf/T)
	if(src)
		if(!T)
			T = get_turf(src)
		if(T) //make sure we're not in null or something
			T.visible_message("<span class='warning'>[src] [pick("cracks in two and fades away", "snaps in two and dematerializes")]!</span>")
			new /obj/effect/temp_visual/ratvar/spearbreak(T)
		qdel(src)
