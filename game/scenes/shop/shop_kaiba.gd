extends Node2D
## Tienda de cartas de Kaiba (no existe en el original). Se abre desde el menu principal, la construccion de mazo y
## el final del duelo; con «Tienda de cartas» en No no aparece por ninguna parte.
##   shop_store.gd        datos: creditos, precios, deseadas, ventas y mazos
##   shop_list_page.gd    la lista con su pedestal        shop_deck_page.gd   completar un mazo
##   shop_dialog.gd       ventanas                        shop_fx_*.gd        animaciones de compra
##   shop_reward.gd       panel del final del duelo       shop_ink.gd, shop_brush.gd, shop_card.gd   dibujo
## Comprar, vender y marcar se guardan al momento; las animaciones solo lo enseñan.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Brush := preload("res://scenes/shop/shop_brush.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const Texts := preload("res://scenes/shop/shop_texts.gd")
const Reel := preload("res://scenes/shop/shop_reel.gd")
const Fx := preload("res://scenes/shop/shop_fx.gd")
const Dialog := preload("res://scenes/shop/shop_dialog.gd")
const VEIL := preload("res://scenes/shop/shop_veil.gdshader")
const PICK := preload("res://scenes/shop/shop_fx_pick.gd")
const PRINT := preload("res://scenes/shop/shop_fx_print.gd")
const VAULT := preload("res://scenes/shop/shop_fx_vault.gd")
const CASE := preload("res://scenes/shop/shop_fx_case.gd")
const REFUSE := preload("res://scenes/shop/shop_fx_refuse.gd")
const PRESS_SECONDS := 0.24

var origin := "title"                    # de donde se viene: "title", "deck" o "duel"
var shown_credits := 0.0                 # el saldo que se lee, que va por detras del de verdad
var stand_look := {}                     # lo que el aviso de «no alcanza» le hace al holograma
var _list: Node2D
var _deck: Node2D
var _page: Node2D
var _veil := ColorRect.new()
var _purse := Node2D.new()
var _purse_bump := 0.0
var _purse_red := 0.0
var _purse_goal := -1.0                  # venta: el saldo sube solo hasta aqui
var _press := Node2D.new()
var _pressed := Rect2()
var _press_age := 1.0
var _fx: Fx
var _hidden := {}                        # id -> copias compradas que aun no se han enseñado
var _dialog: Dialog
var _dialog_for := ""
var _reels := {}
var _stills := {}
var _mouse := Vector2(-1, -1)
var _cursor = preload("res://scenes/duel/duel_cursor_visual.gd").new()
var _save_warning: PocDialog
var _leaving := false


func _init(from := "title") -> void:
	origin = from


func _ready() -> void:
	Audio.play_music("kaiba/voice/stream/m_title.wav")
	shown_credits = Store.credits()
	_list = preload("res://scenes/shop/shop_list_page.gd").new()
	_deck = preload("res://scenes/shop/shop_deck_page.gd").new()
	for page: Node2D in [_list, _deck]:
		page.visible = false
		page.process_mode = Node.PROCESS_MODE_DISABLED
		page.setup(self)
		add_child(page)
	_press.draw.connect(_draw_press)
	add_child(_press)
	_veil.size = Vector2(800, 600)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = ShaderMaterial.new()
	_veil.material.shader = VEIL
	_veil.visible = false
	add_child(_veil)
	_purse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_purse.draw.connect(_draw_purse)
	add_child(_purse)
	add_child(_cursor)
	_show(_list)
	# La camara y el maletin tardan un poco en leerse: se van preparando con la tienda ya abierta.
	still.call_deferred("vault", 0)


func _exit_tree() -> void:
	for name: String in _reels: _reels[name].close()
	Assets.cool()
	Ink.release()
	Brush.release()


func _show(page: Node2D) -> void:
	_page = page
	for other: Node2D in [_list, _deck]:
		other.visible = other == page
		other.process_mode = Node.PROCESS_MODE_INHERIT if other == page else Node.PROCESS_MODE_DISABLED
	page.refresh()
	page.hover(_mouse)


# --- lo que piden las paginas y las animaciones ------------------------------------------------------

## Copias que se enseñan: las compradas aparecen cuando la animacion las entrega.
func owned(id: int) -> int:
	return Store.owned(id) - int(_hidden.get(id, 0))


func card_art(id: int) -> Texture2D:
	return CardDB.card_texture(id)


func cell_of(id: int) -> Rect2:
	return _list.cell_of(id) if _page == _list else Rect2()


func deck_cells() -> Array:
	return _deck.cells()


func deck_missing() -> Dictionary:
	return _deck.missing()


func deck_name() -> String:
	return _deck.title_of_deck()


func hold_stand(held: bool) -> void:
	_list.hold(held)


func refuse_button(red: float, slide: float) -> void:
	_page.refuse(red, slide)


func reel(name: String) -> Reel:
	if not _reels.has(name): _reels[name] = Reel.new(name)
	return _reels[name]


