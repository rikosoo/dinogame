class_name Interface
extends CanvasLayer
## Interface minima. F1 mostra a depuracao: numeros e aneis de som.

const CONTROLES := "{W}{A}{S}{D} andar    Shift correr    Ctrl ou C agachar    Espaço pular\nV troca a câmera    F lanterna    T dá corda nela\nE pegar    1 a 4 escolhe    Botão esquerdo usa    Botão direito binóculo    Tab caderno e progresso    M mapa\nEsc pausa    L idioma    F9 esconde os avisos da tela"

var cena: Node3D
var depurar := false
var filmando := false
var _preto := ColorRect.new()
var _legenda := Label.new()
var _ajuda := Label.new()
var _lida := 0.0
var _titulo := Label.new()
var _sub := Label.new()
var _debug := Label.new()
var _aviso := Label.new()
var _folego := ColorRect.new()
var _placas := Control.new()
var _dor := TextureRect.new()
var _cones := ImmediateMesh.new()
var pagina := Pagina.new()
var exame := Exame.new()
var mapa := Mapa.new()
var escolha := Escolha.new()
var _feito := 0.0            # segundos em que o passo cumprido fica na tela
var _feito_texto := ""
var _nomes: Array[Rect2] = []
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
	var ajusta := func(_k: String) -> void:
		ism.set_shader_parameter("brilho", Opcoes.v.brilho)
		ism.set_shader_parameter("contraste", Opcoes.v.contraste)
		ism.set_shader_parameter("forca", Opcoes.v.filme)
		_legenda.add_theme_font_size_override("font_size", [19, 24, 32][Opcoes.v.letra])
	Opcoes.mudou.connect(ajusta)
	ajusta.call_deferred("")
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
	add_child(exame)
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
	exame.queue_redraw()

func som(nome: String) -> void:
	_voz.stream = Kit.som(nome)
	_voz.play()

func legendar(t: String, s: float) -> void:
	_mostrar(_legenda, t, s)

## Nome do lugar, ao chegar nele pela primeira vez.
func chegou(nome: String) -> void:
	_mostrar(_sub, nome, 3.0, 1.0)

func avisar(t: String) -> void:
	if escolha.visible:                # a lista cobre a tela: o aviso sai nela
		escolha.nota = Idioma.t(t)
		escolha.queue_redraw()
	_mostrar(_aviso, t, 3.5, 0.1)

## F9: some com setas, legendas e itens, para fotografar ou gravar. Ficam o papel, o mapa, os menus e as faixas de cinema.
func filmar(sim: bool) -> void:
	filmando = sim
	for q in get_children():
		if q is CanvasItem and q not in [exame, escolha, mapa, pagina, _preto, _dor, _lente] and not (q is ColorRect and q in _faixas):
			q.visibility_layer = 0 if sim else 1

func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("filmar"):
		filmar(not filmando)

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
		for x: Label in [_titulo, _sub, _ajuda]:
			_mostrar(x, "", 0.01, 0.01)
	else:
		escolha.fechar()
		_preto.color.a = 0
		_mostrar(_titulo, "", 0.01, 0.01)
		_mostrar(_sub, "", 0.01, 0.01)

func _process(dt: float) -> void:
	if not is_instance_valid(cena) or not cena.davi:
		return
	var d: Davi = cena.davi
	if _ajuda.modulate.a > 0.9:               # leu e saiu andando: a ajuda nao fica na frente
		_lida += dt
		if _lida > 1.5 and (d.mov.velocidade() > 1.0 or Input.is_action_just_pressed("pegar") or Input.is_action_just_pressed("saltar")):
			_mostrar(_ajuda, "", 0.01, 0.01)
	else:
		_lida = 0.0
	var tela := get_viewport().get_visible_rect().size
	var quer := 0.0 if d.ferimentos == 0 else 0.35 + 0.2 * d.ferimentos + 0.08 * sin(Time.get_ticks_msec() * 0.006)
	if d._sem_dano > 1.1 and d.ferimentos > 0:
		quer = 1.0
	_dor.modulate.a = lerpf(_dor.modulate.a, quer, 1.0 - exp(-(16.0 if quer >= 1.0 else 3.0) * dt))
	_aceso -= dt
	if d.controle and not mapa.visible:
		_objetivo -= dt
		_feito -= dt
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

