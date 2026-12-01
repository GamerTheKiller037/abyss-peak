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
	&"muerte_enemigo", &"recoger", &"cascaron", &"altar", &"portal", &"ui_mover", &"ui_aceptar",
	&"beber", &"frasco_vida", &"frasco_esencia", &"lanzar", &"explosion", &"fragmento", &"remanente"]

var _efectos: Dictionary = {}       # StringName -> AudioStream
var _voces: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _musica: AudioStreamPlayer
var _musica_cache: Dictionary = {}  # int -> AudioStreamWAV
var _zona_actual: int = -99
var _generando: Dictionary = {}
var _tareas: Array[int] = []


func _exit_tree() -> void:
	# Al cerrar el juego, espera a que termine de generarse la musica (evita errores al salir)
	for id in _tareas:
		WorkerThreadPool.wait_for_task_completion(id)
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
## Musica: -1 = menu, 0..3 = niveles. Cada nivel tiene DOS pistas propias que se alternan con un
## fundido cruzado cada ~70 s: un ambiente al estilo del menu (pista 100+zona) y su pieza (pista zona).
## Se generan en segundo plano para no trabar la carga. Un .ogg en res://assets/audio/ las reemplaza.
const SEG_POR_PISTA: float = 72.0

var _musica_b: AudioStreamPlayer
var _lista: Array[int] = []
var _indice_lista: int = 0
var _t_pista: float = 0.0


func musica_zona(zona: int) -> void:
	if zona == _zona_actual and (_musica.playing or not _lista.is_empty()):
		return
	_zona_actual = zona
	_t_pista = 0.0
	_indice_lista = 0
	if zona < 0:
		_lista.assign([zona])
	else:
		_lista.assign([100 + zona, zona])
	_musica.stop()
	if _musica_b != null:
		_musica_b.stop()
	_pedir(_lista[0], true)
	if _lista.size() > 1:
		_pedir(_lista[1], false)   # la segunda se prepara mientras suena la primera


func _ruta_pista(clave: int) -> String:
	if clave >= 100:
		return "res://assets/audio/musica_%d_ambiente.ogg" % (clave - 100)
	return "res://assets/audio/musica_%d.ogg" % clave


func _pedir(clave: int, tocar_al_tener: bool) -> void:
	var ruta: String = _ruta_pista(clave)
	if ResourceLoader.exists(ruta):
		_musica_cache[clave] = load(ruta) as AudioStream
	if _musica_cache.has(clave):
		if tocar_al_tener:
			_tocar(_musica_cache[clave])
		return
	if clave == -1:
		_musica_cache[clave] = _generar_musica(-1)   # el menu (el que te gusto) se queda igual
		if tocar_al_tener:
			_tocar(_musica_cache[clave])
		return
	if _generando.has(clave):
		return
	_generando[clave] = true
	_tareas.append(WorkerThreadPool.add_task(func() -> void:
		var w: AudioStreamWAV = _generar_clave(clave)
		_musica_lista.call_deferred(clave, w)))


func _generar_clave(clave: int) -> AudioStreamWAV:
	if clave >= 100:
		return _generar_ambiente(clave - 100)
	if clave < 0:
		return _generar_musica(clave)
	return _generar_musica_nivel(clave)


func _tocar(s: AudioStream) -> void:
	_musica.stream = s
	_musica.volume_db = -6.0
	_musica.play()


func _musica_lista(clave: int, w: AudioStreamWAV) -> void:
	_musica_cache[clave] = w
	_generando.erase(clave)
	if not _lista.is_empty() and _lista[_indice_lista] == clave and not _musica.playing:
		_tocar(w)


func _process(delta: float) -> void:
	if _lista.size() < 2 or not _musica.playing:
		return
	_t_pista += delta
	if _t_pista < SEG_POR_PISTA:
		return
	var siguiente: int = _lista[(_indice_lista + 1) % _lista.size()]
	if not _musica_cache.has(siguiente):
		return
	# Fundido cruzado de 4 s hacia la otra pista del nivel
	_t_pista = 0.0
	_indice_lista = (_indice_lista + 1) % _lista.size()
	if _musica_b == null:
		_musica_b = AudioStreamPlayer.new()
		_musica_b.bus = &"Musica"
		add_child(_musica_b)
	var saliente: AudioStreamPlayer = _musica
	_musica = _musica_b
	_musica_b = saliente
	_musica.stream = _musica_cache[siguiente]
	_musica.volume_db = -40.0
	_musica.play()
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_musica, "volume_db", -6.0, 4.0)
	tw.tween_property(saliente, "volume_db", -40.0, 4.0)
	tw.chain().tween_callback(saliente.stop)


