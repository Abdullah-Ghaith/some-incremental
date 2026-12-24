@tool
class_name SkillData
extends Resource
## Everything about one skill. Never changes while the game runs.

## What the skill improves. Only add new ones at the END: files save the number.
enum Stat { NONE, DRIFT_ANGLE, BOOST, MAX_SPEED }

@export var id : String               # used by saves, so never change it
@export var title : String
@export_multiline var description : String
@export var icon : Texture2D
@export var costs : Array[int] = [10, 20, 30]   # one per rank

@export_group("Effect")
@export var stat : Stat = Stat.NONE
@export var flat_per_rank := 0.0      # 1 = +1 per rank
@export var percent_per_rank := 0.0   # 0.5 = +50% per rank


func max_rank() -> int:
	return costs.size()