## Com a camera de Otto: o convite para clicar, as estrelas que este bicho ja tem e a foto que acabou de sair.
func _desenhar_camera(fe: Ferramentas, tela: Vector2, osso: Color) -> void:
	if not Retratos.tem_camera():
		return
	var ouro := Color(0.95, 0.72, 0.36)
	_escreve(Vector2(tela.x / 2 - 400, 34), tr("Botão esquerdo: fotografar      Roda do mouse: zoom") + "      " + tr("%d de %d") % [Retratos.quantos(), Caderno.ORDEM.size()], 16, osso, 800.0)
	if fe.observado != "":
		for i in 3:
			Retratos.estrela(_itens, Vector2(tela.x / 2 - 24 + i * 24, 56), 9, ouro if i < Retratos.estrelas(fe.observado) else Color(osso, 0.28))
	if fe.retrato:
		var t: float = fe.retrato.t
		var k := clampf(t * 2.0, 0, 1)
		_itens.draw_set_transform(Vector2(tela.x * 0.135, tela.y * 0.40 + 26 * smoothstep(0.35, 0.0, 4.5 - t)), -0.05)
		_itens.draw_rect(Rect2(-124, -92, 248, 206), Color(0.86, 0.83, 0.74, k))
		if fe.retrato.textura:
			_itens.draw_texture_rect(fe.retrato.textura, Rect2(-114, -82, 228, 157), false, Color(1, 1, 1, k))
		_itens.draw_string(ThemeDB.fallback_font, Vector2(-112, 101), Caderno.PAGINAS[fe.retrato.especie][0], HORIZONTAL_ALIGNMENT_LEFT, 160, 14, Color(0.17, 0.13, 0.10, k))
		for i in 3:
			Retratos.estrela(_itens, Vector2(64 + i * 20, 95), 8, Color(0.70, 0.42, 0.06, k) if i < fe.retrato.estrelas else Color(0.17, 0.13, 0.10, 0.2 * k))
		_itens.draw_set_transform(Vector2.ZERO)

func _escreve(p: Vector2, t: String, tam: int, c: Color, larg := 400.0) -> void:
	var f := ThemeDB.fallback_font
	_itens.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, 5, Color(0, 0, 0, c.a * 0.8))
	_itens.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_CENTER, larg, tam, c)

## Um trofeu novo: nome em dourado e o som das conquistas.
func trofeu(id: String) -> void:
	som("elite" if id == "platina" else "item")
	avisar(tr("Troféu: %s    [Tab]") % tr(Trofeus.LISTA[id][0]))

