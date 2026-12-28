extends Node
## As configuracoes: tela, imagem, som e controles. O padrao e o jogo como sempre foi; so o que muda e aplicado.

signal mudou(k: String)

const ARQUIVO := "user://opcoes.cfg"
## trilha: 0 sem pontos no chao, 1 discreta, 2 marcada.
## tela: 0 inteira, 1 janela, 2 inteira exclusiva. monitor: -1 e onde o sistema abrir.
const PADRAO := {"tela": 0, "monitor": -1, "tamanho": 0, "vsync": 1, "quadros": 0, "qualidade": 1, "brilho": 1.0, "contraste": 1.0, "campo": 72.0, "tremor": 1.0, "filme": 1.0, "letra": 1, "trilha": 1, "fps": 0,
	"geral": 1.0, "efeitos": 1.0, "vozes": 1.0, "ambiente": 1.0, "fundo": 1, "mouse": 1.0, "inverter": 0}
const TAMANHOS := [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const QUADROS := [0, 30, 60, 120, 144]
## [menor, maior, passo] do que se arrasta.
const FAIXA := {"brilho": [0.5, 1.6, 0.05], "contraste": [0.7, 1.3, 0.05], "campo": [60.0, 95.0, 1.0], "tremor": [0.0, 1.0, 0.1], "filme": [0.0, 1.0, 0.1],
	"geral": [0.0, 1.0, 0.05], "efeitos": [0.0, 1.0, 0.05], "vozes": [0.0, 1.0, 0.05], "ambiente": [0.0, 1.0, 0.05], "mouse": [0.2, 3.0, 0.1]}
const CANAIS := {"efeitos": "Efeitos", "vozes": "Vozes", "ambiente": "Ambiente"}
## Comeco dos nomes dos arquivos em que alguem fala.
const FALA := ["caio_", "cecilia_", "cha_", "dalva_", "davi_", "ela_", "elias_", "genesis_", "hel_", "iara_", "iris_", "joa_", "lia_", "lig_", "luz_g", "luz_pedido", "mot_", "mundo_", "nilda_", "pantano_lia", "porta_diga", "porta_re",
	"radio_", "ref_", "registro_", "rui_", "tecnico_", "telefone_lia", "teste31", "tome_", "torre_registro", "ves_", "vigia_", "voz", "isca_", "nav_", "che_1", "che_2", "che_3", "che_4", "che_5", "che_6", "ext_1", "ext_2", "ext_3", "ext_4", "ext_5", "ext_6"]

var v := PADRAO.duplicate()
var gravar := true
var _fontes := {}                                # tocador -> o som que ja foi mandado para o canal certo
var _fps := Label.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	for c: String in CANAIS.values():
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, c)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	get_tree().node_added.connect(_entrou)
	get_tree().node_removed.connect(func(n: Node) -> void: _fontes.erase(n))
	ler()
	for k: String in v:
		if k not in ["tela", "monitor", "tamanho"] and v[k] != PADRAO[k]:
			_aplicar(k)
	if v.tela != 0 or _monitor() != _atual():
		janela.call_deferred()
	var c := CanvasLayer.new()
	c.layer = 120
	add_child(c)
	c.add_child(_fps)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_fps.position += Vector2(-14, 8)
	_fps.add_theme_constant_override("outline_size", 5)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.visible = v.fps == 1

func ler() -> void:
	var c := ConfigFile.new()
	c.load(ARQUIVO)
	for k: String in PADRAO:
		var q: Variant = c.get_value("opcoes", k, PADRAO[k])
		if q is float or q is int:                       # arquivo mexido a mao nao derruba o jogo
			v[k] = clampf(q, FAIXA[k][0], FAIXA[k][1]) if FAIXA.has(k) else int(q)
	v.tela = clampi(v.tela, 0, 2)
	v.tamanho = clampi(v.tamanho, 0, TAMANHOS.size() - 1)
	v.quadros = v.quadros if v.quadros in QUADROS else 0
	v.qualidade = clampi(v.qualidade, 0, 2)
	v.letra = clampi(v.letra, 0, 2)
	v.trilha = clampi(v.trilha, 0, 2)

func salvar() -> void:
	if not gravar:
		return
	var c := ConfigFile.new()
	c.load(ARQUIVO)
	for k: String in v:
		if v[k] == PADRAO[k]:
			if c.has_section_key("opcoes", k):
				c.erase_section_key("opcoes", k)
		else:
			c.set_value("opcoes", k, v[k])
	c.save(ARQUIVO)

func por(k: String, x: Variant) -> void:
	if FAIXA.has(k):
		x = clampf(snappedf(x, FAIXA[k][2]), FAIXA[k][0], FAIXA[k][1])
	if v[k] == x:
		return
	v[k] = x
	_aplicar(k)
	salvar()
	mudou.emit(k)

func restaurar() -> void:
	var tela: bool = v.tela != 0 or v.monitor != -1
	v = PADRAO.duplicate()
	for k: String in v:
		if k not in ["tela", "monitor", "tamanho"]:
			_aplicar(k)
	if tela:
		janela()
	salvar()
	mudou.emit("")

## Quanto da barra esta cheio; -1 se nao e de arrastar.
func fracao(k: String) -> float:
	return inverse_lerp(FAIXA[k][0], FAIXA[k][1], v[k]) if FAIXA.has(k) else -1.0

