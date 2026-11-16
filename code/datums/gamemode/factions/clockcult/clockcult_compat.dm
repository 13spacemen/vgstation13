/*
	Glue between the clockwork cult code (ported from /tg/station, September 2017) and /vg/station's own systems.
	Everything in here is only used by the clockwork cult.
*/

//////////////
// GLOBALS  //
//////////////

var/global/clockwork_construction_value = 0 //The total value of all structures built by the clockwork cult
var/global/clockwork_caches = 0 //How many clockwork caches exist in the world (not each individual)
var/global/clockwork_vitality = 0 //How much Vitality is stored, total
var/global/list/active_daemons = list() //A list of all active tinkerer's daemons
var/global/list/all_clockwork_objects = list() //All clockwork items, structures, and effects in existence
var/global/list/all_clockwork_mobs = list() //All clockwork SERVANTS (not creatures) in existence
var/global/list/clockwork_component_cache = list(BELLIGERENT_EYE = 0, VANGUARD_COGWHEEL = 0, GEIS_CAPACITOR = 0, REPLICANT_ALLOY = 0, HIEROPHANT_ANSIBLE = 0) //The pool of components that caches draw from
var/global/ratvar_awakens = 0 //If Ratvar has been summoned; not a boolean, for proper handling of multiple Ratvars
var/global/clockwork_gateway_activated = FALSE //if a gateway to the celestial derelict has ever been successfully activated
var/global/list/all_scripture = list() //a list containing scripture instances; not used to track existing scripture
var/global/list/clockwork_scripture_states = list(SCRIPTURE_DRIVER = TRUE, SCRIPTURE_SCRIPT = FALSE, SCRIPTURE_APPLICATION = FALSE, SCRIPTURE_JUDGEMENT = FALSE) //tiers stay unlocked once they have been unlocked

////////////////
// PROCESSING //
////////////////

//Clockwork objects tick at rates the object subsystem doesn't offer, so they each run their own loop.
/datum/var/clock_processing = FALSE
/datum/var/clock_process_id = 0 //so that a loop that was stopped and restarted while asleep knows to end

/proc/clock_start_processing(var/datum/D, var/interval = 20)
	if(!D || D.clock_processing)
		return
	D.clock_processing = TRUE
	var/id = ++D.clock_process_id
	spawn()
		while(D && !D.gcDestroyed && D.clock_processing && D.clock_process_id == id)
			D.clock_process()
			sleep(interval)

/proc/clock_stop_processing(var/datum/D)
	if(D)
		D.clock_processing = FALSE

/datum/proc/clock_process()
	return

/obj/clock_process()
	return process()

//Proc paths passed to call() run that exact definition, ignoring overrides on subtypes.
//Calling by name instead means the object's own version of the proc is always the one that runs.
/proc/clock_proc_name(var/procpath)
	if(istext(procpath))
		return procpath
	var/path_text = "[procpath]"
	var/slash = findlasttext(path_text, "/")
	if(slash)
		return copytext(path_text, slash + 1)
	return path_text

//a /callback that respects overrides, see above
/proc/clock_callback(var/datum/thing, var/procpath, ...)
	var/list/arguments = args.Copy()
	if(thing)
		arguments[2] = clock_proc_name(procpath)
	return new /callback(arglist(arguments))

/proc/clock_timer(var/callback/C, var/wait)
	set waitfor = FALSE
	sleep(wait)
	if(C && C.thing_to_call && !C.thing_to_call.gcDestroyed)
		C.invoke()

/proc/clock_async(var/datum/thing, var/procpath, ...)
	set waitfor = FALSE
	if(!thing || !procpath)
		return
	var/list/arguments = args.Copy(3)
	call(thing, clock_proc_name(procpath))(arglist(arguments))

/proc/clock_qdel_in(var/datum/D, var/time)
	set waitfor = FALSE
	sleep(time)
	if(D && !D.gcDestroyed)
		qdel(D)