func _tarefa_mudou(id: String, aviso: String) -> void:
	mapa.queue_redraw()
	_objetivo = 9.0
	if id != "" and aviso == "" and id == Missoes.seguida and id != "silencio" and Missoes.passo[id] > 0:
		_feito = 3.4
		_objetivo = 12.0
		_feito_texto = tr(Missoes.LISTA[id].passos[Missoes.passo[id] - 1])
		som("item")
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
	# todas as tarefas abertas ao mesmo tempo; a que ele segue fica maior e dourada
	var s := Missoes.seguida
	var p := d.global_position
	_nomes.clear()
	for id: String in Missoes.visiveis():
		if id != s:
			_na_bussola(id, _onde_fica(id), p, c, meia, abre, Color(0.80, 0.86, 0.84, 0.75), false)
	if not Missoes.achada(s):
		return
	if not Missoes.feita(s) and not Missoes.ocultas.has(s):
		_na_bussola(s, _onde_fica(s), p, c, meia, abre, ouro, true)
	var q := Vector2(c.x - 330, c.y + 50)
	if _feito > 0:                                 # o que acabou de ser cumprido, riscado, antes do proximo passo
		var k := clampf(_feito, 0, 1)
		var verde := Color(0.62, 0.86, 0.48, k)
		var larg := minf(f.get_string_size(_feito_texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, 660)
		_quadro.draw_multiline_string_outline(f, q, _feito_texto, HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, 5, Color(0, 0, 0, 0.8 * k))
		_quadro.draw_multiline_string(f, q, _feito_texto, HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, verde)
		var v := Vector2(c.x - larg / 2 - 24, q.y - 6)
		_quadro.draw_polyline(PackedVector2Array([v + Vector2(-8, 0), v + Vector2(-2, 7), v + Vector2(10, -9)]), verde, 3.5, true)
	elif not Missoes.feita(s) and not Missoes.ocultas.has(s) and (_objetivo > 0 or Missoes.LISTA[s].has("historia")):       # a historia fica sempre escrita, mais apagada
		var k := clampf(_objetivo, 0.62, 1) if Missoes.LISTA[s].has("historia") else clampf(_objetivo, 0, 1)
		_quadro.draw_multiline_string_outline(f, q, tr(Missoes.texto(s)), HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, 5, Color(0, 0, 0, 0.75 * k))
		_quadro.draw_multiline_string(f, q, tr(Missoes.texto(s)), HORIZONTAL_ALIGNMENT_CENTER, 660, 17, -1, Color(0.92, 0.90, 0.82, k))

func _onde_fica(id: String) -> Vector2:
	return cena.alvo(id) if cena.has_method("alvo") else Missoes.alvo(id)

func _na_bussola(id: String, alvo: Vector2, p: Vector3, c: Vector2, meia: float, abre: float, cor: Color, segue: bool) -> void:
	if alvo == Vector2.INF:
		return
	var d: Davi = cena.davi
	var v := alvo - Vector2(p.x, p.z)
	var a := wrapf(atan2(v.x, -v.y) + d.cam.yaw, -PI, PI)
	var m := c + Vector2(clampf(a / abre, -1, 1) * meia, 5)
	if segue:
		if absf(a) > abre:                         # atras: uma seta diz para que lado virar
			var l := signf(a)
			_quadro.draw_colored_polygon(PackedVector2Array([m + Vector2(l * 16, 0), m + Vector2(l * 4, -8), m + Vector2(l * 4, 8)]), cor)
		else:
			_losango(m, 8, cor)
		var f := ThemeDB.fallback_font
		var t := "%d m" % int(v.length())
		_quadro.draw_string_outline(f, m + Vector2(-40, 25), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, 4, Color(0, 0, 0, 0.7))
		_quadro.draw_string(f, m + Vector2(-40, 25), t, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, cor)
	elif absf(a) <= abre:
		_losango(m, 5, cor)
	if Nivel.dicas():
		_marca(d, id, alvo, cor, segue)

func _losango(v: Vector2, r: float, cor: Color) -> void:
	_quadro.draw_colored_polygon(PackedVector2Array([v + Vector2(0, -r), v + Vector2(r, 0), v + Vector2(0, r), v + Vector2(-r, 0)]), cor)

## Por onde ir: so a historia tem trilha marcada. O resto se acha no rumo do losango.
func _caminho_ate(id: String, p: Vector2, alvo: Vector2) -> PackedVector2Array:
	if cena.has_method("guia"):
		return cena.guia(id)
	if cena is Campo and Missoes.LISTA[id].has("historia") and id != "iara":
		return Mundo.caminho(p, alvo)
	return PackedVector2Array()

## O caminho no chao, a frente dele. Discreto: riscos claros que so se veem de perto e somem em quem ja anda no rumo certo.
## Marcado: os pontos dourados. Quem marca a chegada e o losango, que nao sai do lugar.
var _perdido := 1.0              # quanto os riscos aparecem: parado ou fora do rumo, eles voltam

func _pontinhos(d: Davi, l: PackedVector2Array, ouro: Color) -> void:
	var forte: bool = Opcoes.v.trilha == 2
	if Opcoes.v.trilha == 0:
		return
	var ate := 48.0 if forte else 24.0
	var passo_ := 2.6 if forte else 3.6
	if not forte:
		var rumo := (l[1] - l[0]).normalized()
		var anda := Vector2(d.velocity.x, d.velocity.z)
		var certo := anda.length() > 0.8 and anda.normalized().dot(rumo) > 0.75
		_perdido = move_toward(_perdido, 0.0 if certo else 1.0, 0.006 if certo else 0.02)
	var tela := _quadro.size
	var esc := tela / get_viewport().get_visible_rect().size
	var andou := 0.0
	var prox := 3.5
	for i in range(1, l.size()):
		var trecho := l[i - 1].distance_to(l[i])
		while prox <= andou + trecho and prox < ate:
			var q := l[i - 1].move_toward(l[i], prox - andou)
			var frente := (l[i] - l[i - 1]).normalized() * 0.55
			var no := Vector3(q.x, cena.altura(q.x, q.y) + 0.12, q.y)
			prox += passo_
			var ponta := Vector3(q.x + frente.x, cena.altura(q.x + frente.x, q.y + frente.y) + 0.12, q.y + frente.y)
			if d.cam.is_position_behind(no) or d.cam.is_position_behind(ponta):
				continue
			var v := d.cam.unproject_position(no) * esc
			if v.x < 0 or v.x > tela.x or v.y < 0 or v.y > tela.y:
				continue
			var longe := no.distance_to(d.cam.global_position)
			if not forte:
				var some := (0.10 + 0.32 * _perdido) * (1.0 - longe / 28.0)
				if some > 0.01:
					_quadro.draw_line(v, d.cam.unproject_position(ponta) * esc, Color(0.92, 0.90, 0.80, some), clampf(26.0 / longe, 1.0, 5.0) * tela.y / 1080.0, true)
				continue
			var r := clampf(75.0 / longe, 2.6, 13.0) * tela.y / 1080.0 * 1.3
			_quadro.draw_set_transform(v, 0.0, Vector2(1.0, 0.6))
			_quadro.draw_circle(Vector2.ZERO, r + 1.5, Color(0, 0, 0, 0.30 * (1.0 - longe / 60.0)))
			_quadro.draw_circle(Vector2.ZERO, r, Color(ouro, 0.95 * (1.0 - longe / 70.0)))
			_quadro.draw_set_transform(Vector2.ZERO)
		andou += trecho
		if andou > ate:
			return

## O losango no mundo: fica onde a tarefa acontece, e nao anda na frente do jogador.
func _marca(d: Davi, id: String, alvo: Vector2, cor: Color, segue: bool) -> void:
	var p := Vector2(d.global_position.x, d.global_position.z)
	var falta := p.distance_to(alvo)
	if segue:
		var l := _caminho_ate(id, p, alvo)
		if l.size() > 1:
			falta = 0.0
			for i in range(1, l.size()):
				falta += l[i - 1].distance_to(l[i])
			_pontinhos(d, l, cor)
	if falta < 3:
		return
	var tela := _quadro.size
	var cam := d.cam
	var no := Vector3(alvo.x, cena.altura(alvo.x, alvo.y) + 2.1, alvo.y)
	var v := cam.unproject_position(no) * (tela / get_viewport().get_visible_rect().size)
	var atras := cam.is_position_behind(no)
	var fora := atras or v.x < 60 or v.x > tela.x - 60
	if fora and not segue:
		return
	if fora:
		var lado := cam.global_basis.x.dot(no - cam.global_position)
		v = Vector2(tela.x - 60 if lado > 0 else 60.0, tela.y * 0.5)
	v.y = clampf(v.y, 130, tela.y - 150)
	if fora:
		var x := 1.0 if v.x > tela.x / 2 else -1.0
		_quadro.draw_colored_polygon(PackedVector2Array([v + Vector2(18 * x, 0), v + Vector2(-4 * x, -13), v + Vector2(-4 * x, 13)]), Color(cor, 0.9))
	else:
		var r := (10.0 if segue else 6.0) * (1.0 + 0.12 * sin(Time.get_ticks_msec() * 0.004) if segue else 1.0)
		_losango(v, r + 3, Color(0, 0, 0, 0.55))
		_losango(v, r, Color(cor, 0.9 if segue else 0.7))
	var f := ThemeDB.fallback_font
	var tam := 15 if segue else 12
	var t := "%d m" % int(falta)
	if not segue:                                   # o nome, se nao cair em cima de outro
		t = "%s  %s" % [tr(Missoes.LISTA[id].nome), t]
	var larg := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var caixa := Rect2(v + Vector2(-larg / 2, 20 if segue else 9), Vector2(larg, tam + 5))
	while _nomes.any(func(o: Rect2) -> bool: return o.intersects(caixa)):
		caixa.position.y += tam + 6
	_nomes.append(caixa)
	_quadro.draw_string_outline(f, caixa.position + Vector2(0, tam), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.75))
	_quadro.draw_string(f, caixa.position + Vector2(0, tam), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(cor, 0.9 if segue else 0.75))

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
			var raio := 142.0 if sin(a) < -0.5 and _aviso.text != "" and _aviso.modulate.a > 0.05 else 232.0      # nunca por cima de um aviso
			var q := c + Vector2.from_angle(a) * raio + Vector2(-120, 6)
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

