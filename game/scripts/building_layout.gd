extends RefCounted

const REVISION := 3
const HEIGHT := 4.2

# Canonical room coordinates are kept for narrative data; the constructed floor
# now occupies x[-8,8], z[-14,10], directly over the ground-floor footprint.
static func upper_point(point: Vector3) -> Vector3:
	return Vector3(point.x * 0.8, point.y, -point.z - 40.0)

static func upper_legacy(point: Vector3) -> Vector3:
	return Vector3(point.x / 0.8, point.y, -point.z - 40.0)

static func migrate(point: Vector3) -> Vector3:
	if point.y > 3.5 and point.z < -25 and point.x >= -10:
		return upper_point(point)
	if point.x < -10:
		return Vector3(-9.7, 4.25, -9) if point.y > 2 else Vector3(-9.7, 0.05, 1)
	if point.z < -16 and point.y > 0.3:
		return Vector3(0, 4.25, -12.5) if point.y > 3 else Vector3(0, 2.15, -23.2)
	return point

# O 3º andar ficava num bolsão em x = 160. Checkpoint salvo lá volta na mesma
# sala, agora em cima do 2º andar; fora daquele bolsão nada muda.
static func research_point(point: Vector3) -> Vector3:
	if point.x < 140 or point.x > 180 or absf(point.z) > 20: return point
	var local := point - Vector3(160, 0, 0)
	if local.z > 7.9: return Vector3(-8.8, 4.25, -6.6)
	# O RH encurtou e os móveis mudaram: um ponto livre dentro dele.
	if local.x < -1.5 and local.z > -5: return Vector3(-3.6, 8.45, 0.2)
	return Vector3(local.x, 8.45, local.z)
