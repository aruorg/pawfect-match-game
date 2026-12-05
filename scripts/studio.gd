extends Control
## The hub: the player's cats, one at a time, where pairs are picked and
## where new cats and perks are bought.
##
## Left: one scrollable list of all cats (cat_row.tscn): the player's own
##       first, then the ones for sale, which have a padlock by their name.
## Middle: the cat on show, big, standing on the bottom of its area. A cat
##         for sale is shown greyed out, with a big padlock on it.
## Right: that cat's profile panel (cat_card.tscn). Its button picks the cat
##        for a pair, or buys it if it is for sale.
## Top right: the "Perk shop" button. It opens an overlay with the four perks
##         in a 2 x 2 grid, each with its icon, what it does and a Buy button.
##
## Picking a pair: show a cat, press Select, show another cat, press Select
## again, and the match check opens. Pressing Select on the picked cat
## un-picks it. A cat on cooldown is greyed out and can not be picked.
##
## All buying goes through GameState.buy_cat() and GameState.buy_perk(),
## which check the treats and the 6-cat limit. This screen only shows the
## buttons, and greys out a Buy button the player can not afford.

const CAT_ROW := preload("res://scenes/cat_row.tscn")

const HINT_START := "Pick two cats to send on a date"
const HINT_PICKED := "%s is picked. Now choose a partner."

## How often the countdowns and buttons are updated, in seconds.
const REFRESH_SECONDS := 1.0

## The perks in the shop, in the order of the buttons. GameState only knows
## the ids and prices; the names and what they do are for the player.
## Each perk's icon is at res://assets/ui/perk_<id>.png (a magenta square
## until the art arrives).
const PERKS := [
	{"id": &"gentle_hint", "name": "Gentle hint", "info": "Cafe: removes one wrong answer."},
	{"id": &"dizzy_mouse", "name": "Dizzy mouse", "info": "Park: the mouse runs slow for one try."},
	{"id": &"second_glance", "name": "Second glance", "info": "Restaurant: shows the orders again for 3 seconds."},
	{"id": &"sweet_talk", "name": "Sweet talk", "info": "Turns a Failed second date into Great. Once per pair."},
]
const PERK_ICON_PATH := "res://assets/ui/perk_%s.png"
const PERK_ICON_SIZE := Vector2i(96, 96)

## Greys out the big picture of a cat that is still for sale. A shader is a
## tiny program the graphics card runs for every pixel: this one turns each
## pixel grey and lightens it, and leaves see-through pixels see-through,
## so only the cat itself turns grey (not a box around it).
const LOCKED_SHADER := """
shader_type canvas_item;
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float grey = dot(pixel.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(grey), vec3(0.85), 0.35), pixel.a);
}
"""

@onready var _hint: Label = $Hint
## The rows sit in an Inset with space at the top and bottom, so a pink row
## never pokes out over the panel's rounded corners.
@onready var _rows: VBoxContainer = $CatList/Inset/Scroll/Rows
@onready var _stage: Control = $Stage
@onready var _body: TextureRect = $Stage/Body
@onready var _big_lock: Control = $Stage/BigLock
@onready var _card: PanelContainer = $Profile
@onready var _perk_shop_button: Button = $PerkShopButton
@onready var _perk_shop: Control = $PerkShop
@onready var _perk_grid: GridContainer = $PerkShop/Window/Margin/Rows/Grid
@onready var _refresh_timer: Timer = $RefreshTimer

## The cat on show in the middle and in the profile panel.
var _shown: CatData = null
## The first cat of the pair, once it has been picked. null = none yet.
var _picked: CatData = null
## The parts of each perk card that change, one entry per perk:
## {"owned": Label, "buy": Button}. Filled by _make_perk_cards().
var _perk_cards: Array[Dictionary] = []
## The grey look for locked cats, made once from LOCKED_SHADER.
var _locked_material := ShaderMaterial.new()


