extends Node3D

const CarScript = preload("res://scripts/car_controller.gd")
var player: PMARCar
var hud: CanvasLayer
var speed_label: Label
var quality_label: Label

func _ready() -> void:
	_setup_environment()
	_build_world()
	_spawn_player()
	_build_hud()

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		speed_label.text = "%03d KM/H" % int(absf(player.speed) * 3.6)
		quality_label.text = "PMAR WORLD  |  HIGH QUALITY TARGET"

func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12,0.25,0.39)
	sky_mat.sky_horizon_color = Color(0.64,0.75,0.81)
	sky_mat.ground_bottom_color = Color(0.12,0.15,0.16)
	sky_mat.ground_horizon_color = Color(0.45,0.52,0.53)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ssr_enabled = true
	env.ssil_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 180.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)

func _build_world() -> void:
	var ground_mat := _mat(Color(0.16,0.22,0.18),0.96,0.0)
	var ground_body := StaticBody3D.new()
	ground_body.name = "TerrainCollision"
	var ground_shape := CollisionShape3D.new()
	var ground_box := BoxShape3D.new()
	ground_box.size = Vector3(900,1,900)
	ground_shape.shape = ground_box
	ground_shape.position = Vector3(0,-0.65,0)
	ground_body.add_child(ground_shape)
	add_child(ground_body)
	var ground := _box(Vector3(900,1,900),Vector3(0,-0.65,0),ground_mat)
	ground.name = "TerrainBase"
	# Broad avenues and smaller cross streets
	for i in range(-4,5):
		_add_road(Vector3(i*100.0, -0.08, 0), Vector3(18,0.16,850))
		_add_road(Vector3(0, -0.08, i*100.0), Vector3(850,0.16,18))
	# City blocks with varied building silhouettes and lit window bands
	for ix in range(-4,5):
		for iz in range(-4,5):
			if ix == 0 and iz == 0:
				continue
			var center := Vector3(ix*100.0,0,iz*100.0)
			for q in range(3):
				var offset := Vector3(randf_range(-27,27),0,randf_range(-27,27))
				var w := randf_range(18, thirty())
				var d := randf_range(18, thirty())
				var h := randf_range(18,72)
				_add_building(center+offset,w,d,h)
	# Distant hills
	var hill_mat := _mat(Color(0.17,0.27,0.23),1.0,0.0)
	for i in range(32):
		var a := TAU*float(i)/32.0
		var hill := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 2.0
		cone.bottom_radius = randf_range(32,58)
		cone.height = randf_range(45,90)
		hill.mesh = cone
		hill.position = Vector3(cos(a)*420.0, cone.height*0.5-3.0, sin(a)*420.0)
		hill.material_override = hill_mat
		add_child(hill)

func thirty() -> float:
	return 34.0

func _add_road(pos: Vector3, size: Vector3) -> void:
	var road := _box(size,pos,_mat(Color(0.075,0.085,0.095),0.88,0.02))
	road.name = "Asphalt"
	var is_x := size.x > size.z
	var line_mat := _mat(Color(0.86,0.83,0.72),0.7,0.0)
	var length := size.x if is_x else size.z
	for n in range(-int(length/2.0)+8, int(length/2.0)-8, 15):
		var dash_size := Vector3(4,0.025,0.16) if is_x else Vector3(0.16,0.025,4)
		var dash_pos := pos + (Vector3(n,0.1,0) if is_x else Vector3(0,0.1,n))
		_box(dash_size,dash_pos,line_mat)

func _add_building(center: Vector3, width: float, depth: float, height: float) -> void:
	var palette := [Color(0.34,0.39,0.42),Color(0.48,0.46,0.41),Color(0.29,0.35,0.39),Color(0.53,0.51,0.46)]
	var base := _mat(palette[randi_range(0,palette.size()-1)],0.72,0.18)
	var building := _box(Vector3(width,height,depth),center+Vector3(0,height/2.0,0),base)
	building.name = "Building"
	var trim := _mat(Color(0.12,0.16,0.18),0.48,0.35)
	_box(Vector3(width+0.5,0.55,depth+0.5),center+Vector3(0,height+0.25,0),trim)
	var glass := _mat(Color(0.07,0.17,0.22),0.18,0.52)
	glass.emission_enabled = true
	glass.emission = Color(0.08,0.12,0.15)
	glass.emission_energy_multiplier = 0.18
	for floor in range(1,int(height/4.0)):
		var y := center.y+floor*4.0
		for col in range(maxi(1,int(width/5.0))):
			var x := center.x-width/2.0+2.5+col*5.0
			_box(Vector3(2.6,2.2,0.08),Vector3(x,y,center.z-depth/2.0-0.05),glass)
		_box(Vector3(0.08,2.2,2.6),Vector3(center.x+width/2.0+0.05,y,center.z),glass)
	# Rooftop mechanical units
	var roof_mat := _mat(Color(0.19,0.23,0.25),0.7,0.25)
	_box(Vector3(width*0.32,1.5,depth*0.3),center+Vector3(width*0.2,height+1.0,depth*0.15),roof_mat)

func _spawn_player() -> void:
	player = CarScript.new()
	player.name = "PlayerCar"
	player.position = Vector3(0,1.1,0)
	add_child(player)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var panel := PanelContainer.new()
	panel.position = Vector2(24,22)
	panel.add_theme_stylebox_override("panel",_panel_style())
	hud.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",5)
	panel.add_child(column)
	quality_label = Label.new()
	quality_label.text = "PMAR WORLD"
	quality_label.add_theme_font_size_override("font_size",18)
	column.add_child(quality_label)
	speed_label = Label.new()
	speed_label.text = "000 KM/H"
	speed_label.add_theme_font_size_override("font_size",26)
	column.add_child(speed_label)
	var help := Label.new()
	help.text = "WASD: رانندگی   |   Space: ترمز دستی"
	help.position = Vector2(24, get_viewport().get_visible_rect().size.y-48)
	hud.add_child(help)

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025,0.055,0.075,0.88)
	style.border_color = Color(0.3,0.75,0.9,0.8)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _box(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = pos
	mesh.material_override = material
	add_child(mesh)
	return mesh

func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
