class_name Interface
extends CanvasLayer
## Interface minima. F1 mostra a depuracao: numeros e aneis de som.

const CONTROLES := "{W}{A}{S}{D} andar    Shift correr    Ctrl ou C agachar    Espaço pular\nV troca a câmera    F lanterna    T dá corda nela\nE pegar    1 a 4 escolhe    Botão esquerdo usa    Botão direito binóculo    Tab caderno    M mapa\nEsc pausa    L idioma"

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
var pagina := Pagina.new()
var mapa := Mapa.new()
var escolha := Escolha.new()
var _objetivo := 0.0         # segundos em que a tarefa fica escrita sob a bussola
var _lente := ColorRect.new()
var _itens := Control.new()
var _quadro := Control.new()   # a tarefa do treino
var _aceso := 0.0             # segundos em que a mochila fica nitida
var _voz: AudioStreamPlayer
var _morte: Tween
var _faixas: Array[ColorRect] = []
var _aneis: Array = []
var _ecos: Array = []         # vozes de animais: [de onde, o que, segundos]
const VOZES := ["assobio", "rosnado", "rugido", "matraca", "bramido", "bufo", "urro", "chiado", "alarme", "pio_grito"]
var _malha := ImmediateMesh.new()
var _anel := MeshInstance3D.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var im := ColorRect.new()               # acabamento da imagem, por baixo de tudo
	var ism := ShaderMaterial.new()
	ism.shader = load("res://scripts/imagem.gdshader")
	im.material = ism
	im.set_anchors_preset(Control.PRESET_FULL_RECT)
	im.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(im)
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
	var sl := ShaderMaterial.new()
	sl.shader = load("res://scripts/binoculo.gdshader")
	_lente.material = sl
	_lente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lente.visible = false
	add_child(_lente)
	_itens.set_anchors_preset(Control.PRESET_FULL_RECT)
	_itens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_itens.draw.connect(_desenhar_itens)
	add_child(_itens)
	_quadro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.draw.connect(_desenhar_tarefa)
	add_child(_quadro)
	_voz = Kit.fonte(self, "", -6)
	Mochila.mudou.connect(func() -> void: _aceso = 4.0)
	Caderno.aprendeu.connect(avisar)
	Idioma.mudou.connect(_retraduzir)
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
	add_child(pagina)
	Missoes.mudou.connect(_tarefa_mudou)
	_texto(_legenda, 24, 0.84)
	_texto(_ajuda, 19, 0.70)
	_texto(_titulo, 58, 0.36)
	_texto(_sub, 21, 0.50)
	_texto(_aviso, 20, 0.16)
	add_child(mapa)                 # por cima dos avisos
	add_child(escolha)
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
	Ruido.chamado.connect(func(_e: String, som_: String, p: Vector3) -> void:
		if som_ in VOZES:
			_ecos.append([p, som_, 2.6]))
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
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(l)

func _mostrar(l: Label, t: String, s: float, entrada := 0.4) -> void:
	l.set_meta("frase", t)                 # para refazer se o idioma mudar
	l.text = Idioma.t(t)
	if l.has_meta("tw") and l.get_meta("tw").is_valid():
		l.get_meta("tw").kill()
	var tw := l.create_tween()
	l.set_meta("tw", tw)
	tw.tween_property(l, "modulate:a", 1.0, entrada)
	if s > 0:
		tw.tween_interval(s)
		tw.tween_property(l, "modulate:a", 0.0, 0.8)

## Trocar o idioma no meio do jogo refaz o que esta na tela. Frases montadas com valores passam na proxima vez.
func _retraduzir() -> void:
	for l: Label in [_legenda, _titulo, _sub]:
		if l.has_meta("frase"):
			l.text = Idioma.t(l.get_meta("frase"))
	pagina.queue_redraw()
	mapa.queue_redraw()

func som(nome: String) -> void:
	_voz.stream = Kit.som(nome)
	_voz.play()

func legendar(t: String, s: float) -> void:
	_mostrar(_legenda, t, s)

## Nome do lugar, ao chegar nele pela primeira vez.
func chegou(nome: String) -> void:
	_mostrar(_sub, nome, 3.0, 1.0)

func avisar(t: String) -> void:
	_mostrar(_aviso, t, 3.5, 0.1)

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
	_ecos.clear()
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
		ajuda = Idioma.t(CONTROLES) + ("\n\n" + Idioma.t(ajuda) if ajuda != "" else "")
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

