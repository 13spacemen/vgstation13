//Tests for the clockwork cult (code/datums/gamemode/factions/clockcult)

/datum/unit_test/clockcult/start()

//the test area is in space, give it a floor
/datum/unit_test/clockcult/New()
	..()
	if(run_loc_bottom_left)
		run_loc_bottom_left.ChangeTurf(/turf/simulated/floor)
		run_loc_bottom_left = locate(1, 1, 1)

/datum/unit_test/clockcult/proc/make_person(var/turf/T)
	var/mob/living/carbon/human/H = new(T)
	H.mind = new /datum/mind("clockcult test [rand(1, 99999)]")
	H.mind.current = H
	H.mind.assigned_role = "Assistant"
	return H

//a lit, pressurized floor on the station with nothing on it
/datum/unit_test/clockcult/proc/station_floor()
	for(var/area/hallway/A in areas)
		for(var/turf/simulated/floor/F in A)
			if(F.z == map.zMainStation && !F.has_dense_content() && !(locate(/mob/living) in F))
				return F
	return null

//The Ratvarian language should translate back and forth
/datum/unit_test/clockcult/language/start()
	var/original = "Purge all untruths and honor Engine"
	var/ratvarian = text2ratvar(original)
	if(ratvarian == original)
		fail("text2ratvar() did not change the text")
	assert_eq(ratvar2text(ratvarian), original)

//Every scripture should be generated, have a tier, and show up in a slab's interface
/datum/unit_test/clockcult/scripture_list/start()
	generate_all_scripture()
	if(!all_scripture.len)
		fail("no scripture was generated")
	for(var/s in all_scripture)
		var/datum/clockwork_scripture/S = all_scripture[s]
		if(!(S.tier in list(SCRIPTURE_PERIPHERAL, SCRIPTURE_DRIVER, SCRIPTURE_SCRIPT, SCRIPTURE_APPLICATION, SCRIPTURE_JUDGEMENT)))
			fail("[S.type] has an invalid tier")
	var/obj/item/clockwork/slab/slab = new(run_loc_bottom_left)
	for(var/tier in list(SCRIPTURE_DRIVER, SCRIPTURE_SCRIPT, SCRIPTURE_APPLICATION, SCRIPTURE_JUDGEMENT))
		slab.selected_scripture = tier
		if(!findtext(slab.get_ui_html(null), "Recite"))
			fail("the slab shows no scripture for the [tier] tier")
	slab.recollecting = TRUE
	for(var/category in list("Default", "Getting Started", "Basics", "Terminology", "Components", "Scripture", "Power", "Conversion"))
		slab.recollection_category = category
		if(!length(slab.get_ui_html(null)))
			fail("the slab's recollection is empty for [category]")
	var/list/unlocks = scripture_unlock_check()
	if(!unlocks[SCRIPTURE_DRIVER])
		fail("driver scripture is not unlocked by default")
	qdel(slab)

//Converting and deconverting somebody
/datum/unit_test/clockcult/conversion/start()
	if(!special_roles[CLOCKCULTIST] || !antag_roles[CLOCKCULTIST])
		fail("the clockcultist role preference is not registered")
	var/datum/role/clockwork/servant/role_type = /datum/role/clockwork/servant
	assert_eq(initial(role_type.required_pref), CLOCKCULTIST)
	var/mob/living/carbon/human/H = make_person(run_loc_bottom_left)
	if(is_servant_of_ratvar(H))
		fail("a new human is already a servant")
	if(!is_eligible_servant(H))
		fail("an assistant is not eligible for conversion")
	add_servant_of_ratvar(H)
	if(!is_servant_of_ratvar(H))
		fail("add_servant_of_ratvar() did not convert an eligible human")
	if(!(H in all_clockwork_mobs))
		fail("the new servant is not in all_clockwork_mobs")
	if(!get_clockwork_faction(FALSE))
		fail("converting somebody did not create the clockwork faction")
	if(!(locate(/datum/action/clock_hierophant) in H.actions))
		fail("the new servant has no Hierophant Network action")
	hierophant_message("test")
	titled_hierophant_message(H, "test")
	remove_servant_of_ratvar(H)
	if(is_servant_of_ratvar(H))
		fail("remove_servant_of_ratvar() did not deconvert")
	if(H in all_clockwork_mobs)
		fail("the deconverted servant is still in all_clockwork_mobs")

	var/mob/living/carbon/human/captain = make_person(run_loc_bottom_left)
	captain.mind.assigned_role = "Captain"
	add_servant_of_ratvar(captain, TRUE)
	if(is_servant_of_ratvar(captain))
		fail("a Captain was converted")

