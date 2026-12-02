extends Node
class_name Corpse_Selection

enum gender_enum {Male, Female}

@export var male_head : MeshInstance3D
@export var male_body : MeshInstance3D
@export var male_textures : Array[SurfaceData]

@export var male_explotion_body : MeshInstance3D
@export var male_textures_bloody : Array[SurfaceData]

@export var male_hair : Array[MeshInstance3D]

@export var female_head : MeshInstance3D
@export var female_body : MeshInstance3D
@export var female_explotion_body : MeshInstance3D
@export var female_hair : Array[MeshInstance3D]
@export var female_textures : Array[SurfaceData]
@export var female_textures_bloody : Array[SurfaceData]

@export var blood_particle : GPUParticles3D

var current_body_material
var current_head_material

var current_body
var current_head
var current_gender

func _ready():
	
	#EXAMPLE ON HOW TO USE THE BODY CHANGER
	#USE THIS FUNCTION TO CHANGE THE GENDER AND SICKNESS TYPE 
	##TODO WE NEED ANOTHER SICKNESS ENUM WHEN THE BODY IS HEALTHY AND NOT SICK.
	#change_character(gender_enum.Male, SurfaceData.sickness_enum.M)
	
	##USE THIS FUNCTION TO CHANGE THE SICKNESS LEVEL. 1 BEING NOT SICK 0 BEING VERY SICK
	#change_character_sickness_level(1)
	pass

#Please use values between 0 and 1. 0 is infected 1 is healthy
func change_character_sickness_level(sickness_threshold : float):
	if(current_body_material == null || current_head_material == null) : return
	var tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_method(func(value: float):
			current_body_material.set_shader_parameter("blending_threshold", value),
			current_body_material.get_shader_parameter("blending_threshold"), sickness_threshold, 1
	)
	
	tween.tween_method(func(value: float):
			current_head_material.set_shader_parameter("blending_threshold", value),
			current_head_material.get_shader_parameter("blending_threshold"), sickness_threshold, 1
	)

func change_character(gender : gender_enum, sickness : SurfaceData.sickness_enum) -> void:
	female_body.hide()
	female_head.hide()
	male_body.hide()
	male_head.hide()
	female_explotion_body.hide()
	male_explotion_body.hide()
	male_body.set_blend_shape_value(0, 0)
	female_body.set_blend_shape_value(0, 0)
	
	
	current_gender = gender
	
	match gender:
		gender_enum.Female:
			for data in female_textures :
				var body_material = female_body.mesh.surface_get_material(0) as ShaderMaterial
				var head_material = female_head.mesh.surface_get_material(0) as ShaderMaterial
				current_body = female_body
				current_head = female_head
				current_body_material = body_material
				current_head_material = head_material
				if(data.sickness == sickness):
					
					print(body_material)
					body_material.set_shader_parameter("texture_albedo_a",data.healthy_body_texture)
					body_material.set_shader_parameter("texture_albedo_b", data.infected_body_texture)
					
					head_material.set_shader_parameter("texture_albedo_a",data.healthy_head_texture)
					head_material.set_shader_parameter("texture_albedo_b", data.infected_head_texture)
				
			female_body.show()
			female_head.show()
		gender_enum.Male:
			for data in male_textures :
				var body_material = male_body.mesh.surface_get_material(0) as ShaderMaterial
				var head_material = male_head.mesh.surface_get_material(0) as ShaderMaterial
				current_body = male_body
				current_head = male_head
				current_body_material = body_material
				current_head_material = head_material
				if(data.sickness == sickness):
					body_material.set_shader_parameter("texture_albedo_a",data.healthy_body_texture)
					body_material.set_shader_parameter("texture_albedo_b", data.infected_body_texture)
					
					head_material.set_shader_parameter("texture_albedo_a",data.healthy_head_texture)
					head_material.set_shader_parameter("texture_albedo_b", data.infected_head_texture)
			
			male_body.show()
			male_head.show()
	await get_tree().create_timer(3).timeout


func explode_current_body() -> void:
	var bloody_textures : Array[SurfaceData]
	await get_tree().create_timer(4).timeout
	
	var tween = create_tween()
	tween.tween_method(func(value: float):
		current_body.set_blend_shape_value(0, value),
		0.0, 1.0, 3.5
	).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	await tween.finished
	blood_particle.emitting = true
	
	match current_gender:
		gender_enum.Female:
			female_explotion_body.show()
			bloody_textures = female_textures_bloody
		gender_enum.Male:
			bloody_textures = male_textures_bloody
			male_explotion_body.show()
	
	current_body.hide()

	current_head_material.set_shader_parameter("texture_albedo_a", bloody_textures[0].healthy_head_texture)
	current_head_material.set_shader_parameter("texture_albedo_b", bloody_textures[0].infected_head_texture)
	
