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

## No separate title picture was drawn, so a date background stands in
## behind the logo. Swap this for a title.png the day one arrives.
const BACKGROUND_PATH := "res://assets/backgrounds/park.png"
const LOGO_PATH := "res://assets/ui/logo.png"
const SOUND_ON_PATH := "res://assets/ui/sound_on.png"
const SOUND_OFF_PATH := "res://assets/ui/sound_off.png"

## "static" means there is one value shared by every title screen, so the
## choice is kept when the player comes back to the title later.
static var sound_on: bool = true

@onready var _background: TextureRect = $Background
@onready var _logo: TextureRect = $Logo
@onready var _play: Button = $PlayButton
@onready var _how_to: Button = $HowToButton
## A TextureButton: a button that is just a picture, filling its square.
@onready var _sound: TextureButton = $SoundButton
## The icon alone was too quiet to read as a control, so the state is
## written out under it as well.
@onready var _sound_label: Label = $SoundLabel


func _ready() -> void:
	# Pictures come through Art.tex(), which shows a magenta square if a
	# file is missing.
	_background.texture = Art.tex(BACKGROUND_PATH, Vector2i(1920, 1080))
	_logo.texture = Art.tex(LOGO_PATH, Vector2i(900, 360))
	_play.pressed.connect(_on_play)
	_how_to.pressed.connect(_on_how_to)
	_sound.pressed.connect(_on_sound)
	_show_sound()


## First time through, the How to play pages come first: a player who has
## never seen the game should not have to find the button themselves. After
## that Play goes straight to the studio.
func _on_play() -> void:
	Router.go_to("hub" if GameState.seen_how_to_play else "help")


func _on_how_to() -> void:
	Router.go_to("help")


## Switches the sound setting and shows the matching icon.
func _on_sound() -> void:
	sound_on = not sound_on
	_show_sound()


func _show_sound() -> void:
	var path := SOUND_ON_PATH if sound_on else SOUND_OFF_PATH
	_sound.texture_normal = Art.tex(path, Vector2i(128, 128))
	# Muted is drawn dimmer as well as with a different icon, so a glance
	# at the button is enough to tell which way it is set.
	_sound.modulate = Color(1, 1, 1) if sound_on else Color(1, 1, 1, 0.55)
	var text := "Sound: on" if sound_on else "Sound: off"
	_sound.tooltip_text = text
	_sound_label.text = text
