class_name ShaderWarmup
extends Node

signal finished

@export var loading_screen: Control
@export var progress_bar: Range
@export var extra_materials: Array[Material] = []
@export var frames_to_render: int = 3
@export var reveal_scene_gradually: bool = false
@export var new_materials_per_frame: int = 2
@export var warm_up_light_setups: bool = false
const QUAD_SIZE := 0.01
const WARMUP_LIGHT_MIN_RANGE := 2.0 # Comfortably past the quads, which sit 0.5 m in front of the camera
const WARMUP_SPOT_MIN_ANGLE := 30.0
const DISTANCE_FROM_CAMERA := 0.5
const CANVAS_LAYER_INDEX := -100
enum MaterialKind { NONE, SPATIAL, CANVAS }
var _drawn_materials := {}

func _ready() -> void:
	# Headless runs (CI, servers) never draw, so frame_post_draw never fires and this would never finish
	if DisplayServer.get_name() == "headless":
		finished.emit()
		queue_free()
		return
	if loading_screen:
		loading_screen.visible = true
	_set_progress(0.0)
	var root := _get_root()
	var hidden_geometry: Array[GeometryInstance3D] = []
	if reveal_scene_gradually:
		hidden_geometry = _hide_geometry(root)
	# Let the first frame (the loading screen) reach the screen before anything is compiled
	await RenderingServer.frame_post_draw
	if reveal_scene_gradually:
		await _reveal_gradually(hidden_geometry)
	await _warm_up(root)
	_set_progress(1.0)
	if loading_screen:
		loading_screen.visible = false
	finished.emit()
	queue_free()

func _get_root() -> Node:
	return owner if owner else get_tree().current_scene

func _set_progress(ratio: float) -> void:
	if progress_bar:
		progress_bar.value = lerpf(progress_bar.min_value, progress_bar.max_value, ratio)

func _hide_geometry(root: Node) -> Array[GeometryInstance3D]:
	var hidden: Array[GeometryInstance3D] = []
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if geometry.visible:
			geometry.visible = false
			hidden.append(geometry)
	return hidden

# Shows the hidden meshes again, waiting a frame whenever enough new materials are on screen
func _reveal_gradually(meshes: Array[GeometryInstance3D]) -> void:
	var spatial: Array[Material] = []
	var canvas: Array[Material] = []
	var new_in_batch := 0
	for i in meshes.size():
		var geometry := meshes[i]
		if not is_instance_valid(geometry):
			continue
		geometry.visible = true
		var before := spatial.size()
		_add_geometry_materials(geometry, spatial, canvas, _drawn_materials)
		new_in_batch += spatial.size() - before
		if new_in_batch >= new_materials_per_frame:
			new_in_batch = 0
			_set_progress(float(i + 1) / meshes.size())
			await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

# Draws one tiny quad per material in front of the camera, which covers materials that are hidden
# at load time (and so would otherwise compile mid-game when they first appear)
func _warm_up(root: Node) -> void:
	var spatial_materials: Array[Material] = []
	var canvas_materials: Array[Material] = []
	var temp_nodes: Array[Node] = []
	var camera := get_viewport().get_camera_3d()
	var quad := QuadMesh.new()
	var canvas_layer := CanvasLayer.new()

	_collect_materials(root, spatial_materials, canvas_materials)

	quad.size = Vector2.ONE * QUAD_SIZE
	if camera:
		for material in spatial_materials:
			var mesh_instance := MeshInstance3D.new()
			mesh_instance.mesh = quad
			mesh_instance.material_override = material
			mesh_instance.position = Vector3(0.0, 0.0, -DISTANCE_FROM_CAMERA)
			camera.add_child(mesh_instance)
			temp_nodes.append(mesh_instance)
	else:
		push_warning("ShaderWarmup: no current Camera3D, skipping 3D materials")

	canvas_layer.layer = CANVAS_LAYER_INDEX
	add_child(canvas_layer)
	temp_nodes.append(canvas_layer)
	for material in canvas_materials:
		var rect := ColorRect.new()
		rect.size = Vector2.ONE * 4.0
		rect.material = material
		canvas_layer.add_child(rect)

	for i in frames_to_render:
		await RenderingServer.frame_post_draw

	if camera and warm_up_light_setups:
		await _warm_up_light_setups(root, camera)

	for node in temp_nodes:
		node.queue_free()

	print("Shaders preloaded")

