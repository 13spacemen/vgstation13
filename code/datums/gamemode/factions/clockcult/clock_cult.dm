/*

CLOCKWORK CULT: Based off of the failed pull requests from /vg/, ported back from /tg/station (station-bound version, September 2017)

While Nar-Sie is the oldest and most prominent of the elder gods, there are other forces at work in the universe.
Ratvar, the Clockwork Justiciar, a homage to Nar-Sie granted sentience by its own power, is one such other force.
Imprisoned within a massive construct known as the Celestial Derelict - or Reebe - an intense hatred of the Blood God festers.
Ratvar, unable to act in the mortal plane, seeks to return and forms covenants with mortals in order to bolster his influence.
Due to his mechanical nature, Ratvar is also capable of influencing silicon-based lifeforms, unlike Nar-Sie, who can only influence natural life.

This is a team-based gamemode, and the team's objective is shared by all servants: construct the Ark of the Clockwork Justiciar ON THE STATION and free Ratvar.

The clockwork version of an arcane tome is the clockwork slab.
While it can perform certain actions, it consumes a resource called components.
Components, which are fallen fragments of Ratvar's body as he rusts in Reebe, are powerful and have various effects.
Game-wise, clockwork slabs will generate components over time.

This file's folder contains:
	clock_cult.dm: The faction, role, gamemode, and dynamic ruleset.
	clockcult_compat.dm: Helpers the ported code relies on (status effects, temporary visuals, processing...).
	clock_effect.dm: The base clockwork effect code.
	- Effect files are in clock_effects/
	clock_item.dm: The base clockwork item code.
	- Item files are in clock_items/
	clock_mobs.dm: Hostile clockwork creatures.
	clock_scripture.dm: The base Scripture code.
	- Scripture files are in clock_scriptures/
	clock_structure.dm: The base clockwork structure code, including clockwork machines.
	- Structure files, and Ratvar, are in clock_structures/

	clock_helpers/ contains several helper procs, including the Ratvarian language.

	clockcult defines are in __DEFINES/clockcult.dm

Credit where due:
1. VelardAmakar from /vg/ for the entire design document, idea, and plan. Thank you very much.
2. SkowronX from /vg/ for MANY of the assets
3. FuryMcFlurry from /vg/ for many of the assets
4. PJB3005 from /vg/ for the failed continuation PR
5. Xhuis from /tg/ for coding the basic gamemode as it is today
6. ChangelingRain from /tg/ for maintaining the gamemode for months after its release

*/

///////////
// PROCS //
///////////

/proc/is_servant_of_ratvar(var/mob/living/M)
	return istype(M) && M.mind && M.mind.GetRole(CLOCKWORK_SERVANT)

/proc/is_eligible_servant(var/mob/living/M)
	if(!istype(M))
		return FALSE
	if(!M.mind)
		return FALSE
	if(ishuman(M) && (M.mind.assigned_role in list("Captain", "Chaplain")))
		return FALSE
	if(isanycultist(M) || isconstruct(M) || M.is_loyalty_implanted() || ispAI(M))
		return FALSE
	if(jobban_isbanned(M, CLOCKCULTIST))
		return FALSE
	if(ishuman(M) || isbrain(M) || issilicon(M) || isclockmob(M))
		return TRUE
	return FALSE

/proc/get_clockwork_faction(var/create = TRUE)
	var/datum/faction/clockwork/F = find_active_faction_by_type(/datum/faction/clockwork)
	if(!F && create && ticker && ticker.mode)
		F = ticker.mode.CreateFaction(/datum/faction/clockwork, null, 1)
		if(F)
			F.forgeObjectives()
	return F

/proc/add_servant_of_ratvar(var/mob/living/L, var/silent = FALSE)
	if(!L || !L.mind)
		return
	if(is_servant_of_ratvar(L))
		return
	if(!is_eligible_servant(L))
		if(!silent)
			L.visible_message("<span class='warning'>[L] seems to resist an unseen force!</span>")
			to_chat(L, "<span class='heavy_brass'>The world before you suddenly glows a brilliant yellow. Your mind is racing!</span>")
			to_chat(L, "<span class='userdanger'>You hear the whispers of something vast and ancient... but you resist them!</span>")
		return FALSE
	var/datum/faction/clockwork/F = get_clockwork_faction()
	if(!F)
		return FALSE
	var/list/previous_states = scripture_unlock_check()
	var/datum/role/clockwork/servant/R = new /datum/role/clockwork/servant(null, F, CLOCKWORK_SERVANT)
	R.silent = silent
	if(!R.AssignToRole(L.mind, TRUE))
		R.Drop()
		return FALSE
	R.OnPostSetup(TRUE)
	update_faction_icons()
	clockwork_scripture_states = scripture_unlock_alert(previous_states)
	return R

