class_name ShaderWarmup
extends Node

@export var loading_screen: Control
@export var extra_materials: Array[Material] = []
@export var frames_to_render: int = 3

const QUAD_SIZE := 0.01
const DISTANCE_FROM_CAMERA := 0.5
const CANVAS_LAYER_INDEX := -100

func _ready() -> void:
	if loading_screen:
		loading_screen.visible = true
	await get_tree().process_frame
	await _warm_up()
	if loading_screen:
		loading_screen.visible = false
	queue_free()

func _warm_up() -> void:
	var root: Node = owner if owner else get_tree().current_scene
	var spatial_materials: Array[Material] = []
	var canvas_materials: Array[Material] = []
	var temp_nodes: Array[Node] = []
	var camera := get_viewport().get_camera_3d()
	var quad := QuadMesh.new()
	var canvas_layer := CanvasLayer.new()
	
	_collect_materials(root, spatial_materials, canvas_materials)
	
	quad.size = Vector2.ONE * QUAD_SIZE
	for material in spatial_materials:
		var mesh_instance := MeshInstance3D.new()
		mesh_instance.mesh = quad
		mesh_instance.material_override = material
		mesh_instance.position = Vector3(0.0, 0.0, -DISTANCE_FROM_CAMERA)
		camera.add_child(mesh_instance)
		temp_nodes.append(mesh_instance)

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

	for node in temp_nodes:
		node.queue_free()
	
	print("Shaders preloaded")

# Collects materials from every node under root, hidden ones included
# (those are the ones that would otherwise compile mid-game when they first appear)
func _collect_materials(root: Node, spatial: Array[Material], canvas: Array[Material]) -> void:
	var seen := {}
	for node in root.find_children("*", "", true, false):
		if node is GeometryInstance3D:
			var geometry := node as GeometryInstance3D
			_add_material(geometry.material_override, spatial, seen)
			_add_material(geometry.material_overlay, spatial, seen)
			var mesh_instance := node as MeshInstance3D
			if mesh_instance and mesh_instance.mesh:
				for surface in mesh_instance.mesh.get_surface_count():
					_add_material(mesh_instance.get_active_material(surface), spatial, seen)
		elif node is CanvasItem:
			_add_material((node as CanvasItem).material, canvas, seen)
		if node is Interactable:
			_add_material((node as Interactable).outline_material, spatial, seen)
	for material in extra_materials:
		var shader_material := material as ShaderMaterial
		if shader_material and shader_material.shader and shader_material.shader.get_mode() == Shader.MODE_CANVAS_ITEM:
			_add_material(material, canvas, seen)
		else:
			_add_material(material, spatial, seen)

func _add_material(material: Material, into: Array[Material], seen: Dictionary) -> void:
	while material:
		var key: Variant = material
		var usable := true
		var shader_material := material as ShaderMaterial
		if shader_material:
			key = shader_material.shader
			usable = shader_material.shader != null and shader_material.shader.get_mode() in [Shader.MODE_SPATIAL, Shader.MODE_CANVAS_ITEM]
		if usable and not seen.has(key):
			seen[key] = true
			into.append(material)
		material = material.next_pass
