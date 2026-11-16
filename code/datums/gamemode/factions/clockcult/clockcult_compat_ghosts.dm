//Glue for the clockwork cult: ghost polling and emergency shuttle checks.

//Asks ghosts if they want to become something, and waits for the result. Returns a ghost or null.
/datum/clock_ghost_poll
	var/datum/recruiter/recruiter
	var/atom/subject
	var/display_name
	var/finished = FALSE
	var/mob/dead/observer/result

/datum/clock_ghost_poll/New(var/atom/new_subject, var/new_name, var/timeout = 150)
	..()
	subject = new_subject
	display_name = new_name
	recruiter = new(subject)
	recruiter.display_name = display_name
	recruiter.role = CLOCKCULTIST
	recruiter.jobban_roles = list(CLOCKCULTIST)
	recruiter.recruitment_timeout = timeout
	recruiter.player_volunteering = clock_callback(src, .proc/recruiter_recruiting)
	recruiter.player_not_volunteering = clock_callback(src, .proc/recruiter_not_recruiting)
	recruiter.recruited = clock_callback(src, .proc/recruiter_recruited)

/datum/clock_ghost_poll/Destroy()
	if(recruiter)
		QDEL_NULL(recruiter)
	subject = null
	result = null
	return ..()

/datum/clock_ghost_poll/proc/recruiter_recruiting(var/mob/dead/observer/player, var/controls)
	to_chat(player, "<span class='recruit'>A servant of Ratvar is calling forth [display_name]. You have been added to the list of potential ghosts. ([controls])</span>")

/datum/clock_ghost_poll/proc/recruiter_not_recruiting(var/mob/dead/observer/player, var/controls)
	to_chat(player, "<span class='recruit'>A servant of Ratvar is calling forth [display_name]. ([controls])</span>")

/datum/clock_ghost_poll/proc/recruiter_recruited(var/mob/dead/observer/player)
	result = player
	finished = TRUE

/proc/clock_poll_ghost(var/atom/subject, var/display_name, var/timeout = 150)
	var/datum/clock_ghost_poll/poll = new(subject, display_name, timeout)
	poll.recruiter.request_player()
	var/give_up = world.time + timeout + 50
	while(!poll.finished && world.time < give_up)
		sleep(5)
	. = poll.result
	qdel(poll)

//the emergency shuttle is at the station or has already left
/proc/clock_shuttle_arrived()
	if(!emergency_shuttle)
		return FALSE
	return emergency_shuttle.location != 0 || emergency_shuttle.departed || emergency_shuttle.direction == 2

//the emergency shuttle has been called and is on its way to the station
/proc/clock_shuttle_incoming()
	if(!emergency_shuttle)
		return FALSE
	return emergency_shuttle.online && emergency_shuttle.location == 0 && emergency_shuttle.direction == 1
