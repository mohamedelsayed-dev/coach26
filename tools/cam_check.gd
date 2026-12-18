extends SceneTree
## Verifies the broadcast-camera framing against the measured reference:
## body height median 27.78% of screen (P05-P95 23.33-31.94), horizontal centre
## 43.67% (P05-P95 41.56-46.02), reference head y 44.7%, feet y 73.2% at 1280x720.

const CAM_HFOV := 90.0
const CAM_ARM := 5.05
const CAM_HEIGHT := 2.70
const CAM_PITCH := 13.5
const CAM_SIDE := 0.63

var _cam: Camera3D
var _w := 1280.0
var _h := 720.0

func _initialize() -> void:
	get_root().size = Vector2i(1280, 720)
	var vp: Vector2 = Vector2(get_root().size)
	_w = vp.x
	_h = vp.y
	var aspect: float = _w / _h
	var vfov: float = 2.0 * rad_to_deg(atan(tan(deg_to_rad(CAM_HFOV * 0.5)) / aspect))
	_cam = Camera3D.new()
	_cam.fov = vfov
	_cam.keep_aspect = Camera3D.KEEP_HEIGHT
	_cam.near = 0.1
	_cam.far = 400.0
	get_root().add_child(_cam)
	var p := deg_to_rad(CAM_PITCH)
	var pos := Vector3(CAM_SIDE, CAM_HEIGHT, CAM_ARM)
	var fwd := Vector3(0, -sin(p), -cos(p))
	print("viewport %.0fx%.0f aspect %.4f vfov %.3f" % [_w, _h, aspect, vfov])
	_run.call_deferred()

func _run() -> void:
	var p := deg_to_rad(CAM_PITCH)
	var pos := Vector3(CAM_SIDE, CAM_HEIGHT, CAM_ARM)
	var fwd := Vector3(0, -sin(p), -cos(p))
	_cam.global_transform = Transform3D(Basis(), pos)
	_cam.look_at(pos + fwd * 10.0, Vector3.UP)
	var head: Vector2 = _cam.unproject_position(Vector3(0, 1.8, 0))
	var feet: Vector2 = _cam.unproject_position(Vector3(0, 0, 0))
	print("head y %.2f%%  feet y %.2f%%  body %.2f%%  centre x %.2f%%" % [
		head.y / _h * 100.0, feet.y / _h * 100.0,
		abs(feet.y - head.y) / _h * 100.0, head.x / _w * 100.0])
	quit()
