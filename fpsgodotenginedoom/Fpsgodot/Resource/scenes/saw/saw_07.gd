extends StaticBody3D

var used: bool = false

func _on_body_entered(body):
	if body.is_in_group("Player") and not used:
		used = true
		$AnimationPlayer.play("Fire")
		await $AnimationPlayer.animation_finished
		queue_free()

#nofunciona