//do_after with /tg/'s argument order. extra_checks are checked in addition to the usual ones (not moving, not being stunned...)
/proc/clock_do_after(var/mob/user, var/delay, var/atom/target, var/callback/extra_checks)
	if(!user)
		return FALSE
	if(!target)
		target = user
	if(delay <= 0)
		return TRUE
	if(extra_checks)
		return do_after(user, target, delay, 10, FALSE, FALSE, new /callback(GLOBAL_PROC, /proc/clock_do_after_checks, extra_checks))
	return do_after(user, target, delay, 10, FALSE, FALSE)

/proc/clock_do_after_checks(var/callback/extra_checks, var/mob/user, var/use_user_turf, var/user_original_location, var/atom/target, var/target_original_location, var/needhand, var/obj/item/originally_held_item)
	if(!do_after_default_checks(user, use_user_turf, user_original_location, target, target_original_location, needhand, originally_held_item))
		return FALSE
	if(extra_checks && !extra_checks.invoke())
		return FALSE
	return TRUE

/atom/proc/clock_reset_colour()
	color = initial(color)

//////////////////
// MISC HELPERS //
//////////////////

/proc/DisplayPower(var/powerused)
	if(powerused < 1000)
		return "[powerused] W"
	else if(powerused < 1000000)
		return "[round((powerused * 0.001),0.01)] kW"
	else if(powerused < 1000000000)
		return "[round((powerused * 0.000001),0.001)] MW"
	return "[round((powerused * 0.000000001),0.0001)] GW"

/proc/DisplayTimeText(var/time_value)
	var/second = round(time_value * 0.1, 0.1)
	if(second < 60)
		return "[second] second[second == 1 ? "" : "s"]"
	var/minute = round(second / 60)
	second = round(second - minute * 60)
	return "[minute] minute[minute == 1 ? "" : "s"][second ? " and [second] second[second == 1 ? "" : "s"]" : ""]"

/proc/clock_rot13(var/text)
	var/list/out = list()
	var/textlen = length(text)
	for(var/i in 1 to textlen)
		var/ascii = text2ascii(text, i)
		if(ascii >= 65 && ascii <= 90)
			ascii = 65 + ((ascii - 65 + 13) % 26)
		else if(ascii >= 97 && ascii <= 122)
			ascii = 97 + ((ascii - 97 + 13) % 26)
		out += ascii2text(ascii)
	return jointext(out, "")

/proc/clock_cheap_hypotenuse(var/Ax, var/Ay, var/Bx, var/By)
	return sqrt(abs(Ax - Bx)**2 + abs(Ay - By)**2)

//turfs in range, closest first
/proc/clock_spiral_turfs(var/dist = 0, var/center)
	var/turf/T = get_turf(center)
	if(!T)
		return list()
	var/list/L = list(T)
	for(var/r in 1 to dist)
		for(var/turf/T2 in (range(r, T) - range(r - 1, T)))
			L += T2
	return L

/proc/clock_send_to_players(var/message)
	for(var/mob/M in player_list)
		if(M && !isnewplayer(M))
			to_chat(M, message)

//either pass a sound file, or a ready-made /sound as S
/proc/clock_sound_to_players(var/soundin, var/volume = 100, var/channel = 0, var/sound/S)
	if(!S)
		S = sound(soundin)
	S.channel = channel
	S.volume = volume
	for(var/mob/M in player_list)
		if(M && M.client && !isnewplayer(M))
			M << S

/proc/clock_announce(var/text, var/title = "Anomaly Alert")
	command_alert(text, title)

/proc/clock_notify_ghosts(var/message, var/ghost_sound, var/atom/source, var/alert_overlay)
	for(var/mob/dead/observer/O in player_list)
		to_chat(O, "<span class='big_brass'>[message]</span>[source ? " <a href='?src=\ref[O];follow=\ref[source]'>(Follow)</a>" : ""]")

/proc/clock_follow_link(var/mob/M, var/atom/target)
	return "<a href='?src=\ref[M];follow=\ref[target]'>(F)</a>"

//pronouns
/atom/proc/clock_gender()
	return gender

/atom/proc/p_they(var/capitalized)
	switch(clock_gender())
		if(MALE)
			. = "he"
		if(FEMALE)
			. = "she"
		if(PLURAL)
			. = "they"
		else
			. = "it"
	if(capitalized)
		. = capitalize(.)