func escurecer(s := 3.0) -> void:
	var tw := create_tween()
	tw.tween_property(_preto, "color:a", 1.0, s)
	await tw.finished

func encerrar(titulo: String, texto := "") -> void:
	await escurecer()
	_mostrar(_titulo, titulo, 0, 1.0)
	_mostrar(_sub, texto, 0, 2.0)

## 100%: nao interrompe o jogo; some sozinho e o mundo continua.
func elite() -> void:
	som("elite")
	var ouro := Color(1.0, 0.80, 0.36)
	_titulo.add_theme_color_override("font_color", ouro)
	_mostrar(_titulo, "VOCÊ É DA ELITE", 11.0, 1.6)
	var m := int(Missoes.tempo / 60.0)
	_mostrar(_sub, Idioma.t("Jogo completado: 100%%\nTudo feito, tudo visto, e nenhum animal precisou morrer por isso.\nTempo: %d h %02d min    Mortes: %d\n\nO mundo continua aberto. Explore o quanto quiser.") % [m / 60, m % 60, Missoes.mortes], 11.0, 2.4)
	await get_tree().create_timer(15.0).timeout
	_titulo.remove_theme_color_override("font_color")

## Tela vazia e preta, antes de haver uma cena.
func limpar() -> void:
	for x: Label in [_legenda, _ajuda, _titulo, _sub, _aviso]:
		if x.has_meta("tw") and x.get_meta("tw").is_valid():
			x.get_meta("tw").kill()
		x.modulate.a = 0
	if _morte:
		_morte.kill()
	_dor.modulate.a = 0
	_preto.color = Color.BLACK

func pausar(p: bool) -> void:
	if p:
		_preto.color.a = 0.65
		_mostrar(_titulo, "PAUSADO", 0, 0.05)
		_mostrar(_sub, Idioma.t("Esc ou clique para voltar\nL idioma: %s\nJ dificuldade: %s    K salvar jogo    B jogos salvos\nN refaz o treino    Delete apaga o progresso    F1 depuração    F2 troca de cena    F3 qualidade    R recomeçar    I tela inicial    {Q} sair") % [Idioma.NOMES[Idioma.atual], tr(Nivel.NOMES[Nivel.atual])], 0, 0.05)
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
	_aceso -= dt
	if d.controle and not mapa.visible:
		_objetivo -= dt
	var fe := d.ferramentas
	if fe:
		if not fe.dica.is_connected(_dica):
			fe.dica.connect(_dica)
		_lente.visible = fe.binoculo and d.cam._perto > 0.3
		_lente.material.set_shader_parameter("proporcao", tela.x / tela.y)
	_itens.queue_redraw()
	_quadro.queue_redraw()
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
	for e in _ecos:
		e[2] -= dt
	_ecos = _ecos.filter(func(e: Array) -> bool: return e[2] > 0)
	_aneis = _aneis.filter(func(a: Array) -> bool: return a[2] > 0)
	if depurar or cena is Treino:
		_desenhar_aneis()
	if not depurar:
		return
	_placas.queue_redraw()
	var est := "no ar" if not d.mov.no_chao else ("agachado" if d.mov.agachado else ("correndo" if d.mov.correndo else ("andando" if d.mov.velocidade() > 0.25 else "parado")))
	_debug.text = "Câmera: %s\nEstado: %s, %.1f m/s\nPiso: %s\nÚltimo som: %.1f m\nFôlego: %d%%\n%d quadros/s" % ["1ª pessoa" if d.cam.primeira else "3ª pessoa", est, d.mov.velocidade(), d.piso, d.ultimo_som, d.mov.folego * 100, Engine.get_frames_per_second()]
	if cena is Regiao:
		_sentidos()

## Ate onde cada barulho chegou.
func _desenhar_aneis() -> void:
	for a in _aneis:
		var raio: float = a[1] * smoothstep(0.0, 0.35, 1.0 - a[2])       # o som se espalha
		var largo := 0.20 if cena is Treino else 0.07
		var c := Color(0.4, 0.95, 0.75).lerp(Color(1, 0.3, 0.1), clampf(a[1] / 14.0, 0, 1))
		c.a = a[2]
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in 65:
			var v := Vector3(cos(TAU * i / 64), 0, sin(TAU * i / 64))
			for r in [raio, raio + largo]:
				var q: Vector3 = a[0] + v * r
				q.y = (cena.altura(q.x, q.z) if cena is Regiao else a[0].y) + 0.12
				_malha.surface_set_color(c)
				_malha.surface_add_vertex(q)
		_malha.surface_end()

