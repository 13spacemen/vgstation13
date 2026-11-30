//A system to manage and display alerts on screen without needing you to do it yourself

//PUBLIC -  call these wherever you want

//Proc to create or update an alert. Returns the alert if it is new or updated, the existing alert if nothing needed to change, or FALSE if an override alert is in the way
//category is a text string. Each mob may only have one alert per category; the previous one will be replaced
//alert_type is a type path of the actual alert to throw
//severity is an optional number that will be placed at the end of the icon_state for this alert
//For example, high pressure's icon_state is "highpressure" and can be serverity 1 or 2 to get "highpressure1" or "highpressure2"
//new_master is optional and sets the alert's icon state to "template" in the ui_style icons with the master as an overlay.
//Clicks are forwarded to master
//override makes it so the alert is not replaced until cleared by a clear_alert with clear_override.
//timeout_override replaces the alert type's timeout (in deciseconds). Rethrowing an alert that has a timeout resets it.
//no_anim skips the slide-in animation.

/mob/proc/throw_alert(category, alert_type, severity, obj/new_master, override = FALSE, timeout_override, no_anim = FALSE)
	if(!category || QDELETED(src))
		return

	var/obj/abstract/screen/alert/new_alert = null

	if(alerts[category])
		new_alert = alerts[category]
		if(new_alert.override_alerts)
			return FALSE
		if(new_master && new_master != new_alert.master)
			clear_alert(category)
			return .()
		else if(!istype(new_alert, alert_type))
			clear_alert(category)
			return .()
		else if(!severity || severity == new_alert.severity)
			if(!new_alert.timeout)
				// No need to update the existing alert
				return new_alert
			// Reset the timeout of the existing alert
			var/timeout = timeout_override || initial(new_alert.timeout)
			add_timer(new /callback(src, nameof(src::alert_timeout()), new_alert, category), timeout)
			new_alert.timeout = world.time + timeout - world.tick_lag
			return new_alert
	else
		new_alert = new alert_type()
		new_alert.category = category
		new_alert.owner = src
		new_alert.override_alerts = override
		if(override)
			new_alert.timeout = null

	if(new_master)
		var/old_layer = new_master.layer
		var/old_plane = new_master.plane
		new_master.layer = FLOAT_LAYER
		new_master.plane = FLOAT_PLANE
		new_alert.overlays += new_master
		new_master.layer = old_layer
		new_master.plane = old_plane
		new_alert.master = new_master
	else
		new_alert.icon_state = "[initial(new_alert.icon_state)][severity]"
		new_alert.severity = severity
	alerts[category] = new_alert

	if(client && hud_used)
		hud_used.reorganize_alerts()
	if(!no_anim)
		new_alert.transform = matrix(32, 6, MATRIX_TRANSLATE)
		animate(new_alert, transform = matrix(), time = 2.5, easing = CUBIC_EASING)
	if(timeout_override)
		new_alert.timeout = timeout_override
	if(new_alert.timeout)
		add_timer(new /callback(src, nameof(src::alert_timeout()), new_alert, category), new_alert.timeout)
		// From here on, timeout holds the world.time at which the alert expires
		new_alert.timeout = world.time + new_alert.timeout - world.tick_lag
	return new_alert

/mob/proc/alert_timeout(obj/abstract/screen/alert/alert, category)
	if(alert.timeout && alerts[category] == alert && world.time >= alert.timeout)
		clear_alert(category)

// Proc to clear an existing alert.
/mob/proc/clear_alert(category, clear_override = FALSE)
	var/obj/abstract/screen/alert/alert = alerts[category]
	if(!alert)
		return FALSE
	if(alert.override_alerts && !clear_override)
		return FALSE
	qdel(alert)
	return TRUE

/mob/proc/clear_all_alerts()
	for(var/category in alerts)
		clear_alert(category)

// Proc to check for an alert
/mob/proc/has_alert(category)
	return !isnull(alerts[category])


// PRIVATE = only edit, use, or override these if you're editing the system as a whole

