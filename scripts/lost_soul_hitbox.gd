extends Area3D


func take_damage(amount: int) -> void:
	var damageable := get_parent()
	print("Opa")
	if damageable != null and damageable.has_method("take_damage"):
		damageable.call("take_damage", amount)
