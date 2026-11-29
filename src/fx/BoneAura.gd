class_name BoneAura
extends Node3D
## Particle aura driven by a character's bones: emitters ride the hands, head, spine and feet
## of the animated skeleton, so the glow follows every swing instead of floating around a box.

var model: CharModel
var bones: Array = ["Head", "LeftHand", "RightHand", "Spine2", "LeftFoot", "RightFoot"]
var _emitters: Array = []


func setup(m: CharModel, color: Color, per_bone: int = 7, size: float = 0.16, life: float = 0.9, bone_list: Array = []) -> void:
	model = m
	if bone_list.size() > 0:
		bones = bone_list
	top_level = true
	global_transform = Transform3D.IDENTITY
	for b in bones:
		var e := Fx.emitter(color, per_bone, life, size, 0.12 * m.height / 1.8, 0.7)
		add_child(e)
		_emitters.append(e)


func set_emitting(on: bool) -> void:
	for e in _emitters:
		e.emitting = on


func _process(_delta: float) -> void:
	if model == null or not is_instance_valid(model):
		return
	for i in _emitters.size():
		_emitters[i].global_position = model.bone_pos(bones[i], 0.3 + 0.12 * i)