/atom/proc/p_their(var/capitalized)
	switch(clock_gender())
		if(MALE)
			. = "his"
		if(FEMALE)
			. = "her"
		if(PLURAL)
			. = "their"
		else
			. = "its"
	if(capitalized)
		. = capitalize(.)

/atom/proc/p_them(var/capitalized)
	switch(clock_gender())
		if(MALE)
			. = "him"
		if(FEMALE)
			. = "her"
		if(PLURAL)
			. = "them"
		else
			. = "it"
	if(capitalized)
		. = capitalize(.)

/atom/proc/p_theyre(var/capitalized)
	switch(clock_gender())
		if(MALE)
			. = "he's"
		if(FEMALE)
			. = "she's"
		if(PLURAL)
			. = "they're"
		else
			. = "it's"
	if(capitalized)
		. = capitalize(.)

/atom/proc/p_are()
	return clock_gender() == PLURAL ? "are" : "is"

/atom/proc/p_s()
	return clock_gender() == PLURAL ? "" : "s"

///////////////////
// MOB HELPERS   //
///////////////////

//returns a null rod the mob is holding, if any
/mob/living/proc/null_rod_check()
	for(var/obj/item/I in held_items)
		if(istype(I, /obj/item/weapon/nullrod))
			return I
	return null

/mob/living/proc/bible_check()
	for(var/obj/item/weapon/storage/bible/B in held_items)
		return B
	return null

/mob/living/proc/clock_can_speak()
	if(stat)
		return FALSE
	if(is_mute() || is_muzzled())
		return FALSE
	return TRUE

/mob/living/carbon/clock_can_speak()
	if(silent)
		return FALSE
	return ..()

/mob/living/silicon/clock_can_speak()
	return !stat

/mob/living/simple_animal/hostile/clockwork/clock_can_speak()
	return !stat

/mob/proc/canUseTopic(var/atom/movable/M)
	if(incapacitated())
		return FALSE
	if(M && !(M in src) && !Adjacent(M) && !(issilicon(src) && (M in view(7, src))))
		return FALSE
	return TRUE

/mob/proc/clock_drop(var/obj/item/I, var/force)
	if(!I)
		return TRUE
	if(I.loc != src)
		return TRUE
	if(drop_item(I, force_drop = 1))
		return TRUE
	u_equip(I, 1)
	if(I && I.loc == src)
		I.forceMove(get_turf(src))
	return TRUE

/mob/proc/get_empty_held_indexes()
	. = list()
	for(var/i in 1 to held_items.len)
		if(!held_items[i])
			. += i

/mob/proc/can_hold_items()
	return held_items.len > 0

/mob/living/proc/clock_flash()
	return flash_eyes(visual = 1)

//heals damage in the order given, returns the amount healed
/mob/living/proc/heal_ordered_damage(var/amount, var/list/damage_types)
	. = amount
	for(var/t in damage_types)
		if(amount <= 0)
			break
		var/healed = 0
		switch(t)
			if(BRUTE)
				healed = min(getBruteLoss(), amount)
				if(healed)
					heal_organ_damage(healed, 0)
			if(BURN)
				healed = min(getFireLoss(), amount)
				if(healed)
					heal_organ_damage(0, healed)
			if(TOX)
				healed = min(getToxLoss(), amount)
				adjustToxLoss(-healed)
			if(OXY)
				healed = min(getOxyLoss(), amount)
				adjustOxyLoss(-healed)
			if(CLONE)
				healed = min(getCloneLoss(), amount)
				adjustCloneLoss(-healed)
		amount -= healed
	. -= amount
	if(.)
		updatehealth()

/////////////////////
// TEMP VISUALS    //
/////////////////////

/obj/effect/temp_visual
	anchored = TRUE
	mouse_opacity = 0
	layer = ABOVE_LIGHTING_LAYER
	plane = ABOVE_LIGHTING_PLANE
	var/duration = 10
	var/randomdir = TRUE

/obj/effect/temp_visual/New()
	..()
	if(randomdir)
		dir = pick(cardinal)
	clock_qdel_in(src, duration)

/obj/effect/temp_visual/ex_act()
	return

/obj/effect/temp_visual/singularity_pull()
	return

/obj/effect/temp_visual/singularity_act()
	return

