extends Node

const SnowballScript = preload("res://scripts/snowball.gd")

var _idle: Array[Area3D] = []


func acquire(host: Node) -> Area3D:
	var ball: Area3D = null
	while not _idle.is_empty() and ball == null:
		var candidate: Area3D = _idle.pop_back()
		if is_instance_valid(candidate):
			ball = candidate
	if ball == null:
		ball = SnowballScript.new()
	if ball.get_parent() != host:
		if ball.get_parent() != null:
			ball.get_parent().remove_child(ball)
		host.add_child(ball)
	if ball.has_method("reactivate"):
		ball.call("reactivate")
	return ball


func release(ball: Area3D) -> void:
	if ball == null or not is_instance_valid(ball):
		return
	if ball.has_method("deactivate"):
		ball.call("deactivate")
	if ball.get_parent() != self:
		if ball.get_parent() != null:
			ball.get_parent().remove_child(ball)
		add_child(ball)
		# Reparenting during a physics callback is deferred by the caller.
	if not _idle.has(ball):
		_idle.append(ball)
