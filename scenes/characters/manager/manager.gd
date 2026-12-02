extends CharacterBody2D
class_name Manager
## Player-controlled owner/manager (FR-02). WASD to move, E to interact.
## Placeholder look: a diamond. Art is loaded automatically from
## assets/character/manager_sheet.png (walk sheet) or manager.png — see
## assets/ART_GUIDE.md. The diamond hides when art is found.

signal focus_changed(target: Node)
signal interacted(target: Node, result: String)

@export var speed := 340.0

const PixelArt := preload("res://scenes/art/pixel_art.gd")
## Screen px from the body centre down to the feet (sprite bottom).
const FEET_Y := 20.0

var _anim_time := 0.0

var can_move := true
var _nearby: Array[Node] = []
var _focus: Node = null
## Thought bubble with the E prompt (replaces the old prompt bar).
var _bubble: Node2D

@onready var interaction_area: Area2D = $InteractionArea


func _ready() -> void:
	# The look picked on the New Game screen (the cat by default).
	var tex: Texture2D = GameState.manager_texture(GameState.manager_look)
	if tex == null:
		tex = $Sprite.texture
	PixelArt.setup_character($Sprite, tex, FEET_Y)
	var has_art: bool = tex != null
	if has_art:
		$NameLabel.position.y = FEET_Y + 4
	$Body.visible = not has_art
	$Outline.visible = not has_art
	_bubble = Node2D.new()
	_bubble.name = "PromptBubble"
	_bubble.set_script(preload("res://scenes/characters/manager/prompt_bubble.gd"))
	_bubble.position = Vector2(14, -86)
	add_child(_bubble)
	interaction_area.body_entered.connect(_on_body_entered)
	interaction_area.body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if can_move and not _typing():
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * speed
	move_and_slide()
	_anim_time += delta
	PixelArt.animate_character($Sprite, velocity, _anim_time)
	_update_focus()


## True while the player types in a code editor or text box (WASD are letters
## then, not movement). Windows can stay open while walking around.
func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is TextEdit or f is LineEdit


func _unhandled_input(event: InputEvent) -> void:
	if can_move and event.is_action_pressed("interact") and _focus != null:
		get_viewport().set_input_as_handled()
		var result = _focus.interact(self)
		interacted.emit(_focus, result if result is String else "")


## Name tag under the manager (the player's name).
## Stats > Change look: swap the walk sheet (all looks share one layout).
func apply_look() -> void:
	var tex: Texture2D = GameState.manager_texture(GameState.manager_look)
	if tex:
		PixelArt.setup_character($Sprite, tex, FEET_Y)


func set_display_name(text: String) -> void:
	$NameLabel.text = text if text != "" else "Manager"


## Forget nearby objects (call when the restaurant layout is swapped).
func clear_interactions() -> void:
	_nearby.clear()
	if _focus != null:
		_focus = null
		focus_changed.emit(null)


func _on_body_entered(body: Node) -> void:
	if body != self and body.has_method("interact"):
		_nearby.append(body)


func _on_body_exited(body: Node) -> void:
	_nearby.erase(body)


## Interactables in reach: what the area reported (staff) plus a direct shape
## query, because an Area2D doesn't report StaticBody2D stations, tables or the
## "+ Table" spots reliably.
func _in_reach() -> Array:
	var out: Array = _nearby.duplicate()
	var cs := interaction_area.get_child(0) as CollisionShape2D
	if cs == null or cs.shape == null:
		return out
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cs.shape
	q.transform = cs.global_transform
	q.collision_mask = interaction_area.collision_mask
	q.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var b = hit.collider
		if b != null and b.has_method("interact") and not b in out:
			out.append(b)
	return out


## The thought bubble only shows when the manager is right next to something
## (keeps the screen clean); E still works from a little further away.
const CLOSE_REACH := 36.0
var _close_shape := CircleShape2D.new()


## Interactables the manager is right next to (a small circle around the body).
func _close_by() -> Array:
	var out: Array = []
	var cs := interaction_area.get_child(0) as CollisionShape2D
	if cs == null:
		return out
	_close_shape.radius = CLOSE_REACH
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _close_shape
	q.transform = Transform2D(0.0, global_position)
	q.collision_mask = interaction_area.collision_mask
	q.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(q, 32):
		var b = hit.collider
		if b != null and b.has_method("interact") and not b in out:
			out.append(b)
	return out


## Staff reach across the counter: the closest staff member within this distance.
const STAFF_REACH := 210.0


func _staff_across() -> Node:
	var root := get_tree().get_first_node_in_group("game_root")
	if root == null or not root.has_method("_staff_list"):
		return null
	var best: Node = null
	var bd := STAFF_REACH
	for st in root._staff_list():
		if is_instance_valid(st) and st.can_interact():
			var d := global_position.distance_to(st.global_position)
			if d < bd:
				bd = d
				best = st
	return best


## Focus the closest interactable in range (something right next to the
## manager wins over something further away).
## During Chef Miso's tutorial, buying (tables, chairs, restaurant
## upgrades) waits: one thing to learn at a time.
func _tour_blocks(n: Node) -> bool:
	var g := get_tree().get_first_node_in_group("game_root")
	if g == null or g.get("guide") == null or not g.guide.is_touring():
		return false
	if not n.has_method("get_prompt"):
		return false
	if n.get("opens") == "upgrades":
		return true
	var p := String(n.get_prompt())
	return p.begins_with("Add a chair") or p.begins_with("Buy a table")


func _update_focus() -> void:
	var close := _close_by()
	var best: Node = null
	var best_dist := INF
	for n in _in_reach() + close:
		if not is_instance_valid(n) or not n.can_interact() or _tour_blocks(n):
			continue
		var d := global_position.distance_squared_to((n as Node2D).global_position)
		if not n in close:
			d += 1.0e7  # anything right next to the manager comes first
		if d < best_dist:
			best_dist = d
			best = n
	# Staff win over "Inspect …" stations (and over nothing) when they're a
	# counter's width away: you can talk to the cook across the counter.
	if best == null or (best is Station and String(best.get_prompt()).begins_with("Inspect")):
		var s := _staff_across()
		if s != null:
			best = s
			close.append(s)
	if not can_move:
		best = null
	if best != _focus:
		_focus = best
		focus_changed.emit(_focus)
	var want: String = _focus.get_prompt() if _focus != null and is_instance_valid(_focus) and _focus in close else ""
	if _bubble and _bubble.text != want:
		_bubble.text = want
	if _bubble:
		_bubble.target = _focus if want != "" else null