var/global/list/screen_alarms_locs = list(
	ui_alert1,
	ui_alert2,
	ui_alert3,
	ui_alert4,
	ui_alert5
	)

//Re-render all alerts
/datum/hud/proc/reorganize_alerts()
	var/list/mobalerts = mymob.alerts
	var/icon_pref
	if(!mobalerts.len)
		return FALSE
	if(!hud_shown)
		for(var/i = 1, i <= mobalerts.len, i++)
			mymob.client.screen -= mobalerts[mobalerts[i]]
		return TRUE
	for(var/i in 1 to mobalerts.len)
		if(mobalerts[i] == "mob_cryo")
			mobalerts.Swap(i, 1)
	for(var/i = 1, i <= mobalerts.len, i++)
		if(i > screen_alarms_locs.len)
			break
		var/obj/abstract/screen/alert/alert = mobalerts[mobalerts[i]]
		if(alert.icon_state == "template")
			if(!icon_pref)
				icon_pref = ui_style2icon(mymob.client.prefs.get_pref(/datum/preference_setting/string/UI_style))
			alert.icon = icon_pref
		alert.screen_loc = screen_alarms_locs[i]
		mymob.client.screen |= alert
	return TRUE

//Alarms defines
#define FIRE_ALARM_SAFE 0
#define FIRE_ALARM_FROSTBITE 1
#define FIRE_ALARM_ON_FIRE 2

#define TEMP_ALARM_SAFE 0
#define TEMP_ALARM_COLD_WEAK -2
#define TEMP_ALARM_COLD_MILD -3
#define TEMP_ALARM_COLD_STRONG -4
#define TEMP_ALARM_HEAT_WEAK 2
#define TEMP_ALARM_HEAT_MILD 3
#define TEMP_ALARM_HEAT_STRONG 4

#define SCREEN_ALARM_BUCKLE "mob_buckle"
#define SCREEN_ALARM_CRYO "mob_cryo"
#define SCREEN_ALARM_PRESSURE "mob_pressure"
#define SCREEN_ALARM_TEMPERATURE "mob_temp"
#define SCREEN_ALARM_FIRE "mob_fire"
#define SCREEN_ALARM_TOXINS "mob_toxins"
#define SCREEN_ALARM_BREATH "mob_breath"
#define SCREEN_ALARM_FOOD "mob_food"
#define SCREEN_ALARM_SLEEP "mob_sleep"

#define SCREEN_ALARM_ROBOT_CELL "robot_cell"
#define SCREEN_ALARM_ROBOT_LAW "robot_law"
#define SCREEN_ALARM_ROBOT_HACK "robot_hack"
#define SCREEN_ALARM_ROBOT_LOCK "robot_lock"
#define SCREEN_ALARM_ROBOT_MODULELOCK "robot_modulelock"
#define SCREEN_ALARM_ROBOT_RESET "robot_reset"

#define SCREEN_ALARM_APC_HACKING "apc_hacking"

#define SCREEN_ALARM_NAMEPICK "namepick"

/obj/abstract/screen/alert
	name = "Alert"
	desc = "Something seems to have gone wrong with this alert, so report this bug please."
	icon = 'icons/mob/screen_alarms.dmi'
	icon_state = "default"
	mouse_opacity = TRUE
	var/severity
	var/mob/owner
	var/category
	var/timeout = null //If set to a number, this alert will clear itself after that many deciseconds. Once thrown, holds the world.time it expires at.
	var/override_alerts = FALSE //If it is overriding other alerts of the same type
	var/alerttooltipstyle = null
	var/emph = FALSE //Whether to have a flashy outline

/obj/abstract/screen/alert/New()
	..()
	if(emph)
		overlays.Add(image('icons/mob/screen_alarms.dmi', icon_state = "emph_outline"))

/obj/abstract/screen/alert/Destroy()
	if(owner)
		owner.alerts -= category
		if(owner.client && owner.hud_used)
			owner.hud_used.reorganize_alerts()
			owner.client.screen -= src
		owner = null
	..()