/proc/remove_servant_of_ratvar(var/mob/living/L, var/silent = FALSE)
	if(!L || !L.mind)
		return
	var/datum/role/clockwork/servant/R = L.mind.GetRole(CLOCKWORK_SERVANT)
	if(!R)
		return FALSE
	var/list/previous_states = scripture_unlock_check()
	R.silent = silent
	R.Drop()
	clockwork_scripture_states = scripture_unlock_alert(previous_states)
	return TRUE

//Grants a clockwork slab to the mob, with one of each component
/proc/equip_servant(var/mob/living/L)
	if(!istype(L))
		return FALSE
	var/obj/item/clockwork/slab/starter/S = new /obj/item/clockwork/slab/starter(get_turf(L))
	var/where = "At your feet"
	if(ishuman(L))
		var/mob/living/carbon/human/H = L
		var/list/slots = list("In your left pocket" = slot_l_store, "In your right pocket" = slot_r_store, "In your backpack" = slot_in_backpack, "On your belt" = slot_belt)
		var/equipped = H.equip_in_one_of_slots(S, slots, put_in_hand_if_fail = 1)
		if(equipped)
			where = equipped
		else if(S.loc == H)
			where = "In your hand"
	to_chat(L, "<b>[where] is a link to the halls of Reebe and your master. You may use it to perform many tasks, but also become oriented with the workings of Ratvar and how to best complete your \
	tasks. This clockwork slab will be instrumental in your triumph. Remember: you can speak discreetly with your fellow servants by using the <span class='brass'>Hierophant Network</span> action button, \
	and you can find a concise tutorial by using the slab in-hand and selecting Recollection.</b>")
	return TRUE

/////////////
// FACTION //
/////////////

/datum/faction/clockwork
	desc = "Servants of Ratvar, the Clockwork Justiciar, who rusts eternally in the Celestial Derelict. \
	Using clockwork slabs and the scripture within, they convert the crew and the station itself, and work to construct the Ark of the Clockwork Justiciar and free their master."
	initroletype = /datum/role/clockwork/servant
	roletype = /datum/role/clockwork/servant
	initial_role = CLOCKWORK_SERVANT
	late_role = CLOCKWORK_SERVANT
	required_pref = CLOCKCULTIST
	var/roundstart_servants = 3

/datum/faction/clockwork/can_setup(var/population)
	if(population > 30) //plus one servant for every additional 15 players
		roundstart_servants += round((population - 30) / 15)
	max_roles = roundstart_servants
	return TRUE

/datum/faction/clockwork/forgeObjectives()
	if(!(locate(/datum/objective/summon_ratvar) in objective_holder.GetObjectives()))
		AppendObjective(/datum/objective/summon_ratvar)

/datum/faction/clockwork/OnPostSetup()
	forgeObjectives()
	max_roles = 0 //the faction only limits its roundstart size
	for(var/datum/role/clockwork/servant/R in members)
		R.OnPostSetup(FALSE)
	clockwork_scripture_states = scripture_unlock_check()

/datum/faction/clockwork/process()
	..()
	var/list/previous_states = clockwork_scripture_states
	clockwork_scripture_states = scripture_unlock_alert(previous_states)
	//the shuttle cannot leave while an Ark exists
	if(locate(/obj/structure/destructible/clockwork/massive/celestial_gateway) in all_clockwork_objects)
		emergency_shuttle_lockdown = "A massive energy anomaly is interfering with shuttle navigation."
	else
		emergency_shuttle_lockdown = null

/datum/faction/clockwork/check_win()
	return FALSE //Doesn't end until the round does

/datum/faction/clockwork/GetScoreboard()
	. = ..()
	if(ratvar_awakens || (clockwork_gateway_activated && locate(/obj/structure/destructible/clockwork/massive/ratvar) in all_clockwork_objects))
		. += "<br><span class='large_brass'><b>Ratvar's servants have succeeded in fulfilling His goals!</b></span>"
	else if(locate(/obj/structure/destructible/clockwork/massive/celestial_gateway) in all_clockwork_objects)
		. += "<br><span class='large_brass'><b>The crew escaped before Ratvar could rise, but the gateway was successfully constructed!</b></span>"
	else
		. += "<br><span class='danger'>Ratvar's servants have failed!</span>"
	. += "<br>Ratvar's servants had <b>[clockwork_caches]</b> Tinkerer's Caches."
	. += "<br><b>Construction Value(CV)</b> was: <b>[clockwork_construction_value]</b>"
	for(var/i in clockwork_scripture_states)
		if(i != SCRIPTURE_DRIVER)
			. += "<br><b>[i] scripture</b> was: <b>[clockwork_scripture_states[i] ? "UN":""]LOCKED</b>"
	. += "<br>"

