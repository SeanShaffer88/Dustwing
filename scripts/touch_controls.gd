extends Control
## One owner per gesture; action contacts can coexist with steering and camera.
signal primary_pressed
signal context_pressed
signal pause_pressed
signal restart_pressed
signal keep_exploring_pressed
signal reduced_motion_pressed
signal sound_pressed
signal haptics_pressed
signal look_changed(delta: Vector2)
signal choose_moth_pressed
signal moth_selected(key: String)

const Styles = preload("res://scripts/moth_styles.gd")

var move := Vector2.ZERO
var move_finger := -1
var look_finger := -1
var button_fingers: Dictionary = {}
var stick_origin := Vector2.ZERO
var stick_tip := Vector2.ZERO
var primary_text := "Takeoff"
var context_text := ""
var objective := "Find The Lost Moths"
var detail := "0 / 3 Safe  ·  Pollen 0 / 12"
var hint := "Left Thumb: Move    Right Thumb: Look"
var save_notice := ""
var paused := false
var choosing_moth := false
var moth_style := Styles.DEFAULT
var moth_focus := 0
var moth_cards: Array[Rect2] = []
var moth_menu_button := Rect2()
var moth_back_button := Rect2()
var moth_back_text := "Back"
var won := false
var warning := 0.0
var safe := Rect2()
var primary_center := Vector2.ZERO
var context_center := Vector2.ZERO
var pause_center := Vector2.ZERO
var restart_center := Vector2.ZERO
var radius := 66.0
var mouse_look := false
var reduced_motion := false
var continue_center := Vector2.ZERO
var motion_center := Vector2.ZERO
var sound_center := Vector2.ZERO
var haptics_center := Vector2.ZERO
var sound_on := true
var haptics_on := true
const STICK_RADIUS := 78.0
const FONT_SIZE := 24
var font: Font
var panel_style: StyleBoxFlat

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	panel_style = _panel()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	clear_input()
	var size := get_viewport_rect().size
	safe = Rect2(Vector2(28,24), size - Vector2(56,48))
	if OS.get_name() == "Android":
		var display_safe := DisplayServer.get_display_safe_area()
		var origin := Vector2(get_window().position)
		var inverse := get_viewport().get_screen_transform().affine_inverse()
		var p0 := inverse * (Vector2(display_safe.position) - origin)
		var p1 := inverse * (Vector2(display_safe.end) - origin)
		var mapped := Rect2(p0,p1-p0).intersection(Rect2(Vector2.ZERO,size))
		if mapped.size.x > size.x*0.5 and mapped.size.y > size.y*0.5:
			safe = mapped.grow(-24)
	primary_center = Vector2(safe.end.x-92,safe.end.y-90)
	context_center = primary_center + Vector2(-20,-162)
	pause_center = Vector2(safe.end.x-34,safe.position.y+34)
	restart_center = Vector2(size.x/2.0,size.y/2.0+115)
	continue_center = Vector2(size.x/2.0,size.y/2.0+35)
	motion_center = Vector2(size.x/2.0,size.y/2.0+195)
	sound_center = Vector2(size.x/2.0-105,size.y/2.0+272)
	haptics_center = Vector2(size.x/2.0+105,size.y/2.0+272)
	var middle := safe.get_center()
	var width := minf(safe.size.x - 32, 780)
	var height := minf(safe.size.y * 0.37, 248)
	var card_width := (width - 32) / 3.0
	moth_cards.clear()
	for i: int in Styles.IDS.size():
		moth_cards.append(Rect2(Vector2(middle.x-width*0.5+i*(card_width+16),middle.y-height*0.5),Vector2(card_width,height)))
	moth_menu_button = Rect2(Vector2(middle.x-140,continue_center.y-30),Vector2(280,60))
	moth_back_button = Rect2(Vector2(middle.x-95,middle.y+height*0.5+28),Vector2(190,54))
	queue_redraw()

func open_moth_picker() -> void:
	clear_input()
	moth_focus = maxi(0,Styles.IDS.find(moth_style))
	choosing_moth = true
	queue_redraw()