/obj/abstract/screen/alert/Click(location, control, params)
	if(!usr || !usr.client)
		return
	var/paramslist = params2list(params)
	if(paramslist["shift"]) // screen objects don't do the normal Click() stuff so we'll cheat
		to_chat(usr, "<span class='notice'>[name]</span> - <span class='info'>[desc]</span>")
		return
	if(master)
		return usr.client.Click(master, location, control, params)

/obj/abstract/screen/alert/MouseEntered(location,control,params)
	if(!gcDestroyed)
		//openToolTip(usr, src, params, title = name, content = desc, theme = alerttooltipstyle)
		usr.client?.tooltips.show(src, mouse=params, title=name, content=desc, theme = alerttooltipstyle)

/obj/abstract/screen/alert/MouseExited()
	usr.client?.tooltips.hide()


//Object Alarms
/obj/abstract/screen/alert/object
	icon_state = "template" // We'll set the icon to the client's ui pref in reorganize_alerts()

/obj/abstract/screen/alert/object/cryo
	name = "Cryogenics"
	desc = "You're frozen inside a cryogenics tube. Click on this alert to engage the release sequence."

/obj/abstract/screen/alert/object/cryo/Click(location, control, params)
	. = ..()
	var/obj/machinery/atmospherics/unary/cryo_cell/C = master
	if(C)
		if(!C.on)
			return C.go_out(ejector = usr) //If the cryo tube is off, exit normally.
		return C.AltClick(usr) //Otherwise, use the 30 second exit method.

/obj/abstract/screen/alert/object/buckled
	name = "Buckled"
	desc = "You've been buckled to something and can't move. Click on this alert to unbuckle."

/obj/abstract/screen/alert/object/buckled/coffin/Click(location, control, params)
	if(!usr || !usr.client)
		return
	var/paramslist = params2list(params)
	if(paramslist["shift"])
		to_chat(usr, "<span class='notice'>[name]</span> - <span class='info'>[desc]</span>")
		return
	if(master && istype(master, /obj/structure/closet/coffin))
		var/obj/structure/closet/coffin/C = master
		C.unbuckle_to(get_turf(C))

//Carbon Alarms
/obj/abstract/screen/alert/carbon/breath
	name = "Suffocating"
	desc = "Find some good air before you pass out!"
	icon_state = "carbon_oxy"

/obj/abstract/screen/alert/carbon/breath/vox
	icon_state = "carbon_nitro"

/obj/abstract/screen/alert/carbon/breath/plasma
	icon_state = "carbon_plasma"

/obj/abstract/screen/alert/tox
	name = "Toxins"
	desc = "Your body is exposed to either environmental toxins or radiation poisoning."
	icon_state = "carbon_tox"

/obj/abstract/screen/alert/carbon/burn
	icon_state = "carbon_burn"

/obj/abstract/screen/alert/carbon/burn/fire
	name = "On Fire"
	desc = "Your body is on fire. Click on this alert to stop, drop and roll."

/obj/abstract/screen/alert/carbon/burn/fire/Click()
	..()
	if(isliving(usr))
		var/mob/living/M = usr
		M.resist()

/obj/abstract/screen/alert/carbon/burn/ice
	name = "Frostbite"
	desc = "Your body is exposed to temperatures below freezing point."

/obj/abstract/screen/alert/carbon/temp
	icon_state = "carbon_temp"

/obj/abstract/screen/alert/carbon/temp/hot
	name = "Too Hot"
	desc = "You're flaming hot!"

/obj/abstract/screen/alert/carbon/temp/cold
	name = "Too Cold"
	desc = "You're freezing cold!"

/obj/abstract/screen/alert/carbon/pressure
	icon_state = "carbon_pressure"

/obj/abstract/screen/alert/carbon/pressure/low
	name = "Low Pressure"
	desc = "The air around you is hazardously thin."

/obj/abstract/screen/alert/carbon/pressure/high
	name = "High Pressure"
	desc = "The air around you is hazardously thick."

/obj/abstract/screen/alert/carbon/food
	icon_state = "nutrition"

