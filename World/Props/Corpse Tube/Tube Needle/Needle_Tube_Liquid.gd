class_name Needle_Tube_Liquid
extends MeshInstance3D


func change_liquid(color : Color, rim_gradient : GradientTexture2D) -> void:
	var shader_material = get_surface_override_material(1) as ShaderMaterial
	shader_material.set_shader_parameter("liquid_surface_color",color)
	shader_material.set_shader_parameter("liquid_rim_gradient",rim_gradient)