func close_moth_picker() -> void:
	choosing_moth = false
	clear_input()

func step_moth_focus(amount: int) -> void:
	moth_focus = posmod(moth_focus+amount,Styles.IDS.size())
	queue_redraw()

func pick_focused_moth() -> void:
	if choosing_moth:
		moth_selected.emit(Styles.IDS[moth_focus])

func clear_input() -> void:
	move_finger = -1
	look_finger = -1
	button_fingers.clear()
	move = Vector2.ZERO
	mouse_look = false
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_input()
		if not paused:
			pause_pressed.emit()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			_release(event.index,event.position,event.canceled)
		else:
			_press(event.index,event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		_drag(event.index,event.position,event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(100,event.position)
			else:
				_release(100,event.position,false)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			mouse_look = event.pressed and not paused and not won
	elif event is InputEventMouseMotion:
		if mouse_look:
			look_changed.emit(event.relative)
		elif move_finger == 100 or look_finger == 100:
			_drag(100,event.position,event.relative)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			pause_pressed.emit()
		elif choosing_moth:
			match event.physical_keycode:
				KEY_LEFT: step_moth_focus(-1)
				KEY_RIGHT: step_moth_focus(1)
				KEY_ENTER, KEY_SPACE: pick_focused_moth()
				KEY_1, KEY_2, KEY_3:
					moth_focus = event.physical_keycode - KEY_1
					pick_focused_moth()
		elif paused and not won and event.physical_keycode == KEY_M:
			choose_moth_pressed.emit()
		elif not paused and not won:
			if event.physical_keycode == KEY_SPACE:
				primary_pressed.emit()
			elif event.physical_keycode == KEY_E:
				context_pressed.emit()

func _button_at(point: Vector2) -> String:
	if choosing_moth:
		for i: int in moth_cards.size():
			if moth_cards[i].has_point(point):
				return "moth:" + Styles.IDS[i]
		return "pause" if moth_back_button.has_point(point) else ""
	if paused and not won and moth_menu_button.has_point(point):
		return "choose_moth"
	if point.distance_to(pause_center) <= 36:
		return "pause"
	if (paused or won) and Rect2(restart_center-Vector2(140,34),Vector2(280,68)).has_point(point):
		return "restart"
	if won and Rect2(continue_center-Vector2(160,30),Vector2(320,60)).has_point(point):
		return "continue"
	if (paused or won) and Rect2(motion_center-Vector2(180,30),Vector2(360,60)).has_point(point):
		return "motion"
	if (paused or won) and Rect2(sound_center-Vector2(95,27),Vector2(190,54)).has_point(point):
		return "sound"
	if (paused or won) and Rect2(haptics_center-Vector2(95,27),Vector2(190,54)).has_point(point):
		return "haptics"
	if paused or won:
		return ""
	if not primary_text.is_empty() and point.distance_to(primary_center) <= radius:
		return "primary"
	if not context_text.is_empty() and point.distance_to(context_center) <= radius-8:
		return "context"
	return ""

func _press(index: int, point: Vector2) -> void:
	# Reused pointer IDs retire their previous owner before starting a new gesture.
	_release(index,point,true)
	var button := _button_at(point)
	if not button.is_empty():
		button_fingers[index] = button
	elif not paused and not won:
		if point.x < get_viewport_rect().size.x*0.46 and point.y > safe.position.y+125 and move_finger == -1:
			move_finger = index
			stick_origin = point
			stick_tip = point
		elif point.x >= get_viewport_rect().size.x*0.46 and look_finger == -1:
			look_finger = index
	queue_redraw()

func _release(index: int, point: Vector2, canceled: bool) -> void:
	if index == move_finger:
		move_finger = -1
		move = Vector2.ZERO
	if index == look_finger:
		look_finger = -1
	if button_fingers.has(index):
		var button: String = button_fingers[index]
		button_fingers.erase(index)
		if not canceled and _button_at(point) == button:
			match button:
				"primary": primary_pressed.emit()
				"context": context_pressed.emit()
				"pause": pause_pressed.emit()
				"restart": restart_pressed.emit()
				"continue": keep_exploring_pressed.emit()
				"motion": reduced_motion_pressed.emit()
				"sound": sound_pressed.emit()
				"haptics": haptics_pressed.emit()
				"choose_moth": choose_moth_pressed.emit()
				_:
					if button.begins_with("moth:"):
						moth_selected.emit(button.trim_prefix("moth:"))
	queue_redraw()

func _drag(index: int, point: Vector2, relative: Vector2) -> void:
	if index == move_finger:
		var displacement := (point-stick_origin).limit_length(STICK_RADIUS)
		stick_tip = stick_origin + displacement
		move = displacement / STICK_RADIUS
		if move.length() < 0.13:
			move = Vector2.ZERO
	elif index == look_finger and not paused and not won:
		look_changed.emit(relative)
	queue_redraw()

func _process(_delta: float) -> void:
	queue_redraw()

func _text(point: Vector2, text: String, size: int, color := Color("f3ead4")) -> void:
	draw_string(font,point,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _centered(point: Vector2, text: String, size: int, color := Color("f3ead4")) -> void:
	_text(point-Vector2(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2.0,0),text,size,color)

func _button(center: Vector2, text: String, r: float, enabled := true) -> void:
	draw_circle(center,r,Color(0.06,0.1,0.16,0.72 if enabled else 0.35))
	draw_arc(center,r,0,TAU,64,Color(0.85,0.89,0.87,0.8 if enabled else 0.25),2,true)
	var color := Color("f5ead0") if enabled else Color("87929b")
	if font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x > r*1.7 and " " in text:
		var words := text.split(" ",false,1)
		_centered(center+Vector2(0,-5),words[0],22,color)
		_centered(center+Vector2(0,22),words[1],22,color)
	else:
		_centered(center+Vector2(0,8),text,24,color)

func _draw() -> void:
	if font == null:
		return
	if choosing_moth:
		_draw_moth_picker()
		return
	draw_style_box(panel_style,Rect2(safe.position,Vector2(430,120)))
	_text(safe.position+Vector2(20,34),"Dustwing",29)
	_text(safe.position+Vector2(20,68),objective,22)
	_text(safe.position+Vector2(20,99),detail,20,Color("a6c9d3"))
	_button(pause_center,"II",34)
	if not paused and not won:
		var origin := stick_origin if move_finger != -1 else Vector2(safe.position.x+115,safe.end.y-105)
		draw_circle(origin,STICK_RADIUS,Color(0.07,0.11,0.18,0.42))
		draw_arc(origin,STICK_RADIUS,0,TAU,64,Color(0.9,0.91,0.85,0.42),2,true)
		draw_circle(stick_tip if move_finger != -1 else origin,33,Color(0.83,0.85,0.85,0.47))
		if not primary_text.is_empty():
			_button(primary_center,primary_text,radius)
		if not context_text.is_empty():
			_button(context_center,context_text,radius-8)
		_centered(Vector2(get_viewport_rect().size.x/2.0,safe.end.y-15),hint,20)
		# A small central reticle supplies camera orientation without obscuring the room.
		draw_circle(get_viewport_rect().size/2.0,2.0,Color(0.9,0.95,1,0.5))
	if warning > 0:
		draw_rect(get_viewport_rect(),Color(0.95,0.62,0.2,warning*0.16))
		_centered(Vector2(get_viewport_rect().size.x/2.0,150),"Light Is Finding You — Hide Behind Clutter",24,Color("ffd68d"))
	if paused or won:
		draw_rect(get_viewport_rect(),Color(0.025,0.04,0.075,0.86))
		var center := get_viewport_rect().size/2.0
		_centered(center-Vector2(0,70),"All Three Moths Are Safe" if won else "Paused",40)
		_centered(center-Vector2(0,20),"A Little Light Brought Everyone Home" if won else "Tap II Or Press Esc To Resume",23)
		if won:
			draw_style_box(panel_style,Rect2(continue_center-Vector2(160,30),Vector2(320,60)))
			_centered(continue_center+Vector2(0,8),"Keep Exploring",24)
		else:
			draw_style_box(panel_style,moth_menu_button)
			_centered(moth_menu_button.get_center()+Vector2(0,8),"Choose moth: "+Styles.FORMS[moth_style].name,24)
		draw_style_box(panel_style,Rect2(restart_center-Vector2(140,34),Vector2(280,68)))
		_centered(restart_center+Vector2(0,8),"Restart Bedroom",24)
		draw_style_box(panel_style,Rect2(motion_center-Vector2(180,30),Vector2(360,60)))
		_centered(motion_center+Vector2(0,8),"Reduced Motion: "+("On" if reduced_motion else "Off"),23)
		draw_style_box(panel_style,Rect2(sound_center-Vector2(95,27),Vector2(190,54)))
		_centered(sound_center+Vector2(0,7),"Sound: "+("On" if sound_on else "Off"),21)
		draw_style_box(panel_style,Rect2(haptics_center-Vector2(95,27),Vector2(190,54)))
		_centered(haptics_center+Vector2(0,7),"Haptics: "+("On" if haptics_on else "Off"),21)
		_button(pause_center,"II",34)
		_centered(Vector2(get_viewport_rect().size.x/2.0,safe.end.y-18),"Godot Engine · godotengine.org/license",18,Color("9cb5c6"))

	if not save_notice.is_empty():
		_centered(Vector2(safe.get_center().x, safe.position.y+34),save_notice,20,Color("ffd68d"))

func _draw_moth_picker() -> void:
	draw_rect(get_viewport_rect(),Color("101c31"))
	var middle := safe.get_center()
	var top := moth_cards[0].position.y
	_centered(Vector2(middle.x,top-74),"Choose your moth",40)
	_centered(Vector2(middle.x,top-34),"Same flight controls. A different set of wings.",23,Color("b9d5dc"))
	for i: int in Styles.IDS.size():
		var key := Styles.IDS[i]
		var form: Dictionary = Styles.FORMS[key]
		var card := moth_cards[i]
		var center := card.get_center()
		draw_style_box(panel_style,card)
		draw_rect(card,Color("e9d6a7") if i == moth_focus else Color("54677f"),false,3.0 if i == moth_focus else 1.0)
		var icon_origin := Vector2(center.x,card.position.y+card.size.y*0.32)
		var scale := minf(card.size.x * 0.64,card.size.y * 0.6)
		for side: float in [-1.0,1.0]:
			var shape := PackedVector2Array()
			for point: Vector2 in form.wing:
				shape.append(icon_origin + Vector2(point.x*side,point.y)*scale)
			draw_colored_polygon(shape,form.base)
			shape.clear()
			for point: Vector2 in form.mark:
				shape.append(icon_origin + Vector2(point.x*side,point.y)*scale)
			draw_colored_polygon(shape,form.accent)
		draw_line(icon_origin-Vector2(0,scale*0.14),icon_origin+Vector2(0,scale*0.13),form.body,scale*0.12,true)
		_centered(Vector2(center.x,card.position.y+card.size.y*0.68),str(form.name),28)
		_centered(Vector2(center.x,card.position.y+card.size.y*0.81),str(form.caption),20,Color("b9d5dc"))
		if key == moth_style:
			_centered(Vector2(center.x,card.position.y+card.size.y*0.94),"Current",17,Color("e9d6a7"))
	draw_style_box(panel_style,moth_back_button)
	_centered(moth_back_button.get_center()+Vector2(0,8),moth_back_text,24)
	if not save_notice.is_empty():
		_centered(Vector2(middle.x,safe.end.y-15),save_notice,20,Color("ffd68d"))

func _panel() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035,0.065,0.11,0.72)
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_left = 15
	style.corner_radius_bottom_right = 15
	return style
