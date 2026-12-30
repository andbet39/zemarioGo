class_name AnotherNight
extends Prologue
## Fra l'alba e il gioco: una riga, poi si è di nuovo accanto al fuoco, di notte.


func lines() -> Array[String]:
	return ["Poi venne un'altra notte, come deve essere."]


func proceed() -> void:
	RoomManager.start_from_save()
