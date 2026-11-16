//component id defines
#define BELLIGERENT_EYE "belligerent_eye"
#define VANGUARD_COGWHEEL "vanguard_cogwheel"
#define GEIS_CAPACITOR "geis_capacitor"
#define REPLICANT_ALLOY "replicant_alloy"
#define HIEROPHANT_ANSIBLE "hierophant_ansible"


//Scripture tiers and requirements; peripherals should never be used
#define SCRIPTURE_PERIPHERAL "Peripheral"
#define SCRIPTURE_DRIVER "Driver"
#define SCRIPTURE_SCRIPT "Script"
#define SCRIPT_SERVANT_REQ 6
#define SCRIPT_CACHE_REQ 1
#define SCRIPTURE_APPLICATION "Application"
#define APPLICATION_SERVANT_REQ 9
#define APPLICATION_CACHE_REQ 3
#define APPLICATION_CV_REQ 100
#define SCRIPTURE_JUDGEMENT "Judgement"
#define JUDGEMENT_SERVANT_REQ 12
#define JUDGEMENT_CACHE_REQ 5
#define JUDGEMENT_CV_REQ 300

//general component/cooldown things
#define SLAB_PRODUCTION_TIME 450 //how long(deciseconds) slabs require to produce a single component; defaults to 45 seconds

#define SLAB_SERVANT_SLOWDOWN 150 //how much each servant above 5 slows down slab-based generation; defaults to 15 seconds per sevant

#define SLAB_SLOWDOWN_MAXIMUM 1350 //maximum slowdown from additional servants; defaults to 2 minutes 15 seconds

#define CACHE_PRODUCTION_TIME 300 //how long(deciseconds) caches require to produce a component; defaults to 30 seconds

#define ACTIVE_CACHE_SLOWDOWN 50 //how many additional deciseconds caches take to produce a component for each linked cache; defaults to 5 seconds

#define LOWER_PROB_PER_COMPONENT 10 //how much each component in the cache reduces the weight of getting another of that component type

#define MAX_COMPONENTS_BEFORE_RAND (10*LOWER_PROB_PER_COMPONENT) //the number of each component, times LOWER_PROB_PER_COMPONENT, you need to have before component generation will become random

//clockcult power defines
#define MIN_CLOCKCULT_POWER 25 //the minimum amount of power clockcult machines will handle gracefully

#define CLOCKCULT_POWER_UNIT (MIN_CLOCKCULT_POWER*100) //standard power amount for replica fabricator costs

#define POWER_STANDARD (CLOCKCULT_POWER_UNIT*0.2) //how much power is in anything else; doesn't matter as much as the following

#define POWER_FLOOR (CLOCKCULT_POWER_UNIT*0.1) //how much power is in a clockwork floor, determines the cost of clockwork floor production

#define POWER_WALL_MINUS_FLOOR (CLOCKCULT_POWER_UNIT*0.4) //how much power is in a clockwork wall, determines the cost of clockwork wall production

#define POWER_GEAR (CLOCKCULT_POWER_UNIT*0.3) //how much power is in a wall gear, minus the brass from the wall

#define POWER_WALL_TOTAL (POWER_WALL_MINUS_FLOOR+POWER_FLOOR) //how much power is in a clockwork wall and the floor under it

#define POWER_ROD (CLOCKCULT_POWER_UNIT*0.01) //how much power is in one rod

#define POWER_METAL (CLOCKCULT_POWER_UNIT*0.02) //how much power is in one sheet of metal

#define POWER_PLASTEEL (CLOCKCULT_POWER_UNIT*0.05) //how much power is in one sheet of plasteel

#define RATVAR_POWER_CHECK "ratvar?" //when passed into can_use_power(), converts it into a check for if ratvar has woken/the fabricator is debug

//Ark defines
#define GATEWAY_SUMMON_RATE 1 //the time amount the Gateway to the Celestial Derelict gets each process tick; defaults to 1 per tick

#define GATEWAY_REEBE_FOUND 119 //when progress is at or above this, the gateway finds reebe and begins drawing power

