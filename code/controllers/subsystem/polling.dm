// Candidate polling subsystem, ported from /tg/station.
// Asks a group of players (usually ghosts) whether they want a role, using an on-screen alert button
// plus a chat message, then returns who signed up (or picks some of them for you).
//
// The poll procs sleep until the poll ends, so call them from a spawn() or a proc that is allowed to sleep.

var/datum/subsystem/polling/SSpolling

/// "Never for this round" choices: POLL_IGNORE_* category => list of ckeys
var/list/poll_ignore = list()

/// Readable names for the POLL_IGNORE_* categories
var/list/poll_ignore_desc = list(
	POLL_IGNORE_BLOB = "Blob overmind",
	POLL_IGNORE_BORER = "Cortical borer",
	POLL_IGNORE_CONSTRUCT = "Construct",
	POLL_IGNORE_GOLEM = "Golem",
	POLL_IGNORE_GRUE = "Grue",
	POLL_IGNORE_PAI = "pAI",
	POLL_IGNORE_POSIBRAIN = "Positronic brain",
	POLL_IGNORE_SENTIENCE_POTION = "Sentience potion",
	POLL_IGNORE_SHADE = "Shade",
	POLL_IGNORE_SYNDICATE = "Syndicate",
)

/proc/log_ghost_poll(text, list/data)
	var/list/details = list()
	for(var/key in data)
		details += "[key]: [data[key]]"
	log_game("GHOST POLL: [text][length(details) ? " ([jointext(details, ", ")])" : ""]")

/datum/subsystem/polling
	name          = "Polling"
	wait          = 1 SECONDS
	flags         = SS_BACKGROUND | SS_NO_INIT | SS_FIRE_IN_LOBBY
	display_order = SS_DISPLAY_POLLING
	/// List of polls currently ongoing, to be checked on next fire()
	var/list/datum/candidate_poll/currently_polling = list()
	/// Number of polls performed since the start
	var/total_polls = 0

/datum/subsystem/polling/New()
	NEW_SS_GLOBAL(SSpolling)

/datum/subsystem/polling/fire(resumed = FALSE)
	for(var/datum/candidate_poll/running_poll as anything in currently_polling)
		if(running_poll.time_left() <= 0)
			polling_finished(running_poll)

/datum/subsystem/polling/stat_entry()
	var/msg = "Active: [length(currently_polling)] | Total: [total_polls]"
	var/datum/candidate_poll/soonest_to_complete = get_next_poll_to_finish()
	if(soonest_to_complete)
		msg += " | Next: [DisplayTimeText(soonest_to_complete.time_left())] ([length(soonest_to_complete.signed_up)] candidates)"
	..(msg)

/**
 * Starts a poll and sleeps until it is over.
 *
 * Arguments
 * * question: Optional, The question to ask the candidates. If null, a default question will be used. ("Do you want to play as role?")
 * * role: Optional, A role preference ID (IE, BLOBOVERMIND). Candidates who don't desire it in their preferences won't be polled.
 * * check_jobban: Optional, A jobban role (or list of them) to check. Candidates with that jobban, or an antag ban, won't be polled.
 * * poll_time: How long the poll will last.
 * * ignore_category: Optional, A POLL_IGNORE_* category. Adds a "Never For This Round" option, and candidates who picked it won't be polled.
 * * flash_window: If TRUE, the candidate's window will flash when they're polled.
 * * list/group: A list of mobs to poll.
 * * alert_pic: Optional, An /atom, an atom typepath, an /image or a /mutable_appearance to display on the poll alert.
 * * jump_target: An /atom observers can teleport to. If alert_pic is an /atom, defaults to that.
 * * role_name_text: Optional, A string to display in logging / the (default) question. If null, the role name will be used.
 * * list/custom_response_messages: Optional, A list of strings to use as responses to the poll. If null, the default responses will be used. See __DEFINES/polls.dm for valid keys to use.
 * * start_signed_up: If TRUE, all candidates will start signed up for the poll, making it opt-out rather than opt-in.
 * * amount_to_pick: Lets you pick candidates and return a single mob or list of mobs that were chosen.
 * * chat_text_border_icon: Object, icon or atom typepath to show on both sides of the chat announcement.
 * * announce_chosen: Whether we should announce the chosen candidates (and their keys) in chat. This is ignored unless amount_to_pick is greater than 0.
 *
 * Returns a list of all mobs who signed up for the poll, OR, if amount_to_pick is 1, the chosen mob (or null if nobody signed up).
 */
