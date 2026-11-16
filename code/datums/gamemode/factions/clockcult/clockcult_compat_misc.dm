//Glue for the clockwork cult: Nar-Sie interaction and other odds and ends.

var/global/obj/machinery/singularity/narsie/clock_narsie_target //the Nar-Sie that Ratvar is hunting, if any

/obj/machinery/singularity/narsie
	var/clashing = FALSE //if we're fighting Ratvar

/proc/clock_count_servants()
	. = 0
	for(var/mob/living/L in all_clockwork_mobs)
		if(L.stat != DEAD)
			.++

/proc/clock_count_cultists()
	. = 0
	for(var/mob/living/L in living_mob_list)
		if(L.mind && isanycultist(L))
			.++

//briefly tints a mob's screen
/mob/proc/clock_flash_colour(var/colour)
	if(!client)
		return
	var/old_colour = client.color
	client.color = colour
	animate(client, color = old_colour, time = 5)
