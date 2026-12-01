extends RefCounted

const WEST := Vector3(.144,0,-.9896)
const SUN_RADIUS := .028
const SUNSET_HOUR := 18.70
const SUNSET_LEAVE_HOUR := 18.93
const LUNAR_DAYS := 29.53
const INITIAL_PHASE := .42
const PHASE_NAMES := ["New moon","Waxing crescent","First quarter","Waxing gibbous",
	"Full moon","Waning gibbous","Last quarter","Waning crescent"]
const RENDERING = preload("res://scripts/town_sky.gdshader")

static func direction_at(hour: float, horizon_lift: float) -> Vector3:
	var angle := TAU*(hour-12.0)/24.0
	var west := WEST.normalized()
	var noon := west.cross(Vector3.UP)*.58+Vector3.UP*.8146
	return (west*sin(angle)+noon*cos(angle)+Vector3.UP*horizon_lift).normalized()

static func solar_direction(hour: float) -> Vector3:
	return direction_at(hour,.123)

static func sun_horizon_y() -> float:
	return sin(asin(solar_direction(SUNSET_HOUR).y)+2.0*asin(SUN_RADIUS*.5))

static func phase_at(day: float) -> float:
	return fposmod(INITIAL_PHASE+day/LUNAR_DAYS,1.0)

static func lunar_direction(hour: float, phase: float) -> Vector3:
	return direction_at(hour-phase*24.0,.045)


static func phase_name(phase: float) -> String:
	return PHASE_NAMES[posmod(roundi(phase*PHASE_NAMES.size()),PHASE_NAMES.size())]