//Reciting scripture with a slab
/datum/unit_test/clockcult/recital/start()
	var/mob/living/carbon/human/H = make_person(run_loc_bottom_left)
	add_servant_of_ratvar(H, TRUE)
	var/obj/item/clockwork/slab/debug/slab = new(run_loc_bottom_left)
	H.put_in_active_hand(slab)
	if(H.get_active_hand() != slab)
		fail("could not hold the slab")
		return
	slab.recite_scripture(/datum/clockwork_scripture/create_object/tinkerers_cache, H)
	var/obj/structure/destructible/clockwork/cache/cache = locate() in run_loc_bottom_left
	if(!cache)
		fail("reciting Tinkerer's Cache created no cache")
	else
		assert_eq(clockwork_caches, 1)
	slab.recite_scripture(/datum/clockwork_scripture/create_object/sigil_of_transgression, H)
	if(!(locate(/obj/effect/clockwork/sigil/transgression) in run_loc_bottom_left))
		fail("reciting Sigil of Transgression created no sigil")
	slab.recite_scripture(/datum/clockwork_scripture/vanguard, H)
	if(!H.has_status_effect(STATUS_EFFECT_VANGUARD))
		fail("reciting Vanguard did not grant Vanguard")
	else
		H.Stun(5)
		if(H.stunned)
			fail("Vanguard did not absorb a stun")
	slab.recite_scripture(/datum/clockwork_scripture/function_call, H)
	if(!(locate(/datum/action/clock_function_call) in H.actions))
		fail("reciting Function Call did not grant the action")
	slab.update_quickbind()
	slab.quickbind_to_slot(/datum/clockwork_scripture/vanguard, 1)

	//components
	var/obj/item/clockwork/slab/starter/starter = new(run_loc_bottom_left)
	assert_eq(starter.stored_components[BELLIGERENT_EYE], 1)
	var/generated = generate_cache_component(null, cache)
	if(!get_component_name(generated))
		fail("generate_cache_component() returned an invalid component")
	qdel(cache)
	assert_eq(clockwork_caches, 0)

//Structures should spawn, take damage, and leave debris behind
/datum/unit_test/clockcult/structures/start()
	var/turf/T = run_loc_bottom_left
	var/mob/living/carbon/human/examiner = make_person(T)
	add_servant_of_ratvar(examiner, TRUE)
	for(var/type in list(/obj/structure/destructible/clockwork/cache, /obj/structure/destructible/clockwork/ocular_warden, /obj/structure/destructible/clockwork/wall_gear, \
	/obj/structure/destructible/clockwork/powered/mania_motor, /obj/structure/destructible/clockwork/powered/tinkerers_daemon, /obj/structure/destructible/clockwork/powered/clockwork_obelisk, \
	/obj/structure/destructible/clockwork/powered/prolonging_prism, /obj/structure/destructible/clockwork/geis_binding))
		var/obj/structure/destructible/clockwork/C = new type(T)
		C.examine(examiner)
		C.process()
		if(!C.gcDestroyed)
			C.ratvar_act()
			C.emp_act(1)
		if(!C.gcDestroyed)
			C.take_damage(C.max_integrity * 2, BRUTE)
		if(!C.gcDestroyed)
			fail("[type] survived lethal damage")
	if(!(locate(/obj/item/clockwork/alloy_shards) in T))
		fail("destroyed structures left no debris")
	assert_eq(clockwork_construction_value, 0)

	for(var/type in subtypesof(/obj/effect/clockwork/sigil))
		var/obj/effect/clockwork/sigil/S = new type(T)
		S.examine(examiner)
		qdel(S)
	for(var/type in subtypesof(/obj/item/clockwork))
		var/obj/item/clockwork/I = new type(T)
		I.examine(examiner)
		I.ratvar_act()
		qdel(I)
	for(var/type in list(/obj/item/clothing/head/helmet/clockwork, /obj/item/clothing/suit/armor/clockwork, /obj/item/clothing/gloves/clockwork_gauntlets, \
	/obj/item/clothing/shoes/clockwork_treads, /obj/item/clothing/glasses/judicial_visor, /obj/item/clothing/glasses/wraith_spectacles))
		var/obj/item/I = new type(T)
		I.ratvar_act()
		qdel(I)
	for(var/type in subtypesof(/obj/effect/temp_visual/ratvar))
		new type(T)

