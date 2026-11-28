class_name VrRig
extends Node3D

static var instance: VrRig


static func try_start(_viewport: Viewport) -> bool:
	return false


func ui_container(_owner_node: Node) -> Node:
	return null


func ride(_racer: Racer) -> void:
	pass


func stand_at(_pos: Vector3, _yaw: float) -> void:
	pass