var _carga := 0.0                # o que o anel mostra, um pouco atras do valor real
var _estouro := 9.0              # segundos desde que encheu
var _anel_em := 0

## O anel de quem segura uma tecla: trilho cinza e azul que enche, com a ponta acesa. Cheio, estoura num clarao.
func _anel_de_carga(c: Vector2, k: float, letra: String) -> void:
	var agora := Time.get_ticks_msec()
	var dt := clampf((agora - _anel_em) / 1000.0, 0.0, 0.1)
	_anel_em = agora
	_estouro += dt
	if k <= 0.0:
		if _carga > 0.86:
			_estouro = 0.0
		_carga = 0.0
	else:
		_carga = k if k < _carga else lerpf(_carga, k, minf(1.0, dt * 18.0))
	var f := ThemeDB.fallback_font
	if _estouro < 0.45:
		var e := _estouro / 0.45
		_itens.draw_arc(c, 30 + 26 * sqrt(e), 0, TAU, 56, Color(0.45, 0.80, 1.0, 0.85 * (1.0 - e)), 5.0 * (1.0 - e) + 1.0, true)
		_itens.draw_circle(c, 30, Color(0.35, 0.72, 1.0, 0.28 * (1.0 - e)))
	if _carga <= 0.0:
		return
	var t := agora / 1000.0
	var bate := 0.5 + 0.5 * sin(t * 7.0)
	_itens.draw_circle(c, 36, Color(0.03, 0.05, 0.08, 0.62))
	_itens.draw_arc(c, 30, 0, TAU, 56, Color(0.46, 0.48, 0.51, 0.75), 7.0, true)
	_itens.draw_arc(c, 34.5, 0, TAU, 56, Color(0.72, 0.74, 0.77, 0.55), 1.2, true)
	_itens.draw_arc(c, 25.5, 0, TAU, 56, Color(0.72, 0.74, 0.77, 0.35), 1.0, true)
	var de := -PI / 2
	var ate := de + TAU * _carga
	_itens.draw_arc(c, 30, de, ate, 56, Color(0.20, 0.58, 1.0, 0.22 + 0.12 * bate), 14.0, true)      # o brilho em volta
	var n := maxi(2, int(40 * _carga))
	for i in n:                                      # do azul fundo ao claro
		var a := lerpf(de, ate, float(i) / n)
		_itens.draw_arc(c, 30, a, lerpf(de, ate, float(i + 1) / n) + 0.02, 4, Color(0.10, 0.36, 0.86).lerp(Color(0.46, 0.84, 1.0), float(i) / n), 6.0, true)
	var ponta := c + Vector2.from_angle(ate) * 30
	_itens.draw_circle(ponta, 7.5 + 1.5 * bate, Color(0.45, 0.82, 1.0, 0.35))
	_itens.draw_circle(ponta, 4.2, Color(0.90, 0.97, 1.0))
	for i in 3:                                      # faiscas que ficam para tras
		var a := ate - 0.22 * (i + 1) - 0.08 * sin(t * 9.0 + i)
		if a > de:
			_itens.draw_circle(c + Vector2.from_angle(a) * (37.0 + 3.0 * sin(t * 6.0 + i * 2.0)), 1.6 - 0.4 * i, Color(0.60, 0.88, 1.0, 0.8 - 0.2 * i))
	if letra != "":
		_itens.draw_string(f, c + Vector2(-20, 7), letra, HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Color(0.92, 0.96, 1.0))
	else:                                            # curativo: uma cruz
		_itens.draw_rect(Rect2(c + Vector2(-2.5, -9), Vector2(5, 18)), Color(0.92, 0.96, 1.0))
		_itens.draw_rect(Rect2(c + Vector2(-9, -2.5), Vector2(18, 5)), Color(0.92, 0.96, 1.0))

