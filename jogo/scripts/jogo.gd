extends Node
## Raiz do jogo: carrega a cena, pausa, reinicia e ajusta a qualidade.

var ui := Interface.new()
var cena: Node3D
var no_campo := true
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
	cena = Campo.new() if no_campo else AreaTeste.new()
	cena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(cena)
	ui.cena = cena
	ui.depurar = not no_campo
	cena.legenda.connect(ui.legendar)
	cena.terminou.connect(func() -> void:
		cena.davi.controle = false
		ui.encerrar())
	_qualidade()
	ui.abrir(no_campo)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _qualidade() -> void:
	get_viewport().scaling_3d_scale = [0.6, 0.8, 1.0][qual]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][qual], true)
	cena.qualidade(qual)

func _pausar(p: bool) -> void:
	get_tree().paused = p
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED
	ui.pausar(p)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pausa"):
		_pausar(not get_tree().paused)
	elif get_tree().paused and e is InputEventMouseButton and e.pressed:
		_pausar(false)
	elif e.is_action_pressed("depurar"):
		ui.depurar = not ui.depurar
	elif e.is_action_pressed("trocar_cena"):
		no_campo = not no_campo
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
