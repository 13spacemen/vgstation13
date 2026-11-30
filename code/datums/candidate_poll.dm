/// The datum that describes one instance of candidate polling. Created and managed by SSpolling.
/datum/candidate_poll
	/// The role the poll is for
	var/role
	/// The question asked to potential candidates
	var/question
	/// The duration of the poll
	var/duration
	/// the atom observers can jump/teleport to
	var/atom/jump_to_me
	/// Never For This Round category (POLL_IGNORE_*)
	var/ignoring_category
	/// The players who signed up to this poll
	var/list/mob/signed_up
	/// the linked alert buttons
	var/list/obj/abstract/screen/alert/poll_alert/alert_buttons = list()
	/// The world.time at which the poll was created
	var/time_started
	/// Whether the polling is finished
	var/finished = FALSE
	/// Used to categorize in the alerts system and identify polls of same question+role so we can stack the alert buttons
	var/poll_key
	///Response messages sent in specific key areas for full customization of polling.
	var/list/response_messages = list(
		POLL_RESPONSE_SIGNUP = "You have signed up for %ROLE%! A candidate will be picked randomly soon.",
		POLL_RESPONSE_ALREADY_SIGNED = "You have already signed up for this!",
		POLL_RESPONSE_NOT_SIGNED = "You aren't signed up for this!",
		POLL_RESPONSE_TOO_LATE_TO_UNREGISTER = "It's too late to unregister yourself, selection has already begun!",
		POLL_RESPONSE_UNREGISTERED = "You have been unregistered as a candidate for %ROLE%. You can sign up again before the poll ends.",
	)
	/// The candidates picked when the poll was run with amount_to_pick
	var/list/chosen_candidates = list()

/datum/candidate_poll/New(
	polled_role,
	polled_question,
	poll_duration,
	poll_ignoring_category,
	poll_jumpable,
	list/custom_response_messages,
)
	role = polled_role
	question = polled_question
	duration = poll_duration
	ignoring_category = poll_ignoring_category
	jump_to_me = poll_jumpable
	signed_up = list()
	time_started = world.time
	poll_key = "[question]_[role ? role : "0"]"
	// Copy, so that the type's default list is never edited
	response_messages = length(custom_response_messages) ? custom_response_messages.Copy() : response_messages.Copy()
	for(var/individual_message in response_messages)
		response_messages[individual_message] = replacetext(response_messages[individual_message], "%ROLE%", role || "this")

/datum/candidate_poll/Destroy()
	if(src in SSpolling.currently_polling)
		// Deleted mid-poll: end it now, so anything waiting on it gets the result
		SSpolling.polling_finished(src, deleting = TRUE)
	for(var/obj/abstract/screen/alert/poll_alert/alert as anything in alert_buttons)
		if(alert.poll == src)
			alert.poll = null
	alert_buttons = null
	jump_to_me = null
	signed_up = null
	chosen_candidates = null
	..()

/datum/candidate_poll/proc/sign_up(mob/candidate, silent = FALSE)
	if(!istype(candidate) || isnull(candidate.key) || isnull(candidate.client))
		return FALSE
	if(candidate in signed_up)
		if(!silent)
			to_chat(candidate, span_warning(response_messages[POLL_RESPONSE_ALREADY_SIGNED]))
		return FALSE
	if(finished || time_left() <= 0)
		if(!silent)
			to_chat(candidate, span_danger("Sorry, you were too late for the consideration!"))
			candidate << 'sound/machines/buzz-sigh.ogg'
		return FALSE

	signed_up += candidate

	log_ghost_poll("Player [candidate.key] signed up to a candidate poll.", data = list(
		"role name" = role,
		"poll question" = question,
	))

	if(!silent)
		to_chat(candidate, span_notice(response_messages[POLL_RESPONSE_SIGNUP]))
		// Sign them up for any other polls with the same mob type
		for(var/datum/candidate_poll/existing_poll as anything in SSpolling.currently_polling)
			if(src != existing_poll && poll_key == existing_poll.poll_key && !(candidate in existing_poll.signed_up))
				existing_poll.sign_up(candidate, TRUE)
	update_buttons()
	return TRUE

/datum/candidate_poll/proc/remove_candidate(mob/candidate, silent = FALSE)
	if(!istype(candidate) || isnull(candidate.key) || isnull(candidate.client))
		return FALSE
	if(!(candidate in signed_up))
		if(!silent)
			to_chat(candidate, span_warning(response_messages[POLL_RESPONSE_NOT_SIGNED]))
		return FALSE

	if(finished || time_left() <= 0)
		if(!silent)
			to_chat(candidate, span_danger(response_messages[POLL_RESPONSE_TOO_LATE_TO_UNREGISTER]))
		return FALSE

	signed_up -= candidate

	log_ghost_poll("Player [candidate.key] removed from poll candidacy.", data = list(
		"role name" = role,
		"poll question" = question,
	))

	if(!silent)
		to_chat(candidate, span_danger(response_messages[POLL_RESPONSE_UNREGISTERED]))

		for(var/datum/candidate_poll/existing_poll as anything in SSpolling.currently_polling)
			if(src != existing_poll && poll_key == existing_poll.poll_key && (candidate in existing_poll.signed_up))
				existing_poll.remove_candidate(candidate, TRUE)
	update_buttons()
	return TRUE

/// Refreshes the overlays of every alert button linked to this poll
/datum/candidate_poll/proc/update_buttons()
	for(var/obj/abstract/screen/alert/poll_alert/linked_button as anything in alert_buttons)
		linked_button.update_candidates_number_overlay()
		linked_button.update_signed_up_overlay()

/datum/candidate_poll/proc/is_ignoring(mob/candidate)
	if(!ignoring_category || !candidate.ckey)
		return FALSE
	var/list/ignore_list = poll_ignore[ignoring_category]
	return (candidate.ckey in ignore_list)

/datum/candidate_poll/proc/do_never_for_this_round(mob/candidate)
	if(!ignoring_category)
		return
	if(!poll_ignore[ignoring_category])
		poll_ignore[ignoring_category] = list()
	poll_ignore[ignoring_category] |= candidate.ckey
	to_chat(candidate, span_danger("Choice registered: Never for this round."))
	remove_candidate(candidate, silent = TRUE)

/datum/candidate_poll/proc/undo_never_for_this_round(mob/candidate)
	if(!ignoring_category)
		return
	var/list/ignore_list = poll_ignore[ignoring_category]
	ignore_list?.Remove(candidate.ckey)
	to_chat(candidate, span_notice("Choice registered: Eligible for this round."))

/datum/candidate_poll/proc/trim_candidates()
	listclearnulls(signed_up)
	for(var/mob/candidate as anything in signed_up)
		if(isnull(candidate.key) || isnull(candidate.client))
			signed_up -= candidate

/datum/candidate_poll/proc/time_left()
	return duration - (world.time - time_started)

/// Print to chat which candidate was selected
/datum/candidate_poll/proc/announce_chosen(list/poll_recipients)
	if(!length(chosen_candidates))
		return
	for(var/mob/chosen in chosen_candidates)
		var/client/chosen_client = chosen.client
		if(!chosen_client)
			continue
		for(var/mob/poll_recipient as anything in poll_recipients)
			if(!poll_recipient?.client)
				continue
			to_chat(poll_recipient, span_ooc("[isobserver(poll_recipient) ? "[formatFollow(chosen_client.mob)] " : ""][span_warning("[full_capitalize(role || "Candidate")] Poll: ")][key_name(chosen_client, include_name = FALSE)] was selected."))