func still(name: String, frame: int) -> Texture2D:
	var key := "%s_%d" % [name, frame]
	if not _stills.has(key): _stills[key] = reel(name).still(frame)
	return _stills[key]


func show_credits(value: float, bump := 0.0, red := 0.0) -> void:
	shown_credits = value
	_purse_goal = -1.0
	_purse_bump = bump
	_purse_red = red
	_purse.queue_redraw()


func show_veil(amount: float, tone := Color.WHITE, spread := 0.0) -> void:
	_veil.visible = amount > 0.0
	_veil.material.set_shader_parameter("amount", amount)
	_veil.material.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))
	_veil.material.set_shader_parameter("spread", spread / Fx.U * 1.6)


## La pagina pasa a contar estas copias.
func reveal(order: Dictionary) -> void:
	for id: int in order:
		_hidden[id] = int(_hidden.get(id, 0)) - int(order[id])
		if _hidden[id] <= 0: _hidden.erase(id)
	_page.refresh()


# --- comprar, vender, mazos --------------------------------------------------------------------------

func buy_card(id: int, copies: int) -> void:
	var order := {id: copies}
	if Store.price(CardDB.by_id(id)) == Store.TOP_PRICE: _pay(order, VAULT, "shop_vault")
	else: _pay(order, PRINT, "shop_print")


func buy_deck(order: Dictionary) -> void:
	_pay(order, CASE, "shop_case")


func _pay(order: Dictionary, script: GDScript, setting: String) -> void:
	_end_fx()
	var before := Store.credits()
	var flights: Array = _deck.flights(order) if script == CASE else []
	if not Store.buy(order):
		var refusal: Fx = REFUSE.new()
		refusal.still = LauncherSettings.shop_refuse == "off"
		refusal.with_stand = _page == _list
		_start(refusal, {}, before, LauncherSettings.shop_refuse, LauncherSettings.shop_refuse_speed)
		return
	_hidden = order.duplicate()
	save()
	Audio.play_sfx("kaiba/voice/internal/decide.wav")
	if LauncherSettings.get(setting) == "off":
		reveal(order)
		show_credits(Store.credits())
		return
	var fx: Fx = script.new()
	if script == CASE:
		fx.cells = flights
		fx.total = _deck.size_of_deck()
	_start(fx, order, before, LauncherSettings.get(setting), LauncherSettings.get(setting + "_speed"))


func play_pick(id: int, old: Texture2D, cell: Rect2) -> void:
	_end_fx()
	if LauncherSettings.shop_print == "off" or cell.size.x <= 0.0: return
	var fx: Fx = PICK.new()
	fx._old = old
	fx.from = cell
	fx.solid = _list.room() == 0
	hold_stand(true)
	_start(fx, {id: 1}, Store.credits(), LauncherSettings.shop_print, LauncherSettings.shop_print_speed)


func _start(fx: Fx, order: Dictionary, before: int, motion: String, pace: String) -> void:
	_fx = fx
	add_child(fx)
	move_child(_cursor, -1)
	fx.begin(self, order, before, motion, pace)
	fx.ended.connect(func() -> void:
		if _fx == fx: _fx = null
		fx.queue_free(), CONNECT_ONE_SHOT)


func _end_fx() -> void:
	if _fx != null: _fx.finish()


func ask_sell() -> void:
	_end_fx()
	var spare := Store.extras()
	_open_dialog("sell")
	if spare.is_empty(): _dialog.ask(Texts.text("sell_title"), Texts.text("sell_none"), "", Texts.text("ok"))
	else: _dialog.ask(Texts.text("sell_title"), str(Texts.text("sell_ask")) % Store.count(spare), str(Texts.text("sell_yes")) % Ink.number(Store.resale(spare)), Texts.text("cancel"))


func open_decks() -> void:
	Audio.play_sfx("kaiba/voice/internal/decide.wav")
	_end_fx()
	if _deck.size_of_deck() > 0:
		_deck.refresh()
		_show(_deck)
	else: choose_deck("rival" if not Store.beaten_decks().is_empty() or Store.own_decks().is_empty() else "own")


func choose_deck(kind: String) -> void:
	_end_fx()
	var rows: Array[Dictionary] = []
	for name: String in (Store.beaten_decks() if kind == "rival" else Array(Store.own_decks())):
		var cards := Store.rival_deck(name) if kind == "rival" else Store.own_deck(name)
		if cards.is_empty(): continue
		var need := Store.missing(cards)
		rows.append({"key": name, "name": Texts.deck(name) if kind == "rival" else name, "have": cards.size() - Store.count(need), "all": cards.size(), "cost": Store.cost(need)})
	_open_dialog(kind)
	_dialog.list(str(Texts.text("rival_decks" if kind == "rival" else "my_decks")).to_upper(), rows, Texts.text("no_rival" if kind == "rival" else "no_own"))


