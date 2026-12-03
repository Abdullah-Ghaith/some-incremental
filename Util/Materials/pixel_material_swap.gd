@tool
extends EditorScenePostImport
## Runs when a model is (re)imported. Replaces each Kenney material, by name,
## with one of our pixel materials. Set it as "Import Script" on the models.

const SWAPS := {
	# Kenney material name : our material
	"stone": "res://Util/materials/stone_brick.tres",
	#"rock": "res://Util/materials/stone_brick.tres",
	#"dirt": "res://Util/materials/stone_rough.tres",
	#"grass": "res://Util/materials/grass.tres",
	#"woodBark": "res://Util/materials/wood.tres",
	#"wood": "res://Util/materials/wood.tres",
}

func _post_import(scene: Node) -> Object:
	_swap(scene)
	return scene

func _swap(node: Node) -> void:
	if node is MeshInstance3D and node.mesh:
		var mesh: Mesh = node.mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i)
			var key := mat.resource_name if mat else ""
			if SWAPS.has(key):
				mesh.surface_set_material(i, load(SWAPS[key]))
			else:
				print("pixel_material_swap: no swap for material '%s' in %s" % [key, get_source_file()])
	for child in node.get_children():
		_swap(child)