/datum/subsystem/polling/proc/poll_candidates(
	question,
	role,
	check_jobban,
	poll_time = 30 SECONDS,
	ignore_category = null,
	flash_window = TRUE,
	list/group = null,
	alert_pic,
	jump_target,
	role_name_text,
	list/custom_response_messages,
	start_signed_up = FALSE,
	amount_to_pick = 0,
	chat_text_border_icon,
	announce_chosen = TRUE,
)
	if(!length(group))
		return amount_to_pick == 1 ? null : list()
	if(role && !role_name_text)
		role_name_text = role
	if(role_name_text && !question)
		question = "Do you want to play as [role_name_text]?"
	if(!question)
		question = "Do you want to play as a special role?"
	log_ghost_poll("Candidate poll started.", data = list(
		"role name" = role_name_text,
		"poll question" = question,
		"poll duration" = DisplayTimeText(poll_time),
	))

	total_polls++

	if(isnull(jump_target) && isatom(alert_pic))
		jump_target = alert_pic

	var/datum/candidate_poll/new_poll = new(role_name_text, question, poll_time, ignore_category, jump_target, custom_response_messages)
	currently_polling += new_poll

	var/category = "[new_poll.poll_key]_poll_alert"

	// Built once, it's the same for everyone
	var/border_icon_html = ""
	if(chat_text_border_icon)
		if(ispath(chat_text_border_icon, /atom))
			var/atom/border_path = chat_text_border_icon
			border_icon_html = bicon(icon(initial(border_path.icon), initial(border_path.icon_state)))
		else
			border_icon_html = bicon(chat_text_border_icon)

	for(var/mob/candidate_mob as anything in group)
		if(!candidate_mob?.client)
			continue
		if(!is_eligible(candidate_mob, role, check_jobban, ignore_category))
			continue

		if(start_signed_up)
			new_poll.sign_up(candidate_mob, TRUE)
		if(flash_window)
			window_flash(candidate_mob.client)

		// If we somehow send two polls for the same mob type, but with a duration on the second one shorter than the time left on the first one,
		// we need to keep the first one's timeout rather than use the shorter one
		var/obj/abstract/screen/alert/poll_alert/current_alert = candidate_mob.alerts[category]
		var/alert_time = poll_time
		var/datum/candidate_poll/alert_poll = new_poll
		if(istype(current_alert) && current_alert.poll && current_alert.timeout > (world.time + poll_time - world.tick_lag))
			alert_time = current_alert.timeout - world.time + world.tick_lag
			alert_poll = current_alert.poll

		// Send them an on-screen alert
		var/obj/abstract/screen/alert/poll_alert/poll_alert_button = candidate_mob.throw_alert(category, /obj/abstract/screen/alert/poll_alert, timeout_override = alert_time, no_anim = TRUE)
		if(!istype(poll_alert_button))
			continue

		new_poll.alert_buttons |= poll_alert_button
		if(alert_poll != new_poll)
			alert_poll.alert_buttons |= poll_alert_button

		poll_alert_button.desc = "[question]"
		poll_alert_button.show_time_left = TRUE
		poll_alert_button.poll = alert_poll
		poll_alert_button.set_role_overlay()
		poll_alert_button.update_stacks_overlay()

		// Sign up inheritance and stacking
		for(var/datum/candidate_poll/other_poll as anything in currently_polling)
			if(new_poll == other_poll || new_poll.poll_key != other_poll.poll_key)
				continue
			// If there's already a poll for an identical mob type ongoing and the client is signed up for it, sign them up for this one
			if((candidate_mob in other_poll.signed_up) && new_poll.sign_up(candidate_mob, TRUE))
				break

		poll_alert_button.update_candidates_number_overlay()
		poll_alert_button.update_signed_up_overlay()

		// Image to display. Only added once, a reused (stacked) alert already has it.
		if(alert_poll == new_poll)
			var/mutable_appearance/poll_image
			if(ispath(alert_pic, /atom) || isatom(alert_pic))
				poll_image = new /mutable_appearance(alert_pic)
				poll_image.pixel_x = 0
				poll_image.pixel_y = 0
			else if(!isnull(alert_pic))
				poll_image = new /mutable_appearance(alert_pic)
			else
				poll_image = new /mutable_appearance()
				poll_image.icon = 'icons/effects/effects.dmi'
				poll_image.icon_state = "static"
			poll_image.layer = FLOAT_LAYER
			poll_image.plane = FLOAT_PLANE
			poll_alert_button.overlays += poll_image

		// Chat message. Only notify people once per stack of identical polls, so we don't spam them.
		if(!duplicate_message_check(alert_poll))
			candidate_mob << 'sound/misc/notice2.ogg'

			var/act_jump = ""
			if(jump_target && isobserver(candidate_mob))
				act_jump = "<a href='?src=\ref[poll_alert_button];jump=1'>\[Teleport\]</a>"
			var/act_signup = "<a href='?src=\ref[poll_alert_button];signup=1'>\[[start_signed_up ? "Opt out" : "Sign Up"]\]</a>"
			var/act_never = ""
			if(ignore_category)
				act_never = "<a href='?src=\ref[poll_alert_button];never=1'>\[Never For This Round\]</a>"

			to_chat(candidate_mob, "<span class='recruit'>[border_icon_html] [question] [border_icon_html]</span><br>[act_jump] [act_signup] [act_never]")

		// Start processing it so it updates visually the timer
		fast_objects |= poll_alert_button

	// Sleep until the time is up
	UNTIL(new_poll.finished)
	var/list/signed_up = new_poll.signed_up ? new_poll.signed_up.Copy() : list()
	if(!amount_to_pick)
		return signed_up
	if(!length(signed_up))
		return amount_to_pick == 1 ? null : list()
	for(var/pick in 1 to amount_to_pick)
		// There may be less people signed up than amount_to_pick
		if(!length(signed_up))
			break
		new_poll.chosen_candidates += pick_n_take(signed_up)
	var/list/chosen = new_poll.chosen_candidates.Copy()
	if(announce_chosen)
		new_poll.announce_chosen(group)
	if(amount_to_pick == 1)
		return chosen[1]
	return chosen

