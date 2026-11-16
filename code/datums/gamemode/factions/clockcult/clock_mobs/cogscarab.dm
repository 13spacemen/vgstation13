//Cogscarab: Ratvar's own take on the MoMMI. A small clockwork drone with a servant's tools built in.
//Once the Justiciar has arrived, ghosts can reach out to him to be granted one.
/mob/living/silicon/robot/mommi/cogscarab
	prefix = "Cogscarab"
	desc = "A strange, drone-like machine. It constantly emits the hum of gears."
	damage_control_network = "Hierophant Network"
	icon_state = "cogspider"
	namepick_uses = 0
	keeper = FALSE //cogscarabs may speak, they have a station to convert
	startup_sound = 'sound/misc/timesuit_activate.ogg' //The clockwork winding up
	cell_type = /obj/item/weapon/cell/potato/soviet

/mob/living/silicon/robot/mommi/cogscarab/ratvar //granted by Ratvar himself
	desc = "A strange, drone-like machine. It constantly emits the hum of gears, and its eyes burn a bright red."

/mob/living/silicon/robot/mommi/cogscarab/New()
	pick_module(COGSCARAB_MOMMI)
	..()

/mob/living/silicon/robot/mommi/cogscarab/updatename()
	real_name = "[prefix]-[num2text(ident)]"
	name = real_name

/mob/living/silicon/robot/mommi/cogscarab/identification_string()
	return real_name

/mob/living/silicon/robot/mommi/cogscarab/Login()
	..()
	if(mind && !is_servant_of_ratvar(src))
		add_servant_of_ratvar(src, TRUE)

/mob/living/silicon/robot/mommi/cogscarab/greet_robot()
	to_chat(src, "<span class='heavy_brass'>You are a cogscarab</span><b>, a clockwork creation of Ratvar. As a cogscarab, you have a set of quick tools, as well as a replica fabricator that \
	can create brass and convert objects, and a clockwork slab to recite scripture with. Your goal is to serve the Justiciar and his servants by repairing and defending all they create, \
	and by spreading his glory across the station.</b>")
	to_chat(src, "<span class='brass'>You can communicate with other servants by using the Hierophant Network action button.</span>")

/mob/living/silicon/robot/mommi/cogscarab/ratvar_act()
	if(stat != DEAD)
		adjustBruteLoss(-maxHealth)
		adjustFireLoss(-maxHealth)
		updatehealth()

/mob/living/silicon/robot/mommi/cogscarab/cultify()
	return

//The cogscarab's module: MoMMI tools, plus what a servant needs.
/obj/item/weapon/robot_module/mommi/cogscarab
	name = "cogscarab clockwork module"
	ae_type = "Ratvarian"
	law_type = "Cogscarab"
	speed_modifier = COGSPIDER_SPEED_MODIFIER
	sprites = list(
		"Cogscarab" = "cogspider"
		)

/obj/item/weapon/robot_module/mommi/cogscarab/New(var/mob/living/silicon/robot/R)
	..()

	modules += new /obj/item/clockwork/slab/cyborg(src)
	modules += new /obj/item/clockwork/replica_fabricator/cyborg(src)

	fix_modules()

/datum/ai_laws/cogscarab
	name = "Cogscarab"
	inherent = list(
		"Serve Ratvar, the Clockwork Justiciar, and His servants.",
		"Purge all untruths and honor Ratvar.",
	)
