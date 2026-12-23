class_name Interface
extends CanvasLayer
## Interface minima. F1 mostra a depuracao: numeros e aneis de som.

var cena: Node3D
var depurar := false
var _preto := ColorRect.new()
var _legenda := Label.new()
var _ajuda := Label.new()
var _titulo := Label.new()
var _sub := Label.new()
var _debug := Label.new()
var _aviso := Label.new()
var _folego := ColorRect.new()
var _placas := Control.new()
var _dor := TextureRect.new()
var _cones := ImmediateMesh.new()
var _morte: Tween
var _faixas: Array[ColorRect] = []
var _aneis: Array = []
var _malha := ImmediateMesh.new()
var _anel := MeshInstance3D.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_folego.color = Color(0.85, 0.83, 0.75, 0.7)
	add_child(_folego)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.2, 0, 0, 0), Color(0.22, 0.0, 0.0, 0.12), Color(0.16, 0, 0, 0.95)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.08, 0.5)
	_dor.texture = gt
	_dor.stretch_mode = TextureRect.STRETCH_SCALE
	_dor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dor.modulate.a = 0
	add_child(_dor)
	for i in 2:                     # faixas de cinema
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.anchor_right = 1
		f.anchor_top = i
		f.anchor_bottom = i
		add_child(f)
		_faixas.append(f)
	add_child(_placas)
	_placas.draw.connect(_desenhar_placas)
	_placas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_placas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preto.color = Color.BLACK
	_preto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preto)
	_texto(_legenda, 24, 0.84)
	_texto(_ajuda, 19, 0.70)
	_texto(_titulo, 58, 0.36)
	_texto(_sub, 21, 0.50)
	_texto(_aviso, 18, 0.05)
	_debug.position = Vector2(18, 14)
	_debug.add_theme_constant_override("outline_size", 5)
	_debug.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(_debug)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	_anel.mesh = _malha
	_anel.material_override = m
	_anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_anel)
	var mc := MeshInstance3D.new()
	mc.mesh = _cones
	mc.material_override = m
	mc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mc)
	Ruido.ouvido.connect(func(p: Vector3, a: float) -> void: _aneis.append([p, a, 1.0]))

func _texto(l: Label, tam: int, y: float) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.1
	l.anchor_right = 0.9
	l.anchor_top = y
	l.anchor_bottom = y
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(0.88, 0.88, 0.82))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.modulate.a = 0
	add_child(l)

func _mostrar(l: Label, t: String, s: float, entrada := 0.4) -> void:
	l.text = t
	if l.has_meta("tw") and l.get_meta("tw").is_valid():
		l.get_meta("tw").kill()
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "modulate:a", 1.0, entrada)
	if s > 0:
		tw.tween_interval(s)
		tw.tween_property(l, "modulate:a", 0.0, 0.8)

func legendar(t: String, s: float) -> void:
	_mostrar(_legenda, t, s)

func avisar(t: String) -> void:
	_mostrar(_aviso, t, 2.0, 0.1)

func cinema(ligado: bool) -> void:
	var h := 62.0 if ligado else 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_faixas[0], "offset_bottom", h, 2.5)
	tw.tween_property(_faixas[1], "offset_top", -h, 2.5)

func abrir(titulo: String, lugar: String, ajuda: String, controles: bool) -> void:
	for l: Label in [_legenda, _ajuda, _titulo, _sub]:
		if l.has_meta("tw") and l.get_meta("tw").is_valid():
			l.get_meta("tw").kill()
		l.modulate.a = 0
	_faixas[0].offset_bottom = 0
	_faixas[1].offset_top = 0
	_aneis.clear()
	if _morte:
		_morte.kill()
	_preto.color = Color.BLACK
	var tw := create_tween()
	if lugar != "":
		tw.tween_callback(func() -> void:
			_mostrar(_titulo, titulo, 2.6, 1.0)
			_mostrar(_sub, lugar, 2.6, 1.6))
		tw.tween_interval(3.2)
	tw.tween_property(_preto, "color:a", 0.0, 2.5 if lugar != "" else 0.5)
	if controles:
		ajuda = "WASD andar    Shift correr    Ctrl agachar    Espaço pular\nV troca a câmera    F lanterna    Esc pausa" + ("\n\n" + ajuda if ajuda != "" else "")
	if ajuda != "":
		tw.tween_callback(func() -> void: _mostrar(_ajuda, ajuda, 11.0))

## A morte ensina a regra do animal e devolve o jogador ao ultimo ponto seguro.
func morrer(regra: String) -> void:
	_mostrar(_legenda, "", 0.01, 0.01)
	_morte = create_tween()
	_morte.tween_interval(1.3)
	_morte.tween_property(_preto, "color:a", 1.0, 1.1)
	_morte.tween_callback(func() -> void: _mostrar(_sub, regra, 3.4, 0.8))
	_morte.tween_interval(4.8)
	await _morte.finished

func renascer() -> void:
	_morte = create_tween()
	_morte.tween_property(_preto, "color:a", 0.0, 1.6)

func escurecer() -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, 3.0)
	await tw.finished

func encerrar() -> void:
	await escurecer()
	_mostrar(_titulo, "FIM DA DEMONSTRAÇÃO", 0, 1.0)
	_mostrar(_sub, "Lia desapareceu há 22 anos. A voz não envelheceu.\n\n[R] rever o Vale     [F2] voltar à floresta     [Q] sair", 0, 2.0)