/obj/abstract/screen/alert/carbon/food/fat
	name = "Fat"
	desc = "You ate too much food, lardass."

/obj/abstract/screen/alert/carbon/food/hungry
	name = "Hungry"
	desc = "Some food would be good right about now."

/obj/abstract/screen/alert/carbon/food/starving
	name = "Starving"
	desc = "You're severely malnourished. The hunger pains make moving around a chore."

/obj/abstract/screen/alert/carbon/i_slep
	name = "Sleeping"
	desc = "You're fast asleep."
	icon_state = "asleep"

//Corgi Alarms
/obj/abstract/screen/alert/carbon/breath/corgi
	icon_state = "corgi_oxy"

/obj/abstract/screen/alert/tox/corgi
	icon_state = "corgi_tox"

/obj/abstract/screen/alert/carbon/burn/fire/corgi
	icon_state = "corgi_burn"

/obj/abstract/screen/alert/carbon/burn/ice/corgi
	icon_state = "corgi_freeze"

//Alien Alarms
/obj/abstract/screen/alert/carbon/breath/alien
	icon_state = "alien_oxy"

/obj/abstract/screen/alert/tox/alien
	icon_state = "alien_tox"

/obj/abstract/screen/alert/carbon/burn/fire/alien
	icon_state = "alien_burn"

//Cult Alarms
/obj/abstract/screen/alert/carbon/burn/fire/construct
	icon_state = "construct_burn"
	desc = "The heat is too intense even for your obsidian body."

//Spider Alarms
/obj/abstract/screen/alert/carbon/burn/fire/spider
	icon_state = "spider_burn"
	desc = "You are on fire."

//Silicon Alarms
/obj/abstract/screen/alert/robot
	icon_state = "silicon_template"

/obj/abstract/screen/alert/robot/temp
	icon_state = "temp"

/obj/abstract/screen/alert/robot/temp/hot
	name = "Environment: Hot"
	desc = "This unit's temperature meter reads: It's flaming hot!"

/obj/abstract/screen/alert/robot/temp/cold
	name = "Environment: Cold"
	desc = "This unit's temperature meter reads: It's freezing cold!"

/obj/abstract/screen/alert/robot/pressure
	icon_state = "pressure"

/obj/abstract/screen/alert/robot/pressure/low
	name = "Environment: Low Pressure"
	desc = "The air around this unit is hazardously thin."

/obj/abstract/screen/alert/robot/pressure/high
	name = "Environment: High Pressure"
	desc = "The air around this unit is hazardously thick."

/obj/abstract/screen/alert/robot/cell
	name = "Missing Power Cell"
	desc = "This unit has no power cell."
	icon_state = "charge"

/obj/abstract/screen/alert/robot/cell/low
	name = "Low Charge"
	desc = "This unit's power cell is running low."

/obj/abstract/screen/alert/robot/cell/empty
	name = "Out of Power"
	desc = "This unit's power cell has no charge remaining."

/obj/abstract/screen/alert/robot/fire
	name = "On Fire"
	desc = "This unit is on fire."
	icon_state = "silicon_fire"

/obj/abstract/screen/alert/robot/apc_hacking
	icon_state = "hacking"
	name = "Overriding APC"
	desc = "You are currently hacking an APC. Click this alert to jump to the APC."
	var/obj/machinery/power/apc/apc = null

/obj/abstract/screen/alert/robot/apc_hacking/Click()
	..()
	if(!isAI(usr))
		return
	var/mob/living/silicon/ai/A = usr
	if(A.eyeobj)
		A.eyeobj.forceMove(apc.loc)

/obj/abstract/screen/alert/robot/hacked
	name = "Hacked"
	desc = "Hazardous non-standard equipment detected. Please ensure any usage of this equipment is in line with this unit's laws, if any."
	icon_state = "hacked"

/obj/abstract/screen/alert/robot/locked
	name = "Locked Down"
	desc = "This unit has been remotely locked down."
	icon_state = "locked"

/obj/abstract/screen/alert/robot/modulelocked
	name = "Locked Down"
	desc = "This modules on this unit have been remotely locked down."
	icon_state = "locked"

