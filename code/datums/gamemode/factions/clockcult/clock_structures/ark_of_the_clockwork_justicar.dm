//The gateway to Reebe, from which Ratvar emerges.
/obj/structure/destructible/clockwork/massive/celestial_gateway
	name = "ark of the Clockwork Justicar"
	desc = "A massive, thrumming rip in spacetime."
	clockwork_desc = "A portal to the Celestial Derelict. Massive and intimidating, it is the only thing that can both transport Ratvar and withstand the massive amount of energy he emits."
	max_integrity = 500
	mouse_opacity = 2
	icon = 'icons/clockcult/clockwork_effects.dmi'
	icon_state = "nothing"
	density = FALSE
	invisibility = INVISIBILITY_MAXIMUM
	resistance_flags = 0 | 0 | CLOCK_INDESTRUCTIBLE | 0
	can_be_repaired = FALSE
	immune_to_servant_attacks = TRUE
	var/progress_in_seconds = 0 //Once this reaches GATEWAY_RATVAR_ARRIVAL, it's game over
	var/purpose_fulfilled = FALSE
	var/first_sound_played = FALSE
	var/second_sound_played = FALSE
	var/third_sound_played = FALSE
	var/fourth_sound_played = FALSE
	var/obj/effect/clockwork/overlay/gateway_glow/glow
	var/list/required_components = list(BELLIGERENT_EYE = ARK_CONSUME_COST, VANGUARD_COGWHEEL = ARK_CONSUME_COST, GEIS_CAPACITOR = ARK_CONSUME_COST, REPLICANT_ALLOY = ARK_CONSUME_COST, HIEROPHANT_ANSIBLE = ARK_CONSUME_COST)

/obj/structure/destructible/clockwork/massive/celestial_gateway/New()
	. = ..()
	clock_async(src, .proc/spawn_animation)

/obj/structure/destructible/clockwork/massive/celestial_gateway/proc/spawn_animation()
	var/turf/T = get_turf(src)
	new/obj/effect/clockwork/general_marker/inathneq(T)
	hierophant_message("<span class='inathneq'>\"[text2ratvar("Engine, come forth and show your servants your mercy")]!\"</span>")
	playsound(T, 'sound/clockcult/invoke_general.ogg', 30, 0)
	sleep(10)
	new/obj/effect/clockwork/general_marker/sevtug(T)
	hierophant_message("<span class='sevtug'>\"[text2ratvar("Engine, come forth and show this station your decorating skills")]!\"</span>")
	playsound(T, 'sound/clockcult/invoke_general.ogg', 45, 0)
	sleep(10)
	new/obj/effect/clockwork/general_marker/nezbere(T)
	hierophant_message("<span class='nezbere'>\"[text2ratvar("Engine, come forth and shine your light across this realm")]!!\"</span>")
	playsound(T, 'sound/clockcult/invoke_general.ogg', 60, 0)
	sleep(10)
	new/obj/effect/clockwork/general_marker/nzcrentr(T)
	hierophant_message("<span class='nzcrentr'>\"[text2ratvar("Engine, come forth")].\"</span>")
	playsound(T, 'sound/clockcult/invoke_general.ogg', 75, 0)
	sleep(10)
	playsound(T, 'sound/clockcult/invoke_general.ogg', 100, 0)
	var/list/open_turfs = list()
	for(var/turf/simulated/floor/OT in orange(1, T))
		if(!is_blocked_turf(OT))
			open_turfs |= OT
	if(open_turfs.len)
		for(var/mob/living/L in T)
			L.forceMove(pick(open_turfs))
	resistance_flags &= ~CLOCK_INDESTRUCTIBLE
	density = TRUE
	invisibility = 0
	glow = new(get_turf(src))
	var/area/gate_area = get_area(src)
	hierophant_message("<span class='large_brass'><b>An Ark of the Clockwork Justicar has been created in [gate_area.name]!</b></span>", FALSE, src)
	clock_start_processing(src, 10)

