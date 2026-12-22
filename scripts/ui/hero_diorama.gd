class_name HeroDiorama3D
extends SubViewportContainer
## Live 3D diorama for the main menu: the approved hi-bit hero room and the three cats
## stand as layered planes inside a real 3D stage with a lit yarn ball, glossy hearts and
## extruded stars. Drag left/right/up/down to tilt the stage; it gently sways on its own.
## Rendered in a 960x640 SubViewport with its own World3D on the GL Compatibility renderer.

const VIEW_SIZE := Vector2i(960, 640)
const PLANE_W := 1020.0
const PLANE_H := 680.0
const CAM_DIST := 1000.0
const CAM_FOV := 35.4

var _sv: SubViewport
var _stage: Node3D
var _t := 0.0
var _dragging := false
var _drag_yaw := 0.0
var _drag_pitch := 0.0
var _last_pos := Vector2.ZERO
var _spinners: Array = []
var _yarn: Node3D
var _render_accum := 0.0
const RENDER_INTERVAL := 1.0 / 30.0

func _ready() -> void:
	custom_minimum_size = Vector2(VIEW_SIZE)
	size = Vector2(VIEW_SIZE)
	stretch = true
	stretch_shrink = 1
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_sv = SubViewport.new()
	_sv.name = "DioramaViewport"
	_sv.size = VIEW_SIZE
	_sv.own_world_3d = true
	_sv.transparent_bg = false
	_sv.msaa_3d = Viewport.MSAA_DISABLED
	# The diorama only sways slowly, so render it at 30 fps instead of every frame. Saves half
	# the GPU cost on phones while the 2D UI still runs at full refresh rate.
	_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sv.handle_input_locally = false
	add_child(_sv)
	_build_scene()
	Audio.meow("random")

func _build_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#F4D6B8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#FFE9CC")
	env.ambient_light_energy = 0.95
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_sv.add_child(we)

	var cam := Camera3D.new()
	cam.fov = CAM_FOV
	cam.near = 10.0
	cam.far = 4000.0
	cam.position = Vector3(0, 0, CAM_DIST)
	_sv.add_child(cam)
	cam.make_current()

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28, -34, 0)
	key.light_color = Color("#FFF2DA")
	key.light_energy = 1.25
	_sv.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-10, 140, 0)
	fill.light_color = Color("#FFD7C2")
	fill.light_energy = 0.45
	_sv.add_child(fill)

	_stage = Node3D.new()
	_stage.name = "Stage"
	_sv.add_child(_stage)

	# 1) Backdrop plate: approved hero room art, slightly oversized so the view never sees an edge.
	_stage.add_child(_quad(Assets.tex("bg_hero_room"), PLANE_W, PLANE_H, 0.0, Vector2.ZERO, false))
	# 2) Cat standees at real depth: Kairi left, Yoongi centre, Flash right.
	var cats := [
		["cat_kairi", 40.0, 306.0, 316.0, 42.0],
		["cat_yoongi", 384.0, 378.0, 262.0, 58.0],
		["cat_flash", 636.0, 178.0, 290.0, 52.0],
	]
	for c in cats:
		var rect := Rect2(float(c[1]), float(c[2]), float(c[3]), float(c[3]))
		var c_world := _hero_to_world(rect.get_center())
		var quad := _quad(Assets.tex(str(c[0])), rect.size.x * PLANE_W / 960.0, rect.size.y * PLANE_H / 640.0, float(c[4]), Vector2(c_world.x, c_world.y), true)
		_stage.add_child(quad)

	# 3) Real 3D props: striped yarn ball + trailing strand, extruded stars and glossy hearts.
	_build_yarn()
	_add_star(Vector3(-392, 262, 145), 21.0, 0.55)
	_add_star(Vector3(396, 250, 155), 23.0, -0.5)
	_add_star(Vector3(-398, -84, 138), 15.0, 0.75)
	_add_star(Vector3(394, -196, 150), 19.0, -0.65)
	_add_heart(Vector3(-348, 128, 170), 17.0, Color("#FF7A8A"), 0.5)
	_add_heart(Vector3(345, 118, 190), 19.0, Color("#FF9FB4"), -0.4)

