// Candidate polling (SSpolling), ported from /tg/station.

///The message sent when you sign up to a poll.
#define POLL_RESPONSE_SIGNUP "signup"
///The message sent when you've already signed up for a poll and are trying to sign up again.
#define POLL_RESPONSE_ALREADY_SIGNED "already_signed"
///The message sent when you are not signed up for a poll.
#define POLL_RESPONSE_NOT_SIGNED "not_signed"
///The message sent when you are too late to unregister from a poll.
#define POLL_RESPONSE_TOO_LATE_TO_UNREGISTER "failed_unregister"
///The message sent when you successfully unregister from a poll.
#define POLL_RESPONSE_UNREGISTERED "unregistered"

// "Never for this round" categories. Each one is a key of the global poll_ignore list, which stores ckeys.
// Add new ones here and give them a description in poll_ignore_desc (code/controllers/subsystem/polling.dm).
#define POLL_IGNORE_BLOB "blob"
#define POLL_IGNORE_BORER "borer"
#define POLL_IGNORE_CONSTRUCT "construct"
#define POLL_IGNORE_GOLEM "golem"
#define POLL_IGNORE_GRUE "grue"
#define POLL_IGNORE_PAI "pai"
#define POLL_IGNORE_POSIBRAIN "posibrain"
#define POLL_IGNORE_SENTIENCE_POTION "sentience_potion"
#define POLL_IGNORE_SHADE "shade"
#define POLL_IGNORE_SYNDICATE "syndicate"

/// Prepares text to be used as maptext, using the .maptext style from interface/skin.dmf.
#define MAPTEXT(text) {"<span class='maptext'>[##text]</span>"}
