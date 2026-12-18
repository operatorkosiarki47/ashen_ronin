class_name Hurtbox
extends Area2D
## A HURTBOX is "I can be hurt here". It's an invisible area around a body.
## It does nothing by itself: hitboxes find it, then call
## receive_hit() on its owner (the Player, an enemy...).

var entity: Node  # the character this hurtbox belongs to


func _ready() -> void:
	entity = owner
	monitoring = false  # hurtboxes don't search for anything; they get found