/obj/structure/destructible/clockwork/massive/celestial_gateway/Destroy()
	clock_stop_processing(src)
	if(!purpose_fulfilled)
		var/area/gate_area = get_area(src)
		hierophant_message("<span class='large_brass'><b>An Ark of the Clockwork Justicar has fallen at [gate_area.name]!</b></span>")
		clock_sound_to_players(channel = CHANNEL_JUSTICAR_ARK, S = sound(null, 0))
	if(!purpose_fulfilled)
		clock_announce("Massive energy anomaly no longer on short-range scanners.","Anomaly Alert")
	if(glow)
		qdel(glow)
		glow = null
	. = ..()

/obj/structure/destructible/clockwork/massive/celestial_gateway/deconstruct(disassembled = TRUE)
	if(!gcDestroyed)
		if(!disassembled)
			resistance_flags |= CLOCK_INDESTRUCTIBLE
			visible_message("<span class='userdanger'>[src] begins to pulse uncontrollably... you might want to run!</span>")
			clock_sound_to_players(volume = 50, channel = CHANNEL_JUSTICAR_ARK, S = sound('sound/clockcult/clockcult_gateway_disrupted.ogg', 0))
			make_glow()
			glow.icon_state = "clockwork_gateway_disrupted"
			resistance_flags |= CLOCK_INDESTRUCTIBLE
			sleep(27)
			explosion(src, 1, 3, 8, 8)
	qdel(src)

/obj/structure/destructible/clockwork/massive/celestial_gateway/proc/make_glow()
	if(!glow)
		glow = new /obj/effect/clockwork/overlay/gateway_glow(get_turf(src))
		glow.linked = src

/obj/structure/destructible/clockwork/massive/celestial_gateway/ex_act(severity)
	var/damage = max((obj_integrity * 0.7) / severity, 100) //requires multiple bombs to take down
	take_damage(damage, BRUTE, "bomb", 0)

/obj/structure/destructible/clockwork/massive/celestial_gateway/attackby(obj/item/I, mob/living/user, params) //add components directly to the ark
	if(!is_servant_of_ratvar(user) || !still_needs_components())
		return ..()
	if(istype(I, /obj/item/clockwork/component))
		var/obj/item/clockwork/component/C = I
		if(required_components[C.component_id])
			required_components[C.component_id]--
			to_chat(user, "<span class='notice'>You add [C] to [src].</span>")
			user.drop_item(I, force_drop = 1)
			qdel(C)
		else
			to_chat(user, "<span class='notice'>[src] has enough [get_component_name(C.component_id)][C.component_id != REPLICANT_ALLOY ? "s":""].</span>")
		return 1
	else if(istype(I, /obj/item/clockwork/slab))
		var/obj/item/clockwork/slab/S = I
		var/used_components = FALSE
		var/used_all = TRUE
		for(var/i in S.stored_components)
			if(required_components[i])
				var/to_use = min(S.stored_components[i], required_components[i])
				required_components[i] -= to_use
				S.stored_components[i] -= to_use
				if(to_use)
					used_components = TRUE
				if(S.stored_components[i])
					used_all = FALSE
		if(used_components)
			update_slab_info(S)
			user.visible_message("<span class='notice'>[user][used_all ? "":" partially"] empties [S] into [src].</span>", \
			"<span class='notice'>You offload [used_all ? "all":"some"] of your slab's components into [src].</span>")
		return 1
	else
		return ..()

/obj/structure/destructible/clockwork/massive/celestial_gateway/proc/still_needs_components()
	for(var/i in required_components)
		if(required_components[i])
			return TRUE

/obj/structure/destructible/clockwork/massive/celestial_gateway/proc/get_arrival_text(s_on_time)
	. = "IMMINENT"
	if(!obj_integrity)
		. = "DETONATING"
	else if(GATEWAY_RATVAR_ARRIVAL - progress_in_seconds > 0)
		. = "[round(max((GATEWAY_RATVAR_ARRIVAL - progress_in_seconds) / (GATEWAY_SUMMON_RATE), 0), 1)][s_on_time ? "S":""]"