## «Elegir de una en una»: la lista, solo con estas cartas.
func show_cards(ids: Array) -> void:
	Audio.play_sfx("kaiba/voice/internal/decide.wav")
	var wanted: Array[int] = []
	wanted.assign(ids)
	_show(_list)
	_list.show_only(wanted)


func _open_dialog(what: String) -> void:
	_dialog_for = what
	_dialog = Dialog.new()
	_dialog.answered.connect(_answered, CONNECT_ONE_SHOT)
	add_child(_dialog)
	move_child(_cursor, -1)


func _answered(value: String) -> void:
	_dialog.queue_free()
	_dialog = null
	if _dialog_for == "sell":
		if value != "yes": return
		var before := Store.credits()
		Store.sell(Store.extras())
		save()
		_page.refresh()
		shown_credits = before
		_purse_goal = Store.credits()
	elif value != "" and _deck.open(_dialog_for, value): _show(_deck)
	_page.hover(_mouse)


func save() -> void:
	if SaveData.save():
		CloudSync.sync_now(false)
		return
	if _save_warning != null: return
	_save_warning = preload("res://scenes/save_retry_dialog.gd").new("kaiba")
	_save_warning.closed.connect(func(_id: String) -> void:
		_save_warning = null
		save(), CONNECT_ONE_SHOT)
	add_child(_save_warning)
	move_child(_cursor, -1)


func back() -> void:
	if _leaving: return
	Audio.play_sfx("kaiba/voice/internal/return.wav")
	_end_fx()
	if _page == _deck:
		_show(_list)
		return
	_leaving = true
	if origin == "deck": Game.open_deck_editor("kaiba")
	else: Game.open_title("kaiba", "shop")


# --- entrada -----------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = get_global_transform_with_canvas().affine_inverse() * event.position
		var left := PlatformInput.mouse_pressed(MOUSE_BUTTON_LEFT)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			left = event.pressed
			if event.pressed: _cursor.click(_mouse, true)
		_cursor.update(_mouse, false, -1, left)
	if _save_warning != null or _leaving: return
	var pressing: bool = (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed and not event.echo)
	if event is InputEventKey and event.keycode in [KEY_F11, KEY_ALT, KEY_SHIFT, KEY_CTRL, KEY_META]: return
	if _fx != null and _fx.blocking:     # un clic solo salta la animacion: la carta ya es tuya
		if pressing and not (event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]): _fx.finish()
		if event is InputEventMouseMotion: _page.hover(_mouse)
	elif _dialog != null: _dialog.input(event, _mouse)
	elif event is InputEventMouseMotion: _page.hover(_mouse)
	elif event is InputEventMouseButton and event.pressed: _click(event.button_index)
	elif event is InputEventKey and event.pressed:
		if not _page.key(event) and event.keycode == KEY_ESCAPE: back()
	else: return
	get_viewport().set_input_as_handled()


func _click(button: int) -> void:
	match button:
		MOUSE_BUTTON_LEFT:
			var name: String = _page.hit(_mouse)
			if name == "": return
			if not name.begins_with("card_"):
				_pressed = _page.spots()[name]
				_press_age = 0.0
			if name == "back": back()
			else: _page.act(name)
			_page.hover(_mouse)
		MOUSE_BUTTON_RIGHT:
			if _page != _list or not _list.second(_mouse): back()
		MOUSE_BUTTON_WHEEL_UP: _page.turn(-1)
		MOUSE_BUTTON_WHEEL_DOWN: _page.turn(1)


func _process(delta: float) -> void:
	_cursor.advance(delta)
	if _dialog != null: _dialog.advance(delta)
	if _fx != null: _fx.advance(minf(delta, 0.05))
	if _press_age < PRESS_SECONDS:
		_press_age += delta
		_press.queue_redraw()
	if _purse_goal >= 0.0:
		shown_credits = move_toward(shown_credits, _purse_goal, maxf(600.0, _purse_goal * 0.8) * delta)
		_purse_bump = move_toward(_purse_bump, 0.0 if shown_credits == _purse_goal else 1.0, delta * 6.0)
		if shown_credits == _purse_goal and _purse_bump == 0.0: _purse_goal = -1.0
		_purse.queue_redraw()


## El boton apretado se oscurece un instante y se enciende su borde.
func _draw_press() -> void:
	var k := sin(PI * clampf(_press_age / PRESS_SECONDS, 0.0, 1.0))
	if k <= 0.0: return
	_press.draw_rect(_pressed, Color(0, 0, 0, 0.24 * k))
	_press.draw_rect(_pressed.grow(1.0), Color(0.45, 0.85, 1.0, 0.8 * k), false, 1.5, true)


func _draw_purse() -> void:
	Ink.words(_purse.get_canvas_item(), Ink.number(roundi(shown_credits)), Vector2(640, 22.6), 15.0 * (1.0 + 0.10 * _purse_bump), Ink.WHITE.lerp(Ink.RED, _purse_red), 0.0, 700, 92, Ink.GLOW.lerp(Color("ff3020"), _purse_red))
