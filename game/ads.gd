extends RefCounted
## Rewarded ads for replays (docs/rules.md, sections 5 and 6). No ad network
## is built in yet: in a debug build the reward is granted at once, so replays
## can be played and tested; a release build has no ad to show. The replay
## code only asks whether the reward was confirmed, so a purchase that stands
## in for the ad can be added here later.


## Whether an ad can be shown now.
static func available() -> bool:
	return OS.is_debug_build()


## Shows a rewarded ad, then calls `done` with whether the reward was
## confirmed.
static func show_rewarded(done: Callable) -> void:
	done.call(available())
