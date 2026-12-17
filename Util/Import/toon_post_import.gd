@tool
extends EditorScenePostImport

const TOON := preload("res://AssetsInUse/AssetPacks/kenney_castle-pack/toon_kenney.tres")


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mi.mesh.surface_set_material(i, TOON)
	return scene
