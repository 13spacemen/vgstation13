//More glue for the clockwork cult: small helper procs the ported code expects to exist.

/proc/typecacheof(var/list/paths)
	. = list()
	for(var/P in paths)
		for(var/T in typesof(P))
			.[T] = TRUE

/proc/is_type_in_typecache(var/atom/A, var/list/L)
	if(!L || !L.len || !A)
		return FALSE
	return L[A.type]

//returns the thing itself or whatever is holding it that sits directly on a turf
/proc/get_atom_on_turf(var/atom/movable/M)
	var/atom/loc = M
	while(loc && loc.loc && !isturf(loc.loc))
		loc = loc.loc
	return loc

/atom/proc/cut_overlays()
	overlays.len = 0

/mob/living/simple_animal/proc/adjustHealth(var/amount)
	if(amount < 0)
		health = min(maxHealth, health - amount)
	else
		adjustBruteLoss(amount)
	return amount

/mob/living/proc/clock_ignite(var/stacks = 1)
	adjust_fire_stacks(stacks)
	on_fire = 1
	update_fire()

/mob/living/proc/clock_get_ghost()
	if(!mind)
		return null
	return get_ghost_from_mind(mind)

//////////////////
// RATVAR ACT   //
//////////////////

//What happens to things when Ratvar, or the Ark, converts them
/atom/proc/ratvar_act()
	return

/obj/ratvar_act()
	clockworkify()

/turf/ratvar_act(var/force, var/ignore_mobs, var/probability = 40)
	if(force || prob(probability))
		clockworkify()
	for(var/atom/movable/AM in src)
		if(ignore_mobs && ismob(AM))
			continue
		if(force || prob(probability))
			AM.ratvar_act()

/turf/space/ratvar_act()
	return

/mob/living/ratvar_act()
	if(stat == DEAD)
		return
	if(is_servant_of_ratvar(src))
		return
	if(!add_servant_of_ratvar(src))
		to_chat(src, "<span class='userdanger'>A blinding light boils you alive! <i>Run!</i></span>")
		adjustFireLoss(35)
		if(src)
			clock_ignite(1)

/mob/dead/ratvar_act()
	return

//brass walls generate components for caches
/turf/simulated/wall/mineral/clockwork
	var/obj/structure/destructible/clockwork/cache/linkedcache

/turf/simulated/wall/mineral/clockwork/Destroy()
	if(linkedcache)
		linkedcache.clock_wall_lost(src)
		linkedcache = null
	return ..()

/turf/simulated/wall/mineral/clockwork/ChangeTurf(var/turf/N, var/tell_universe = 1, var/force_lighting_update = 0, var/allow = 1)
	if(linkedcache)
		linkedcache.clock_wall_lost(src)
		linkedcache = null
	return ..()