## Genera una pista sin reproducirla (para pruebas). clave: -1 menu, 0..3 pieza, 100..103 ambiente.
func generar_musica_ya(clave: int) -> AudioStreamWAV:
	if not _musica_cache.has(clave):
		_musica_cache[clave] = _generar_clave(clave)
	return _musica_cache[clave]


func detener_musica() -> void:
	_musica.stop()
	if _musica_b != null:
		_musica_b.stop()
	_lista.clear()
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


# ---------- Efectos "serios" (1-dic): tonos graves, ruido filtrado, metal y cola de reverberacion.
# Nada de ondas cuadradas ni barridos hacia arriba tipo arcade.

func _vacio(dur: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = PackedFloat32Array()
	a.resize(int(dur * MEZCLA))
	return a


## Seno con caida exponencial. f0 -> f1 (glissando), decay = constante de caida en segundos.
func _tono(a: PackedFloat32Array, inicio: float, dur: float, f0: float, f1: float, decay: float,
		vol: float, ataque: float = 0.004) -> void:
	var i0: int = int(inicio * MEZCLA)
	var n: int = int(dur * MEZCLA)
	var fase: float = 0.0
	for i in n:
		if i0 + i >= a.size():
			break
		var t: float = float(i) / MEZCLA
		var f: float = f0 * pow(f1 / f0, float(i) / n)
		fase += f / MEZCLA
		var env: float = minf(1.0, t / ataque) * exp(-t / decay)
		a[i0 + i] += sin(fase * TAU) * env * vol


## Ruido filtrado (pasa-bajos de 2 polos) con corte que va de c0 a c1 (0..1) y envolvente.
func _ruido(a: PackedFloat32Array, inicio: float, dur: float, c0: float, c1: float, ataque: float,
		decay: float, vol: float) -> void:
	var i0: int = int(inicio * MEZCLA)
	var n: int = int(dur * MEZCLA)
	var p1: float = 0.0
	var p2: float = 0.0
	for i in n:
		if i0 + i >= a.size():
			break
		var t: float = float(i) / MEZCLA
		var c: float = lerpf(c0, c1, float(i) / n)
		p1 = lerpf(p1, _rng.randf_range(-1.0, 1.0), c)
		p2 = lerpf(p2, p1, c)
		var env: float = minf(1.0, t / maxf(ataque, 0.0005)) * exp(-t / decay)
		a[i0 + i] += p2 * env * vol * 2.0


## Campana / metal: parciales inarmonicos.
func _metal(a: PackedFloat32Array, inicio: float, base: float, parciales: Array[float], decay: float, vol: float) -> void:
	for k in parciales.size():
		_tono(a, inicio, minf(decay * 5.0, float(a.size()) / MEZCLA - inicio), base * parciales[k],
			base * parciales[k], decay / (1.0 + k * 0.6), vol / (1.0 + k * 0.8), 0.002)


## Reverberacion barata (3 peines con realimentacion): da "peso" y espacio de cueva.
func _reverb(a: PackedFloat32Array, mezcla: float, realim: float = 0.55) -> PackedFloat32Array:
	var cola: int = int(0.35 * MEZCLA)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(a.size() + cola)
	for i in a.size():
		out[i] = a[i]
	var retardos: Array[int] = [int(0.0297 * MEZCLA), int(0.0371 * MEZCLA), int(0.0411 * MEZCLA)]
	var humedo: PackedFloat32Array = PackedFloat32Array()
	humedo.resize(out.size())
	for d in retardos:
		var buf: PackedFloat32Array = PackedFloat32Array()
		buf.resize(out.size())
		for i in out.size():
			var x: float = out[i]
			if i >= d:
				x += buf[i - d] * realim
			buf[i] = x
			humedo[i] += x / 3.0
	var prev: float = 0.0
	for i in out.size():
		prev = lerpf(prev, humedo[i], 0.3)  # cola oscura
		out[i] = out[i] * (1.0 - mezcla * 0.5) + prev * mezcla
	return out


func _final(a: PackedFloat32Array, vol: float = 1.0) -> AudioStreamWAV:
	var pico: float = 0.001
	for x in a:
		pico = maxf(pico, absf(x))
	var g: float = vol * 0.85 / pico
	for i in a.size():
		a[i] *= g
	# micro desvanecido final para que no haga "clic"
	var fin: int = mini(200, a.size())
	for i in fin:
		a[a.size() - 1 - i] *= float(i) / fin
	return _wav(a)


func _generar(n: StringName) -> AudioStreamWAV:
	_rng.seed = hash(n)
	var a: PackedFloat32Array
	match n:
		&"salto":        # impulso en el agua: soplo grave y suave
			a = _vacio(0.22)
			_ruido(a, 0.0, 0.22, 0.05, 0.02, 0.02, 0.07, 0.6)
			_tono(a, 0.0, 0.15, 120.0, 90.0, 0.05, 0.35)
			return _final(_reverb(a, 0.25), 0.55)
		&"golpe":        # tajo: aire cortado, sin pitido
			a = _vacio(0.18)
			_ruido(a, 0.0, 0.18, 0.35, 0.06, 0.015, 0.05, 1.0)
			return _final(a, 0.6)
		&"impacto":      # golpe seco con cuerpo
			a = _vacio(0.3)
			_tono(a, 0.0, 0.3, 95.0, 48.0, 0.07, 1.0, 0.001)
			_ruido(a, 0.0, 0.08, 0.5, 0.1, 0.001, 0.015, 0.8)
			_metal(a, 0.0, 310.0, [1.0, 2.41, 3.9], 0.03, 0.15)
			return _final(_reverb(a, 0.3), 0.9)
		&"dash":         # corriente de agua
			a = _vacio(0.3)
			_ruido(a, 0.0, 0.3, 0.03, 0.12, 0.06, 0.09, 1.0)
			_tono(a, 0.0, 0.25, 70.0, 55.0, 0.1, 0.3, 0.03)
			return _final(a, 0.6)
		&"magia":        # zumbido oscuro + soplo que crece
			a = _vacio(0.7)
			_tono(a, 0.0, 0.7, 73.0, 65.0, 0.35, 0.8, 0.06)
			_tono(a, 0.0, 0.7, 110.0, 98.0, 0.3, 0.4, 0.08)
			_ruido(a, 0.05, 0.5, 0.02, 0.15, 0.25, 0.25, 0.5)
			_metal(a, 0.1, 440.0, [1.0, 1.5, 2.76], 0.2, 0.08)
			return _final(_reverb(a, 0.45), 0.75)
		&"dano":         # golpe sordo al cuerpo
			a = _vacio(0.35)
			_tono(a, 0.0, 0.35, 120.0, 55.0, 0.09, 1.0, 0.001)
			_ruido(a, 0.0, 0.2, 0.25, 0.05, 0.001, 0.05, 0.7)
			return _final(_reverb(a, 0.3), 0.9)
		&"muerte_enemigo":  # chapoteo organico que se apaga
			a = _vacio(0.7)
			_tono(a, 0.0, 0.7, 180.0, 38.0, 0.18, 0.8, 0.002)
			_ruido(a, 0.0, 0.5, 0.15, 0.02, 0.003, 0.12, 0.8)
			for k in 4:
				_tono(a, 0.08 + k * 0.09, 0.08, 260.0 - k * 30.0, 150.0, 0.025, 0.25)  # burbujas
			return _final(_reverb(a, 0.4), 0.85)
		&"recoger":      # tintineo de vidrio, discreto
			a = _vacio(0.4)
			_metal(a, 0.0, 1180.0, [1.0, 1.53, 2.31], 0.09, 0.5)
			return _final(_reverb(a, 0.35), 0.45)
		&"cascaron":     # caparazon que encaja: metal grave
			a = _vacio(0.8)
			_tono(a, 0.0, 0.4, 90.0, 60.0, 0.1, 0.8, 0.001)
			_metal(a, 0.0, 180.0, [1.0, 2.29, 3.71, 5.63], 0.18, 0.6)
			return _final(_reverb(a, 0.4), 0.85)
		&"altar":        # campana profunda
			a = _vacio(2.2)
			_metal(a, 0.0, 110.0, [1.0, 2.0, 2.52, 3.0, 4.2], 0.7, 0.8)
			_tono(a, 0.0, 2.2, 55.0, 55.0, 0.9, 0.4, 0.05)
			return _final(_reverb(a, 0.5, 0.6), 0.8)
		&"portal":       # oleada grave que crece y se va
			a = _vacio(1.4)
			_ruido(a, 0.0, 1.4, 0.01, 0.08, 0.6, 0.6, 1.0)
			_tono(a, 0.0, 1.4, 55.0, 82.0, 0.7, 0.6, 0.5)
			_tono(a, 0.2, 1.2, 110.0, 165.0, 0.5, 0.25, 0.4)
			return _final(_reverb(a, 0.5), 0.75)
		&"ui_mover":     # tic suave
			a = _vacio(0.08)
			_tono(a, 0.0, 0.08, 520.0, 500.0, 0.015, 0.6, 0.001)
			return _final(a, 0.3)
		&"ui_aceptar":   # campanita grave
			a = _vacio(0.5)
			_metal(a, 0.0, 330.0, [1.0, 2.0, 3.01], 0.12, 0.6)
			return _final(_reverb(a, 0.35), 0.45)
		&"beber":        # trago: dos burbujas graves
			a = _vacio(0.45)
			_tono(a, 0.0, 0.12, 140.0, 95.0, 0.04, 0.8, 0.01)
			_tono(a, 0.18, 0.12, 130.0, 85.0, 0.04, 0.8, 0.01)
			_ruido(a, 0.0, 0.4, 0.04, 0.02, 0.05, 0.15, 0.3)
			return _final(a, 0.6)
		&"frasco_vida":  # calido: acorde que se abre
			a = _vacio(1.4)
			for f in [196.0, 246.9, 293.7, 392.0]:
				_tono(a, 0.0, 1.4, f, f, 0.45, 0.4, 0.12)
			_metal(a, 0.05, 784.0, [1.0, 1.5], 0.3, 0.1)
			return _final(_reverb(a, 0.5), 0.7)
		&"frasco_esencia":  # oscuro: grave que desciende y brillo frio
			a = _vacio(1.4)
			_tono(a, 0.0, 1.4, 98.0, 82.0, 0.5, 0.8, 0.15)
			_tono(a, 0.0, 1.4, 146.8, 123.5, 0.45, 0.5, 0.15)
			_metal(a, 0.1, 932.0, [1.0, 1.41, 2.1], 0.35, 0.12)
			return _final(_reverb(a, 0.55), 0.7)
		&"lanzar":
			a = _vacio(0.15)
			_ruido(a, 0.0, 0.15, 0.25, 0.08, 0.02, 0.04, 1.0)
			return _final(a, 0.45)
		&"explosion":    # estallido de tinta bajo el agua
			a = _vacio(1.0)
			_tono(a, 0.0, 1.0, 70.0, 32.0, 0.25, 1.0, 0.002)
			_ruido(a, 0.0, 0.9, 0.2, 0.02, 0.002, 0.2, 1.0)
			return _final(_reverb(a, 0.45), 0.95)
		&"fragmento":    # destello muy suave
			a = _vacio(0.3)
			_metal(a, 0.0, 1568.0, [1.0, 1.5], 0.06, 0.4)
			return _final(_reverb(a, 0.3), 0.3)
		&"remanente":    # recuperar tus fragmentos: campanas que se juntan
			a = _vacio(1.8)
			for k in 4:
				_metal(a, k * 0.07, [261.6, 329.6, 392.0, 523.3][k], [1.0, 2.0, 2.76], 0.5, 0.5)
			return _final(_reverb(a, 0.5, 0.6), 0.8)
	a = _vacio(0.1)
	_tono(a, 0.0, 0.1, 440.0, 440.0, 0.03, 0.5)
	return _final(a, 0.4)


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


# ---------- Musica de cada nivel (1-dic): una pieza distinta por zona ----------
#  0 Refugio en Ruinas: campanas lentas y solemnes sobre un fondo de piedra (re dorico).
#  1 El Abismo: latido grave, tritono oscuro y destellos metalicos lejanos.
#  2 Bosque de Algas: arpegio fluido y suave (sol pentatonico) que mece como las algas.
#  3 La Superficie: coro amplio y una melodia lenta que se abre hacia la luz (mi mayor).
const FREC_MUSICA: int = 11025
const DUR_MUSICA: float = 24.0


func _generar_musica_nivel(zona: int) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9100 + zona * 37
	var n: int = int(DUR_MUSICA * FREC_MUSICA)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var notas: Array = []   # [inicio s, frecuencia, caida s, volumen, timbre]
	var pad: Array[float] = []
	var vol_pad: float = 0.3
	var ruido_vol: float = 0.25
	var latido: bool = false
	match zona:
		0:
			pad = [73.4, 110.0, 146.8]
			var escala: Array[float] = [293.7, 329.6, 349.2, 392.0, 440.0, 493.9, 523.3]
			var t: float = 0.0
			while t < DUR_MUSICA - 0.5:
				notas.append([t, escala[rng.randi_range(0, 4)], 2.2, 0.32, 1])
				t += [1.5, 1.5, 3.0][rng.randi_range(0, 2)]
			for k in 3:
				notas.append([k * 8.0, 73.4, 5.0, 0.55, 1])   # campana grave
		1:
			pad = [41.2, 58.3]   # tritono
			vol_pad = 0.35
			ruido_vol = 0.4
			latido = true
			for k in 7:
				notas.append([rng.randf_range(0.0, DUR_MUSICA - 1.0), rng.randf_range(900.0, 1600.0), 1.6, 0.12, 2])
		2:
			pad = [98.0, 146.8, 196.0]
			vol_pad = 0.22
			var penta: Array[float] = [392.0, 440.0, 493.9, 587.3, 659.3, 784.0]
			var patron: Array[int] = [0, 2, 4, 3, 1, 3, 5, 2]
			for k in int(DUR_MUSICA / 0.375):
				var idx: int = patron[k % patron.size()]
				if k % 16 >= 12:
					idx = maxi(0, idx - 1)
				notas.append([k * 0.375, penta[idx] * (0.5 if (k / 32) % 2 == 1 else 1.0), 0.9, 0.16, 0])
		_:
			pad = [82.4, 123.5, 164.8, 207.7, 246.9]
			vol_pad = 0.26
			ruido_vol = 0.15
			var mel: Array[float] = [329.6, 415.3, 493.9, 440.0, 415.3, 370.0, 329.6, 370.0, 415.3, 493.9, 554.4, 493.9]
			for k in mel.size():
				notas.append([k * 2.0, mel[k], 2.6, 0.26, 0])
	# Fondo: pad con frecuencias enteras por ciclo (bucle sin saltos) y respiracion lenta
	var prev: float = 0.0
	for i in n:
		var t: float = float(i) / FREC_MUSICA
		var sp: float = 0.0
		for k in pad.size():
			var f: float = roundf(pad[k] * DUR_MUSICA) / DUR_MUSICA
			var lfo: float = 0.6 + 0.4 * sin(TAU * t * (k + 1) / DUR_MUSICA + k)
			sp += sin(TAU * f * t) * lfo / (k + 1.2)
			if zona == 3:  # "coro": segunda voz desafinada apenas
				sp += sin(TAU * (f + 2.0 / DUR_MUSICA * 3.0) * t) * lfo / (k + 1.2) * 0.6
		prev = lerpf(prev, rng.randf_range(-1.0, 1.0), 0.03)
		var olas: float = 0.5 + 0.5 * sin(TAU * t * 3.0 / DUR_MUSICA)
		var s2: float = sp * vol_pad + prev * ruido_vol * olas
		if latido:
			var fase_l: float = fmod(t, 1.6)
			for golpe in [0.0, 0.28]:
				var dt: float = fase_l - golpe
				if dt >= 0.0 and dt < 0.35:
					s2 += sin(TAU * 46.0 * dt) * exp(-dt / 0.07) * 0.6
		out[i] = s2
	# Notas (con la cola "envuelta" al principio para que el bucle sea continuo)
	for nota in notas:
		var i0: int = int(float(nota[0]) * FREC_MUSICA)
		var f: float = float(nota[1])
		var caida: float = float(nota[2])
		var vol: float = float(nota[3])
		var timbre: int = int(nota[4])
		var largo: int = int(caida * 4.0 * FREC_MUSICA)
		for j in largo:
			var t2: float = float(j) / FREC_MUSICA
			var env: float = minf(1.0, t2 / (0.08 if timbre == 0 else 0.004)) * exp(-t2 / caida)
			var v: float = sin(TAU * f * t2)
			if timbre == 1:    # campana: parciales inarmonicos
				v += 0.5 * sin(TAU * f * 2.76 * t2) * exp(-t2 / (caida * 0.4)) + 0.3 * sin(TAU * f * 5.4 * t2) * exp(-t2 / (caida * 0.2))
			elif timbre == 2:  # destello metalico
				v = sin(TAU * f * t2) + 0.6 * sin(TAU * f * 1.47 * t2)
			else:              # suave, con una octava debil
				v += 0.25 * sin(TAU * f * 2.0 * t2)
			out[(i0 + j) % n] += v * env * vol
	# Mismo volumen percibido que la musica del menu (RMS ~0.1), sin saturar
	var pico: float = 0.001
	var suma: float = 0.0
	for x in out:
		pico = maxf(pico, absf(x))
		suma += x * x
	var rms: float = sqrt(suma / n)
	var g: float = minf(0.1 / maxf(rms, 0.0001), 0.85 / pico)
	for i in n:
		out[i] = out[i] * g
	return _wav(out, true, FREC_MUSICA)


# ---------- Ambientes al estilo del menu, uno distinto por nivel (1-dic) ----------
# Misma receta que la musica del menu (acorde grave que respira + "agua" filtrada), pero cada nivel
# con su tonalidad, su respiracion y una textura propia:
#  0 Ruinas: re menor, eco de campana lejana cada 8 s.
#  1 Abismo: si bemol muy grave, quinta hueca y un pulso lento casi inaudible.
#  2 Algas: sol mayor con novena, brillo agudo que ondula como luz entre algas.
#  3 Superficie: mi mayor abierto, mas aire y un "viento" que sube y baja.
func _generar_ambiente(zona: int) -> AudioStreamWAV:
	const FREC: int = 11025
	const DUR: float = 32.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4400 + zona * 91
	var raiz: float = [73.4, 58.3, 98.0, 82.4][clampi(zona, 0, 3)]
	var acordes: Array = [[1.0, 1.189, 1.498, 2.0], [1.0, 1.498, 2.0, 2.997],
		[1.0, 1.26, 1.498, 2.245], [1.0, 1.498, 2.0, 2.52]]
	var acorde: Array[float] = []
	acorde.assign(acordes[clampi(zona, 0, 3)])
	var n: int = int(DUR * FREC)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	var prev2: float = 0.0
	for i in n:
		var t: float = float(i) / FREC
		var s2: float = 0.0
		for k in acorde.size():
			var f: float = roundf(raiz * acorde[k] * DUR) / DUR
			var lfo: float = 0.55 + 0.45 * sin(TAU * t * (k + 1) / DUR + zona)
			s2 += sin(TAU * f * t) * lfo / (k + 1.5)
		prev = lerpf(prev, rng.randf_range(-1.0, 1.0), 0.04)
		prev2 = lerpf(prev2, prev, 0.2)
		var olas: float = 0.5 + 0.5 * sin(TAU * t * 2.0 / DUR)
		var v: float = s2 * 0.32 + prev * 0.5 * olas
		match zona:
			0:
				var dt: float = fmod(t, 8.0)
				var fb: float = roundf(raiz * 4.0 * DUR) / DUR
				v += (sin(TAU * fb * dt) + 0.4 * sin(TAU * fb * 2.76 * dt)) * exp(-dt / 1.8) * 0.08
			1:
				var fase: float = fmod(t, 4.0)
				v += sin(TAU * (roundf(raiz * 0.5 * DUR) / DUR) * t) * exp(-fase / 0.5) * 0.12
			2:
				var fh: float = roundf(raiz * 8.0 * DUR) / DUR
				v += sin(TAU * fh * t) * (0.5 + 0.5 * sin(TAU * t * 4.0 / DUR)) * 0.025
			_:
				v += prev2 * (0.5 + 0.5 * sin(TAU * t * 3.0 / DUR)) * 0.35
		out[i] = v
	var pico: float = 0.001
	var suma: float = 0.0
	for x in out:
		pico = maxf(pico, absf(x))
		suma += x * x
	var g: float = minf(0.1 / maxf(sqrt(suma / n), 0.0001), 0.85 / pico)
	for i in n:
		out[i] *= g
	return _wav(out, true, FREC)