#define GATEWAY_RATVAR_COMING 239 //when progress is at or above this, ratvar has entered and is coming through the gateway

#define GATEWAY_RATVAR_ARRIVAL 300 //when progress is at or above this, game over ratvar's here everybody go home

#define ARK_SUMMON_COST 5 //how many of each component an Ark costs to summon

#define ARK_CONSUME_COST 15 //how many of each component an Ark needs to consume to activate

//Objective text define
#define CLOCKCULT_OBJECTIVE "Construct the Ark of the Clockwork Justicar and free Ratvar."

//misc clockcult stuff
#define MARAUDER_EMERGE_THRESHOLD 65 //marauders cannot emerge unless host is at this% or less health

#define SIGIL_ACCESS_RANGE 2 //range at which transmission sigils can access power

#define FABRICATOR_REPAIR_PER_TICK 4 //how much a fabricator repairs each tick, and also how many deciseconds each tick is

#define OCULAR_WARDEN_EXCLUSION_RANGE 3 //the range at which ocular wardens cannot be placed near other ocular wardens

#define RATVARIAN_SPEAR_DURATION 1800 //how long ratvarian spears last; defaults to 3 minutes

#define PRISM_DELAY_DURATION 1200 //how long prolonging prisms delay the shuttle for; defaults to 2 minutes

//mania motor
#define MAX_MANIA_SEVERITY 100
#define MANIA_DAMAGE_TO_CONVERT 90

//role/faction ids
#define CLOCKWORK_SERVANT "servant of Ratvar"

//status effects (see clockcult_compat.dm)
#define STATUS_EFFECT_VANGUARD /datum/clock_status/vanguard
#define STATUS_EFFECT_BELLIGERENT /datum/clock_status/belligerent
#define STATUS_EFFECT_GEISTRACKER /datum/clock_status/geis_tracker
#define STATUS_EFFECT_MANIAMOTOR /datum/clock_status/maniamotor
#define STATUS_EFFECT_POWERREGEN /datum/clock_status/power_regen
#define STATUS_EFFECT_SIGILMARK /datum/clock_status/sigil_mark
#define STATUS_EFFECT_WRAITHSPECS /datum/clock_status/wraith_spectacles

//tg resistance flags, only INDESTRUCTIBLE is honoured by clockwork structures
#define CLOCK_INDESTRUCTIBLE 1

#define isclockmob(A) istype(A, /mob/living/simple_animal/hostile/clockwork)
#define is_servant_of_ratvar(A) clock_is_servant(A)

#define CANT_UNFASTEN 0
#define FAILED_UNFASTEN 1
#define SUCCESSFUL_UNFASTEN 2

//layers used by clockwork objects
#define LOW_OBJ_LAYER 2.5
#define HIGH_OBJ_LAYER 3.5
#define LOW_SIGIL_LAYER 2.52
#define SIGIL_LAYER 2.54
#define HIGH_SIGIL_LAYER 2.56
#define BELOW_MOB_LAYER 3.7
#define ABOVE_MOB_LAYER 4.1
#define ABOVE_ALL_MOB_LAYER 4.5
#define WALL_OBJ_LAYER 4.25
#define ABOVE_NORMAL_TURF_LAYER 2.08
#define CLOSED_TURF_LAYER 2.05
#define BELOW_OPEN_DOOR_LAYER 2.6
#define MASSIVE_OBJ_LAYER 11
#define RIPPLE_LAYER 5

#define CHANNEL_JUSTICAR_ARK 1016

#define LAZYLEN(L) length(L)
#define isdrone(A) (FALSE)
#define ismegafauna(A) (FALSE)
#define isrevenant(A) (FALSE)
#define iswallturf(A) istype(A, /turf/simulated/wall)
#define isfloorturf(A) istype(A, /turf/simulated/floor)
#define isspaceturf(A) istype(A, /turf/space)
#define isclosedturf(A) (A.density)
#define isscrewdriver(A) istype(A, /obj/item/tool/screwdriver)
