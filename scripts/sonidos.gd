# sonidos.gd
# Autoload "Sonidos": efectos de sonido y musica ambiental GENERADOS POR CODIGO (sin archivos).
# Sirven como audio base hasta que se cambien por sonidos de Freesound / itch.io:
# para reemplazar uno, pon un .wav/.ogg en res://assets/audio/<nombre>.wav (o .ogg) y se usara ese.
#
# Uso:  Sonidos.reproducir(&"golpe")      Sonidos.musica_zona(1)
extends Node

const MEZCLA: int = 22050
const VOCES: int = 10
const NOMBRES: Array[StringName] = [&"salto", &"golpe", &"impacto", &"dash", &"magia", &"dano",
	&"muerte_enemigo", &"recoger", &"cascaron", &"altar", &"portal", &"ui_mover", &"ui_aceptar"]

var _efectos: Dictionary = {}       # StringName -> AudioStream
var _voces: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _musica: AudioStreamPlayer
var _musica_cache: Dictionary = {}  # int -> AudioStreamWAV
var _zona_actual: int = -99
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOCES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = &"Efectos"
		add_child(p)
		_voces.append(p)
	_musica = AudioStreamPlayer.new()
	_musica.bus = &"Musica"
	add_child(_musica)
	for n in NOMBRES:
		_efectos[n] = _cargar_o_generar(n)


func reproducir(nombre: StringName, volumen_db: float = 0.0, variacion_tono: float = 0.08) -> void:
	var s: AudioStream = _efectos.get(nombre, null)
	if s == null:
		return
	var p: AudioStreamPlayer = _voces[_siguiente]
	_siguiente = (_siguiente + 1) % VOCES
	p.stream = s
	p.volume_db = volumen_db
	p.pitch_scale = 1.0 + _rng.randf_range(-variacion_tono, variacion_tono)
	p.play()


## Musica ambiental por zona: -1 = menu, 0..3 = niveles. Generada la primera vez y cacheada.
func musica_zona(zona: int) -> void:
	if zona == _zona_actual and _musica.playing:
		return
	_zona_actual = zona
	var ruta: String = "res://assets/audio/musica_%d.ogg" % zona
	var s: AudioStream = null
	if ResourceLoader.exists(ruta):
		s = load(ruta) as AudioStream
	else:
		if not _musica_cache.has(zona):
			_musica_cache[zona] = _generar_musica(zona)
		s = _musica_cache[zona]
	_musica.stream = s
	_musica.volume_db = -6.0
	_musica.play()


func detener_musica() -> void:
	_musica.stop()
	_zona_actual = -99


# ---------- Sintesis ----------

func _cargar_o_generar(n: StringName) -> AudioStream:
	for ext in [".wav", ".ogg"]:
		var r: String = "res://assets/audio/%s%s" % [n, ext]
		if ResourceLoader.exists(r):
			return load(r) as AudioStream
	return _generar(n)


func _wav(muestras: PackedFloat32Array, bucle: bool = false, frecuencia: int = MEZCLA) -> AudioStreamWAV:
	var datos: PackedByteArray = PackedByteArray()
	datos.resize(muestras.size() * 2)
	for i in muestras.size():
		datos.encode_s16(i * 2, int(clampf(muestras[i], -1.0, 1.0) * 32000.0))
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = frecuencia
	w.stereo = false
	w.data = datos
	if bucle:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = muestras.size()
	return w


# Plantilla: duracion, tono inicial/final (Hz), cantidad de ruido, envolvente (ataque/caida), filtro
func _sintetizar(dur: float, f0: float, f1: float, ruido: float, ataque: float, caida: float,
		filtro: float = 1.0, onda: int = 0, vibrato: float = 0.0) -> PackedFloat32Array:
	var n: int = int(dur * MEZCLA)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var fase: float = 0.0
	var prev: float = 0.0
	for i in n:
		var t: float = float(i) / MEZCLA
		var k: float = float(i) / float(n)
		var f: float = lerpf(f0, f1, k) * (1.0 + vibrato * sin(t * 38.0))
		fase += f / MEZCLA
		var tono: float
		match onda:
			1: tono = 2.0 * absf(2.0 * fmod(fase, 1.0) - 1.0) - 1.0   # triangulo
			2: tono = 1.0 if fmod(fase, 1.0) < 0.5 else -1.0          # cuadrada
			_: tono = sin(fase * TAU)
		var s: float = lerpf(tono, _rng.randf_range(-1.0, 1.0), ruido)
		prev = lerpf(prev, s, filtro)                                  # pasa-bajos simple
		var env: float = minf(1.0, t / maxf(ataque, 0.0005)) * pow(maxf(0.0, 1.0 - k), caida)
		out[i] = prev * env * 0.8
	return out


