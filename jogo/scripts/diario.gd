extends Node
## O que o jogo estava fazendo, escrito no disco na hora. Se ele fechar sozinho, na proxima vez a tela inicial
## avisa e abre a pasta com o arquivo. Fica so no computador de quem joga.

const ARQUIVO := "user://diario.txt"
const QUEDA := "user://diario_da_queda.txt"

var caiu := false               # da ultima vez o jogo nao saiu pela porta
var _f: FileAccess
var _t := 0.0
var onde := Callable()          # quem sabe dizer o que esta acontecendo

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	abrir()

func abrir() -> void:
	caiu = false
	if FileAccess.file_exists(ARQUIVO):
		var antes := FileAccess.get_file_as_string(ARQUIVO)
		if antes != "" and not antes.strip_edges().ends_with("FIM"):
			caiu = true
			var q := FileAccess.open(QUEDA, FileAccess.WRITE)
			if q:
				q.store_string(antes)
	_f = FileAccess.open(ARQUIVO, FileAccess.WRITE)
	anotar("%s | %s | %s | %s" % [OS.get_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), Engine.get_version_info().string])

func anotar(o: String) -> void:
	if _f:
		_f.store_line("%.1f  %s" % [Time.get_ticks_msec() / 1000.0, o])
		_f.flush()

func fim() -> void:
	anotar("FIM")
	_f = null

func _process(dt: float) -> void:
	_t -= dt
	if _t > 0 or not _f:
		return
	_t = 5.0
	anotar("%s  fps %d  video %d MB  memoria %d MB" % [onde.call() if onde.is_valid() else "", Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, OS.get_static_memory_usage() >> 20])