/obj/effect/temp_visual/cultify()
	return

/obj/effect/temp_visual/heal
	name = "healing glow"
	icon = 'icons/effects/effects.dmi'
	icon_state = "const_heal"
	duration = 15

/obj/effect/temp_visual/heal/New(var/loc, var/colour)
	..()
	pixel_x = rand(-12, 12)
	pixel_y = rand(-9, 0)
	if(colour)
		color = colour

/obj/effect/temp_visual/emp
	name = "emp sparks"
	icon = 'icons/effects/effects.dmi'
	icon_state = "empdisable"
	duration = 8

//a fading copy of something
/obj/effect/temp_visual/decoy
	duration = 30
	randomdir = FALSE

/obj/effect/temp_visual/decoy/New(var/loc, var/atom/mimiced_atom)
	..()
	if(mimiced_atom)
		appearance = mimiced_atom.appearance
		mouse_opacity = 0
		dir = mimiced_atom.dir
		animate(src, alpha = 0, time = duration)

/////////////////////
// STATUS EFFECTS  //
/////////////////////

/mob/living
	var/list/clock_statuses
	var/clock_vanguard_absorbed = 0 //how many ticks of stun vanguard has absorbed

/datum/clock_status
	var/mob/living/owner
	var/duration = -1 //in deciseconds, -1 is forever
	var/tick_interval = 10
	var/multiple = FALSE //if more than one can be on a mob at once; otherwise a new one replaces the old one
	var/end_time = 0

/datum/clock_status/New(var/mob/living/new_owner)
	..()
	owner = new_owner
	if(duration >= 0)
		end_time = world.time + duration

/datum/clock_status/proc/start()
	if(!owner.clock_statuses)
		owner.clock_statuses = list()
	owner.clock_statuses += src
	if(!on_apply())
		qdel(src)
		return FALSE
	run_loop()
	return TRUE

/datum/clock_status/proc/run_loop()
	set waitfor = FALSE
	while(!gcDestroyed && owner && !owner.gcDestroyed && (duration < 0 || world.time < end_time))
		tick()
		sleep(max(tick_interval, 2))
	if(!gcDestroyed)
		qdel(src)

/datum/clock_status/Destroy()
	if(owner)
		if(owner.clock_statuses)
			owner.clock_statuses -= src
		on_remove()
	owner = null
	return ..()

/datum/clock_status/proc/on_apply()
	return TRUE

/datum/clock_status/proc/tick()
	return

/datum/clock_status/proc/on_remove()
	return

/mob/living/proc/apply_status_effect(var/effect_type, var/arg1)
	if(!ispath(effect_type, /datum/clock_status))
		return
	var/datum/clock_status/S = effect_type
	if(!initial(S.multiple))
		for(var/datum/clock_status/old in clock_statuses)
			if(old.type == effect_type)
				qdel(old)
	S = new effect_type(src, arg1)
	if(S.start())
		return S

/mob/living/proc/has_status_effect(var/effect_type)
	for(var/datum/clock_status/S in clock_statuses)
		if(S.type == effect_type)
			return S
	return null

/mob/living/proc/has_status_effect_list(var/effect_type)
	. = list()
	for(var/datum/clock_status/S in clock_statuses)
		if(S.type == effect_type)
			. += S

//Vanguard: absorbs stuns for 20 seconds, then applies 25% of them
/datum/clock_status/vanguard
	duration = 200
	tick_interval = 5

/datum/clock_status/vanguard/on_apply()
	owner.clock_vanguard_absorbed = 0
	owner.visible_message("<span class='warning'>[owner] begins to faintly glow!</span>")
	to_chat(owner, "<span class='brass'>You will absorb all stuns for the next twenty seconds.</span>")
	owner.SetStunned(0)
	owner.SetKnockdown(0)
	return TRUE