func _dica(t: String) -> void:
	legendar(t, 5.0)

func _escreve(p: Vector2, t: String, tam: int, c: Color, larg := 400.0) -> void:
	var f := ThemeDB.fallback_font
	_itens.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, 5, Color(0, 0, 0, c.a * 0.8))
	_itens.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, c)

func _tarefa_mudou(id: String, aviso: String) -> void:
	mapa.queue_redraw()
	_objetivo = 9.0
	if aviso != "":
		var quanto := "    %d%%" % Missoes.porcento() if Missoes.feita(id) else ""
		avisar(tr(aviso) % tr(Missoes.LISTA[id].nome) + quanto)
		som("item")

## Bussola no alto: o rumo, e onde fica a tarefa escolhida.
func _desenhar_bussola() -> void:
	if not is_instance_valid(cena) or not (cena is Campo or cena.has_method("alvo")) or not cena.davi or not cena.davi.controle or cena.davi.morto or pagina.visible or mapa.visible:
		return
	var d: Davi = cena.davi
	if d.ferramentas and d.ferramentas.binoculo or _faixas[0].offset_bottom > 5 or _preto.color.a > 0.3:
		return
	var f := ThemeDB.fallback_font
	var osso := Color(0.92, 0.90, 0.82, 0.8)
	var ouro := Color(0.95, 0.72, 0.36)
	var c := Vector2(_quadro.size.x / 2, 30)
	var meia := 190.0
	var abre := deg_to_rad(75)
	_quadro.draw_line(c + Vector2(-meia, 0), c + Vector2(meia, 0), Color(osso, 0.35), 1.5, true)
	var letras := tr("N L S O").split(" ")
	for i in 24:                                   # norte e -z; o rumo cresce para leste
		var a := wrapf(deg_to_rad(i * 15) + d.cam.yaw, -PI, PI)
		if absf(a) > abre:
			continue
		var x := c.x + a / abre * meia
		var k := 1.0 - pow(absf(a) / abre, 3)
		if i % 6 == 0:
			_quadro.draw_string_outline(f, Vector2(x - 15, c.y - 5), letras[i / 6], HORIZONTAL_ALIGNMENT_CENTER, 30, 16, 5, Color(0, 0, 0, 0.6 * k))
			_quadro.draw_string(f, Vector2(x - 15, c.y - 5), letras[i / 6], HORIZONTAL_ALIGNMENT_CENTER, 30, 16, Color(osso, k))
		_quadro.draw_line(Vector2(x, c.y), Vector2(x, c.y + (7 if i % 3 == 0 else 4)), Color(osso, 0.6 * k), 1.5, true)
	var s := Missoes.seguida
	if not Missoes.achada(s) or Missoes.feita(s):
		return
	var alvo: Vector2 = cena.alvo(s) if cena.has_method("alvo") else Missoes.alvo(s)
	if alvo != Vector2.INF:
		var p := d.global_position
		var v := alvo - Vector2(p.x, p.z)
		var a := wrapf(atan2(v.x, -v.y) + d.cam.yaw, -PI, PI)
		var m := c + Vector2(clampf(a / abre, -1, 1) * meia, 5)
		if absf(a) > abre:                         # atras: uma seta diz para que lado virar
			var l := signf(a)
			_quadro.draw_colored_polygon(PackedVector2Array([m + Vector2(l * 16, 0), m + Vector2(l * 4, -8), m + Vector2(l * 4, 8)]), ouro)
		else:
			_quadro.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -8), m + Vector2(7, 0), m + Vector2(0, 8), m + Vector2(-7, 0)]), ouro)
		var m_t := "%d m" % int(v.length())
		_quadro.draw_string_outline(f, m + Vector2(-40, 25), m_t, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, 4, Color(0, 0, 0, 0.7))
		_quadro.draw_string(f, m + Vector2(-40, 25), m_t, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, ouro)
		if Nivel.dicas():
			_marca(d, s, alvo, ouro)
	if _objetivo > 0 or Missoes.LISTA[s].has("historia"):       # a historia fica sempre escrita, mais apagada
		var k := clampf(_objetivo, 0.62, 1) if Missoes.LISTA[s].has("historia") else clampf(_objetivo, 0, 1)
		var q := Vector2(c.x - 330, c.y + 50)
		_quadro.draw_multiline_string_outline(f, q, tr(Missoes.texto(s)), HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, 5, Color(0, 0, 0, 0.75 * k))
		_quadro.draw_multiline_string(f, q, tr(Missoes.texto(s)), HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, Color(0.92, 0.90, 0.82, k))