/obj/structure/destructible/clockwork/massive/celestial_gateway/examine(mob/user)
	icon_state = "spatial_gateway" //cheat wildly by pretending to have an icon
	..()
	icon_state = initial(icon_state)
	if(is_servant_of_ratvar(user) || isobserver(user))
		if(still_needs_components())
			to_chat(user, "<span class='big'><b>Components required until activation:</b></span>")
			for(var/i in required_components)
				if(required_components[i])
					to_chat(user, "[get_component_icon(i)] <span class='[get_component_span(i)]'>[get_component_name(i)][i != REPLICANT_ALLOY ? "s":""]:</span> \
					<span class='[get_component_span(i)]_large'>[required_components[i]]</span>")
		else
			to_chat(user, "<span class='big'><b>Seconds until Ratvar's arrival:</b> [get_arrival_text(TRUE)]</span>")
			switch(progress_in_seconds)
				if(-1000000 to GATEWAY_REEBE_FOUND)
					to_chat(user, "<span class='heavy_brass'>It's still opening.</span>")
				if(GATEWAY_REEBE_FOUND to GATEWAY_RATVAR_COMING)
					to_chat(user, "<span class='heavy_brass'>It's reached the Celestial Derelict and is drawing power from it.</span>")
				if(GATEWAY_RATVAR_COMING to 1000000)
					to_chat(user, "<span class='heavy_brass'>Ratvar is coming through the gateway!</span>")
	else
		switch(progress_in_seconds)
			if(-1000000 to GATEWAY_REEBE_FOUND)
				to_chat(user, "<span class='warning'>It's a swirling mass of blackness.</span>")
			if(GATEWAY_REEBE_FOUND to GATEWAY_RATVAR_COMING)
				to_chat(user, "<span class='warning'>It seems to be leading somewhere.</span>")
			if(GATEWAY_RATVAR_COMING to 1000000)
				to_chat(user, "<span class='boldwarning'>Something is coming through!</span>")