func _hero_to_world(px: Vector2) -> Vector2:
	return Vector2((px.x / 960.0 - 0.5) * PLANE_W, (0.5 - px.y / 640.0) * PLANE_H)

func _quad(tex: Texture2D, w: float, h: float, z: float, pos: Vector2, cutout: bool) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(w, h)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cutout:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.45
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(pos.x, pos.y, z)
	return mi

func _build_yarn() -> void:
	_yarn = Node3D.new()
	_yarn.name = "YarnBall"
	_yarn.position = Vector3(166, -236, 126)
	_stage.add_child(_yarn)
	var sphere := SphereMesh.new()
	sphere.radius = 26.5
	sphere.height = 53.0
	sphere.radial_segments = 24
	sphere.rings = 12
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, diffuse_lambert;
uniform vec3 col_a : source_color = vec3(1.0, 0.47, 0.53);
uniform vec3 col_b : source_color = vec3(0.99, 0.80, 0.35);
uniform vec3 col_c : source_color = vec3(0.72, 0.58, 1.0);
void fragment() {
	float s = sin(UV.x * 44.0 + sin(UV.y * 21.0) * 2.4);
	float t = smoothstep(-0.22, 0.22, s);
	vec3 base = mix(col_a, col_b, t);
	float s2 = sin(UV.y * 34.0 + sin(UV.x * 17.0) * 2.0);
	base = mix(base, col_c, smoothstep(0.55, 0.9, s2) * 0.35);
	ALBEDO = base;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var ball := MeshInstance3D.new()
	ball.mesh = sphere
	ball.material_override = mat
	_yarn.add_child(ball)
	# trailing yarn strand as a chain of rounded beads curling out along the floor
	var strand_mat := StandardMaterial3D.new()
	strand_mat.albedo_color = Color("#FF7A8A")
	strand_mat.roughness = 0.85
	strand_mat.metallic = 0.0
	var points := [
		Vector3(26, -24, 14), Vector3(36, -29, 10), Vector3(47, -32, 4), Vector3(59, -32, -2),
		Vector3(70, -28, -6), Vector3(78, -21, -8), Vector3(82, -13, -8), Vector3(80, -7, -7),
		Vector3(73, -4, -6), Vector3(66, -7, -5), Vector3(62, -13, -5), Vector3(64, -19, -5),
		Vector3(70, -21, -6), Vector3(75, -18, -7), Vector3(75, -13, -8), Vector3(71, -11, -8),
	]
	for i in points.size():
		var bead := SphereMesh.new()
		var rr := lerpf(7.2, 3.4, float(i) / float(points.size() - 1))
		bead.radius = rr
		bead.height = rr * 2.0
		bead.radial_segments = 8
		bead.rings = 4
		var b := MeshInstance3D.new()
		b.mesh = bead
		b.material_override = strand_mat
		b.position = points[i]
		_yarn.add_child(b)

func _add_star(pos: Vector3, r: float, phase: float) -> void:
	var pts: Array[Vector2] = []
	for i in 10:
		var ang := -PI * 0.5 + float(i) * TAU / 10.0
		var rr := r if i % 2 == 0 else r * 0.46
		pts.append(Vector2(cos(ang), sin(ang)) * rr)
	_add_prop(_extrude_polygon(pts, r * 0.46), pos, _gold_material(), 0.55, phase, 15.0)

func _add_heart(pos: Vector3, r: float, color: Color, phase: float) -> void:
	var pts: Array[Vector2] = []
	for i in 24:
		var t := float(i) / 24.0 * TAU
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		pts.append(Vector2(x, y) * (r / 17.0))
	pts.reverse()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.28
	mat.metallic = 0.05
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.18
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_add_prop(_extrude_polygon(pts, r * 0.42), pos, mat, 0.7, phase, 14.0)

func _gold_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#FFD45C")
	mat.metallic = 0.35
	mat.roughness = 0.26
	mat.emission_enabled = true
	mat.emission = Color("#FFB43A")
	mat.emission_energy_multiplier = 0.28
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _add_prop(mesh: ArrayMesh, pos: Vector3, mat: Material, spin: float, phase: float, amp: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_stage.add_child(mi)
	_spinners.append({"node": mi, "base": pos, "spin": spin, "phase": phase, "amp": amp})

func _extrude_polygon(pts: Array, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := depth * 0.5
	var n := pts.size()
	# front (+Z)
	for i in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(0, 0, hz))
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(b.x, b.y, hz))
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(a.x, a.y, hz))
	# back (-Z)
	for i in n:
		var a2: Vector2 = pts[i]
		var b2: Vector2 = pts[(i + 1) % n]
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(0, 0, -hz))
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(a2.x, a2.y, -hz))
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(b2.x, b2.y, -hz))
	# sides
	for i in n:
		var a3: Vector2 = pts[i]
		var b3: Vector2 = pts[(i + 1) % n]
		var edge := b3 - a3
		var nrm := Vector3(edge.y, -edge.x, 0).normalized()
		var p0 := Vector3(a3.x, a3.y, hz)
		var p1 := Vector3(b3.x, b3.y, hz)
		var p2 := Vector3(b3.x, b3.y, -hz)
		var p3 := Vector3(a3.x, a3.y, -hz)
		for v in [p0, p1, p2, p0, p2, p3]:
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_last_pos = event.position
		mouse_default_cursor_shape = Control.CURSOR_DRAG
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_apply_drag(event.position - _last_pos)
		_last_pos = event.position
		accept_event()
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		_last_pos = event.position
		accept_event()
	elif event is InputEventScreenDrag:
		_apply_drag(event.relative)
		accept_event()

