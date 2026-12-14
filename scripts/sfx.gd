extends Node
## Sound effects: the cats' meows.
##
## Registered as the autoload "Sfx" (Project Settings > Globals), like
## Music, so a sound keeps playing when the screen changes underneath it.
## That matters here: picking the second cat of a pair opens the match
## check at once, and a sound player inside the studio would be removed
## with the studio and cut the meow off.
##
## Every cat has its own meow (Sfx.meow(cat)), played when it is picked for
## a date in the studio and every time it says a line on a date. The
## default meow (Sfx.default_meow()) plays when a couple is made, and
## stands in for any cat that has no meow of its own.
##
## The sound button on the title screen turns these off too: they only
## play while Music.enabled is true, so one setting covers all sound.

const DEFAULT_MEOW := "res://assets/audio/sound_effects/meow_default.ogg"

## Each cat's own meow, by cat id. Two cats share each file. A cat that is
## not listed here (or whose file is missing) gets the default meow.
const CAT_MEOWS := {
	&"pepper": "res://assets/audio/sound_effects/meow_pepper_and_mochi.mp3",
	&"mochi": "res://assets/audio/sound_effects/meow_pepper_and_mochi.mp3",
	&"luna": "res://assets/audio/sound_effects/meow_luna_and_miso.mp3",
	&"miso": "res://assets/audio/sound_effects/meow_luna_and_miso.mp3",
	&"cleo": "res://assets/audio/sound_effects/meow_cleo_and_pickles.mp3",
	&"pickles": "res://assets/audio/sound_effects/meow_cleo_and_pickles.mp3",
	&"tofu": "res://assets/audio/sound_effects/meow_tofu_and_biscuit.mp3",
	&"biscuit": "res://assets/audio/sound_effects/meow_tofu_and_biscuit.mp3",
}

## How loud the meows are, in decibels. 0 is the file's own volume; every
## -6 dB is about half as loud. They sit above the music (Music.VOLUME_DB).
const VOLUME_DB := -14.0


## Plays this cat's own meow.
func meow(cat: CatData) -> void:
	_play(CAT_MEOWS.get(cat.id, DEFAULT_MEOW))


## Plays the default meow (when a couple is made).
func default_meow() -> void:
	_play(DEFAULT_MEOW)


## Plays one sound file once. Each sound gets its own player, which removes
## itself when the sound is over, so two meows close together both play in
## full instead of the second one cutting off the first.
func _play(path: String) -> void:
	if not Music.enabled:
		return  # Sound is switched off on the title screen.
	var stream: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if stream == null and path != DEFAULT_MEOW:
		stream = load(DEFAULT_MEOW)  # A missing cat meow falls back.
	if stream == null:
		push_error("Sfx: could not load %s" % path)
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = VOLUME_DB
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
