extends RefCounted
## Long Sand: a wide, warm beach with a line of small things the tide left behind.


static func dress(_shore: Shore, nature: Nature) -> void:
	nature.scatter(["shell_fan", "shell_spiral", "shell_cone", "seaweed_a", "shell_fan", "starfish"], 34, Rect2(-8, 3, 16, 3.5),
			func(p: Vector3) -> bool: return absf(p.z - 4.6 - 0.8 * sin(p.x * 0.6)) < 0.5, Vector2(0.7, 1.2))