func _apply_drag(delta: Vector2) -> void:
	_drag_yaw = clampf(_drag_yaw - delta.x * 0.0016, -0.13, 0.13)
	_drag_pitch = clampf(_drag_pitch - delta.y * 0.0011, -0.055, 0.055)

func _process(delta: float) -> void:
	_t += delta
	if not _dragging:
		_drag_yaw = lerpf(_drag_yaw, 0.0, clampf(delta * 1.7, 0.0, 1.0))
		_drag_pitch = lerpf(_drag_pitch, 0.0, clampf(delta * 1.7, 0.0, 1.0))
	if _stage != null:
		var yaw := sin(_t * 0.42) * 0.042 + _drag_yaw
		var pitch := sin(_t * 0.33) * 0.014 + _drag_pitch
		_stage.rotation = Vector3(pitch, yaw, 0.0)
	for s in _spinners:
		var node: MeshInstance3D = s["node"]
		if node == null or not is_instance_valid(node):
			continue
		var base: Vector3 = s["base"]
		var ph := float(s["phase"])
		node.position.y = base.y + sin(_t * 1.15 + ph) * float(s["amp"])
		# rock each token through about +/- 24 degrees so it never turns edge-on and vanishes
		node.rotation = Vector3(0.14 * sin(_t * 0.8 + ph), 0.42 * sin(_t * 1.5 * float(s["spin"]) + ph), 0.2 * sin(_t * 0.6 + ph * 1.7))
	if _yarn != null and is_instance_valid(_yarn):
		_yarn.rotation.y = _t * 0.45
		_yarn.position.y = -236.0 + sin(_t * 1.05) * 4.0
	if _sv != null:
		_render_accum += delta
		if _render_accum >= RENDER_INTERVAL:
			_render_accum = fmod(_render_accum, RENDER_INTERVAL)
			_sv.render_target_update_mode = SubViewport.UPDATE_ONCE