//Sigils and the things that affect mobs
/datum/unit_test/clockcult/mob_effects/start()
	var/turf/T = run_loc_bottom_left
	var/mob/living/carbon/human/servant = make_person(T)
	add_servant_of_ratvar(servant, TRUE)
	var/mob/living/carbon/human/victim = make_person(T)

	var/obj/effect/clockwork/sigil/transgression/sigil = new(T)
	sigil.sigil_effects(victim)
	if(!victim.stunned)
		fail("a Sigil of Transgression did not stun")
	victim.SetStunned(0)

	victim.apply_status_effect(STATUS_EFFECT_BELLIGERENT)
	if(victim.m_intent != "walk")
		fail("Belligerent did not force walking")

	var/obj/structure/destructible/clockwork/geis_binding/binding = new(T)
	if(!binding.bind_mob(victim))
		fail("a geis binding could not bind")
	else
		if(victim.locked_to != binding)
			fail("the bound mob is not locked to the binding")
		qdel(binding)
		if(victim.locked_to)
			fail("the bound mob was not released")

	var/obj/structure/destructible/clockwork/powered/mania_motor/motor = new(T)
	motor.active = TRUE
	victim.apply_status_effect(STATUS_EFFECT_MANIAMOTOR, motor)
	var/datum/clock_status/maniamotor/M = victim.has_status_effect(STATUS_EFFECT_MANIAMOTOR)
	if(!M)
		fail("the mania motor effect was not applied")
	else
		M.severity = 50
		M.tick()
	qdel(motor)

	servant.adjustBruteLoss(20)
	var/healed = servant.heal_ordered_damage(10, list(BRUTE, BURN))
	assert_eq(healed, 10)

	var/obj/effect/clockwork/judicial_marker/marker = new(T, servant)
	sleep(40)
	if(marker && !marker.gcDestroyed)
		fail("a judicial marker never went off")

	var/mob/living/simple_animal/hostile/clockwork/marauder/marauder = new(servant)
	marauder.bind_to_host(servant)
	marauder.emerge_from_host(TRUE)
	marauder.Life()
	marauder.return_to_host()
	qdel(marauder)

	var/mob/living/silicon/robot/mommi/cogscarab/scarab = new(T)
	if(!scarab.module || !(locate(/obj/item/clockwork/slab/cyborg) in scarab.module.modules) || !(locate(/obj/item/clockwork/replica_fabricator/cyborg) in scarab.module.modules))
		fail("a cogscarab has no slab or fabricator in its module")
	if(!istype(scarab.laws, /datum/ai_laws/cogscarab))
		fail("a cogscarab does not have cogscarab laws")
	scarab.mind = new /datum/mind("clockcult test scarab")
	scarab.mind.current = scarab
	add_servant_of_ratvar(scarab, TRUE)
	if(!is_servant_of_ratvar(scarab))
		fail("a cogscarab could not become a servant")
	scarab.greet_robot()
	var/obj/item/clockwork/slab/cyborg/scarab_slab = locate() in scarab.module.modules
	if(scarab_slab && !findtext(scarab_slab.get_ui_html(scarab), "Recite"))
		fail("a silicon's slab offers no scripture to recite")
	scarab.Life()
	qdel(scarab)

