extends RefCounted
## Acceleration, braking and reversal are independent of screen coordinates.
var velocity := 0.0
var remainder := 0.0
var facing := 1.0

func tick(delta: float, desired: float) -> int:
	if delta <= 0 or not is_finite(delta): return 0
	var target := desired
	if absf(velocity) > 1 and signf(velocity) != signf(desired): target = 0
	velocity = move_toward(velocity,target,(150 if target != 0 else 210)*delta)
	if absf(velocity) > 1: facing = signf(velocity)
	remainder += velocity*delta
	var pixels := int(remainder)
	remainder -= pixels
	return pixels

func stop() -> void:
	velocity = 0
	remainder = 0