func _warm_up_light_setups(root: Node, camera: Camera3D) -> void:
	var sources := _distinct_lights(root)
	var setups: Array = [sources]
	for source in sources:
		if source.shadow_enabled and sources.size() > 1:
			setups.append([source])
	for setup in setups:
		var lights: Array[Light3D] = []
		for source in setup:
			var light := _make_warmup_light(source)
			camera.add_child(light)
			lights.append(light)
		for i in frames_to_render:
			await RenderingServer.frame_post_draw
		for light in lights:
			light.queue_free()

func _distinct_lights(root: Node) -> Array[Light3D]:
	var by_setup := {}
	for node in root.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		var setup := "%s|%s|%s" % [light.get_class(), light.shadow_enabled, light.light_projector != null]
		var omni := light as OmniLight3D
		if omni:
			setup += "|%d" % omni.omni_shadow_mode
		if not by_setup.has(setup):
			by_setup[setup] = light
	var result: Array[Light3D] = []
	result.assign(by_setup.values())
	return result

func _make_warmup_light(source: Light3D) -> Light3D:
	var light := source.duplicate(0) as Light3D
	for child in light.get_children():
		child.free()
	light.visible = true
	light.top_level = false
	light.transform = Transform3D.IDENTITY
	var omni := light as OmniLight3D
	if omni:
		omni.omni_range = maxf(omni.omni_range, WARMUP_LIGHT_MIN_RANGE)
	var spot := light as SpotLight3D
	if spot:
		spot.spot_range = maxf(spot.spot_range, WARMUP_LIGHT_MIN_RANGE)
		spot.spot_angle = maxf(spot.spot_angle, WARMUP_SPOT_MIN_ANGLE)
	return light

# Collects materials from every node under root, hidden ones included
func _collect_materials(root: Node, spatial: Array[Material], canvas: Array[Material]) -> void:
	var seen := _drawn_materials.duplicate()
	for node in root.find_children("*", "", true, false):
		if node is GeometryInstance3D:
			_add_geometry_materials(node as GeometryInstance3D, spatial, canvas, seen)
		elif node is CanvasItem:
			_add_material((node as CanvasItem).material, spatial, canvas, seen)
		if node is Interactable:
			_add_material((node as Interactable).outline_material, spatial, canvas, seen)
	for material in extra_materials:
		_add_material(material, spatial, canvas, seen)

func _add_geometry_materials(geometry: GeometryInstance3D, spatial: Array[Material], canvas: Array[Material], seen: Dictionary) -> void:
	_add_material(geometry.material_override, spatial, canvas, seen)
	_add_material(geometry.material_overlay, spatial, canvas, seen)
	var mesh_instance := geometry as MeshInstance3D
	if mesh_instance and mesh_instance.mesh:
		for surface in mesh_instance.mesh.get_surface_count():
			_add_material(mesh_instance.get_active_material(surface), spatial, canvas, seen)

# Adds the material (and its next_pass chain) to the list matching its kind.
func _add_material(material: Material, spatial: Array[Material], canvas: Array[Material], seen: Dictionary) -> void:
	while material:
		var shader_material := material as ShaderMaterial
		var key: Variant = material
		if shader_material:
			key = shader_material.shader
		if not seen.has(key):
			seen[key] = true
			match _get_kind(material):
				MaterialKind.SPATIAL:
					spatial.append(material)
				MaterialKind.CANVAS:
					canvas.append(material)
		material = material.next_pass

# Particle, sky and fog materials can't be drawn on a quad or rect, so they are skipped
func _get_kind(material: Material) -> MaterialKind:
	var shader_material := material as ShaderMaterial
	if shader_material:
		if shader_material.shader == null:
			return MaterialKind.NONE
		match shader_material.shader.get_mode():
			Shader.MODE_SPATIAL:
				return MaterialKind.SPATIAL
			Shader.MODE_CANVAS_ITEM:
				return MaterialKind.CANVAS
		return MaterialKind.NONE
	if material is BaseMaterial3D:
		return MaterialKind.SPATIAL
	if material is CanvasItemMaterial:
		return MaterialKind.CANVAS
	return MaterialKind.NONE
