class_name TitleScreen
extends Control
## The title screen: the first thing the player sees.
##
## A background picture, the Pawfect Match logo, a big Play button that
## opens the hub, and a sound button under it.
##
## The sound button only switches between "on" and "off" for now: the game
## has no sound yet. It remembers the choice in sound_on, so whoever adds
## sound later can read TitleScreen.sound_on (or move it to GameState).
##
## The treats counter (in main.tscn) is hidden while this screen is on
## show; main.gd does that.

const BACKGROUND_PATH := "res://assets/backgrounds/title.png"
const LOGO_PATH := "res://assets/ui/logo.png"
const SOUND_ON_PATH := "res://assets/ui/sound_on.png"
const SOUND_OFF_PATH := "res://assets/ui/sound_off.png"

## "static" means there is one value shared by every title screen, so the
## choice is kept when the player comes back to the title later.
static var sound_on: bool = true

@onready var _background: TextureRect = $Background
@onready var _logo: TextureRect = $Logo
@onready var _play: Button = $PlayButton
## A TextureButton: a button that is just a picture, filling its square.
@onready var _sound: TextureButton = $SoundButton


func _ready() -> void:
	# Pictures come through Art.tex(), which shows a magenta square if a
	# file is missing (the placeholders from #13 are in place for now).
	_background.texture = Art.tex(BACKGROUND_PATH, Vector2i(1920, 1080))
	_logo.texture = Art.tex(LOGO_PATH, Vector2i(900, 360))
	_play.pressed.connect(_on_play)
	_sound.pressed.connect(_on_sound)
	_show_sound()


func _on_play() -> void:
	Router.go_to("hub")


## Switches the sound setting and shows the matching icon.
func _on_sound() -> void:
	sound_on = not sound_on
	_show_sound()


func _show_sound() -> void:
	var path := SOUND_ON_PATH if sound_on else SOUND_OFF_PATH
	_sound.texture_normal = Art.tex(path, Vector2i(128, 128))
	_sound.tooltip_text = "Sound: on" if sound_on else "Sound: off"