func _ready() -> void:
	var shader := Shader.new()
	shader.code = LOCKED_SHADER
	_locked_material.shader = shader

	_card.show_portrait(false)
	_card.select_pressed.connect(_on_card_button_pressed)
	_stage.resized.connect(_place_body)
	_refresh_timer.wait_time = REFRESH_SECONDS
	_refresh_timer.timeout.connect(_refresh)
	_refresh_timer.start()

	# The perk shop overlay: opened by its button, closed by Close or by
	# clicking the dimmed area around the window.
	_make_perk_cards()
	_perk_shop_button.pressed.connect(_open_perk_shop)
	$PerkShop/Window/Margin/Rows/Header/Close.pressed.connect(_close_perk_shop)
	$PerkShop/Dim.gui_input.connect(_on_dim_input)

	build_rows()
	# Start by showing the first cat that is ready, or else just the first.
	var first: CatData = null
	for cat in GameState.owned:
		if GameState.is_available(cat):
			first = cat
			break
	if first == null and not GameState.owned.is_empty():
		first = GameState.owned[0]
	if first != null:
		_show(first)


## Fills the list: one row per cat, the player's own first, then the ones
## for sale. Called again after buying a cat, so it moves up with the others.
func build_rows() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()

	var cats: Array[CatData] = []
	cats.append_array(GameState.owned)
	cats.append_array(GameState.for_sale)
	for cat in cats:
		var row := CAT_ROW.instantiate()
		_rows.add_child(row)
		row.setup(cat)
		row.set_locked(cat in GameState.for_sale)
		row.row_pressed.connect(_show)
		# A pink line under every row except the last one.
		row.show_line(cat != cats.back())
	_refresh()


## Puts a cat on show: big in the middle, its profile on the right. A cat
## that is still for sale is greyed out and gets a big padlock.
func _show(cat: CatData) -> void:
	_shown = cat
	_body.texture = cat.get_body()
	var locked := cat in GameState.for_sale
	_body.material = _locked_material if locked else null
	_big_lock.visible = locked
	_card.setup(cat)
	_place_body()
	_refresh()


## The profile panel's button: buys the cat if it is for sale, otherwise
## picks it for a pair.
func _on_card_button_pressed(cat: CatData) -> void:
	if cat in GameState.for_sale:
		if GameState.buy_cat(cat):
			build_rows()       # The cat moves up to "Your cats".
			_show(cat)
		return
	_pick(cat)


func _pick(cat: CatData) -> void:
	if not GameState.is_available(cat):
		return  # Resting cats can not be picked (the button is off anyway).

	if _picked == null:
		_picked = cat                    # First cat of the pair.
	elif _picked == cat:
		_picked = null                   # Pressed again: un-pick it.
	else:
		# Second cat: the pair is complete, on to the match check.
		GameState.start_pair(_picked, cat)
		Router.go_to("match")
		return
	_refresh()


## Brings every text and button up to date: row statuses, countdowns, the
## profile button, the perk buttons and the hint at the top. Runs every
## second, and after every change.
func _refresh() -> void:
	for row in _rows.get_children():
		var cat: CatData = row.cat
		if cat in GameState.for_sale:
			row.set_status("%d treats" % GameState.CAT_PRICE, cat == _shown, false, false)
			continue
		var left := GameState.cooldown_left(cat)
		var text := "Ready"
		if left > 0.0:
			text = "Resting %s" % GameState.format_time(left)
		elif cat == _picked:
			text = "Picked"
		row.set_status(text, cat == _shown, left > 0.0, cat == _picked)

	if _shown != null:
		_refresh_card_button()
	_refresh_perk_cards()

	if _picked != null:
		_hint.text = HINT_PICKED % _picked.display_name
	else:
		_hint.text = HINT_START


