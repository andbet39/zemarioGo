extends MeshInstance3D
## Un segno a terra: si riempie in `seconds` secondi, poi scoppia e sparisce.
## La forma disegnata e quella che colpisce sono la stessa.

signal burst

enum Kind { CERCHIO, CONO, STRISCIA, ANELLO }

const SHADER := preload("res://arena/mark.gdshader")
const NOISE := preload("res://assets/arena/noise.png")
const FADE_SECONDS := 0.22
const HEIGHT := 0.07

var kind: Kind
var at := Vector3.ZERO
var way := Vector3.BACK
## Raggio, o lunghezza della striscia.
var reach := 4.0
## Metà angolo del cono, metà larghezza della striscia, raggio interno dell'anello.
var width := 1.0
var seconds := 1.2
## Quanto resta pericoloso dopo essersi riempito: serve alla carica, che ci passa sopra.
var linger := 0.0
var damage := 2
var time := 0.0
var done := false
var full := false
## Chi si porta dietro il segno mentre si muove, e per quanto tempo.
var follow: Node3D
var follow_seconds := 0.0
## Travolge anche i mostri del boss.
var smash := true
var spent := false

var _look := ShaderMaterial.new()


func _ready() -> void:
	add_to_group("marks")
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_look.shader = SHADER
	_look.set_shader_parameter("noise", NOISE)
	_look.render_priority = -5
	_look.set_shader_parameter("kind", kind)
	_look.set_shader_parameter("reach", reach)
	_look.set_shader_parameter("width", width)
	material_override = _look
	_settle()


func _settle() -> void:
	position = Vector3(at.x, HEIGHT + 0.004 * (get_index() % 5), at.z)
	rotation.y = atan2(way.x, way.z)


func _process(delta: float) -> void:
	time += delta
	_look.set_shader_parameter("now", time)
	if is_instance_valid(follow) and time < follow_seconds and not done:
		at = follow.position
		way = follow.facing
		_settle()
	if done:
		var left := 1.0 - (time - seconds - linger) / FADE_SECONDS
		_look.set_shader_parameter("flash", maxf(left, 0.0))
		_look.set_shader_parameter("fade", maxf(left, 0.0))
		if left <= 0.0:
			queue_free()
		return
	_look.set_shader_parameter("fill", minf(time / seconds, 1.0))
	if time >= seconds and not full:
		full = true
		burst.emit()
	done = time >= seconds + linger


func left() -> float:
	return maxf(seconds - time, 0.0)


## Sparisce senza colpire.
func cancel() -> void:
	queue_free()


## Vero se `point` è dentro il segno; `margin` lo allarga.
func contains(point: Vector3, margin := 0.0) -> bool:
	var away := Vector2(point.x - at.x, point.z - at.z)
	var r := away.length()
	var ahead := away.dot(Vector2(way.x, way.z))
	match kind:
		Kind.CERCHIO:
			return r < reach + margin
		Kind.CONO:
			if r > reach + margin:
				return false
			var angle := absf(Vector2(way.x, way.z).angle_to(away)) if r > 0.01 else 0.0
			return angle < width or (angle - width < PI / 2.0 and r * sin(angle - width) < margin)
		Kind.STRISCIA:
			return absf(away.cross(Vector2(way.x, way.z))) < width + margin and ahead > -margin and ahead < reach + margin
	return r > width - margin and r < reach + margin
