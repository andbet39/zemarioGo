class_name Dawn
extends Prologue
## Fra il finale e la notte: due righe, poi il gioco ricomincia nel bosco, al buio.


func lines() -> Array[String]:
	return ["Arthur aspettò il mattino.", "Il mattino non venne."]


func proceed() -> void:
	RoomManager.start_night()