## Mochila no canto, bateria, o que da para pegar e o curativo em andamento.
func _desenhar_itens() -> void:
	if not is_instance_valid(cena) or not cena.davi or not cena.davi.ferramentas or cena.davi.morto or not cena.davi.controle:
		return
	var d: Davi = cena.davi
	var fe := d.ferramentas
	var tela := _itens.size
	var osso := Color(0.88, 0.86, 0.78)
	var linha := tela.y * (0.64 if _ajuda.modulate.a > 0.05 else 0.74)      # nao cobre a ajuda da abertura
	var carga := 0.0
	if fe.ponto:
		_escreve(Vector2(tela.x / 2 - 200, linha), "[E] " + tr(fe.ponto.texto), 18, osso)
		if fe.ponto.progresso > 0:
			carga = fe.ponto.progresso
	if fe.alvo:
		_escreve(Vector2(tela.x / 2 - 200, linha), tr("[E] Pegar: %s") % tr(Mochila.NOMES[fe.alvo.tipo]), 18, osso)
	if fe.chamado != "":
		_escreve(Vector2(tela.x / 2 - 200, tela.y * 0.78), tr("[G] Gravar: %s") % tr(Mochila.FITAS[fe.chamado]), 16, Color(1, 0.6, 0.5))
	if fe.progresso > 0:
		carga = fe.progresso
	_anel_de_carga(tela / 2, carga, "" if fe.progresso > 0 else "E")
	if fe.binoculo:
		_desenhar_camera(fe, tela, osso)
		if fe.observado != "" and fe.sem_recado():
			var e := fe.observado
			var y := tela.y * 0.90
			_escreve(Vector2(tela.x / 2 - 200, y), "%s   %d%%" % [Caderno.PAGINAS[e][0] if Caderno.nivel(e) > 0 else tr("Observando..."), Caderno.visto[e] * 100], 17, osso)
			_itens.draw_rect(Rect2(tela.x / 2 - 110, y + 9, 220, 5), Color(0, 0, 0, 0.6))
			_itens.draw_rect(Rect2(tela.x / 2 - 110, y + 9, 220 * Caderno.visto[e], 5), Color(0.95, 0.72, 0.36))
			if Caderno.visto[e] < 1.0:
				var bom := fe.inteiro > 0.85
				_escreve(Vector2(tela.x / 2 - 250, y + 34), tr("Corpo inteiro: bem mais rápido") if bom else tr("Enquadre o corpo inteiro: mais rápido"), 14, Color(0.62, 0.86, 0.48) if bom else Color(osso, 0.75), 500.0)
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
			_itens.draw_string(ThemeDB.fallback_font, o + Vector2(18, 50), "x%d" % Mochila.itens[q], HORIZONTAL_ALIGNMENT_RIGHT, 33, 13, c)
	if Mochila.atual == "gravador" and Mochila.tem("gravador"):
		_desenhar_fitas(tela, osso)
	for g: Pegavel in get_tree().get_nodes_in_group("pegaveis"):      # onde ele largou o gravador
		if g is Gravador and not g.pego:
			var longe := g.global_position.distance_to(d.global_position)
			var no := g.global_position + Vector3.UP * 0.7
			if longe < 90 and longe > 2.0 and not d.cam.is_position_behind(no):
				var v := d.cam.unproject_position(no) * (tela / get_viewport().get_visible_rect().size)
				_itens.draw_rect(Rect2(v + Vector2(-12, -8), Vector2(24, 15)), Color(0, 0, 0, 0.45))
				_itens.draw_rect(Rect2(v + Vector2(-12, -8), Vector2(24, 15)), osso, false, 1.6)
				for k in [-5, 5]:
					_itens.draw_arc(v + Vector2(k, -1), 3.0, 0, TAU, 12, osso, 1.5, true)
				_escreve(v + Vector2(-200, 24), "%s  %d m" % [tr("gravador"), int(longe)], 13, osso)
	if d._facho.visible or fe.girando:
		var b: float = Mochila.bateria
		_itens.draw_rect(Rect2(tela.x - 262, tela.y - 12, 234, 3), Color(0, 0, 0, 0.5))
		_itens.draw_rect(Rect2(tela.x - 262, tela.y - 12, 234 * b, 3), Color(1, 0.8, 0.45, 0.9) if b > 0.15 else Color(0.9, 0.25, 0.15, 0.9))