/// Polls every observer. Same arguments as poll_candidates(), minus the group.
/datum/subsystem/polling/proc/poll_ghost_candidates(
	question,
	role,
	check_jobban,
	poll_time = 30 SECONDS,
	ignore_category = null,
	flashwindow = TRUE,
	alert_pic,
	jump_target,
	role_name_text,
	list/custom_response_messages,
	start_signed_up = FALSE,
	amount_to_pick = 0,
	chat_text_border_icon,
	announce_chosen = TRUE,
)
	var/list/candidates = list()
	for(var/mob/dead/observer/ghost_player in player_list)
		candidates += ghost_player

	return poll_candidates(question, role, check_jobban, poll_time, ignore_category, flashwindow, candidates, alert_pic, jump_target, role_name_text, custom_response_messages, start_signed_up, amount_to_pick, chat_text_border_icon, announce_chosen)

/// Polls ghosts to control checked_target, picking one. Returns null if nobody signed up, if checked_target was deleted meanwhile, or if checked_target is already being polled for.
/datum/subsystem/polling/proc/poll_ghosts_for_target(
	question,
	role,
	check_jobban,
	poll_time = 30 SECONDS,
	atom/movable/checked_target,
	ignore_category = null,
	flashwindow = TRUE,
	alert_pic,
	jump_target,
	role_name_text,
	list/custom_response_messages,
	start_signed_up = FALSE,
	chat_text_border_icon,
	announce_chosen = TRUE,
)
	var/static/list/atom/movable/currently_polling_targets = list()
	if(checked_target in currently_polling_targets)
		return
	currently_polling_targets += checked_target
	var/mob/chosen_one = poll_ghost_candidates(question, role, check_jobban, poll_time, ignore_category, flashwindow, alert_pic, jump_target, role_name_text, custom_response_messages, start_signed_up, amount_to_pick = 1, chat_text_border_icon = chat_text_border_icon, announce_chosen = announce_chosen)
	currently_polling_targets -= checked_target
	if(QDELETED(checked_target) || !checked_target.loc)
		return null
	return chosen_one

