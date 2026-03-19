extends Node3D
class_name PlayerToken3D

const COLORS_3D: Array = [Color.RED, Color.CYAN, Color(0.2, 1.0, 0.2)]
const SPHERE_RADIUS: float = 18.0
const STEM_HEIGHT:   float = SPHERE_RADIUS * 1.4   # 25.2
const BASE_HEIGHT:   float = SPHERE_RADIUS * 0.25  # 4.5
# Token y-offset so the base bottom sits at y=0 (ground plane):
# sphere center at y=0, base bottom at -(SPHERE_RADIUS + STEM_HEIGHT + BASE_HEIGHT) = -47.7
const TOKEN_GROUND_OFFSET: float = SPHERE_RADIUS + STEM_HEIGHT + BASE_HEIGHT  # ≈ 47.7

var player_index: int = 0

func setup(index: int) -> void:
	player_index = index
	var col: Color = COLORS_3D[index % COLORS_3D.size()]

	# ── Sphere head ──────────────────────────────────────────────────────────
	var sphere_inst := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius          = SPHERE_RADIUS
	sphere_mesh.height          = SPHERE_RADIUS * 2.0
	sphere_mesh.rings           = 16
	sphere_mesh.radial_segments = 24
	sphere_inst.mesh = sphere_mesh

	var sphere_mat := StandardMaterial3D.new()
	sphere_mat.albedo_color = col
	sphere_mat.metallic     = 0.3
	sphere_mat.roughness    = 0.35
	sphere_inst.material_override = sphere_mat
	add_child(sphere_inst)

	# ── Cylinder stem ─────────────────────────────────────────────────────────
	var stem_inst := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius    = SPHERE_RADIUS * 0.35
	stem_mesh.bottom_radius = SPHERE_RADIUS * 0.50
	stem_mesh.height        = STEM_HEIGHT
	stem_inst.mesh = stem_mesh

	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = col.darkened(0.35)
	stem_mat.roughness    = 0.55
	stem_inst.material_override = stem_mat
	stem_inst.position = Vector3(0.0, -(SPHERE_RADIUS + STEM_HEIGHT * 0.5), 0.0)
	add_child(stem_inst)

	# ── Base disc ─────────────────────────────────────────────────────────────
	var base_inst := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius    = SPHERE_RADIUS * 0.85
	base_mesh.bottom_radius = SPHERE_RADIUS * 1.00
	base_mesh.height        = BASE_HEIGHT
	base_inst.mesh = base_mesh

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.12, 0.12, 0.12)
	base_mat.roughness    = 0.8
	base_inst.material_override = base_mat
	base_inst.position = Vector3(0.0, -(SPHERE_RADIUS + STEM_HEIGHT + BASE_HEIGHT * 0.5), 0.0)
	add_child(base_inst)

	# ── Player number label (billboard — always faces camera) ─────────────────
	var lbl := Label3D.new()
	lbl.text              = str(index + 1)
	lbl.font_size         = 56
	lbl.modulate          = Color.WHITE
	lbl.outline_size      = 8
	lbl.outline_modulate  = Color.BLACK
	lbl.billboard         = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test     = true
	lbl.position          = Vector3(0.0, SPHERE_RADIUS * 1.55, 0.0)
	add_child(lbl)

func move_to_3d(target: Vector3) -> void:
	var tw := create_tween()
	tw.tween_property(self, "position", target, 0.25).set_ease(Tween.EASE_IN_OUT)
	# Small arc: briefly lift the token for visual flair
	var mid := (position + target) * 0.5 + Vector3(0.0, 30.0, 0.0)
	tw.stop()
	tw = create_tween()
	tw.tween_property(self, "position", mid,    0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", target, 0.13).set_ease(Tween.EASE_IN)