## A marca dourada no mundo: o proximo trecho do caminho, e quanto falta ao todo.
func _marca(d: Davi, s: String, alvo: Vector2, ouro: Color) -> void:
	var p := Vector2(d.global_position.x, d.global_position.z)
	var falta := p.distance_to(alvo)
	var q := alvo
	if s == "principal":
		var l := Mundo.caminho(p, alvo)
		falta = 0.0
		q = Vector2.INF
		for i in range(1, l.size()):
			falta += l[i - 1].distance_to(l[i])
			if q == Vector2.INF and falta > 13:
				q = l[i]
		if q == Vector2.INF:
			q = alvo
	if falta < 4:
		return
	var tela := _quadro.size
	var c := d.cam
	var no := Vector3(q.x, cena.altura(q.x, q.y) + 2.1, q.y)
	var v := c.unproject_position(no) * (tela / get_viewport().get_visible_rect().size)
	var atras := c.is_position_behind(no)
	if atras:
		v = Vector2(tela.x - v.x, tela.y * 0.62)
	var fora := atras or v.x < 60 or v.x > tela.x - 60
	if fora:
		var lado := c.global_basis.x.dot(no - c.global_position)
		v = Vector2(tela.x - 60 if lado > 0 else 60.0, tela.y * 0.5)
	v.y = clampf(v.y, 130, tela.y - 150)
	var cor := Color(ouro, 0.9)
	var pulsa := 1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.004)
	if fora:
		var x := 1.0 if v.x > tela.x / 2 else -1.0
		_quadro.draw_colored_polygon(PackedVector2Array([v + Vector2(18 * x, 0), v + Vector2(-4 * x, -13), v + Vector2(-4 * x, 13)]), cor)
	else:
		for k: Array in [[13.0, Color(0, 0, 0, 0.55)], [10.0, cor]]:
			var r: float = k[0] * pulsa
			_quadro.draw_colored_polygon(PackedVector2Array([v + Vector2(0, -r), v + Vector2(r, 0), v + Vector2(0, r), v + Vector2(-r, 0)]), k[1])
	var f := ThemeDB.fallback_font
	var t := "%d m" % int(falta)
	_quadro.draw_string_outline(f, v + Vector2(-50, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, 5, Color(0, 0, 0, 0.75))
	_quadro.draw_string(f, v + Vector2(-50, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 100, 15, cor)

## De que lado veio a voz de um animal: quem joga sem som, ou com ele baixo, tambem fica sabendo.
func _desenhar_ecos() -> void:
	if _ecos.is_empty() or not Nivel.dicas() or not is_instance_valid(cena) or not cena.davi or cena.davi.morto or not cena.davi.controle:
		return
	var f := ThemeDB.fallback_font
	var c := _quadro.size / 2
	for e: Array in _ecos:
		var v: Vector3 = e[0] - cena.davi.global_position
		if Vector2(v.x, v.z).length() > 75:
			continue
		var a := wrapf(atan2(v.x, -v.z) + cena.davi.cam.yaw, -PI, PI) - PI / 2
		var k := clampf(e[2], 0, 1)
		var cor := Color(1.0, 0.42, 0.26, 0.85 * k)
		for i in 3:
			_quadro.draw_arc(c, 170 + i * 12, a - 0.16 + i * 0.03, a + 0.16 - i * 0.03, 16, Color(cor, cor.a * (1.0 - i * 0.28)), 4, true)
		if Mochila.FITAS.has(e[1]):
			var q := c + Vector2.from_angle(a) * 232 + Vector2(-120, 6)
			_quadro.draw_string_outline(f, q, tr(Mochila.FITAS[e[1]]), HORIZONTAL_ALIGNMENT_CENTER, 240, 15, 5, Color(0, 0, 0, 0.75 * k))
			_quadro.draw_string(f, q, tr(Mochila.FITAS[e[1]]), HORIZONTAL_ALIGNMENT_CENTER, 240, 15, cor)

## Uma tarefa de cada vez, no alto a esquerda, com o quanto falta.
func _desenhar_tarefa() -> void:
	_desenhar_bussola()
	_desenhar_ecos()
	var t := cena as Treino if is_instance_valid(cena) else null
	if t == null or not t.davi or not t.davi.controle or t.passo >= Treino.PASSOS.size() or t.aparece <= 0:
		return
	var f := ThemeDB.fallback_font
	var osso := Color(0.92, 0.90, 0.82, t.aparece)
	var ouro := Color(0.95, 0.72, 0.36, t.aparece)
	var o := Vector2(34, 34)
	var texto := Idioma.t(Treino.PASSOS[t.passo][1])
	var alto := f.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, 400, 19).y
	_quadro.draw_rect(Rect2(o, Vector2(440, alto + 98)), Color(0.01, 0.02, 0.02, 0.72 * t.aparece))
	_quadro.draw_rect(Rect2(o, Vector2(4, alto + 98)), ouro)
	_quadro.draw_string(f, o + Vector2(20, 24), Idioma.t("TREINO  %d de %d") % [t.passo + 1, Treino.PASSOS.size()], HORIZONTAL_ALIGNMENT_LEFT, 400, 13, ouro)
	_quadro.draw_string(f, o + Vector2(20, 52), Idioma.t(Treino.PASSOS[t.passo][0]), HORIZONTAL_ALIGNMENT_LEFT, 400, 24, osso)
	_quadro.draw_multiline_string(f, o + Vector2(20, 80), texto, HORIZONTAL_ALIGNMENT_LEFT, 400, 19, -1, osso)
	_quadro.draw_rect(Rect2(o + Vector2(20, alto + 82), Vector2(400, 4)), Color(osso, 0.18 * t.aparece))
	_quadro.draw_rect(Rect2(o + Vector2(20, alto + 82), Vector2(400 * t.quanto, 4)), ouro)
	if t.quanto >= 1:
		_quadro.draw_polyline(PackedVector2Array([o + Vector2(398, 42), o + Vector2(406, 51), o + Vector2(421, 31)]), ouro, 3.5, true)
	var p := o + Vector2(0, alto + 120)
	_quadro.draw_string_outline(f, p, Idioma.t("Segure N para pular o treino"), HORIZONTAL_ALIGNMENT_LEFT, 440, 13, 4, Color(0, 0, 0, 0.7))
	_quadro.draw_string(f, p, Idioma.t("Segure N para pular o treino"), HORIZONTAL_ALIGNMENT_LEFT, 440, 13, Color(osso, 0.6))
	if t.pular > 0:
		_quadro.draw_rect(Rect2(p + Vector2(0, 6), Vector2(440 * t.pular, 3)), osso)

## Mochila no canto, bateria, o que da para pegar e o curativo em andamento.
func _desenhar_itens() -> void:
	if not is_instance_valid(cena) or not cena.davi or not cena.davi.ferramentas or cena.davi.morto or not cena.davi.controle:
		return
	var d: Davi = cena.davi
	var fe := d.ferramentas
	var tela := _itens.size
	var osso := Color(0.88, 0.86, 0.78)
	var linha := tela.y * (0.64 if _ajuda.modulate.a > 0.05 else 0.74)      # nao cobre a ajuda da abertura
	if fe.ponto:
		_escreve(Vector2(tela.x / 2 - 200, linha), "[E] " + tr(fe.ponto.texto), 18, osso)
		if fe.ponto.progresso > 0:
			_itens.draw_arc(tela / 2, 22, -PI / 2, -PI / 2 + TAU * fe.ponto.progresso, 32, osso, 4, true)
	if fe.alvo:
		_escreve(Vector2(tela.x / 2 - 200, linha), tr("[E] Pegar: %s") % tr(Mochila.NOMES[fe.alvo.tipo]), 18, osso)
	if fe.chamado != "":
		_escreve(Vector2(tela.x / 2 - 200, tela.y * 0.78), tr("[G] Gravar: %s") % tr(Mochila.FITAS[fe.chamado]), 16, Color(1, 0.6, 0.5))
	if fe.progresso > 0:
		_itens.draw_arc(tela / 2, 22, -PI / 2, -PI / 2 + TAU * fe.progresso, 32, osso, 4, true)
	if fe.binoculo:
		if fe.observado != "":
			var e := fe.observado
			_escreve(Vector2(tela.x / 2 - 200, tela.y * 0.90), "%s   %d%%" % [Caderno.PAGINAS[e][0] if Caderno.nivel(e) > 0 else tr("Observando..."), Caderno.visto[e] * 100], 17, osso)
		return
	if cena.has_method("levando"):                 # o que ele leva para a tarefa, no canto esquerdo
		var coisas: Array = cena.levando()
		for i in coisas.size():
			var o := Vector2(28, tela.y - 50 - (coisas.size() - 1 - i) * 30)
			var larg := ThemeDB.fallback_font.get_string_size(coisas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24
			_itens.draw_rect(Rect2(o, Vector2(larg, 25)), Color(0, 0, 0, 0.42))
			_itens.draw_rect(Rect2(o, Vector2(3, 25)), Color(0.95, 0.72, 0.36, 0.9))
			_itens.draw_string(ThemeDB.fallback_font, o + Vector2(13, 18), coisas[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(osso, 0.88))
	var a := clampf(_aceso, 0.0, 1.0) * 0.65 + 0.3
	for i in 4:
		var q: String = Mochila.ORDEM[i]
		var o := Vector2(tela.x - 262 + i * 60, tela.y - 74)
		var tem := Mochila.tem(q)
		var c := Color(osso, a if tem else a * 0.3)
		_itens.draw_rect(Rect2(o, Vector2(54, 54)), Color(0, 0, 0, a * 0.35))
		if q == Mochila.atual and tem:
			_itens.draw_rect(Rect2(o, Vector2(54, 54)), Color(osso, a), false, 1.5)
		var m := o + Vector2(27, 25)
		match q:
			"pedra": _itens.draw_colored_polygon(PackedVector2Array([m + Vector2(-13, 4), m + Vector2(-8, -8), m + Vector2(3, -11), m + Vector2(13, -3), m + Vector2(10, 8), m + Vector2(-5, 10)]), c)
			"sinalizador":
				_itens.draw_line(m + Vector2(-9, 11), m + Vector2(6, -5), Color(0.85, 0.25, 0.18, c.a), 6, true)
				for k in 5:
					var g := -PI / 4 + (k - 2) * 0.5
					_itens.draw_line(m + Vector2(8, -7) + Vector2.from_angle(g) * 3, m + Vector2(8, -7) + Vector2.from_angle(g) * 9, c, 1.5, true)
			"gravador":
				_itens.draw_rect(Rect2(m + Vector2(-15, -9), Vector2(30, 19)), c, false, 2)
				for k in [-6, 6]:
					_itens.draw_arc(m + Vector2(k, -1), 3.6, 0, TAU, 14, c, 1.8, true)
			"curativo":
				_itens.draw_rect(Rect2(m + Vector2(-13, -9), Vector2(26, 19)), c)
				_itens.draw_rect(Rect2(m + Vector2(-2, -6), Vector2(4, 13)), Color(0.6, 0.08, 0.06, c.a))
				_itens.draw_rect(Rect2(m + Vector2(-6.5, -1.5), Vector2(13, 4)), Color(0.6, 0.08, 0.06, c.a))
		_itens.draw_string(ThemeDB.fallback_font, o + Vector2(4, 50), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, 20, 11, Color(osso, a * 0.6))
		if tem and Mochila.MAXIMO[q] > 1:
			_itens.draw_string(ThemeDB.fallback_font, o + Vector2(30, 50), "x%d" % Mochila.itens[q], HORIZONTAL_ALIGNMENT_RIGHT, 21, 13, c)
	if Mochila.atual == "gravador" and Mochila.tem("gravador") and _aceso > 0:
		_escreve(Vector2(tela.x - 422, tela.y - 84), tr("Fita: %s") % tr(Mochila.FITAS[Mochila.fita]), 14, Color(osso, a))
	if d._facho.visible or fe.girando:
		var b: float = Mochila.bateria
		_itens.draw_rect(Rect2(tela.x - 262, tela.y - 12, 234, 3), Color(0, 0, 0, 0.5))
		_itens.draw_rect(Rect2(tela.x - 262, tela.y - 12, 234 * b, 3), Color(1, 0.8, 0.45, 0.9) if b > 0.15 else Color(0.9, 0.25, 0.15, 0.9))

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