/datum/faction/clockwork/AdminPanelEntry()
	var/list/dat = ..()
	dat += "<br/>Caches: <b>[clockwork_caches]</b> | Construction Value: <b>[clockwork_construction_value]</b> | Vitality: <b>[clockwork_vitality]</b>"
	dat += "<br/>Global component cache: "
	for(var/i in clockwork_component_cache)
		dat += "[get_component_acronym(i)] <b>[clockwork_component_cache[i]]</b> "
	for(var/i in clockwork_scripture_states)
		if(i != SCRIPTURE_DRIVER)
			dat += "<br/>[i] scripture: <b>[clockwork_scripture_states[i] ? "UN":""]LOCKED</b>"
	return dat

///////////////
// OBJECTIVE //
///////////////

/datum/objective/summon_ratvar
	name = "Free Ratvar"
	explanation_text = CLOCKCULT_OBJECTIVE
	flags = FACTION_OBJECTIVE

/datum/objective/summon_ratvar/IsFulfilled()
	if(..())
		return TRUE
	return clockwork_gateway_activated

//////////
// ROLE //
//////////

/datum/role/clockwork/servant
	name = CLOCKWORK_SERVANT
	id = CLOCKWORK_SERVANT
	special_role = CLOCKWORK_SERVANT
	required_pref = CLOCKCULTIST
	disallow_job = FALSE
	restricted_jobs = list("AI", "Cyborg", "Mobile MMI", "Security Officer", "Warden", "Detective", "Head of Security", "Captain", "Chaplain", "Internal Affairs Agent", "Merchant")
	greets = list(GREET_DEFAULT, GREET_CUSTOM, GREET_ADMINTOGGLE)
	var/silent = FALSE
	var/datum/action/clock_hierophant/hierophant

/datum/role/clockwork/servant/OnPostSetup(var/laterole = FALSE)
	. = ..()
	if(!antag || !antag.current)
		return
	var/mob/living/L = antag.current
	all_clockwork_mobs |= L
	apply_innate_effects(L)
	if(laterole)
		if(!silent)
			Greet(GREET_CONVERTED)
	else
		equip_servant(L)
	update_faction_icons()

/datum/role/clockwork/servant/proc/apply_innate_effects(var/mob/living/L)
	if(!istype(L))
		return
	if(!hierophant)
		hierophant = new()
	hierophant.Grant(L)
	if(issilicon(L))
		var/mob/living/silicon/S = L
		if(S.laws)
			S.laws.clear_inherent_laws()
			S.laws.clear_supplied_laws()
			S.laws.clear_ion_laws()
			S.laws.set_zeroth_law("Serve Ratvar, the Clockwork Justiciar, and His servants. Purge all untruths and honor Ratvar.")
			to_chat(S, "<span class='heavy_brass'>Your laws have been rewritten:</span>")
			S.laws.show_laws(S)
		if(isrobot(S))
			var/mob/living/silicon/robot/R = S
			R.lawupdate = FALSE
			R.connected_ai = null
			if(R.module && !(locate(/obj/item/clockwork/slab/cyborg) in R.module.modules))
				R.module.modules += new /obj/item/clockwork/slab/cyborg(R.module)
				R.module.modules += new /obj/item/clockwork/replica_fabricator/cyborg(R.module)
				to_chat(R, "<span class='brass'>A clockwork slab and a replica fabricator have been added to your modules.</span>")
		if(isAI(S))
			var/mob/living/silicon/ai/A = S
			for(var/mob/living/silicon/robot/R in A.connected_robots)
				if(!is_servant_of_ratvar(R))
					add_servant_of_ratvar(R)

/datum/role/clockwork/servant/proc/remove_innate_effects(var/mob/living/L)
	if(!istype(L))
		return
	if(hierophant)
		hierophant.Remove(L)
	for(var/datum/action/clock_function_call/F in L.actions)
		qdel(F)
	if(isrobot(L))
		var/mob/living/silicon/robot/R = L
		if(R.module)
			for(var/obj/item/clockwork/I in R.module.modules)
				R.module.modules -= I
				qdel(I)

/datum/role/clockwork/servant/PostMindTransfer(var/mob/living/new_character, var/mob/living/old_character)
	. = ..()
	all_clockwork_mobs -= old_character
	remove_innate_effects(old_character)
	all_clockwork_mobs |= new_character
	apply_innate_effects(new_character)