## Um passo para um lado. O que e de escolher da a volta.
func passo(k: String, d: int) -> void:
	match k:
		"tela": por(k, posmod(v.tela + d, 3))
		"monitor": por(k, posmod(_monitor() + d, monitores()))
		"tamanho": por(k, posmod(v.tamanho + d, TAMANHOS.size()))
		"quadros": por(k, QUADROS[posmod(QUADROS.find(v.quadros) + d, QUADROS.size())])
		"qualidade", "letra", "trilha": por(k, posmod(v[k] + d, 3))
		"vsync", "fps", "fundo", "inverter": por(k, 1 - v[k])
		_: por(k, v[k] + d * FAIXA[k][2])

func _aplicar(k: String) -> void:
	match k:
		"tela", "monitor": janela()
		"tamanho":
			if v.tela == 1:
				janela()
		"vsync":
			if not _sem_tela():
				DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
		"quadros": Engine.max_fps = v.quadros
		"fps": _fps.visible = v.fps == 1
		"geral": _volume(0, v.geral)
		"efeitos", "vozes", "ambiente": _volume(AudioServer.get_bus_index(CANAIS[k]), v[k])

func _volume(i: int, x: float) -> void:
	AudioServer.set_bus_mute(i, x <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(x * x, 0.0001)))      # ao quadrado: a metade da barra soa como metade

# ---------- janela e monitor ----------

func _sem_tela() -> bool:
	return DisplayServer.get_name() == "headless"

func monitores() -> int:
	return maxi(1, DisplayServer.get_screen_count())

func _atual() -> int:
	return 0 if _sem_tela() else DisplayServer.window_get_current_screen()

## O escolhido, se ainda esta ligado; se nao, onde a janela esta.
func _monitor() -> int:
	return v.monitor if v.monitor >= 0 and v.monitor < monitores() else _atual()

func janela() -> void:
	if _sem_tela():
		return
	var m := _monitor()
	if v.tela == 1 or m != _atual():                     # em tela inteira a janela nao muda de monitor
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if m != _atual():
			DisplayServer.window_set_current_screen(m)
	if v.tela == 1:
		var livre := DisplayServer.screen_get_usable_rect(m)
		var t := Vector2i(TAMANHOS[v.tamanho]).min(livre.size - Vector2i(16, 48))
		DisplayServer.window_set_size(t)
		DisplayServer.window_set_position(livre.position + (livre.size - t) / 2 + Vector2i(0, 14))
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v.tela == 0 else DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)

## F11 troca entre janela e tela inteira em qualquer momento.
func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("tela_cheia"):
		por("tela", 0 if v.tela == 1 else 1)

func _notification(o: int) -> void:
	if v.fundo == 0 and o in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_IN]:
		AudioServer.set_bus_mute(0, o == NOTIFICATION_APPLICATION_FOCUS_OUT or v.geral <= 0.001)

# ---------- cada som no seu canal ----------

func _entrou(n: Node) -> void:
	if n is AudioStreamPlayer or n is AudioStreamPlayer3D:
		_fontes[n] = null

static func canal(nome: String) -> String:
	if FALA.any(func(p: String) -> bool: return nome.begins_with(p)):
		return "Vozes"
	return "Ambiente" if nome.ends_with("_loop") or nome.begins_with("musica") else "Efeitos"

func _process(_dt: float) -> void:
	for n: Node in _fontes:
		var s: AudioStream = n.stream
		if s and _fontes[n] != s:
			_fontes[n] = s
			n.bus = canal(s.resource_path.get_file().get_basename())
	if _fps.visible:
		_fps.text = "%d fps" % Engine.get_frames_per_second()

# ---------- como aparece no menu ----------

const PAGINAS := {
	"Imagem": [["Modo de tela", "tela"], ["Monitor", "monitor"], ["Tamanho da janela", "tamanho"], ["Qualidade da imagem", "qualidade"], ["Brilho", "brilho"], ["Contraste", "contraste"], ["Campo de visão", "campo"], ["Efeito de filme", "filme"], ["Sincronia vertical", "vsync"], ["Limite de quadros", "quadros"], ["Mostrar quadros por segundo", "fps"]],
	"Som": [["Volume geral", "geral"], ["Animais e efeitos", "efeitos"], ["Vozes", "vozes"], ["Ambiente e música", "ambiente"], ["Som com o jogo em segundo plano", "fundo"]],
	"Controles e legendas": [["Sensibilidade do mouse", "mouse"], ["Inverter o olhar vertical", "inverter"], ["Caminho no chão", "trilha"], ["Tremor da câmera", "tremor"], ["Tamanho das legendas", "letra"]]}

func texto(k: String) -> String:
	match k:
		"tela": return tr(["Tela inteira", "Janela", "Tela inteira exclusiva"][v.tela])
		"monitor":
			var t := DisplayServer.screen_get_size(_monitor())
			return tr("%d de %d") % [_monitor() + 1, monitores()] + ("    %d x %d" % [t.x, t.y] if t.x > 0 else "")
		"tamanho": return "%d x %d" % [TAMANHOS[v.tamanho].x, TAMANHOS[v.tamanho].y] if v.tela == 1 else tr("só no modo janela")
		"qualidade": return tr(["baixa", "média", "alta"][v.qualidade])
		"letra": return tr(["pequeno", "normal", "grande"][v.letra])
		"trilha": return tr(["sem pontos", "discreto", "marcado"][v.trilha])
		"quadros": return tr("sem limite") if v.quadros == 0 else str(v.quadros)
		"campo": return "%d°" % int(v.campo)
		"vsync", "fps", "fundo", "inverter": return tr("ligado") if v[k] == 1 else tr("desligado")
	return "%d%%" % roundi(v[k] * 100)