func pausar(p: bool) -> void:
	if p:
		_preto.color.a = 0.65
		_mostrar(_titulo, "PAUSADO", 0, 0.05)
		_mostrar(_sub, "Esc ou clique para voltar\nF1 depuração    F2 troca de cena    F3 qualidade    R recomeçar    Q sair", 0, 0.05)
	else:
		_preto.color.a = 0
		_mostrar(_titulo, "", 0.01, 0.01)
		_mostrar(_sub, "", 0.01, 0.01)

func _process(dt: float) -> void:
	if not is_instance_valid(cena) or not cena.davi:
		return
	var d: Davi = cena.davi
	var tela := get_viewport().get_visible_rect().size
	var quer := 0.0 if d.ferimentos == 0 else 0.35 + 0.2 * d.ferimentos + 0.08 * sin(Time.get_ticks_msec() * 0.006)
	if d._sem_dano > 1.1 and d.ferimentos > 0:
		quer = 1.0
	_dor.modulate.a = lerpf(_dor.modulate.a, quer, 1.0 - exp(-(16.0 if quer >= 1.0 else 3.0) * dt))
	_folego.visible = d.mov.folego < 0.995
	_folego.size = Vector2(150 * d.mov.folego, 3)
	_folego.position = Vector2(tela.x / 2 - 75, tela.y - 26)
	_folego.color = Color(0.8, 0.25, 0.15, 0.8) if d.mov.cansado else Color(0.85, 0.83, 0.75, 0.6)
	_debug.visible = depurar
	_placas.visible = depurar
	_malha.clear_surfaces()
	_cones.clear_surfaces()
	for a in _aneis:
		a[2] -= dt
	_aneis = _aneis.filter(func(a: Array) -> bool: return a[2] > 0)
	if not depurar:
		return
	_placas.queue_redraw()
	var est := "no ar" if not d.mov.no_chao else ("agachado" if d.mov.agachado else ("correndo" if d.mov.correndo else ("andando" if d.mov.velocidade() > 0.25 else "parado")))
	_debug.text = "Câmera: %s\nEstado: %s, %.1f m/s\nPiso: %s\nÚltimo som: %.1f m\nFôlego: %d%%\n%d quadros/s" % ["1ª pessoa" if d.cam.primeira else "3ª pessoa", est, d.mov.velocidade(), d.piso, d.ultimo_som, d.mov.folego * 100, Engine.get_frames_per_second()]
	if cena is Regiao:
		_sentidos()
	for a in _aneis:
		var c := Color(0.4, 0.95, 0.75).lerp(Color(1, 0.3, 0.1), clampf(a[1] / 14.0, 0, 1))
		c.a = a[2]
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 65:
			var v := Vector3(cos(TAU * i / 64), 0, sin(TAU * i / 64))
			for r in [a[1], a[1] + 0.07]:
				var q: Vector3 = a[0] + v * r
				q.y = (cena.altura(q.x, q.z) if cena is Regiao else a[0].y) + 0.12
				_malha.surface_set_color(c)
				_malha.surface_add_vertex(q)
		_malha.surface_end()

## Cone de visao e circulo do olfato de cada predador em cena.
func _sentidos() -> void:
	for r: Predador in cena.predadores:
		if not r.visible or not r.ativo:
			continue
		var c := Color(0.5, 0.9, 1.0, 0.7).lerp(Color(1, 0.15, 0.05, 0.9), r.atencao)
		var v: float = r.dados.visao * Predador.visibilidade(r.davi, r.coberto.is_valid() and r.coberto.call(r.davi.global_position))
		var a := deg_to_rad(r.dados.angulo)
		_cones.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
		for i in 27:
			var q := r.global_position
			if i > 0 and i < 26:
				var g := r.rotation.y - a + 2 * a * (i - 1) / 24.0
				q += Vector3(-sin(g), 0, -cos(g)) * v
			q.y = cena.altura(q.x, q.z) + 0.25
			_cones.surface_set_color(c)
			_cones.surface_add_vertex(q)
		_cones.surface_end()

func _rotulos() -> void:
	var cam: Camera3D = cena.davi.cam
	for r: Predador in cena.predadores:
		var p := r.global_position + Vector3.UP * (r.dados.altura_olhos + 1.0)
		if not r.visible or not r.ativo or cam.is_position_behind(p):
			continue
		var txt: String = "%s: %s  %d%%  %.0f m" % [r.dados.nome, Bando.NOMES[r.get_meta("fase")] if r.has_meta("fase") else Predador.NOMES[r.estado], r.atencao * 100, r.distancia(cena.davi.global_position)]
		var q := cam.unproject_position(p) + Vector2(-150, 0)
		_placas.draw_string_outline(ThemeDB.fallback_font, q, txt, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, 5, Color.BLACK)
		_placas.draw_string(ThemeDB.fallback_font, q, txt, HORIZONTAL_ALIGNMENT_CENTER, 300, 15, Color(1, 0.86, 0.55))

func _desenhar_placas() -> void:
	if cena is Regiao:
		_rotulos()
	if not (cena is AreaTeste):
		return
	var cam: Camera3D = cena.davi.cam
	for p in cena.placas:
		if cam.is_position_behind(p[0]) or cam.global_position.distance_to(p[0]) > 16:
			continue
		var q := cam.unproject_position(p[0])
		var y := 0
		for linha: String in p[1].split("\n"):
			_placas.draw_string_outline(ThemeDB.fallback_font, q + Vector2(-150, y), linha, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, 5, Color.BLACK)
			_placas.draw_string(ThemeDB.fallback_font, q + Vector2(-150, y), linha, HORIZONTAL_ALIGNMENT_CENTER, 300, 16, Color(1, 0.86, 0.55))
			y += 20