//The replica fabricator should be able to convert things
/datum/unit_test/clockcult/fabrication/start()
	var/turf/T = run_loc_bottom_left
	var/mob/living/carbon/human/servant = make_person(T)
	add_servant_of_ratvar(servant, TRUE)
	var/obj/item/clockwork/replica_fabricator/preloaded/fabricator = new(T)
	servant.put_in_active_hand(fabricator)
	fabricator.speed_multiplier = 0
	fabricator.uses_power = FALSE

	var/obj/structure/table/table = new(T)
	fabricator.fabricate(table, servant)
	if(!(locate(/obj/structure/table/reinforced/clockwork) in T))
		fail("a table was not converted to a brass table")
	var/obj/structure/girder/girder = new(T)
	fabricator.fabricate(girder, servant)
	if(!(locate(/obj/structure/destructible/clockwork/wall_gear) in T))
		fail("a girder was not converted to a wall gear")
	var/obj/item/stack/sheet/metal/metal = new(T)
	fabricator.uses_power = TRUE
	fabricator.stored_power = 0
	fabricator.fabricate(metal, servant)
	if(fabricator.stored_power <= 0)
		fail("consuming metal gave the fabricator no power")
	for(var/type in list(/turf/simulated/wall, /turf/simulated/floor, /obj/machinery/door/airlock, /obj/structure/window, /obj/structure/grille, /obj/machinery/door/window))
		var/atom/A = type
		if(!islist(call(T, /atom/proc/fabrication_vals)(servant, fabricator, TRUE)) && !ispath(type, /turf))
			var/atom/movable/AM = new type(T)
			if(!islist(AM.fabrication_vals(servant, fabricator, TRUE)))
				fail("[initial(A.name)] ([type]) cannot be fabricated")
			qdel(AM)

//Ranged scriptures, cast by clicking with a charged slab
/datum/unit_test/clockcult/ranged_scripture/start()
	var/turf/T = run_loc_bottom_left
	var/mob/living/carbon/human/servant = make_person(T)
	add_servant_of_ratvar(servant, TRUE)
	var/mob/living/carbon/human/victim = make_person(T)
	var/obj/item/clockwork/slab/debug/slab = new(T)
	servant.put_in_active_hand(slab)

	clock_async(slab, /obj/item/clockwork/slab/proc/recite_scripture, /datum/clockwork_scripture/ranged_ability/geis, servant)
	sleep(5)
	if(!slab.slab_ability)
		fail("reciting Geis did not charge the slab")
		return
	if(!slab.preattack(victim, servant, TRUE))
		fail("a charged slab did not intercept a click")
	var/obj/structure/destructible/clockwork/geis_binding/binding = victim.locked_to
	if(!istype(binding))
		fail("Geis did not bind its target")
	else
		binding.process()
		if(!victim.stunned)
			fail("a geis binding does not hold its target")
		qdel(binding)
	sleep(10)
	if(slab.busy)
		fail("the slab is still busy after Geis finished: [slab.busy]")

	servant.adjustBruteLoss(30)
	clock_async(slab, /obj/item/clockwork/slab/proc/recite_scripture, /datum/clockwork_scripture/ranged_ability/sentinels_compromise, servant)
	sleep(5)
	slab.preattack(servant, servant, TRUE)
	sleep(10)
	if(servant.getBruteLoss())
		fail("Sentinel's Compromise did not heal brute damage")

	//cancelling by using the slab in hand
	clock_async(slab, /obj/item/clockwork/slab/proc/recite_scripture, /datum/clockwork_scripture/ranged_ability/geis, servant)
	sleep(5)
	slab.attack_self(servant)
	sleep(10)
	if(slab.slab_ability && !slab.slab_ability.finished)
		fail("using a charged slab in hand did not cancel the ability")

	slab.recite_scripture(/datum/clockwork_scripture/fellowship_armory, servant)
	if(!istype(servant.wear_suit, /obj/item/clothing/suit/armor/clockwork))
		fail("Fellowship Armory did not equip a cuirass")
	var/obj/item/clothing/head/helmet/clockwork/helmet = new(T)
	victim.equip_to_slot_if_possible(helmet, slot_head)
	sleep(5)
	if(victim.head == helmet)
		fail("a non-servant could keep a clockwork helmet on")

	var/datum/clockwork_scripture/channeled/mending_mantra/mantra = new
	mantra.invoker = servant
	mantra.slab = slab
	var/obj/structure/destructible/clockwork/wall_gear/gear = new(T)
	gear.obj_integrity = 10
	mantra.chant_effects(1)
	if(gear.obj_integrity <= 10)
		fail("Mending Mantra did not repair a structure")
	var/datum/clockwork_scripture/channeled/belligerent/belligerent = new
	belligerent.invoker = servant
	belligerent.slab = slab
	belligerent.chant_effects(1)
	if(!victim.has_status_effect(STATUS_EFFECT_BELLIGERENT))
		fail("Belligerent did not affect a nearby non-servant")

	//the interface
	servant.put_in_active_hand(slab)
	for(var/action in list("toggle", "toggle", "select", "rec_category"))
		slab.Topic("", list("action" = action, "category" = SCRIPTURE_SCRIPT))

