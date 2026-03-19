extends Node2D
class_name PlayerToken

const COLORS: Array = [Color.RED, Color.CYAN, Color(0.2, 1.0, 0.2)]
const TOKEN_RADIUS: float = 10.0

var player_index: int = 0
var offset_pos: Vector2 = Vector2.ZERO   # small offset so tokens don't overlap

# Set by board.gd when 3D mode is active; null otherwise.
var _token_3d = null   # PlayerToken3D

# Stagger offsets (same as 3D mode needs to know about).
const OFFSETS: Array = [Vector2(-8, -4), Vector2(8, -4), Vector2(0, 8)]

func setup(index: int) -> void:
	player_index = index
	offset_pos = OFFSETS[index % OFFSETS.size()]
	queue_redraw()

func _draw() -> void:
	var col: Color = COLORS[player_index % COLORS.size()]
	draw_circle(offset_pos, TOKEN_RADIUS, col)
	draw_arc(offset_pos, TOKEN_RADIUS, 0, TAU, 16, Color.BLACK, 1.5)
	# player number label
	draw_string(ThemeDB.fallback_font, offset_pos + Vector2(-4, 5),
				str(player_index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.BLACK)

func move_to(target_pos: Vector2) -> void:
	var tween = create_tween()
	tween.tween_property(self, "position", target_pos, 0.25).set_ease(Tween.EASE_IN_OUT)
	# Sync 3D token in parallel (does not block — 2D tween is still awaited below).
	if _token_3d != null:
		var board_offset := Vector2(100, 0)  # matches tokens_node.position offset in board.gd
		var screen_pos   := target_pos + board_offset + offset_pos
		var t3: Tween     = _token_3d.create_tween()
		var t3_target: Vector3 = Vector3(screen_pos.x, _token_3d.position.y, screen_pos.y)
		var t3_mid: Vector3    = (_token_3d.position + t3_target) * 0.5 + Vector3(0.0, 30.0, 0.0)
		t3.tween_property(_token_3d, "position", t3_mid,    0.12).set_ease(Tween.EASE_OUT)
		t3.tween_property(_token_3d, "position", t3_target, 0.13).set_ease(Tween.EASE_IN)
	await tween.finished

# Instant position change (teleport) — also syncs 3D token.
func teleport_to(target_pos: Vector2) -> void:
	position = target_pos
	if _token_3d != null:
		var board_offset := Vector2(100, 0)
		var screen_pos   := target_pos + board_offset + offset_pos
		_token_3d.position = Vector3(screen_pos.x, _token_3d.position.y, screen_pos.y)
