extends SceneTree

func _init() -> void:
	print("=== PHYSICS ENGINE ===")
	print("physics_engine=", ProjectSettings.get_setting("physics/3d/physics_engine", "DEFAULT"))
	print("available_3d_servers=", ClassDB.get_inheriters_from_class("PhysicsServer3D"))

	var scene_res := load("res://assets/characters/Character_Soldier.gltf") as PackedScene
	var inst := scene_res.instantiate()
	var skel := _find_skel(inst)
	var anim := _find_anim(inst)
	if skel:
		print("=== SKELETON BONES (%d) ===" % skel.get_bone_count())
		var bones: Array[String] = []
		for i in range(skel.get_bone_count()):
			bones.append(skel.get_bone_name(i))
		print(", ".join(bones))
	if anim:
		var list := anim.get_animation_list()
		print("=== ANIMATIONS (%d) ===" % list.size())
		print(", ".join(list))
	inst.free()
	quit(0)

func _find_skel(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var f := _find_skel(c)
		if f:
			return f
	return null

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var f := _find_anim(c)
		if f:
			return f
	return null