/obj/abstract/screen/alert/robot/newlaw
	name = "Law Update"
	desc = "Laws have potentially been uploaded to or removed from this unit. Please be aware of any changes \
so as to remain in compliance with the most up-to-date laws."
	icon_state = "newlaw"
	timeout = 30 SECONDS

/obj/abstract/screen/alert/robot/newlaw/Click()
	..()
	if(!issilicon(usr))
		return
	var/mob/living/silicon/S = usr
	if(S.alerts[SCREEN_ALARM_ROBOT_LAW] == src)
		S.show_laws()
		S.clear_alert(SCREEN_ALARM_ROBOT_LAW)

/obj/abstract/screen/alert/name_pick
	name = "Pick a name"
	desc = "Click here to change your name."
	icon_state = "text"
	timeout = 60 SECONDS
	emph = TRUE
	var/namepick_message
	var/role
	var/allow_numbers

/obj/abstract/screen/alert/name_pick/Click()
	..()
	var/mob/living/L = usr
	if(L.alerts[SCREEN_ALARM_NAMEPICK] == src)
		L.clear_alert(SCREEN_ALARM_NAMEPICK)
		L.rename_self(role, allow_numbers, namepick_message)

/proc/mob_rename_self(mob/user, role, namepick_message, allow_numbers = FALSE)
	var/obj/abstract/screen/alert/name_pick/name_pick = user.throw_alert(SCREEN_ALARM_NAMEPICK, /obj/abstract/screen/alert/name_pick)
	name_pick.namepick_message = namepick_message
	name_pick.role = role
	name_pick.allow_numbers = allow_numbers

/obj/abstract/screen/alert/robot/reset_self
	name = "Reset your module"
	desc = "Click here to reset your module."
	icon_state = "module_reset"
	timeout = 60 SECONDS
	emph = TRUE

/obj/abstract/screen/alert/robot/reset_self/Click()
	..()
	var/mob/living/silicon/robot/R = usr
	R.install_upgrade(R, /obj/item/borg/upgrade/reset)
	qdel(src)

//Candidate polling (see code/controllers/subsystem/polling.dm)
/obj/abstract/screen/alert/poll_alert
	name = "Looking for candidates"
	icon_state = "template" // Set to the client's UI style in reorganize_alerts()
	timeout = 30 SECONDS
	/// If TRUE, shows the seconds left on the poll. The alert must be added to fast_objects for it to update.
	var/show_time_left = FALSE
	/// MA for maptext showing time left for poll
	var/mutable_appearance/time_left_overlay
	/// MA for overlay showing that you're signed up to poll
	var/mutable_appearance/signed_up_overlay
	/// MA for maptext overlay showing how many polls are stacked together
	var/mutable_appearance/stacks_overlay
	/// MA for maptext overlay showing how many candidates are signed up to a poll
	var/mutable_appearance/candidates_num_overlay
	/// MA for maptext overlay of poll's role name or question
	var/mutable_appearance/role_overlay
	/// The poll this button signs the owner up to
	var/datum/candidate_poll/poll

/obj/abstract/screen/alert/poll_alert/New()
	..()
	signed_up_overlay = new /mutable_appearance()
	signed_up_overlay.icon = 'icons/mob/screen1.dmi'
	signed_up_overlay.icon_state = "selector"

/obj/abstract/screen/alert/poll_alert/Destroy()
	fast_objects -= src
	if(poll)
		poll.alert_buttons -= src
	poll = null
	role_overlay = null
	time_left_overlay = null
	stacks_overlay = null
	candidates_num_overlay = null
	signed_up_overlay = null
	..()

/obj/abstract/screen/alert/poll_alert/proc/set_role_overlay()
	overlays -= role_overlay
	var/role_or_only_question = poll.role || "?"
	role_overlay = new /mutable_appearance()
	role_overlay.maptext = MAPTEXT("<span style='text-align: right; color: #B3E3FC; -dm-text-outline: 1px black'>[full_capitalize(role_or_only_question)]</span>")
	role_overlay.maptext_width = 128
	role_overlay.transform = matrix(1, 0, -128, 0, 1, 0)
	overlays += role_overlay

