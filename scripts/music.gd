extends Node
## Background music for the whole game.
##
## Registered as the autoload "Music" (Project Settings > Globals), so one
## copy lives from start to finish and the music keeps playing while the
## screens change underneath it.
##
## There are two tracks:
##   - "menu": the title, How to play, the couple page and the ending.
##   - "game": the studio, the match check, the dates and the results.
## Every time the Router shows a new screen, the track for that screen is
## chosen. If it is the same track, nothing happens, so the music does not
## restart. If it is the other track, the two fade over into each other.
##
## Both tracks are CC BY 4.0, so they are credited on the title screen and
## in CREDITS.md:
##   "cherry blossom" by snoozy beats (menu)
##   "Glowing Tides" by Purrple Cat (game)
##
## In a web browser no sound may play before the player has clicked
## something, so in the web version the music starts on the first click.

const TRACKS := {
	&"menu": "res://assets/audio/music/menu_theme.ogg",
	&"game": "res://assets/audio/music/game_theme.ogg",
}

## Which track each screen (a key of Router.SCREENS) plays. A screen that
## is not listed keeps whatever is playing.
const SCREEN_TRACKS := {
	"title": &"menu",
	"help": &"menu",
	"couple": &"menu",
	"ending": &"menu",
	"hub": &"game",
	"match": &"game",
	"date": &"game",
	"result": &"game",
}

## How loud the music is, in decibels. 0 is full volume; every -6 dB is
## about half as loud. Background music should sit well under everything.
const VOLUME_DB := -32.0
## Quiet enough to count as silent, where a fade starts or ends.
const SILENT_DB := -60.0
## How long the fade from one track to the other takes, in seconds.
const FADE_SECONDS := 1.0

## Whether music plays at all. The sound button on the title screen
## switches it with set_enabled().
var enabled: bool = true

## Two players, so one track can fade out while the other fades in.
var _players: Array[AudioStreamPlayer] = []
## Which of the two players is playing the current track: 0 or 1.
var _active: int = 0
## The track that is playing now (a key of TRACKS), or empty for none.
var _current: StringName = &""
var _fade: Tween = null


func _ready() -> void:
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.volume_db = SILENT_DB
		add_child(player)
		_players.append(player)
	Router.screen_changed.connect(_on_screen_changed)


func _on_screen_changed(screen: String) -> void:
	if SCREEN_TRACKS.has(screen):
		play(SCREEN_TRACKS[screen])


## Plays a track (a key of TRACKS), fading over from the one before.
## Asking for the track that is already playing does nothing.
func play(track: StringName) -> void:
	if track == _current:
		return
	var stream: AudioStream = load(TRACKS[track])
	if stream == null:
		push_error("Music: could not load %s" % TRACKS[track])
		return
	# Play it again from the start when it ends, forever.
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	_current = track

	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stream = stream
	new.volume_db = SILENT_DB
	new.play()
	new.stream_paused = not enabled

	# Fade the new track in and the old one out at the same time; when the
	# fade is over, the old one stops.
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(new, "volume_db", VOLUME_DB, FADE_SECONDS)
	if old.playing:
		_fade.tween_property(old, "volume_db", SILENT_DB, FADE_SECONDS)
		_fade.chain().tween_callback(old.stop)


## Turns the music on or off. Off pauses it, so turning it back on carries
## on where it was instead of starting the song again.
func set_enabled(on: bool) -> void:
	enabled = on
	for player in _players:
		player.stream_paused = not on
