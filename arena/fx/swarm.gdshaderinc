// Uno sciame: tanti pezzi in un disegno solo, mossi dalla scheda grafica. Il gioco scrive ogni pezzo una volta, quando nasce.
// La matrice di ogni pezzo non è una posizione, è una scheda:
//   colonna 0 la velocità, colonna 1 (nascita, durata, misura), colonna 2 (gravità, freno, giro), colonna 3 il punto di partenza.
// Il colore del pezzo porta la tinta, e nell'alfa un numero a caso.

uniform float now = 0.0;

vec3 swarm_turn(vec3 p, vec3 axis, float angle) {
	return p * cos(angle) + cross(axis, p) * sin(angle) + axis * dot(axis, p) * (1.0 - cos(angle));
}

float swarm_hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

// Dove arriva chi vola, frenato dall'aria.
vec3 swarm_fly(vec3 from, vec3 speed, float gravity, float drag, float age) {
	float k = max(drag, 0.001);
	float eased = (1.0 - exp(-k * age)) / k;
	return from + speed * eased - vec3(0.0, gravity * (age - eased) / k, 0.0);
}

const vec3 SWARM_AWAY = vec3(0.0, 0.0, 50.0);
