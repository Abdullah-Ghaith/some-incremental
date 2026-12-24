extends Node
## Knows which skills the player owns, sells ranks, and adds up their bonuses.

const FOLDER := "res://Resources/Skills/"

var _skills : Array[SkillData] = []
var _ranks := {}   # skill id -> rank


func _ready() -> void:
	var seen := {}
	for file in ResourceLoader.list_directory(FOLDER):
		var skill := load(FOLDER + file) as SkillData
		if skill == null:
			continue
		if skill.id == "" or seen.has(skill.id):
			push_error("%s needs its own id" % file)
		seen[skill.id] = true
		_skills.append(skill)

func rank(skill: SkillData) -> int:
	return _ranks.get(skill.id, 0)

func is_maxed(skill: SkillData) -> bool:
	return rank(skill) >= skill.max_rank()

## Price of the next rank.
func next_cost(skill: SkillData) -> int:
	if is_maxed(skill):
		return -1
	return skill.costs[rank(skill)]

## Returns false (and changes nothing) if it's maxed or too expensive.
func buy(skill: SkillData) -> bool:
	if is_maxed(skill) or not Wallet.spend(next_cost(skill)):
		return false
	_ranks[skill.id] = rank(skill) + 1
	return true

## The base number with every owned bonus added.
func apply(stat: SkillData.Stat, base: float) -> float:
	var flat := 0.0
	var percent := 0.0
	for skill in _skills:
		if skill.stat == stat:
			flat += skill.flat_per_rank * rank(skill)
			percent += skill.percent_per_rank * rank(skill)
	return (base + flat) * (1.0 + percent)
