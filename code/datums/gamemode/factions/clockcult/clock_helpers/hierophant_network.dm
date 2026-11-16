//Sends a string to all servants and optionally ghosts, who will get a follow link to whatever is provided as the target.
/proc/hierophant_message(message, servantsonly, atom/target)
	if(!message)
		return FALSE
	for(var/M in mob_list)
		if(!servantsonly && isobserver(M))
			if(target)
				var/link = clock_follow_link(M, target)
				to_chat(M, "[link] [message]")
			else
				to_chat(M, message)
		else if(is_servant_of_ratvar(M))
			to_chat(M, message)
	return TRUE

//Sends a titled message from a mob to all servants of ratvar and ghosts.
/proc/titled_hierophant_message(mob/user, message, name_span = "heavy_brass", message_span = "brass", user_title = "Servant")
	if(!user || !message)
		return FALSE
	var/parsed_message = "<span class='[name_span]'>[user_title ? "[user_title] ":""][findtextEx(user.name, user.real_name) ? user.name : "[user.real_name] (as [user.name])"]: \
	</span><span class='[message_span]'>\"[message]\"</span>"
	hierophant_message(parsed_message, FALSE, user)
	return TRUE

//Hierophant Network action, allows a servant with it to communicate to other servants.
/datum/action/clock_hierophant
	name = "Hierophant Network"
	desc = "Allows you to communicate with other Servants."
	icon_icon = 'icons/clockcult/actions_clockcult.dmi'
	button_icon_state = "hierophant"
	check_flags = AB_CHECK_CONSCIOUS
	var/title = "Servant"
	var/span_for_name = "heavy_brass"
	var/span_for_message = "brass"

/datum/action/clock_hierophant/IsAvailable()
	if(!is_servant_of_ratvar(owner))
		return FALSE
	return ..()

/datum/action/clock_hierophant/Trigger()
	if(!..())
		return FALSE
	var/mob/living/user = owner
	var/input = stripped_input(user, "Please enter a message to send to other servants.", "Hierophant Network", "")
	if(!input || !owner || owner != user || !IsAvailable())
		return FALSE
	log_say("CLOCK: [key_name(user)] : [input]")
	titled_hierophant_message(user, input, span_for_name, span_for_message, title)
	return TRUE