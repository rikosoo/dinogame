class_name Exame
extends Control
## Ver de perto o que ele acha pelo caminho: uma fotografia, um registro escrito, um desenho em papel ou na parede.
## A roda (ou W e S) aproxima, o mouse arrasta, A e D viram a pagina, F vira a foto, E guarda.
## o: {"tipo": "foto" | "texto" | "desenho" | "muro", "titulo", "tex": nome em res://texturas, "folhas": [textos], "verso"}

signal fechou

const TINTA := Color(0.13, 0.11, 0.16)
const PAPEL := Color(0.80, 0.74, 0.60)
const MEDE := {"foto": Vector2(780, 540), "desenho": Vector2(700, 540), "muro": Vector2(900, 540), "texto": Vector2(560, 600)}

var o := {}
var folha := 0
var virada := false
var zoom := 1.0
var desvio := Vector2.ZERO
var ha := 0.0                    # ha quanto tempo esta aberto
var _z := 1.0
var _d := Vector2.ZERO
var _letra := FontVariation.new()
var _tex: Texture2D
var _muro: Texture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_letra.base_font = ThemeDB.fallback_font
	_letra.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.20, 1), Vector2.ZERO)      # inclinada, como quem escreve

func abrir(que: Dictionary) -> void:
	o = que
	folha = 0
	virada = false
	zoom = 1.0
	desvio = Vector2.ZERO
	_z = 0.82
	_d = Vector2.ZERO
	ha = 0.0
	_tex = null
	if o.get("tex", "") != "":
		for fim: String in [".png", ".jpg"]:
			if ResourceLoader.exists("res://texturas/" + o.tex + fim):
				_tex = load("res://texturas/" + o.tex + fim)
	if o.tipo == "muro":
		_muro = load("res://texturas/concreto.png")
	visible = true
	queue_redraw()

func fechar() -> void:
	visible = false
	fechou.emit()

func paginas() -> int:
	return maxi(1, o.get("folhas", []).size()) if o.get("tipo", "") == "texto" else 1

func virar(n: int) -> bool:
	var antes := folha
	folha = clampi(folha + n, 0, paginas() - 1)
	queue_redraw()
	return folha != antes

func virar_foto() -> void:
	if o.get("verso", "") != "" and o.tipo in ["foto", "desenho"]:
		virada = not virada
		zoom = 1.0
		desvio = Vector2.ZERO
		queue_redraw()

func aproximar(n: int) -> void:
	zoom = clampf(zoom * (1.25 if n > 0 else 0.8), 1.0, 4.0)
	arrastar(Vector2.ZERO)

func arrastar(v: Vector2) -> void:
	var m: Vector2 = MEDE[o.tipo] * zoom / 2
	var sobra := (m - Vector2(300, 200)).max(Vector2.ZERO) if zoom > 1.01 else Vector2.ZERO
	desvio = (desvio + v).clamp(-sobra, sobra)

func _process(dt: float) -> void:
	if not visible:
		return
	ha += dt
	var k := 1.0 - exp(-12.0 * dt)
	_z = lerpf(_z, zoom, k)
	_d = _d.lerp(desvio, k)
	queue_redraw()