/obj/structure/destructible/clockwork/massive/celestial_gateway/process()
	if(!first_sound_played || prob(7))
		for(var/M in player_list)
			if(M && !isnewplayer(M))
				to_chat(M, "<span class='warning'><b>You hear otherworldly sounds from the [dir2text(get_dir(get_turf(M), get_turf(src)))]...</span>")
	if(!obj_integrity)
		return 0
	var/convert_dist = 1 + (round(Floor(progress_in_seconds, 15) * 0.067))
	for(var/t in RANGE_TURFS(convert_dist, loc))
		var/turf/T = t
		if(!T)
			continue
		if(get_dist(T, src) < 2)
			if(iswallturf(T))
				var/turf/simulated/wall/W = T
				W.dismantle_wall()
			else if(t && (isclosedturf(T) || !is_blocked_turf(T)))
				T.ChangeTurf(/turf/simulated/floor/mineral/clockwork)
		var/dist = clock_cheap_hypotenuse(T.x, T.y, x, y)
		if(dist < convert_dist)
			T.ratvar_act(FALSE, TRUE, 3)
	for(var/obj/O in orange(1, src))
		if(!O.pulledby && !istype(O, /obj/effect) && O.density)
			step_away(O, src, 2)
			O.update_icon()
	if(still_needs_components())
		if(!first_sound_played)
			clock_announce("Massive energy anomaly detected on short-range scanners. Attempting to triangulate location...", "Anomaly Alert")
			clock_sound_to_players(volume = 10, channel = CHANNEL_JUSTICAR_ARK, S = sound('sound/clockcult/clockcult_gateway_charging.ogg', 1))
			first_sound_played = TRUE
		make_glow()
		glow.icon_state = "clockwork_gateway_components"
		var/used_components = FALSE
		for(var/i in required_components)
			if(required_components[i])
				var/to_use = min(clockwork_component_cache[i], required_components[i])
				required_components[i] -= to_use
				clockwork_component_cache[i] -= to_use
				if(to_use)
					used_components = TRUE
		if(used_components)
			update_slab_info()
		if(still_needs_components())
			return
	progress_in_seconds += GATEWAY_SUMMON_RATE
	switch(progress_in_seconds)
		if(-1000000 to GATEWAY_REEBE_FOUND)
			if(!second_sound_played)
				new /obj/effect/temp_visual/decoy(loc, glow)
				clock_sound_to_players(volume = 30, channel = CHANNEL_JUSTICAR_ARK, S = sound('sound/clockcult/clockcult_gateway_charging.ogg', 1))
				second_sound_played = TRUE
			make_glow()
			glow.icon_state = "clockwork_gateway_charging"
		if(GATEWAY_REEBE_FOUND to GATEWAY_RATVAR_COMING)
			if(!third_sound_played)
				var/area/gate_area = get_area(src)
				clock_announce("Location of massive energy anomaly has been triangulated. Location: [gate_area.name].", "Anomaly Alert")
				new /obj/effect/temp_visual/decoy(loc, glow)
				clock_sound_to_players(volume = 35, channel = CHANNEL_JUSTICAR_ARK, S = sound('sound/clockcult/clockcult_gateway_active.ogg', 1))
				third_sound_played = TRUE
			make_glow()
			glow.icon_state = "clockwork_gateway_active"
		if(GATEWAY_RATVAR_COMING to GATEWAY_RATVAR_ARRIVAL)
			if(!fourth_sound_played)
				new /obj/effect/temp_visual/decoy(loc, glow)
				clock_sound_to_players(volume = 40, channel = CHANNEL_JUSTICAR_ARK, S = sound('sound/clockcult/clockcult_gateway_closing.ogg', 1))
				fourth_sound_played = TRUE
			make_glow()
			glow.icon_state = "clockwork_gateway_closing"
		if(GATEWAY_RATVAR_ARRIVAL to 1000000)
			if(!purpose_fulfilled)
				resistance_flags |= CLOCK_INDESTRUCTIBLE
				purpose_fulfilled = TRUE
				make_glow()
				animate(glow, transform = matrix() * 3, time = 125)
				clock_sound_to_players('sound/clockcult/ratvar_rises.ogg', channel = CHANNEL_JUSTICAR_ARK) //End the sounds
				sleep(125)
				var/turf/startpoint = get_turf(src)
				make_glow()
				glow.transform = matrix() * 4.5
				animate(glow, transform = matrix() * 0.1, time = 10)
				clock_qdel_in(src, 10)
				clockwork_gateway_activated = TRUE
				new/obj/structure/destructible/clockwork/massive/ratvar(startpoint)
				clock_send_to_players("<span class='inathneq_large'>\"[text2ratvar("See Engine's mercy")]!\"</span>\n\
				<span class='sevtug_large'>\"[text2ratvar("Observe Engine's design skills")]!\"</span>\n<span class='nezbere_large'>\"[text2ratvar("Behold Engine's light")]!!\"</span>\n\
				<span class='nzcrentr_large'>\"[text2ratvar("Gaze upon Engine's power")].\"</span>")
				clock_sound_to_players('sound/effects/empulse.ogg')
				var/x0 = startpoint.x
				var/y0 = startpoint.y
				for(var/I in clock_spiral_turfs(255, startpoint))
					var/turf/T = I
					if(!T)
						continue
					var/dist = clock_cheap_hypotenuse(T.x, T.y, x0, y0)
					if(dist < 100)
						dist = TRUE
					else
						dist = FALSE
					T.ratvar_act(dist, TRUE)
					CHECK_TICK

//the actual appearance of the Ark of the Clockwork Justicar; an object so the edges of the gate can be clicked through.
/obj/effect/clockwork/overlay/gateway_glow
	icon = 'icons/clockcult/96x96.dmi'
	icon_state = "clockwork_gateway_charging"
	pixel_x = -32
	pixel_y = -32
	plane = EFFECTS_PLANE
	layer = BELOW_OPEN_DOOR_LAYER
	light_range = 2
	light_power = 4
	light_color = "#6A4D2F"