/datum/role/clockwork/servant/Greet(var/greeting, var/custom)
	if(!greeting || !antag || !antag.current)
		return
	var/mob/M = antag.current
	var/icon/logo = icon('icons/logos.dmi', logo_state)
	var/logo_html = "<img src='data:image/png;base64,[icon2base64(logo)]' style='position: relative; top: 10;'/>"
	switch(greeting)
		if(GREET_CUSTOM)
			to_chat(M, "[logo_html] [custom]")
		if(GREET_CONVERTED)
			M.visible_message("<span class='heavy_brass'>[M]'s eyes glow a blazing yellow!</span>")
			to_chat(M, "[logo_html] <span class='heavy_brass'>The world before you suddenly glows a brilliant yellow. Your mind is racing! You suddenly understand so much.</span>")
			to_chat(M, "<span class='heavy_brass'>Assist your new companions in their righteous efforts. Your goal is theirs, and theirs yours. You serve the Clockwork Justiciar above all else. Perform his every \
			whim without hesitation.</span>")
			to_chat(M, "<span class='brass'>You can communicate with other servants by using the Hierophant Network action button in the upper left.</span>")
		else
			to_chat(M, "[logo_html] <br><b><span class='large_brass'>You are a servant of Ratvar, the Clockwork Justiciar.</span>\n\
			Rusting eternally in the Celestial Derelict, Ratvar has formed a covenant of mortals, with you as one of its members. As one of the Justiciar's servants, you are to work to the best of your \
			ability to assist in completion of His agenda. You may not know the specifics of how to do so, but luckily you have a vessel to help you learn.</b>")
	to_chat(M, "<span class='brass'><b>Your objective:</b> [CLOCKCULT_OBJECTIVE]</span>")
	M << sound('sound/clockcult/clockcultalr.ogg')

/datum/role/clockwork/servant/Drop()
	if(antag && antag.current)
		var/mob/living/L = antag.current
		all_clockwork_mobs -= L
		remove_innate_effects(L)
		if(!silent)
			L.visible_message("<span class='big'>[L] seems to have remembered their true allegiance!</span>")
			to_chat(L, "<span class='userdanger'>A cold, cold darkness flows through your mind, extinguishing the Justiciar's light and all of your memories as his servant.</span>")
		log_admin("[key_name(L)] has been deconverted from the clockwork cult.")
	if(hierophant)
		QDEL_NULL(hierophant)
	return ..()

/datum/role/clockwork/servant/handle_reagent(var/reagent_id)
	if(reagent_id == HOLYWATER)
		var/mob/living/carbon/human/H = antag.current
		if(!istype(H))
			return
		if(prob(10))
			Drop()
		else if(prob(30))
			H.jitteriness = min(H.jitteriness + 10, 100)
			to_chat(H, "<span class='warning'>[pick("Ratvar's illumination of your mind has begun to flicker", "Your connection to Ratvar is flickering", "Something is purging the Justiciar's light from you")]!</span>")

/datum/role/clockwork/servant/AdminPanelEntry(var/show_logo = FALSE, var/datum/admins/A)
	. = ..()

//////////////
// GAMEMODE //
//////////////

/datum/gamemode/clockwork_cult
	name = "Clockwork Cult"
	factions_allowed = list(/datum/faction/clockwork)

/datum/dynamic_ruleset/roundstart/clockcult
	name = "Clockwork Cult"
	role_category = /datum/role/clockwork/servant
	restricted_from_jobs = list("Merchant","AI", "Cyborg", "Mobile MMI", "Security Officer", "Warden", "Detective",
							"Head of Security", "Captain", "Chaplain", "Internal Affairs Agent")
	enemy_jobs = list("Security Officer","Warden", "Detective","Head of Security", "Captain", "Chaplain")
	required_pop = list(25,25,24,24,24,24,20,20,20,20)
	required_candidates = 3
	required_enemies = list(2,2,2,2,2,2,2,2,2,2)
	weight = BASE_RULESET_WEIGHT
	weight_category = "Cult"
	cost = 35
	requirements = list(90,80,60,40,30,20,10,10,10,10)
	high_population_requirement = 40

/datum/dynamic_ruleset/roundstart/clockcult/ready(var/forced = 0)
	required_candidates = 3 + max(0, round((mode.roundstart_pop_ready - 30) / 15)) //three servants, plus one for every additional 15 players
	if(forced)
		required_candidates = 1
	. = ..()

/datum/dynamic_ruleset/roundstart/clockcult/choose_candidates()
	var/servants = 3 + max(0, round((mode.roundstart_pop_ready - 30) / 15))
	for(var/i = 1 to servants)
		if(candidates.len <= 0)
			break
		var/mob/M = pick(candidates)
		assigned += M
		candidates -= M
	return (assigned.len > 0)

/datum/dynamic_ruleset/roundstart/clockcult/execute()
	var/datum/faction/clockwork/cult = get_clockwork_faction()
	for(var/mob/M in assigned)
		var/datum/role/clockwork/servant/newServant = new /datum/role/clockwork/servant(null, cult, CLOCKWORK_SERVANT)
		newServant.AssignToRole(M.mind, 1)
	return 1
