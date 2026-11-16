//Prolonging Prism: A prism that consumes power to delay the shuttle
/obj/structure/destructible/clockwork/powered/prolonging_prism
	name = "prolonging prism"
	desc = "A dark onyx prism, held in midair by spiraling tendrils of stone."
	clockwork_desc = "A powerful prism that will delay the arrival of an emergency shuttle."
	icon_state = "prolonging_prism_inactive"
	active_icon = "prolonging_prism"
	inactive_icon = "prolonging_prism_inactive"
	unanchored_icon = "prolonging_prism_unwrenched"
	construction_value = 20
	max_integrity = 125
	break_message = "<span class='warning'>The prism falls to the ground with a heavy thud!</span>"
	debris = list(/obj/item/clockwork/alloy_shards/small = 3, \
	/obj/item/clockwork/alloy_shards/medium = 1, \
	/obj/item/clockwork/alloy_shards/large = 1, \
	/obj/item/clockwork/component/vanguard_cogwheel/onyx_prism = 1)
	var/static/list/component_refund = list(VANGUARD_COGWHEEL = 2, GEIS_CAPACITOR = 1, REPLICANT_ALLOY = 1)
	var/static/delay_cost = 3000
	var/static/delay_cost_increase = 1250
	var/static/delay_remaining = 0

/obj/structure/destructible/clockwork/powered/prolonging_prism/examine(mob/user)
	..()
	if(is_servant_of_ratvar(user) || isobserver(user))
		if(clock_shuttle_arrived())
			to_chat(user, "<span class='inathneq'>An emergency shuttle has arrived and this prism is no longer useful; attempt to activate it to gain a partial refund of components used.</span>")
		else
			var/efficiency = get_efficiency_mod(TRUE)
			to_chat(user, "<span class='inathneq_small'>It requires at least <b>[DisplayPower(get_delay_cost())]</b> of power to attempt to delay the arrival of an emergency shuttle by <b>[2 * efficiency]</b> minutes.</span>")
			to_chat(user, "<span class='inathneq_small'>This cost increases by <b>[DisplayPower(delay_cost_increase)]</b> for every previous activation.</span>")

/obj/structure/destructible/clockwork/powered/prolonging_prism/forced_disable(bad_effects)
	if(active)
		if(bad_effects)
			try_use_power(MIN_CLOCKCULT_POWER*4)
		visible_message("<span class='warning'>[src] emits an airy chuckling sound and falls dark!</span>")
		toggle()
		return TRUE

/obj/structure/destructible/clockwork/powered/prolonging_prism/attack_hand(mob/living/user)
	if(user.canUseTopic(src) && is_servant_of_ratvar(user))
		if(clock_shuttle_arrived())
			to_chat(user, "<span class='brass'>You break [src] apart, refunding some of the components used.</span>")
			for(var/i in component_refund)
				generate_cache_component(i, src)
			take_damage(max_integrity)
			return 0
		if(active)
			return 0
		var/turf/T = get_turf(src)
		if(!T || (T.z != map.zMainStation))
			to_chat(user, "<span class='warning'>[src] must be on the station to function!</span>")
			return 0
		if(!clock_shuttle_incoming())
			to_chat(user, "<span class='warning'>No emergency shuttles are attempting to arrive at the station!</span>")
			return 0
		if(!try_use_power(get_delay_cost()))
			to_chat(user, "<span class='warning'>[src] needs more power to function!</span>")
			return 0
		delay_cost += delay_cost_increase
		delay_remaining += PRISM_DELAY_DURATION
		toggle(0, user)

/obj/structure/destructible/clockwork/powered/prolonging_prism/process()
	var/turf/own_turf = get_turf(src)
	if(!clock_shuttle_incoming() || delay_remaining <= 0 || !own_turf || (own_turf.z != map.zMainStation))
		forced_disable(FALSE)
		return
	. = ..()
	var/delay_amount = 40
	delay_remaining -= delay_amount
	var/efficiency = get_efficiency_mod()
	emergency_shuttle.settimeleft(emergency_shuttle.timeleft() + (delay_amount * efficiency * 0.1))
	//the prism visibly strains against spacetime
	for(var/turf/T in range(3, own_turf))
		if(prob(25 * efficiency))
			new /obj/effect/temp_visual/ratvar/prolonging_prism(T)

/obj/structure/destructible/clockwork/powered/prolonging_prism/proc/get_delay_cost()
	return Floor(delay_cost, MIN_CLOCKCULT_POWER)