## The profile button: Buy for a cat for sale (or why not), and Select /
## Un-pick / Pair with for an owned cat.
func _refresh_card_button() -> void:
	if _shown in GameState.for_sale:
		if GameState.owned.size() >= GameState.MAX_CATS:
			_card.set_select_button("Studio full (%d cats)" % GameState.MAX_CATS, false)
		else:
			# Greyed out (disabled) while the player can not afford it.
			_card.set_select_button("Buy for %d treats" % GameState.CAT_PRICE,
					GameState.treats >= GameState.CAT_PRICE)
		return

	var left := GameState.cooldown_left(_shown)
	if left > 0.0:
		_card.set_select_button("Resting %s" % GameState.format_time(left), false)
	elif _shown == _picked:
		_card.set_select_button("Un-pick", true)
	elif _picked != null:
		_card.set_select_button("Pair with %s" % _picked.display_name, true)
	else:
		_card.set_select_button("Select", true)


## Builds one card per perk in the shop's 2 x 2 grid:
##   [icon]  Name
##           You have 2
##           What it does
##           [ Buy for 5 treats ]
func _make_perk_cards() -> void:
	for perk in PERKS:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(360, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_perk_grid.add_child(card)

		var margin := MarginContainer.new()
		for side in ["left", "top", "right", "bottom"]:
			margin.add_theme_constant_override("margin_" + side, 16)
		card.add_child(margin)

		var columns := HBoxContainer.new()
		columns.add_theme_constant_override("separation", 14)
		margin.add_child(columns)

		var icon := TextureRect.new()
		icon.texture = Art.tex(PERK_ICON_PATH % perk["id"], PERK_ICON_SIZE)
		icon.custom_minimum_size = Vector2(PERK_ICON_SIZE)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		columns.add_child(icon)

		var texts := VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(texts)

		var name_label := Label.new()
		name_label.text = perk["name"]
		name_label.add_theme_font_size_override("font_size", 22)
		texts.add_child(name_label)

		var owned_label := Label.new()
		owned_label.add_theme_font_size_override("font_size", 16)
		texts.add_child(owned_label)

		var info := Label.new()
		info.text = perk["info"]
		info.add_theme_font_size_override("font_size", 16)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size_flags_vertical = Control.SIZE_EXPAND_FILL
		texts.add_child(info)

		var buy := Button.new()
		buy.text = "Buy for %d treats" % GameState.PERK_PRICES[perk["id"]]
		buy.add_theme_font_size_override("font_size", 18)
		buy.pressed.connect(_buy_perk.bind(perk["id"]))
		texts.add_child(buy)

		_perk_cards.append({"owned": owned_label, "buy": buy})


## Updates how many of each perk the player has, and greys out the Buy
## buttons the player can not afford.
func _refresh_perk_cards() -> void:
	for i in PERKS.size():
		var id: StringName = PERKS[i]["id"]
		_perk_cards[i]["owned"].text = "You have %d" % GameState.perk_count(id)
		_perk_cards[i]["buy"].disabled = GameState.treats < GameState.PERK_PRICES[id]


func _open_perk_shop() -> void:
	_refresh_perk_cards()
	_perk_shop.visible = true


func _close_perk_shop() -> void:
	_perk_shop.visible = false


## A click on the dimmed area outside the window closes the shop.
func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_close_perk_shop()


func _buy_perk(id: StringName) -> void:
	GameState.buy_perk(id)
	_refresh()


## Sizes the big cat picture to fit its area and stands it on the bottom.
## TextureRect can only centre a picture, and the cat pictures have
## different amounts of empty space above them (lying cats have more), so a
## centred lying cat would float in the air. Standing on the bottom fixes it.
func _place_body() -> void:
	if _body.texture == null:
		return
	var picture := _body.texture.get_size()
	var area := _stage.size
	# The biggest size that still fits: the smaller of the two scales.
	var scale_to_fit := minf(area.x / picture.x, area.y / picture.y)
	_body.size = picture * scale_to_fit
	_body.position = Vector2((area.x - _body.size.x) / 2.0, area.y - _body.size.y)
	# The big padlock sits in the middle of the cat.
	_big_lock.position = _body.position + (_body.size - _big_lock.size) / 2.0