/datum/clock_status/vanguard/on_remove()
	var/stuns_blocked = round(min(owner.clock_vanguard_absorbed * 0.25, 10))
	owner.clock_vanguard_absorbed = 0
	if(owner.stat != DEAD)
		if(ratvar_awakens)
			stuns_blocked = 0
		else if(stuns_blocked >= 10)
			to_chat(owner, "<span class='danger'>The weight of the Vanguard's protection crashes down upon you!</span>")
			owner.Paralyse(round(stuns_blocked * 0.5))
		owner.visible_message("<span class='warning'>[owner]'s glowing aura fades!</span>")
		to_chat(owner, "<span class='warning'>You feel your Vanguard quietly fade[stuns_blocked ? ", and the stuns it held back catch up with you" : ""]...</span>")
		if(stuns_blocked)
			owner.Knockdown(stuns_blocked)
			owner.Stun(stuns_blocked)

//returns TRUE if a stun of this duration was absorbed. Called from Stun() and Knockdown().
/mob/proc/clock_absorb_stun(var/amount)
	return FALSE

/mob/living/clock_absorb_stun(var/amount)
	if(amount <= 0 || !clock_statuses || !clock_statuses.len)
		return FALSE
	if(!has_status_effect(STATUS_EFFECT_VANGUARD))
		return FALSE
	clock_vanguard_absorbed += amount
	if(prob(40))
		visible_message("<span class='warning'>[src]'s yellow aura momentarily intensifies!</span>")
	return TRUE

//Cyborg power regen: restores power every second for ten seconds
/datum/clock_status/power_regen
	duration = 100
	var/power_to_give = 0

/datum/clock_status/power_regen/New(var/mob/living/new_owner, var/new_power_per_tick)
	..()
	if(isnum(new_power_per_tick))
		power_to_give = new_power_per_tick

/datum/clock_status/power_regen/tick()
	var/mob/living/silicon/robot/cyborg = owner
	var/obj/item/weapon/cell/C = istype(cyborg) ? cyborg.get_cell() : null
	if(!C)
		qdel(src)
		return
	C.give(power_to_give)

//Belligerent: forces the owner to walk, damaging their legs if they try to run
/datum/clock_status/belligerent
	duration = 70
	tick_interval = 2
	var/leg_damage_on_toggle = 2
	var/cultist_damage_on_toggle = 10

/datum/clock_status/belligerent/on_apply()
	return do_movement_toggle(TRUE)

/datum/clock_status/belligerent/tick()
	if(!do_movement_toggle())
		qdel(src)

/datum/clock_status/belligerent/proc/do_movement_toggle(var/force_damage)
	if(iscarbon(owner) && !is_servant_of_ratvar(owner) && !owner.null_rod_check())
		var/running = (owner.m_intent != "walk")
		if(force_damage || running)
			if(ratvar_awakens)
				owner.Knockdown(1)
			var/damage = isanycultist(owner) ? cultist_damage_on_toggle : leg_damage_on_toggle
			owner.apply_damage(damage * 0.5, BURN, LIMB_LEFT_LEG)
			owner.apply_damage(damage * 0.5, BURN, LIMB_RIGHT_LEG)
		if(running)
			to_chat(owner, "<span class='warning'>Your legs [isanycultist(owner) ? "burn" : "shiver"] with pain!</span>")
			owner.clock_set_walking(TRUE)
		return TRUE
	return FALSE

/datum/clock_status/belligerent/on_remove()
	if(owner.m_intent == "walk")
		owner.clock_set_walking(FALSE)

/mob/living/proc/clock_set_walking(var/walking)
	m_intent = walking ? "walk" : "run"
	if(hud_used && hud_used.move_intent)
		hud_used.move_intent.icon_state = walking ? "walking" : "running"

//Geis tracker: exists as long as the invoker's geis binding does, and stops them reciting scripture
/datum/clock_status/geis_tracker
	var/obj/structure/destructible/clockwork/geis_binding/binding

/datum/clock_status/geis_tracker/New(var/mob/living/new_owner, var/obj/structure/destructible/clockwork/geis_binding/new_binding)
	..()
	binding = new_binding

/datum/clock_status/geis_tracker/tick()
	if(QDELETED(binding))
		qdel(src)

/datum/clock_status/geis_tracker/Destroy()
	binding = null
	return ..()

//marks a mindless mob as affected by sigils
/datum/clock_status/sigil_mark

