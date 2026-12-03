class_name KillZone extends Area3D

signal player_kill(player_team: Enums.Team)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not multiplayer.is_server():   # server is the only judge
		return
	var player : PlayerBase = body.owner

	if player is DummyPlayer:
		player_kill.emit(player.team)
		get_tree().current_scene.remove_child(player)
		return

	if player == null or not player.ragdolled or player.respawner.respawning:
		return
	player_kill.emit(player.team)
	player.respawner.start_respawn.rpc() 
	
