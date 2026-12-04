@tool
class_name VoidVolume
extends MeshInstance3D
## Dithered fade-to-black box for cave openings. Add a MeshInstance3D, give it
## this script, then move / rotate / SCALE it so it plugs the opening and sticks
## out the far side. Everything seen through it fades to black with depth.
## Tweak the look on the material (fade_length, bands, pixel_size, colour).
## Volumes made in the same scene share one material, so one tweak changes them
## all; use "Make Unique" on one to give it its own look.

const SHADER := preload("void_volume.gdshader")
static var _shared: ShaderMaterial


func _init() -> void:
	# Also runs when the script is attached to a node already in the scene
	# (where _ready doesn't), so the volume shows in the editor right away.
	# Deferred so a saved scene's own values are loaded first.
	_setup.call_deferred()


func _ready() -> void:
	_setup()


func _setup() -> void:
	# The shader assumes a 1x1x1 box; size it with the node's scale instead.
	if not (mesh is BoxMesh) or (mesh as BoxMesh).size != Vector3.ONE:
		var box := BoxMesh.new()
		box.size = Vector3.ONE
		mesh = box
	if material_override == null:
		if _shared == null:
			_shared = ShaderMaterial.new()
			_shared.shader = SHADER
		material_override = _shared
	# Darkness shouldn't cast shadows.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