//Mania motor: makes non-servants go slowly insane
/datum/clock_status/maniamotor
	multiple = TRUE
	var/obj/structure/destructible/clockwork/powered/mania_motor/motor
	var/severity = 0 //goes up to a maximum of MAX_MANIA_SEVERITY
	var/warned_turnoff = FALSE //if we've warned that the motor is off
	var/warned_outofsight = FALSE //if we've warned that the target is out of sight of the motor
	var/static/list/mania_messages = list("Go nuts.", "Take a crack at crazy.", "Make a bid for insanity.", "Get kooky.", "Move towards mania.", "Become bewildered.", "Wax wild.", \
	"Go round the bend.", "Land in lunacy.", "Try dementia.", "Strive to get a screw loose.", "Advance forward.", "Approach the transmitter.", "Touch the antennae.", \
	"Move towards the mania motor.", "Come closer.", "Get over here already!", "Keep your eyes on the motor.")
	var/static/list/flee_messages = list("Oh, NOW you flee.", "Get back here!", "If you were smarter, you'd come back.", "Only fools run.", "You'll be back.")
	var/static/list/turnoff_messages = list("Why would they turn it-", "What are these idi-", "Fools, fools, all of-", "Are they trying to c-", "All this effort just f-")

/datum/clock_status/maniamotor/New(var/mob/living/new_owner, var/obj/structure/destructible/clockwork/powered/mania_motor/new_motor)
	..()
	motor = new_motor

/datum/clock_status/maniamotor/Destroy()
	motor = null
	return ..()

/datum/clock_status/maniamotor/tick()
	var/is_servant = is_servant_of_ratvar(owner)
	var/span_part = severity > 50 ? "" : "_small"
	if(QDELETED(motor))
		if(!is_servant)
			to_chat(owner, "<span class='sevtug[span_part]'>You feel a frustrated voice quietly fade from your mind...</span>")
		qdel(src)
		return
	if(!motor.active) //it being off makes it fall off much faster
		if(!is_servant && !warned_turnoff)
			to_chat(owner, "<span class='sevtug[span_part]'>\"[text2ratvar(pick(turnoff_messages))]\"</span>")
			warned_turnoff = TRUE
		severity = max(severity - 2, 0)
		if(!severity)
			qdel(src)
			return
	else
		if(prob(severity * 2))
			warned_turnoff = FALSE
		if(!(owner in viewers(7, motor))) //not being in range makes it fall off slightly faster
			if(!is_servant && !warned_outofsight)
				to_chat(owner, "<span class='sevtug[span_part]'>\"[text2ratvar(pick(flee_messages))]\"</span>")
				warned_outofsight = TRUE
			severity = max(severity - 1, 0)
			if(!severity)
				qdel(src)
				return
		else if(prob(severity * 2))
			warned_outofsight = FALSE
	if(is_servant) //heals servants of hallucination, druggy, dizziness, and confusion
		owner.hallucination = 0
		owner.druggy = 0
		owner.dizziness = 0
		owner.confused = 0
		severity = 0
	else if(!owner.null_rod_check() && owner.stat != DEAD && severity)
		if(owner.getToxLoss() > MANIA_DAMAGE_TO_CONVERT)
			if(is_eligible_servant(owner))
				to_chat(owner, "<span class='sevtug[span_part]'>\"[text2ratvar("You are mine and his, now.")]\"</span>")
				if(add_servant_of_ratvar(owner))
					log_admin("[key_name(owner)] was converted to the clockwork cult by a Mania Motor.")
			owner.Paralyse(5)
		else
			if(prob(severity * 0.15))
				to_chat(owner, "<span class='sevtug[span_part]'>\"[text2ratvar(pick(mania_messages))]\"</span>")
			owner.playsound_local(get_turf(motor), 'sound/effects/screech.ogg', severity, 1)
			owner.druggy = clamp(owner.druggy + max(severity * 0.075, 1), 0, 50)
			if(owner.hallucination < 50)
				owner.hallucination = min(owner.hallucination + max(severity * 0.075, 1), 50)
			if(owner.dizziness < 50)
				owner.dizziness = min(owner.dizziness + round(severity * 0.05, 1), 50)
			if(owner.confused < 25)
				owner.confused = min(owner.confused + round(severity * 0.025, 1), 25)
			owner.adjustToxLoss(severity * 0.02)