func _generar(n: StringName) -> AudioStreamWAV:
	_rng.seed = hash(n)
	match n:
		&"salto": return _wav(_sintetizar(0.14, 260.0, 520.0, 0.05, 0.005, 2.0, 0.6, 1))
		&"golpe": return _wav(_sintetizar(0.12, 900.0, 300.0, 0.75, 0.002, 2.5, 0.35))
		&"impacto": return _wav(_sintetizar(0.18, 140.0, 55.0, 0.45, 0.002, 2.0, 0.25))
		&"dash": return _wav(_sintetizar(0.22, 600.0, 180.0, 0.9, 0.02, 1.4, 0.18))
		&"magia": return _wav(_sintetizar(0.45, 180.0, 720.0, 0.15, 0.03, 1.2, 0.45, 1, 0.04))
		&"dano": return _wav(_sintetizar(0.25, 220.0, 70.0, 0.55, 0.002, 1.6, 0.3, 2))
		&"muerte_enemigo": return _wav(_sintetizar(0.5, 320.0, 40.0, 0.6, 0.004, 1.3, 0.22, 2))
		&"recoger": return _wav(_sintetizar(0.2, 660.0, 1320.0, 0.0, 0.005, 1.5, 0.7, 1))
		&"cascaron": return _wav(_sintetizar(0.35, 110.0, 220.0, 0.3, 0.01, 1.5, 0.3, 2))
		&"altar": return _wav(_sintetizar(1.2, 523.0, 523.0, 0.0, 0.02, 1.8, 0.5, 1, 0.01))
		&"portal": return _wav(_sintetizar(0.9, 120.0, 900.0, 0.2, 0.2, 1.0, 0.35, 0, 0.05))
		&"ui_mover": return _wav(_sintetizar(0.05, 880.0, 880.0, 0.0, 0.002, 2.0, 0.6, 1))
		&"ui_aceptar": return _wav(_sintetizar(0.12, 660.0, 990.0, 0.0, 0.003, 1.5, 0.6, 1))
	return _wav(_sintetizar(0.1, 440.0, 440.0, 0.0, 0.01, 2.0))


# Drone ambiental en bucle: acorde menor grave con respiracion lenta + "agua" filtrada.
func _generar_musica(zona: int) -> AudioStreamWAV:
	const FREC: int = 11025
	const DUR: float = 16.0
	var raices: Array[float] = [55.0, 49.0, 65.4, 73.4, 82.4]   # menu, abismo/ruinas... (A1, G1, C2, D2, E2)
	var raiz: float = raices[clampi(zona + 1, 0, raices.size() - 1)]
	var acorde: Array[float] = [1.0, 1.189, 1.498, 2.0]   # menor (zonas oscuras)
	if zona >= 2:
		acorde = [1.0, 1.26, 1.498, 2.0]                     # mayor (algas y superficie: esperanza)
	var n: int = int(DUR * FREC)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	_rng.seed = 777 + zona
	for i in n:
		var t: float = float(i) / FREC
		var s: float = 0.0
		for k in acorde.size():
			# Frecuencias enteras por ciclo de 16 s para que el bucle no "salte"
			var f: float = roundf(raiz * acorde[k] * DUR) / DUR
			var lfo: float = 0.55 + 0.45 * sin(TAU * t * (k + 1) / DUR)
			s += sin(TAU * f * t) * lfo / (k + 1.5)
		prev = lerpf(prev, _rng.randf_range(-1.0, 1.0), 0.04)
		var olas: float = 0.5 + 0.5 * sin(TAU * t * 2.0 / DUR)
		out[i] = (s * 0.32 + prev * 0.5 * olas) * 0.8
	return _wav(out, true, FREC)