//Sigils that take a while, and the ocular warden
/datum/unit_test/clockcult/sigils/start()
	var/turf/T = station_floor() //these need air and light
	if(!T)
		fail("found no station floor to test on")
		return
	var/mob/living/carbon/human/servant = make_person(T)
	add_servant_of_ratvar(servant, TRUE)
	var/mob/living/carbon/human/victim = make_person(T)

	var/obj/structure/destructible/clockwork/ocular_warden/warden = new(T)
	warden.process()
	if(warden.target != victim)
		fail("an ocular warden did not target a non-servant")
	var/burn = victim.getFireLoss()
	warden.process()
	if(victim.getFireLoss() <= burn)
		fail("an ocular warden did not burn its target")
	qdel(warden)

	var/obj/effect/clockwork/sigil/transmission/transmission = new(T)
	transmission.modify_charge(-1000)
	assert_eq(transmission.power_charge, 1000)
	transmission.process()
	var/obj/structure/destructible/clockwork/powered/mania_motor/motor = new(T)
	if(motor.total_accessable_power() < 1000)
		fail("a powered structure cannot see power from a Sigil of Transmission")
	if(!motor.try_use_power(500))
		fail("a powered structure cannot use power from a Sigil of Transmission")
	motor.toggle(0, servant)
	motor.process()
	motor.toggle(0, servant)
	qdel(motor)
	qdel(transmission)

	clockwork_vitality = 50
	servant.adjustBruteLoss(20)
	var/obj/effect/clockwork/sigil/vitality/vitality = new(T)
	clock_async(vitality, "sigil_effects", servant)
	sleep(60)
	if(servant.getBruteLoss() >= 20)
		fail("a Vitality Matrix did not heal a servant")
	qdel(vitality)
	clockwork_vitality = 0

	var/obj/effect/clockwork/sigil/submission/submission = new(T)
	clock_async(submission, "sigil_effects", victim)
	sleep(100)
	if(!is_servant_of_ratvar(victim))
		fail("a Sigil of Submission did not convert an eligible human")
	qdel(submission)

	var/datum/role/clockwork/servant/R = victim.mind.GetRole(CLOCKWORK_SERVANT)
	if(R)
		R.handle_reagent(HOLYWATER)
		R.Greet(GREET_DEFAULT)
	for(var/atom/movable/AM in T)
		if(istype(AM, /obj/item/clockwork) || istype(AM, /obj/effect/clockwork) || istype(AM, /obj/structure/destructible/clockwork))
			qdel(AM)
	qdel(servant)
	qdel(victim)

//The Ark and Ratvar himself
/datum/unit_test/clockcult/zz_ark/start()
	var/turf/T = run_loc_bottom_left
	var/mob/living/carbon/human/examiner = make_person(T)
	var/obj/structure/destructible/clockwork/massive/celestial_gateway/ark = new(T)
	sleep(70) //the spawn animation
	if(!ark.density)
		fail("the Ark never finished appearing")
	ark.examine(examiner)
	for(var/i in ark.required_components)
		ark.required_components[i] = 0
	ark.process()
	assert_eq(ark.progress_in_seconds, GATEWAY_SUMMON_RATE)
	ark.progress_in_seconds = GATEWAY_REEBE_FOUND + 1
	ark.process()
	ark.progress_in_seconds = GATEWAY_RATVAR_COMING + 1
	ark.process()
	ark.take_damage(50, BRUTE)
	if(ark.obj_integrity >= ark.max_integrity)
		fail("the Ark took no damage")
	var/datum/faction/clockwork/F = get_clockwork_faction()
	F.process()
	if(!F.emergency_shuttle_lockdown)
		fail("the Ark does not lock down the emergency shuttle")
	F.GetScoreboard()
	qdel(ark)

	var/obj/structure/destructible/clockwork/massive/ratvar/ratvar = new(T)
	assert_eq(ratvar_awakens, 1)
	ratvar.process()
	ratvar.examine(examiner)
	qdel(ratvar)
	assert_eq(ratvar_awakens, 0)