## As gravacoes que ele tem, com a escolhida em destaque. R passa para a proxima.
func _desenhar_fitas(tela: Vector2, osso: Color) -> void:
	var f := ThemeDB.fallback_font
	var fe: Ferramentas = cena.davi.ferramentas
	var ouro := Color(0.95, 0.72, 0.36)
	var modo := Rect2(tela.x - 302, tela.y - 108, 274, 24)          # os dois modos, com o atual aceso
	_itens.draw_rect(modo, Color(0, 0, 0, 0.5))
	for k in 2:
		var aceso := Mochila.captar == (k == 1)
		var r := Rect2(modo.position + Vector2(30 + k * 122, 2), Vector2(120, 20))
		if aceso:
			_itens.draw_rect(r, Color(0.86, 0.25, 0.18, 0.55) if k else Color(ouro, 0.32))
		_itens.draw_string(f, r.position + Vector2(2, 15), tr("CAPTAR" if k else "REPRODUZIR"), HORIZONTAL_ALIGNMENT_CENTER, 116, 13, Color(osso, 1.0 if aceso else 0.5))
	_itens.draw_string(f, modo.position + Vector2(8, 17), "[G]", HORIZONTAL_ALIGNMENT_LEFT, 26, 13, ouro)
	if Mochila.captar:
		var c := Rect2(tela.x - 302, tela.y - 160, 274, 48)
		_itens.draw_rect(c, Color(0, 0, 0, 0.5))
		var txt := tr("Ouvindo... espere um animal chamar")
		if fe.chamado != "":
			txt = tr("Clique para captar: %s") % tr(Mochila.FITAS[fe.chamado])
		elif fe.ouvido != "":
			txt = tr("Já tem: %s") % tr(Mochila.FITAS[fe.ouvido])
		_itens.draw_circle(c.position + Vector2(16, 24), 6, Color(0.9, 0.2, 0.15, 1.0 if fe.chamado != "" else 0.35 + 0.3 * sin(Time.get_ticks_msec() * 0.005)))
		_itens.draw_multiline_string(f, c.position + Vector2(32, 20), txt, HORIZONTAL_ALIGNMENT_LEFT, 236, 13, 2, Color(osso, 0.95))
		return
	var l := Mochila.fitas()
	var em := l.find(Mochila.fita)
	var cabem := mini(l.size(), 6)
	var de := clampi(em - 2, 0, l.size() - cabem)
	var o := Vector2(tela.x - 302, tela.y - 160 - cabem * 22)
	_itens.draw_rect(Rect2(o, Vector2(274, cabem * 22 + 48)), Color(0, 0, 0, 0.5))
	_itens.draw_string(f, o + Vector2(12, cabem * 22 + 41), tr("Clique: no chão    Segure: na mão"), HORIZONTAL_ALIGNMENT_LEFT, 256, 12, Color(ouro, 0.9) if fe.tocando > fe.SEGURA else Color(osso, 0.7))
	_itens.draw_string(f, o + Vector2(12, 18), tr("[R] Escolher o som    %d de %d") % [em + 1, l.size()], HORIZONTAL_ALIGNMENT_LEFT, 250, 13, Color(0.95, 0.72, 0.36))
	for k in cabem:
		var y := o.y + 26 + k * 22
		var este := de + k == em
		if este:
			_itens.draw_rect(Rect2(o.x + 6, y, 262, 21), Color(0.95, 0.72, 0.36, 0.22))
			_itens.draw_colored_polygon(PackedVector2Array([Vector2(o.x + 12, y + 5), Vector2(o.x + 20, y + 10.5), Vector2(o.x + 12, y + 16)]), Color(0.95, 0.72, 0.36))
		_itens.draw_string(f, Vector2(o.x + 27, y + 15), tr(Mochila.FITAS[l[de + k]]), HORIZONTAL_ALIGNMENT_LEFT, 236, 14, Color(osso, 1.0 if este else 0.6))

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
