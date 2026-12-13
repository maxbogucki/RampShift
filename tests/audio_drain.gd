extends RefCounted
# WAV playback runs on the mixer's wall clock, even in a fixed-FPS test.
# Leave the main loop pumping while stopped voices are retired.
static func retire(tree):
	var until_ms=Time.get_ticks_msec()+350
	while Time.get_ticks_msec()<until_ms:
		OS.delay_msec(8)
		await tree.process_frame