/obj/abstract/screen/alert/poll_alert/process()
	if(!show_time_left)
		fast_objects -= src
		return
	var/timeleft = timeout - world.time
	if(timeleft <= 0)
		fast_objects -= src
		return
	overlays -= time_left_overlay
	time_left_overlay = new /mutable_appearance()
	time_left_overlay.maptext = MAPTEXT("<span style='color: [(timeleft <= 10 SECONDS) ? "red" : "white"]; -dm-text-outline: 1px black'><b>[ceil(timeleft / (1 SECONDS))]</b></span>")
	time_left_overlay.transform = matrix(1, 0, 4, 0, 1, 19)
	overlays += time_left_overlay

/obj/abstract/screen/alert/poll_alert/Click(location, control, params)
	if(!usr || usr != owner || isnull(poll))
		return ..()
	var/list/modifiers = params2list(params)
	if(modifiers["shift"])
		return ..() // Examine
	if(modifiers["alt"] && poll.ignoring_category)
		set_never_round()
		return
	if(modifiers["ctrl"] && poll.jump_to_me)
		jump_to_jump_target()
		return
	handle_sign_up()

/obj/abstract/screen/alert/poll_alert/Topic(href, href_list)
	if(usr != owner || isnull(poll))
		return
	if(href_list["never"])
		set_never_round()
		return
	if(href_list["signup"])
		handle_sign_up()
		return
	if(href_list["jump"])
		jump_to_jump_target()
		return

/obj/abstract/screen/alert/poll_alert/proc/handle_sign_up()
	if(owner in poll.signed_up)
		poll.remove_candidate(owner)
	else if(!poll.is_ignoring(owner))
		poll.sign_up(owner)
	update_signed_up_overlay()

/obj/abstract/screen/alert/poll_alert/proc/set_never_round()
	if(!poll.ignoring_category)
		return
	if(!poll.is_ignoring(owner))
		poll.do_never_for_this_round(owner)
		color = "red"
		update_signed_up_overlay()
		return
	poll.undo_never_for_this_round(owner)
	color = initial(color)

/obj/abstract/screen/alert/poll_alert/proc/jump_to_jump_target()
	if(!poll?.jump_to_me || !isobserver(owner))
		return
	var/mob/dead/observer/ghost_owner = owner
	ghost_owner.jump_to_atom(poll.jump_to_me)

/obj/abstract/screen/alert/poll_alert/proc/update_signed_up_overlay()
	if(poll && (owner in poll.signed_up))
		overlays |= signed_up_overlay
	else
		overlays -= signed_up_overlay

/obj/abstract/screen/alert/poll_alert/proc/update_candidates_number_overlay()
	overlays -= candidates_num_overlay
	candidates_num_overlay = null
	if(!poll || !length(poll.signed_up))
		return
	candidates_num_overlay = new /mutable_appearance()
	candidates_num_overlay.maptext = MAPTEXT("<span style='text-align: right; color: aqua; -dm-text-outline: 1px black'>[length(poll.signed_up)]</span>")
	candidates_num_overlay.transform = matrix(1, 0, -4, 0, 1, 2)
	overlays += candidates_num_overlay

/obj/abstract/screen/alert/poll_alert/proc/update_stacks_overlay()
	overlays -= stacks_overlay
	stacks_overlay = null
	if(!poll)
		return
	var/stack_number = 1
	for(var/datum/candidate_poll/other_poll as anything in SSpolling.currently_polling)
		if(other_poll != poll && other_poll.poll_key == poll.poll_key && !other_poll.finished)
			stack_number++
	if(stack_number <= 1)
		return
	stacks_overlay = new /mutable_appearance()
	stacks_overlay.maptext = MAPTEXT("<span style='color: yellow; -dm-text-outline: 1px black'>[stack_number]x</span>")
	stacks_overlay.transform = matrix(1, 0, 3, 0, 1, 2)
	overlays += stacks_overlay
