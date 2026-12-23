extends Node
## Raiz do jogo: carrega a cena, pausa, reinicia e ajusta a qualidade.

var ui := Interface.new()
var cena: Node3D
var qual_cena := 0              # 0 floresta, 1 vale, 2 area de teste
var qual := 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	abrir()

func abrir() -> void:
	get_tree().paused = false
	if cena:
		cena.queue_free()
		await cena.tree_exited
	if qual_cena == 0:
		Mochila.zerar()
	elif qual_cena == 2:
		for q in Mochila.MAXIMO:
			Mochila.por(q, Mochila.MAXIMO[q])
	cena = [Campo, Vale, AreaTeste][qual_cena].new()
	cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(cena)
	ui.cena = cena
	ui.depurar = qual_cena == 2
	cena.legenda.connect(ui.legendar)
	cena.cinema.connect(ui.cinema)
	cena.terminou.connect(_fim)
	cena.davi.morreu.connect(_morte)
	_qualidade()
	match qual_cena:
		0: ui.abrir("THE SILENT AGE", "Floresta dos Sussurros", "Siga a trilha até a luz vermelha. Eles escutam.", true)
		1: ui.abrir("", "Vale dos Gigantes", "", false)
		2: ui.abrir("", "", "", true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _fim() -> void:
	cena.davi.controle = false
	if qual_cena == 0:
		await ui.escurecer()
		qual_cena = 1
		abrir()
	else:
		ui.encerrar()

func _morte(regra: String) -> void:
	var esta := cena
	await ui.morrer(regra)
	if cena != esta or not is_instance_valid(esta):       # recomecou ou trocou de cena no meio
		return
	cena.renascer()
	ui.renascer()

func _qualidade() -> void:
	get_viewport().scaling_3d_scale = [0.6, 0.8, 1.0][qual]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][qual], true)
	cena.qualidade(qual)

func _caderno(abrir_: bool) -> void:
	ui.pagina.visible = abrir_
	ui.pagina.queue_redraw()
	get_tree().paused = abrir_
	ui.som("pagina")

func _pausar(p: bool) -> void:
	get_tree().paused = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
	ui.pausar(p)

func _unhandled_input(e: InputEvent) -> void:
	if ui.pagina.visible:
		if e.is_action_pressed("caderno") or e.is_action_pressed("pausa"):
			_caderno(false)
		elif e.is_action_pressed("esquerda") or e.is_action_pressed("direita"):
			ui.pagina.virar(1 if e.is_action_pressed("direita") else -1)
			ui.som("pagina")
		return
	if e.is_action_pressed("caderno") and not get_tree().paused and cena.davi.controle:
		_caderno(true)
	elif e.is_action_pressed("pausa"):
		_pausar(not get_tree().paused)
	elif get_tree().paused and e is InputEventMouseButton and e.pressed:
		_pausar(false)
	elif e.is_action_pressed("depurar"):
		ui.depurar = not ui.depurar
	elif e.is_action_pressed("trocar_cena"):
		var no_fim: bool = qual_cena == 1 and not cena.davi.controle
		qual_cena = 0 if no_fim else (qual_cena + 1) % 3
		abrir()
	elif e.is_action_pressed("qualidade"):
		qual = (qual + 1) % 3
		_qualidade()
		ui.avisar("Qualidade: " + ["baixa", "média", "alta"][qual])
	elif e.is_action_pressed("reiniciar") and (get_tree().paused or not cena.davi.controle):
		abrir()
	elif e.is_action_pressed("sair") and (get_tree().paused or not cena.davi.controle):
		get_tree().quit()

func _notification(o: int) -> void:
	if o == NOTIFICATION_APPLICATION_FOCUS_OUT and cena and cena.davi and cena.davi.controle and not OS.has_feature("editor") and not get_tree().paused:
		_pausar(true)
