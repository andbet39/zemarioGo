class_name CityRoom
extends Room
## Una stanza della città sommersa: si guarda da più lontano, perché si deve vedere dove arriverà l'acqua, e accanto
## ai cuori c'è l'indicatore. Il nodo Acqua fa il resto.

const VIEW := Vector2(25.0, -2.2)
const WIDE_VIEW := Vector2(31.0, -4.2)
const LOOK_SECONDS := 2.6


func _ready() -> void:
	super()
	RoomManager.room_changed.connect(_settle.unbind(1))
	($Acqua as Water).moved.connect(_watch_the_water.unbind(1))
	# La stanza si vede già sotto il velo che si alza: la vista giusta serve da subito.
	if RoomManager.camera != null:
		_settle()


func _settle() -> void:
	RoomManager.camera.set_view(VIEW.x, VIEW.y)
	RoomManager.camera.snap()
	RoomManager.hud.show_gauge(true)


## A ogni rintocco ci si allontana: si vede tutta l'acqua che si muove.
func _watch_the_water() -> void:
	RoomManager.camera.glance(WIDE_VIEW.x, WIDE_VIEW.y, LOOK_SECONDS)
