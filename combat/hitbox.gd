class_name Hitbox
extends Area2D
## A HITBOX is "my attack hurts here". It's an invisible area attached to a
## weapon. While "active" it checks which HURTBOXES it overlaps and hits them.
##
## Each swing can hit each target only once (otherwise one swing would
## hit 6 times: once per frame).
##
## The target decides what happened and answers with a word:
##   "hit"       - it took damage
##   "deflected" - it deflected our attack (bad news for us!)
##   "dodged"    - it was invincible (dodging)
## We announce the answer with the "hit_landed" signal, so the attacker can react.

signal hit_landed(target: Node, result: String)

@export var damage: float = 10.0
@export var posture_damage: float = 10.0
## Unblockable attacks can't be deflected, only dodged (Sekiro's "perilous" attacks).
var unblockable: bool = false

var active: bool = false
var attacker: Node  # who is swinging this (the scene's root node)
var _already_hit: Array[Node] = []


func _ready() -> void:
	attacker = owner
	monitorable = false  # nobody needs to detect a hitbox; it does the detecting


## Call when the dangerous part of a swing begins.
func start() -> void:
	active = true
	_already_hit.clear()


## Call when the dangerous part of a swing ends.
func stop() -> void:
	active = false


func _physics_process(_delta: float) -> void:
	if not active:
		return
	for area in get_overlapping_areas():
		if area is Hurtbox and area.entity != attacker and not _already_hit.has(area.entity):
			_already_hit.append(area.entity)
			var result: String = area.entity.receive_hit(self)
			hit_landed.emit(area.entity, result)
			if not active:
				return  # the attacker reacted (e.g. got deflected) and stopped this swing
