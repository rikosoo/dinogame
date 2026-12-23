extends Node
## Percorre o jogo de verdade: floresta, passagem para o vale, pausa, final e recomeco.
var falhas := 0
func ok(n: String, c: bool) -> void:
	print(("ok    " if c else "FALHA ") + n)
	falhas += int(not c)
func _seg(s: float) -> void:
	await get_tree().create_timer(s, true).timeout
func _tecla(t: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = t
		e.keycode = t
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame
func _foto(n: String) -> void:
	if OS.get_cmdline_user_args().size():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + n + ".png")
func _ready() -> void:
	var foto := OS.get_cmdline_user_args().size() > 0
	Engine.time_scale = 10 if foto else 4
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	if foto:                 # com imagem, so o vale: sem placa de video as duas cenas demoram demais
		j.qual_cena = 1
		j.qual = 0
	add_child(j)
	await _seg(2)
	if not foto:
		ok("começa na floresta", j.cena is Campo)
		var f: Davi = j.cena.davi
		await _tecla(KEY_TAB)
		await _seg(0.3)
		ok("Tab abre o caderno e pausa", j.ui.pagina.visible and j.ui.pagina.size.x > 600 and get_tree().paused)
		var antes: int = j.ui.pagina.i
		await _tecla(KEY_D)
		ok("D vira a página", j.ui.pagina.i != antes)
		await _tecla(KEY_ESCAPE)
		await _seg(0.3)
		ok("Esc fecha o caderno sem pausar", not j.ui.pagina.visible and not get_tree().paused)
		f.ferir(1, f.global_position + Vector3.RIGHT)
		await _seg(2)
		ok("um golpe fere e não mata", f.ferimentos == 1 and not f.morto and j.ui._dor.modulate.a > 0.2)
		f.ferir(3, f.global_position + Vector3.RIGHT, "regra")
		await _seg(5)
		ok("morte escurece e mostra a regra", f.morto and j.ui._preto.color.a > 0.95 and j.ui._sub.text == "regra")
		await _seg(5)
		ok("renasce e a tela volta", not f.morto and f.controle and j.ui._preto.color.a < 0.05)
		f.ferir(3, f.global_position + Vector3.RIGHT, "regra")
		await _seg(1)
		await _tecla(KEY_R)            # recomecar no meio da morte nao pode quebrar nada
		await _seg(9)
		ok("R durante a morte recomeça limpo", j.cena is Campo and not j.cena.davi.morto and j.cena.eventos.get("mortes", 0) == 0 and j.ui._preto.color.a < 0.05)
		j.cena.terminou.emit()
	await _seg(9)
	ok("floresta leva ao vale", j.cena is Vale and j.cena.davi.controle)
	var d: Davi = j.cena.davi
	d.global_position = Vector3(-6, 30.4, 86)
	d.cam.yaw = 0.0
	d.cam.pitch = -0.12
	d.rotation.y = 0
	d.reset_physics_interpolation()
	await _seg(8)
	ok("cena do mirante começou", j.cena.eventos.has("mirante"))
	await _foto("f_cinema")
	await _tecla(KEY_ESCAPE)
	await _seg(0.5)
	ok("Esc pausa", get_tree().paused)
	await _foto("f_pausa")
	await _tecla(KEY_ESCAPE)
	await _seg(0.3)
	ok("Esc volta", not get_tree().paused)
	j.cena.terminou.emit()
	await _seg(9)
	await _foto("f_fim")
	if foto:
		get_tree().quit(falhas)
		return
	await _tecla(KEY_R)
	await _seg(2)
	ok("R recomeça o vale", j.cena is Vale and not j.cena.eventos.has("mirante"))
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 leva à área de teste", j.cena is AreaTeste)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 volta à floresta", j.cena is Campo)
	await _tecla(KEY_F2)
	await _seg(2)
	j.cena.terminou.emit()
	await _seg(9)
	await _tecla(KEY_F2)
	await _seg(2)
	ok("F2 na tela final volta à floresta", j.cena is Campo)
	print("fluxo: ", "TUDO OK" if falhas == 0 else "%d FALHAS" % falhas)
	get_tree().quit(falhas)
