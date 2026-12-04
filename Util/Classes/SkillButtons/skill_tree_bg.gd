class_name SkillTreeBackground
extends ColorRect
## Put on the ColorRect that has dust_nebula.gdshader as its material.
## Call pulse_at_node(button) when a skill is bought, and
## pulse_at_node(button, true) when that buy reaches max rank (adds a ring).
## Quick buys stack: each adds glow on top of whatever is still fading.

const MAX_PULSES := 8  # must match the array size in the shader

## Glow added by one unlock. Stacked glow is capped by the shader's max_glow.
@export var glow_per_unlock := 1.0
## Roughly how long one unlock's glow takes to fade, in seconds.
@export var glow_fade_time := 1.6
## How long the max-rank ring takes to spread out, in seconds.
@export var ring_time := 1.4

# One entry per active pulse: x, y = origin (0-1), z = glow, w = ring progress.
var _pulses: Array[Vector4] = []

## strength scales the glow (1 = a full unlock, 0.3 = a gentle flicker).
func pulse_at_node(node: Control, max_rank := false, strength := 1.0) -> void:
	var r := get_global_rect()
	pulse_at((node.get_global_rect().get_center() - r.position) / r.size, max_rank, strength)

## origin is 0-1 across this rect (0,0 = top left).
func pulse_at(origin: Vector2, max_rank := false, strength := 1.0) -> void:
	if _pulses.size() >= MAX_PULSES:
		_pulses.pop_front()  # oldest one is nearly faded anyway
	_pulses.append(Vector4(origin.x, origin.y, glow_per_unlock * strength, 0.001 if max_rank else 0.0))

func _process(delta: float) -> void:
	# Exponential fade: drops to ~5% after glow_fade_time.
	var fade := exp(-3.0 * delta / glow_fade_time)
	for i in range(_pulses.size() - 1, -1, -1):
		var p := _pulses[i]
		p.z *= fade
		if p.w > 0.0:
			p.w += delta / ring_time
			if p.w >= 1.0:
				p.w = 0.0
		if p.z < 0.01 and p.w == 0.0:
			_pulses.remove_at(i)
		else:
			_pulses[i] = p
	_upload()

func _upload() -> void:
	var arr := PackedVector4Array()
	arr.resize(MAX_PULSES)  # unused slots stay zero = no effect
	for i in _pulses.size():
		arr[i] = _pulses[i]
	(material as ShaderMaterial).set_shader_parameter("pulses", arr)