/// Polls ghosts for a group of targets. Returns everyone who signed up, or an empty list if all the targets were deleted meanwhile.
/datum/subsystem/polling/proc/poll_ghosts_for_targets(
	question,
	role,
	check_jobban,
	poll_time = 30 SECONDS,
	list/checked_targets,
	ignore_category = null,
	flashwindow = TRUE,
	alert_pic,
	jump_target,
	role_name_text,
	list/custom_response_messages,
	start_signed_up = FALSE,
	chat_text_border_icon,
)
	var/list/candidate_list = poll_ghost_candidates(question, role, check_jobban, poll_time, ignore_category, flashwindow, alert_pic, jump_target, role_name_text, custom_response_messages, start_signed_up, chat_text_border_icon = chat_text_border_icon)
	for(var/atom/movable/potential_target as anything in checked_targets)
		if(QDELETED(potential_target) || !potential_target.loc)
			checked_targets -= potential_target
	if(!length(checked_targets))
		return list()
	return candidate_list

/datum/subsystem/polling/proc/is_eligible(mob/potential_candidate, role, check_jobban, the_ignore_category)
	if(isnull(potential_candidate.key) || isnull(potential_candidate.client))
		return FALSE
	if(the_ignore_category)
		var/list/ignore_list = poll_ignore[the_ignore_category]
		if(potential_candidate.ckey in ignore_list)
			return FALSE
	if(role)
		if(!potential_candidate.client.desires_role(role))
			return FALSE
	if(check_jobban)
		if(isantagbanned(potential_candidate))
			return FALSE
		var/list/jobbans = islist(check_jobban) ? check_jobban : list(check_jobban)
		for(var/jobban in jobbans)
			if(jobban_isbanned(potential_candidate, jobban))
				return FALSE
	// Ghosts who used antagHUD can't come back, where the server restricts it
	if(isobserver(potential_candidate) && config.antag_hud_restricted)
		var/mob/dead/observer/ghost = potential_candidate
		if(ghost.has_enabled_antagHUD)
			return FALSE
	return TRUE

/// Ends a poll. deleting is TRUE when the poll is being deleted, so it shouldn't schedule its own deletion.
/datum/subsystem/polling/proc/polling_finished(datum/candidate_poll/finishing_poll, deleting = FALSE)
	currently_polling -= finishing_poll
	// Trim players who aren't eligible anymore
	var/length_pre_trim = length(finishing_poll.signed_up)
	finishing_poll.trim_candidates()

	log_ghost_poll("Candidate poll completed.", data = list(
		"role name" = finishing_poll.role,
		"poll question" = finishing_poll.question,
		"signed up count" = length_pre_trim,
		"trimmed candidate count" = length(finishing_poll.signed_up),
	))

	finishing_poll.finished = TRUE

	// Hand the screen alerts over to a similar poll that's still running, or remove them.
	var/datum/candidate_poll/successor
	for(var/datum/candidate_poll/running_poll as anything in currently_polling)
		if(running_poll.poll_key == finishing_poll.poll_key && running_poll.time_left() > 0)
			successor = running_poll
			break
	for(var/obj/abstract/screen/alert/poll_alert/alert as anything in finishing_poll.alert_buttons.Copy())
		if(QDELETED(alert))
			continue
		if(successor)
			if(alert.poll == finishing_poll)
				alert.poll = successor
			successor.alert_buttons |= alert
			alert.update_stacks_overlay()
			alert.update_candidates_number_overlay()
			alert.update_signed_up_overlay()
		else if(alert.owner)
			alert.owner.clear_alert("[finishing_poll.poll_key]_poll_alert")
		else
			qdel(alert)
	finishing_poll.alert_buttons.Cut()

	if(!deleting)
		// More than enough time for the UNTIL() loop in poll_candidates() to be over, and the results to be turned in.
		spawn(0.5 SECONDS)
			qdel(finishing_poll)

///Is there another poll of the same type still running right now?
/datum/subsystem/polling/proc/duplicate_message_check(datum/candidate_poll/poll_to_check)
	for(var/datum/candidate_poll/running_poll as anything in currently_polling)
		if((running_poll.poll_key == poll_to_check.poll_key && running_poll != poll_to_check) && running_poll.time_left() > 0)
			return TRUE
	return FALSE

/datum/subsystem/polling/proc/get_next_poll_to_finish()
	var/lowest_time_left = INFINITY
	var/datum/candidate_poll/next_poll_to_finish
	for(var/datum/candidate_poll/poll as anything in currently_polling)
		var/time_left = poll.time_left()
		if(time_left >= lowest_time_left)
			continue
		lowest_time_left = time_left
		next_poll_to_finish = poll
	return next_poll_to_finish