func _draw() -> void:
	if o.is_empty():
		return
	var e := minf(size.x / 1280.0, size.y / 720.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.016, minf(0.86 if o.get("lado", 0.0) == 0.0 else 0.30, ha * 4.0)))
	var m: Vector2 = MEDE[o.tipo]
	var r := Rect2(-m / 2, m)
	var gira: float = {"foto": -0.022, "desenho": 0.018, "muro": 0.0, "texto": 0.008}[o.tipo]
	draw_set_transform(size / 2 + Vector2(o.get("lado", 0.0) * 270.0, -22) * e + _d * e, gira, Vector2.ONE * e * _z)
	draw_rect(Rect2(r.position + Vector2(10, 14), m), Color(0, 0, 0, 0.45))
	match o.tipo:
		"foto":
			draw_rect(r, Color(0.84, 0.80, 0.70))
			if virada:
				_texto_em(o.verso, r.grow(-60), 26)
			elif _tex:
				draw_texture_rect(_tex, r.grow_individual(-22, -22, -22, -22), false)
				draw_line(r.position + Vector2(m.x * 0.78, 22), r.position + Vector2(m.x * 0.90, m.y - 22), Color(0.92, 0.88, 0.78, 0.30), 2.0)      # a dobra
			_gasto(r, Color(0.30, 0.20, 0.10, 0.16))
		"desenho":
			draw_rect(r, Color(0.74, 0.68, 0.55))
			if virada:
				_texto_em(o.verso, r.grow(-60), 26)
			elif _tex:
				draw_texture_rect(_tex, r.grow(-1), false)
			for q: Vector2 in [r.position + Vector2(30, 12), r.position + Vector2(m.x - 90, 10)]:      # a fita que prendia
				draw_rect(Rect2(q - Vector2(0, 20), Vector2(64, 24)), Color(0.86, 0.80, 0.60, 0.55))
			_gasto(r, Color(0.30, 0.20, 0.10, 0.12))
		"muro":
			draw_texture_rect(_muro, r, true, Color(0.62, 0.60, 0.55))
			if _tex:
				draw_texture_rect(_tex, r.grow(-10), false)
			_gasto(r, Color(0, 0, 0, 0.30))
		"texto":
			draw_rect(r, PAPEL)
			for i in 17:
				draw_line(r.position + Vector2(34, 112 + i * 27), r.position + Vector2(m.x - 26, 112 + i * 27), Color(0.25, 0.35, 0.55, 0.16), 1.0)
			draw_line(r.position + Vector2(62, 14), r.position + Vector2(62, m.y - 14), Color(0.65, 0.20, 0.16, 0.28), 1.2)
			var f := ThemeDB.fallback_font
			draw_string(f, r.position + Vector2(78, 64), Idioma.t(o.titulo), HORIZONTAL_ALIGNMENT_LEFT, m.x - 110, 24, Color(0.45, 0.09, 0.06))
			_texto_em(o.folhas[folha], Rect2(r.position + Vector2(78, 88), Vector2(m.x - 112, m.y - 130)), 20)
			if paginas() > 1:
				draw_string(f, r.position + Vector2(0, m.y - 18), "%d / %d" % [folha + 1, paginas()], HORIZONTAL_ALIGNMENT_CENTER, m.x, 15, Color(TINTA, 0.6))
			_gasto(r, Color(0.36, 0.22, 0.08, 0.20))
	draw_set_transform(Vector2.ZERO)
	_rodape(e)

func _texto_em(t: String, r: Rect2, tam: int) -> void:
	var txt := Idioma.t(t)
	while tam > 13 and _letra.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, tam).y > r.size.y:
		tam -= 1
	draw_multiline_string(_letra, r.position + Vector2(0, tam), txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, tam, -1, TINTA)

## Manchas de umidade, a borda escura e um dedo sujo de sangue.
func _gasto(r: Rect2, cor: Color) -> void:
	for i in 7:
		draw_rect(r.grow(-i * 5.0), Color(cor, cor.a * (1.0 - i / 7.0) * 0.5), false, 5.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(o.get("titulo", "") + o.get("tex", "")) + folha
	for i in 5:
		draw_circle(r.position + Vector2(rng.randf(), rng.randf()) * r.size * 0.92 + r.size * 0.04, rng.randf_range(8, 30), Color(cor, cor.a * 0.35))
	if rng.randf() < 0.55:
		var c := r.position + Vector2(r.size.x * rng.randf_range(0.76, 0.92), r.size.y * rng.randf_range(0.80, 0.92))
		for i in 4:
			draw_circle(c + Vector2(i * 3, i * 9 - 12), 12 - i * 2, Color(0.34, 0.03, 0.02, 0.24))

func _rodape(e: float) -> void:
	var f := ThemeDB.fallback_font
	var y := size.y - 34 * e
	if o.tipo != "texto" and o.get("titulo", "") != "":
		draw_string(f, Vector2(0, y - 30 * e), Idioma.t(o.titulo), HORIZONTAL_ALIGNMENT_CENTER, size.x, int(20 * e), Color(0.92, 0.88, 0.78))
	var l := [Idioma.t("E guardar"), Idioma.t("roda do mouse: zoom")]
	if paginas() > 1:
		l.push_front(Idioma.t("{A} / {D} vira a página"))
	if o.get("verso", "") != "" and o.tipo in ["foto", "desenho"]:
		l.push_front(Idioma.t("F ver a frente" if virada else "F ver atrás"))
	draw_string(f, Vector2(0, y), "      ".join(l), HORIZONTAL_ALIGNMENT_CENTER, size.x, int(16 * e), Color(0.78, 0.80, 0.82, 0.85))
