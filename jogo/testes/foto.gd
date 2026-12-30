extends Node
## Tira fotos do campo em pontos escolhidos. godot --path jogo res://testes/foto.tscn -- <pasta> <nome,...>
var campo: Campo
var _ui: Interface

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Idioma.usar(a[2] if a.size() > 2 else "pt", false)
	if a.size() > 3 and a[3] == "sem_textos":       # fotos de divulgacao: so o mundo
		get_tree().node_added.connect(func(n: Node) -> void:
			if n is Interface:
				n.visible = false)
	if a[1].begins_with("v_"):
		await _vale(a)
		return
	if a[1].begins_with("mig_"):
		await _migracao(a)
		return
	if a[1].begins_with("tra_"):
		await _travessia(a)
		return
	if a[1].begins_with("rel_") or a[1].begins_with("vento_") or a[1].begins_with("pingo_"):
		await _relato(a)
		return
	if a[1].begins_with("mom_"):
		await _momento(a)
		return
	if a[1].begins_with("dino_"):
		await _dinos(a)
		return
	if a[1].begins_with("a_"):
		await _aldeia(a)
		return
	if a[1].begins_with("s_"):
		await _sala(a)
		return
	if a[1].begins_with("t_"):
		await _treino(a)
		return
	if a[1].begins_with("trl_"):                 # planos do trailer: --write-movie, e o corte pelos quadros escritos
		await _trailer(a)
		return
	if a[1].begins_with("abertura"):            # a tela inicial, com uma partida no meio
		Missoes.arquivo = "user://teste_foto.dat"
		Missoes.zerar()
		for id in ["cerca", "principal", "iara", "amanhecer", "ficaram", "caio", "estrada"]:
			Missoes.passo[id] = Missoes.total(id)
		Missoes.partida = {"cena": 8}
		Partidas.pasta = "user://teste_f_"
		Partidas.gravar(0, "Aldeia do Rio")
		var treinou := Treino.feito()
		Treino.marcar(true)
		var j: Node = load("res://cenas/jogo.tscn").instantiate()
		add_child(j)
		for n in a[1].split(","):
			if n == "abertura_idioma":
				j._idiomas()
			if n == "abertura_nome":
				j._pedir_nome(true)
				j.ui.escolha.campo.text = "Ana"
			if n == "abertura_nivel":
				j._dificuldade(true, j._novo_jogo)
			for i in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
		Missoes.gravar = false
		Treino.marcar(treinou)
		DirAccess.remove_absolute(Partidas._arquivo(0))
		get_tree().quit()
		return
	if a[1].begins_with("ves_"):
		await _vespera(a)
		return
	if a[1].begins_with("mat_"):
		await _mata(a)
		return
	if a[1].begins_with("isc_"):
		await _isca(a)
		return
	if a[1].begins_with("opc_"):
		await _opcoes(a)
		return
	if a[1].begins_with("car_"):
		await _carga(a)
		return
	if a[1].begins_with("aur_"):
		await _aurora(a)
		get_tree().quit()
		return
	if a[1].begins_with("cob_"):
		await _cobras(a)
		get_tree().quit()
		return
	if a[1].begins_with("mrc_"):
		await _marcas(a)
		return
	if a[1].begins_with("ctf_"):
		await _contrafogo(a)
		return
	if a[1].begins_with("gel_"):
		await _gelo(a)
		get_tree().quit()
		return
	if a[1].begins_with("enc_"):
		await _encontro(a)
		get_tree().quit()
		return
	if a[1].begins_with("rep_"):
		await _represa(a)
		get_tree().quit()
		return
	if a[1].begins_with("ext_"):
		await _extincao(a)
		get_tree().quit()
		return
	if a[1].begins_with("che_"):
		await _cheia(a)
		get_tree().quit()
		return
	if a[1].begins_with("nav_"):
		await _navio(a)
		return
	if a[1].begins_with("ref_"):
		await _refeitorio(a)
		return
	if a[1].begins_with("cha_"):
		await _chamada(a)
		return
	if a[1].begins_with("luz_"):
		await _luzes(a)
		return
	if a[1].begins_with("cerca_") or a[1].begins_with("plan_") or a[1].begins_with("cidade_") or a[1].begins_with("centro_") or a[1].begins_with("central_") or a[1].begins_with("sirene_") or a[1].begins_with("pantano_") or a[1].begins_with("sub_") or a[1].begins_with("den_") or a[1].begins_with("nuv_") or a[1].begins_with("ant_") or a[1].begins_with("abr_") or a[1].begins_with("com_") or a[1].begins_with("voz_") or a[1].begins_with("sil_") or a[1].begins_with("epi_"):
		await _passagem(a)
		return
	campo = Campo.new()
	add_child(campo)
	campo.qualidade(0 if a[1].begins_with("i_") else 2)
	if a[1].begins_with("i_"):                 # so interessa o texto
		get_viewport().scaling_3d_scale = 0.3
	campo.set_physics_process(false)
	campo.bando.set_physics_process(false)
	var ui := Interface.new()
	_ui = ui
	ui.cena = campo
	add_child(ui)
	ui._preto.color.a = 0
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		await _foto(n)
		for i in 9:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _por(x: float, z: float, yaw: float, pitch := 0.0, primeira := false) -> void:
	var d := campo.davi
	d.global_position = Vector3(x, campo.altura(x, z) + 0.02, z)
	d.rotation.y = yaw
	d.reset_physics_interpolation()
	d.cam.yaw = yaw
	d.cam.pitch = pitch
	d.ferramentas._olhar = Vector2(yaw, pitch)
	d.cam.primeira = primeira
	d.cam._troca = 0.0 if primeira else 1.0

## Poe um predador a (x, z) metros do jogador, relativo ao olhar, olhando para ele.
func _bicho(r: Predador, x: float, z: float, a: String, q: float) -> void:
	var d := campo.davi
	r.ativar(d.global_position + Basis(Vector3.UP, d.cam.yaw) * Vector3(x, 0, z), d.global_position)
	r.set_physics_process(false)
	r.anim.play(a)
	r.anim.seek(q, true)
	r.anim.pause()

func _foto(n: String) -> void:
	var t := campo.trilha
	match n:
		"i_abertura":
			_por(t.call(80), 80, 0.1, -0.05, true)
			_ui._mostrar(_ui._ajuda, Idioma.t(Interface.CONTROLES) + "\n\n" + Idioma.t("Siga a trilha até a luz vermelha. Eles escutam."), 0, 0.01)
		"i_pausa":
			_ui._mostrar(_ui._ajuda, "", 0.01, 0.01)
			_ui.pausar(true)
		"i_caderno1", "i_caderno2", "i_caderno6", "i_pachy":
			_ui._preto.color.a = 0
			for e: String in Caderno.ORDEM:
				Caderno.visto[e] = 1.0
			_ui.pagina.i = Caderno.ORDEM.find("pachycephalosaurus") if n == "i_pachy" else int(n.right(1)) - 1
			_ui.pagina.visible = true
			_ui.pagina.queue_redraw()
		"i_resumo", "i_mapa", "nov_marcas", "nov_gravador", "nov_mansos", "nov_radio", "nov_lupa", "nov_pedras":
			await _novidade(n)
		"posto_trilha":
			_por(t.call(30), 30, -1.5, 0.05)
		"posto_perto":
			_por(17, 27.5, -1.62, 0.07)
		"posto_porta":
			_por(26.0, 32.6, -1.25, 0.06)
		"posto_rex":
			_por(t.call(36) + 3, 37, -1.35, 0.05, true)
			_bicho(campo._rex, -5.5, -17.0, "Andar", 0.3)
			campo._rex.rotation.y = 0.4
		"posto_luz":
			campo._rex.recolher()
			campo.posto.ligar()
			_por(t.call(24), 22, -1.75, 0.05)
		"h_manada", "h_alarme", "h_fuga":
			var b: Dictionary = campo.fauna.bandos[2]
			_por(-34, 37, 0.0, 0.0, true)
			campo.fauna.vigiar(0.1, campo.davi.global_position)
			for k in b.membros.size():
				var v: Vulto = b.membros[k]
				v.colocar(Vector3(-41 + k * 3.6, 0, 27 - (k % 3) * 4), Vector3(-41 + k * 9, 0, 10))
				if n == "h_manada":
					v.agir("Baixar" if k % 2 == 0 else "Parado")
				elif n == "h_alarme":
					v.colocar(v.global_position, Vector3(60, 0, 0))
					v.agir("Alerta")
				else:
					v.ir(Vector3(v.global_position.x + 60, 0, v.global_position.z - 6), 5.2)
		"h_estego", "h_anquilo":
			var b: Dictionary = campo.fauna.bandos[1 if n == "h_estego" else 3]
			var q: Vector2 = b.centro
			if n == "h_estego":
				q = Vector2(-28, 20)
			_por(q.x, q.y + 9, 0.0, 0.02, true)
			campo.fauna.vigiar(0.1, campo.davi.global_position)
			for k in b.membros.size():
				b.membros[k].colocar(Vector3(q.x - 2.5 + k * 6, 0, q.y - k * 3), Vector3(q.x + 20, 0, q.y + 12 - k * 30))
				b.membros[k].agir("Baixar" if k else "Alerta")
		"h_carno", "h_dilo":
			var v: Cacador = campo.fauna.cacadores[0 if n == "h_carno" else 2]
			_por(128, -14, 0.0, 0.06, true)
			v.ativar(Vector3(127, 0, -21.5) if n == "h_carno" else Vector3(129, 0, -19), Vector3(128, 0, -10))
			v.set_physics_process(false)
			v.agir("Rugir")
		"h_carcaca": 
			_por(122.4, -35.2, atan2(-3.6, 4.8), -0.16, true)
			campo.davi._facho.visible = true
		"i_nivel", "i_salvar":
			_por(-24, 84, 0.3, 0.0, true)
			var l := []
			for m in 4:
				l.append([tr(Nivel.NOMES[m]), tr(Nivel.DESCRICAO[m])] if n == "i_nivel" else ([tr("Só marcar este ponto"), tr("Você volta para cá se morrer.")] if m == 0 else Partidas.linha(m - 1)))
			_ui.escolha.abrir(tr("Dificuldade" if n == "i_nivel" else "Salvar jogo"), l, 1, func(_n: int) -> void: pass)
		"h_resgate":
			_por(0, -96, 0.0, 0.0, true)
			campo._firme = [Vector3(0, 0, -86), Vector3(0, 0, -86)]
			campo._pescar()
			for k in 100:
				await get_tree().physics_frame
			Engine.time_scale = 0.01
		"p_comeco":
			_por(Mundo.INICIO.x, Mundo.INICIO.y, Campo.RUMO, 0.0, true)
			_ui._mostrar(_ui._ajuda, "", 0.01, 0.01)
			campo._raptores[1].falar("assobio", 0)
			Ruido.chamado.emit("deinonychus", "assobio", campo.davi.global_position + Vector3(20, 0, 25))
		"p_laco":
			_por(-31, -78.5, 1.3, 0.05, true)
		"p_refugio":
			Missoes.passo["iara"] = 4
			_por(-57, -76.5, 0.9, -0.03, true)
		"plan_inicio": _por(t.call(92), 92, atan2(t.call(92) - t.call(84), 8.0), 0.0, true)
		"lic_luz", "lic_pedra", "lic_parado", "lic_agua", "lic_lado":
			var id := n.replace("lic_", "l_")
			var q: Vector2 = Licoes.ONDE[id]
			var f := ((Vector2(q.x - 3, 80) if id == "l_lado" else Mundo.na_trilha(q.y + 3)) - q).normalized()
			var v := q + f * 2.3
			campo.fauna.ligados = false
			_por(v.x, v.y, atan2(f.x, f.y), 0.0, true)
			Missoes.achar(id)
		"lic_dilo":
			_por(0.6, 73, -PI / 2, 0.02, true)
			campo.davi._facho.visible = true
			campo.licoes.em = "l_luz"
			Missoes.passo["l_luz"] = 1
			Missoes.seguida = "l_luz"
			_bicho(campo.licoes._dilo, 0.4, -7.5, "Alerta", 0.6)
		"lic_ave":
			_por(8.6, 57, 0.0, 0.16, true)
			campo.licoes.em = "l_pedra"
			Missoes.passo["l_pedra"] = 1
			Missoes.seguida = "l_pedra"
			Mochila.por("pedra", 3)
			_bicho(campo.licoes._ave, 0.6, -7.5, "Alerta", 0.5)
		"lic_rex":
			_por(Licoes.MANCHA.x + 1.0, Licoes.MANCHA.y + 2.2, 0.35, 0.04, true)
			campo.licoes.em = "l_parado"
			campo.licoes.etapa = 1
			campo.licoes.t = 5
			Missoes.passo["l_parado"] = 1
			Missoes.seguida = "l_parado"
			_bicho(campo._rex, -1.0, -13.0, "Andar", 0.4)
			campo._rex.rotation.y = -1.7
		"pac_dupla", "pac_choque", "pac_perto":
			var k := campo.cabecas
			var c0 := Cabecas.CASA
			_por(c0.x + (0.0 if n != "pac_perto" else 3.0), c0.y + (6.0 if n != "pac_perto" else 3.4), 0.0 if n != "pac_perto" else 0.25, -0.03, true)
			campo.davi._facho.visible = true
			campo.fauna.ligados = false
			k.vigiar(0.01, campo.davi.global_position)
			for i in 4:
				k.grupo[i].set_physics_process(false)
			var junto := 1.55 if n == "pac_choque" else 2.6
			for s: float in [-1.0, 1.0]:
				var v := k.grupo[0 if s < 0 else 1]
				v.colocar(k._p(Vector2(s * junto, 0.6)), k._p(Vector2(0, 0.6)))
				v.anim.play("Golpe" if n == "pac_choque" else "Alerta" if s < 0 else "Investir")
				v.anim.seek(v.anim.get_animation(v.anim.current_animation).length * 0.45, true)
				v.anim.pause()
			campo.cabecas.set_meta("foto", true)
		"pro_cabana", "pro_joaquim", "pro_carta", "pro_casa", "pro_corredor", "pro_sala", "pro_cozinha", "pro_pais", "pro_clara", "pro_janela", "pro_cama":
			var v := campo.lembrancas
			Missoes.passo["lembrancas"] = {"pro_cabana": 0, "pro_joaquim": 0, "pro_carta": 6, "pro_cama": 6, "pro_clara": 3, "pro_casa": 1}.get(n, 2)
			Missoes.seguida = "lembrancas"
			v.repor()
			campo.fauna.ligados = false
			var q: Array = {"pro_cabana": [-1.5, 11.0, 0.05, 0.02], "pro_joaquim": [-0.6, 1.4, 0.65, -0.16], "pro_carta": [-0.7, 0.7, 0.25, -0.42], "pro_cama": [0.6, 1.3, -0.65, -0.2],
				"pro_casa": [6.0, 30.0, 0.2, 0.05], "pro_corredor": [0.0, 5.0, 0.0, -0.1], "pro_sala": [-1.9, 4.6, 0.75, -0.1], "pro_cozinha": [1.9, 4.6, -0.85, -0.14], "pro_pais": [-1.9, -4.4, 2.1, -0.1], "pro_clara": [4.2, -1.0, 0.45, -0.18], "pro_janela": [-2.2, 1.0, 2.75, 0.16]}[n]
			var g := v._c if n in ["pro_cabana", "pro_joaquim", "pro_carta", "pro_cama"] else v._g
			var o := g.to_global(Vector3(q[0], 0, q[1]))
			_por(o.x, o.z, q[2] + Lembrancas.GIRO, q[3], true)
			campo.davi.global_position.y = maxf(campo.davi.global_position.y, o.y + (0.06 if g == v._c else 0.05))
			campo.davi.cam.yaw = q[2] + Lembrancas.GIRO
			campo.davi._facho.visible = not n in ["pro_cabana", "pro_casa"]
			if n in ["pro_casa", "pro_janela"]:
				v.dono.acordar(campo.licoes._em(Lembrancas.CASA))
				v.dono.set_physics_process(false)
				if n == "pro_casa":
					v.dono.colocar(campo.licoes._em(Lembrancas.CASA + Vector2(-12.5, 11)), campo.licoes._em(Lembrancas.CASA + Vector2(-20, -4)))
				else:
					var j: Array = v._janela(0)
					v.dono.colocar(j[0] - j[1] * Dono.PERTO, j[0])
					v.dono.anim.play("Golpe")
					v.dono.anim.seek(0.62, true)
					v.dono.anim.pause()
					v.dono._inclinar(1.0, 1.0)
		"sac_rasgado", "sac_arvore", "sac_vem", "sac_cai", "sac_resto":
			var k := campo.cabecas
			var s := campo.sacos
			Missoes.passo["sacos"] = {"sac_rasgado": 0, "sac_arvore": 1, "sac_vem": 1, "sac_cai": 1, "sac_resto": 2}[n]
			Missoes.seguida = "sacos"
			Missoes.sacos = [1] if n == "sac_resto" else []
			s.repor()
			campo.fauna.ligados = false
			Mochila.por("pedra", 6)
			campo.davi._facho.visible = true
			var o: Vector2 = Sacos.ONDE[1]
			var dentro := (Cabecas.CASA - o).normalized()
			var q: Vector2 = {"sac_rasgado": Vector2(-11.0, 79.0), "sac_arvore": o + dentro * 8.0 + dentro.orthogonal() * 2.0, "sac_vem": o + dentro * 2.6, "sac_cai": o + dentro * 4.2 + dentro.orthogonal() * 5.2, "sac_resto": o + dentro * 6.0}[n]
			var para: Vector2 = {"sac_rasgado": Sacos.RASGADO, "sac_vem": o + dentro * 9.0, "sac_cai": o + dentro * 1.6}.get(n, o)
			_por(q.x, q.y, atan2(q.x - para.x, q.y - para.y), {"sac_rasgado": -0.16, "sac_arvore": 0.20, "sac_vem": -0.04, "sac_cai": 0.06, "sac_resto": -0.12}[n], true)
			k.vigiar(0.01, campo.davi.global_position)
			if n in ["sac_vem", "sac_cai"]:
				k.bravo = k.grupo[0]
				k.bravo.colocar(campo.licoes._em(o + dentro * (8.5 if n == "sac_vem" else 5.0)), campo.licoes._em(o))
				k.provocado = true
				k._mira = campo.licoes._em(o + dentro * 2.6)
				k._mudar(Cabecas.PREPARO)
				k.t = 0.95
				k.vigiar(0.01, campo.davi.global_position)
				if n == "sac_cai":
					k.bravo.colocar(campo.licoes._em(o + dentro * 1.8), campo.licoes._em(o))
					k._no_tronco()
					s._bateu(1)
				await get_tree().create_timer(0.35 if n == "sac_vem" else 0.6).timeout
		"ret_varal", "ret_lona", "ret_clique", "ret_pagina", "ret_falta", "ret_resumo":
			campo.fauna.ligados = false
			var o := Retratos.LUGAR
			Missoes.passo["retratos"] = 0 if n in ["ret_varal", "ret_lona"] else 1
			Missoes.seguida = "retratos"
			campo.retratos.repor()
			var k := campo.lugares.chifres.macho
			if n == "ret_varal":
				_por(o.x + 1.4, o.y + 7.4, 0.15, -0.02, true)
			elif n == "ret_lona":
				_por(o.x + 4.6, o.y + 0.6, 1.35, -0.14, true)
			else:
				k.set_physics_process(false)
				k.colocar(k.global_position, Vector3(o.x + 3.2, 0, o.y - 1.0))
				k.rotation.y += 0.85
				k.reset_physics_interpolation()
				_por(o.x + 3.2, o.y - 1.0, 0, 0, true)
				var d := campo.davi
				var olha := k.global_position + Vector3.UP * k.centro() - d.global_position - Vector3.UP * 1.64
				d.cam.yaw = atan2(-olha.x, -olha.z)
				d.cam.pitch = atan2(olha.y, Vector2(olha.x, olha.z).length())
				Input.action_press("binoculo")
				d.cam.lente = 34.0
				d.ferramentas.set_physics_process(false)
				d.ferramentas.binoculo = true
				d.cam.zoom = true
				d.cam._perto = 1.0
				d.cam._lente = 34.0
				for i in 4:
					await get_tree().process_frame
				await d.ferramentas.fotografar()
				print("estrelas ", Missoes.fotos, " ", d.ferramentas.inteiro, " ", d.ferramentas.grande)
				if n in ["ret_pagina", "ret_falta", "ret_resumo"]:
					_ui._legenda.visible = false
					_ui.pagina.i = -1 if n == "ret_resumo" else Caderno.ORDEM.find("triceratops" if n == "ret_pagina" else "trex")
					_ui.pagina.visible = true
					_ui.pagina.queue_redraw()
		"gig_presa", "gig_posto", "gig_filhote", "gig_olha", "gig_vai", "gig_deposito":
			var v := campo.lugares.gigante
			campo.fauna.ligados = false
			Missoes.passo["gigante"] = 1 if n in ["gig_presa", "gig_posto", "gig_filhote"] else 4
			Missoes.seguida = "gigante"
			campo._tregua = 999
			var f := v.mae.frente()
			var q: Array = {"gig_presa": [Vector2(-7.5, 5.5), Vector2.ZERO, -0.08], "gig_posto": [Vector2(-6.6, 0.4), Vector2(-8.6, -3.6), -0.12], "gig_filhote": [Vector2(-5.2, 4.4), Vector2(-3.4, 3.4), -0.22],
				"gig_olha": [Vector2(f.x, f.z) * 6.4, Vector2.ZERO, 0.06], "gig_vai": [Vector2(-8, 2), Vector2(20, 1), 0.02]}.get(n, [Vector2.ZERO, Vector2.ZERO, 0.0])
			var o: Vector2 = Mundo.GIGANTE + q[0]
			var para: Vector2 = Mundo.GIGANTE + q[1]
			if n == "gig_deposito":
				var g := v._portas[0].get_parent() as Node3D
				var w := g.to_global(Vector3(1.2, 0, 5.2))
				o = Vector2(w.x, w.z)
				para = Gigante.DEPOSITOS[0]
				Missoes.pegar("alicate_torre")
			_por(o.x, o.y, atan2(o.x - para.x, o.y - para.y), q[2] - (0.08 if n == "gig_deposito" else 0.0), true)
			campo.davi._facho.visible = n != "gig_vai"
			v._arrumar()
			if n == "gig_filhote":
				v.filhote.colocar(campo.licoes._em(Mundo.GIGANTE + Vector2(-3.6, 3.4)), campo.davi.global_position)
				v.filhote.set_physics_process(false)
			elif n in ["gig_olha", "gig_vai"]:
				for i in 3:
					v._painel[i].rotation.x = 1.46
				v.mae.ocupado = false
				v.mae.anim.speed_scale = 1.0
				v.mae.anim.play("Parado" if n == "gig_olha" else "Andar")
				if n == "gig_vai":
					v.mae.colocar(campo.licoes._em(Mundo.GIGANTE + Vector2(9, 1)), campo.licoes._em(Mundo.GIGANTE + Vector2(30, -6)))
					v.filhote.colocar(campo.licoes._em(Mundo.GIGANTE + Vector2(7.5, 4.6)), campo.licoes._em(Mundo.GIGANTE + Vector2(30, 0)))
					v.filhote.anim.play("Andar")
					campo._amb.fog_density *= 2.4
				v.mae.set_physics_process(false)
				v.filhote.set_physics_process(false)
		"i_alicate":
			Missoes.passo["gigante"] = 1
			campo.fauna.ligados = false
			_por(Mundo.GIGANTE.x - 8.0, Mundo.GIGANTE.y - 0.6, 0.15, -0.35, true)
		"min_entrada", "min_detector", "min_inacio", "min_carno", "min_estouro", "min_paz":
			var k := campo.lugares.minas
			Missoes.passo["minas"] = {"min_entrada": -1, "min_detector": 1, "min_inacio": 2, "min_carno": 5, "min_estouro": 5, "min_paz": 7}[n]
			Missoes.minas = "limpou" if n == "min_paz" else ""
			Missoes.seguida = "minas"
			k.repor()
			var v: Array = {"min_entrada": [-140.7, 27.0, 0.12, -0.12], "min_detector": [-142.2, 18.6, -0.75, -0.30], "min_inacio": [-146.6, 6.6, -0.38, -0.16], "min_carno": [-143.6, 9.6, 0.30, -0.05], "min_estouro": [-143.2, 4.4, 0.30, 0.06], "min_paz": [-142.2, 21.0, 0.15, -0.10]}[n]
			_por(v[0], v[1], v[2], v[3], true)
			k.vigiar(0.02, campo.davi.global_position)
			if n == "min_detector":
				k.situacao[1] = Minas.MARCADA
				k.acertar()
			if n in ["min_carno", "min_estouro"]:
				var o := Vector2(-149, -8.5) if n == "min_carno" else Vector2(-147.6, -6.2)
				k.carno.ativar(Vector3(o.x, 0, o.y), campo.davi.global_position)
				k.carno.set_physics_process(false)
				k.carno.anim.play("Correr")
				k.carno.anim.seek(0.3, true)
				k.carno.anim.pause()
			if n == "min_estouro":
				Engine.time_scale = 0.22
				k.explodir(8)
		"tea_palco", "tea_varal", "tea_conta", "tea_sombra", "tea_saida", "tea_atras", "tea_lanterna", "tea_sem":
			var k := campo.lugares.teatro
			Missoes.passo["teatro"] = {"tea_palco": -1, "tea_varal": 1, "tea_conta": 1, "tea_sombra": 2, "tea_saida": 3, "tea_atras": 3, "tea_lanterna": 5, "tea_sem": 5}[n]
			Missoes.teatro = "levou" if n == "tea_lanterna" else ""
			Missoes.seguida = "teatro"
			k.repor()
			_ui._aviso.text = ""
			var o := Teatro.CENTRO
			var v: Array = {"tea_palco": [2.2, 9.2, 0.25, -0.02], "tea_varal": [1.7, 6.6, -0.35, -0.12], "tea_conta": [0.9, 6.0, 0.08, 0.02], "tea_sombra": [-0.4, 5.3, -0.95, 0.10], "tea_saida": [0.8, 4.6, 0.05, 0.02], "tea_atras": [3.2, -10.4, 2.35, -0.14], "tea_lanterna": [-6.0, 2.0, 1.4, -0.75], "tea_sem": [-6.0, 2.0, 1.4, -0.75]}[n]
			_por(o.x + v[0], o.y + v[1], v[2], v[3], true)
			campo.davi._facho.visible = n in ["tea_lanterna", "tea_sem"]
			if n == "tea_conta":
				k.na_maquina = "menino"
				k._mostra = 9.0
			if n == "tea_saida":
				k._saida = 8.8
			if n == "tea_sombra":
				k._cabeca.rotation.y = -0.95
				k.dilo.ativar(k._chao(Teatro.MAQUINA + Vector2(0.95, -0.55).normalized() * 12.5), campo.davi.global_position)
				k.dilo.set_physics_process(false)
				k.dilo.anim.play("Alerta")
				k.dilo.anim.seek(0.4, true)
				k.dilo.anim.pause()
				k.girar.ativo = true
			for i in 8:
				if n == "tea_sombra":
					k._gira = 2.0
					campo.davi.cam.yaw = -0.95
				k.vigiar(0.1, campo.davi.global_position)
		"bal_placa", "bal_bote", "bal_meio", "bal_show", "bal_nomes":
			var k := campo.lugares.balsa
			Missoes.passo["balsa"] = {"bal_placa": -1, "bal_bote": 0, "bal_meio": 3, "bal_show": 4, "bal_nomes": 5}[n]
			Missoes.seguida = "balsa"
			k.repor()
			var an: float = {"bal_meio": 10.2, "bal_show": 18.5, "bal_nomes": 22.0}.get(n, 0.0)
			k.andou = an
			k._mover(0.0)
			k.acertar()
			var q: Vector2 = k.onde()
			var v: Array = {"bal_placa": [-1.7, -38.6, -2.55, -0.10], "bal_bote": [9.6, -36.8, 0.62, -0.26], "bal_meio": [q.x - 0.5, q.y - 1.1, -2.0, -0.10], "bal_show": [q.x + 0.5, q.y + 0.6, 1.02, 0.0], "bal_nomes": [22.4, -20.6, -2.2, -0.14]}[n]
			if n in ["bal_meio", "bal_show"]:
				campo.cerca_lago.collision_layer = 0
			_por(v[0], v[1], v[2], v[3], true)
			if n in ["bal_meio", "bal_show"]:
				campo.davi.global_position = Vector3(v[0], campo.agua + 0.28, v[1])
				var e: Espino = campo._espino
				var o: Vector2 = Vector2(19.0, -28.5) if n == "bal_meio" else Balsa.boia() + Vector2(-0.5, -4.0)
				e.ativar(Vector3(o.x, 0, o.y), Vector3(q.x, 0, q.y) if n == "bal_show" else Vector3(q.x, 0, q.y + 4))
				if n == "bal_show":
					e.nadando = false
					e.passo = ""
				e.global_position.y = e.altura.call(o.x, o.y)
				e.set_physics_process(false)
				if n == "bal_show":
					e.anim.play("Rugir")
					e.anim.seek(1.2, true)
					e.anim.pause()
		"rui_nei", "rui_caixa", "rui_jaula", "rui_leva", "rui_fim":
			var k := campo.lugares.rui
			var pp: int = {"rui_nei": -1, "rui_caixa": 1, "rui_jaula": 2, "rui_leva": 3, "rui_fim": 4}[n]
			Missoes.passo["rui"] = pp
			Missoes.seguida = "rui"
			var v: Array = {"rui_nei": [173.6, -52.7, 0.62, -0.42], "rui_caixa": [193.4, -75.4, -2.3, -0.12], "rui_jaula": [181.6, -72.6, 0.27, -0.06], "rui_leva": [175.9, -66.0, 2.88, -0.08], "rui_fim": [175.6, -48.0, 0.0, -0.16]}[n]
			_por(v[0], v[1], v[2], v[3], true)
			k.acordado = true
			k.rui.process_mode = Node.PROCESS_MODE_INHERIT
			k.repor()
			if n == "rui_caixa":
				k.ligada[1] = 40.0
			if n == "rui_leva":
				k.rui.colocar(k._chao(Vector2(175.2, -62.0)), k._chao(Vector2(174, -50)))
				k.rui.passo = "AgachadoParado"
			k.acertar()
			if n != "rui_nei":
				var o: Vector2 = {"rui_caixa": Vector2(197.6, -70.6), "rui_jaula": Vector2(184.4, -80.5), "rui_leva": Vector2(173.2, -56.0), "rui_fim": Vector2(150, -90)}[n]
				k.dilo.ativar(k._chao(o), k._chao(Vector2(v[0], v[1])))
				k.dilo.set_physics_process(false)
			k.set_process(false)
			k.acordado = true
		"hel_cracha", "hel_abrigo", "hel_dentro", "hel_pedra", "hel_toca", "hel_cheira", "hel_carcaca":
			var k := campo.lugares.cinco
			campo.fauna.ligados = false
			Missoes.passo["helena"] = {"hel_cracha": -1, "hel_abrigo": 0, "hel_dentro": 1, "hel_pedra": 4, "hel_toca": 7, "hel_cheira": 5, "hel_carcaca": 1}[n]
			Missoes.seguida = "helena"
			var v: Array = {"hel_cracha": [-186.6, -47.8, 1.0, -0.1], "hel_abrigo": [-198.6, -44.2, 1.15, -0.02], "hel_dentro": [-202.4, -45.2, 0.785, -0.12], "hel_pedra": [-208.2, -51.4, 0.81, -0.14], "hel_toca": [-219.9, -67.4, 0.42, -0.55], "hel_cheira": [-220.4, -67.6, 2.7, -0.06], "hel_carcaca": [-195.0, -36.0, 2.3, -0.2]}[n]
			_por(v[0], v[1], v[2], v[3], true)
			if n == "hel_cheira":
				Input.action_press("agachar")
			if n in ["hel_pedra", "hel_toca", "hel_cheira"]:
				k._acordar()
				Missoes.passo["helena"] = {"hel_pedra": 4, "hel_toca": 7, "hel_cheira": 5}[n]
				k.acertar()
				for i in 5:
					var b := k.bando[i]
					b.set_physics_process(false)
					var a := TAU * i / 5 + 0.4
					if n == "hel_pedra":
						b.colocar(k._chao(Cinco.PEDRA + Vector2(cos(a), sin(a)) * 1.75), k._chao(Cinco.PEDRA))
						b.rotation.x = -0.42 + 0.1 * sin(i * 2.0)
					elif n == "hel_cheira":
						var d: Vector3 = campo.davi.global_position + Vector3([-0.95, 1.6, -3.0, 3.4, -1.9][i], 0, [2.15, 4.2, 4.0, 5.6, 5.4][i])
						b.colocar(d, campo.davi.global_position)
						b.ericar(0.3)
						if i == 0:
							b.rotation.x = -0.16
				k.estado = Cinco.ACEITA if n == "hel_toca" else Cinco.CASA
				k.set_process(false)
				k._tregua = 99
				campo.lugares.cinco.t = 0
		"c_acampamento": _por(-106.5, 28.5, 0.75, -0.06, true)
		"c_ovo":
			Missoes.passo["ovo"] = 2
			campo.lugares.crias.repor(Vector2.INF)
			_por(-198.5, 0.5, 0.88, 0.02, true)
		"c_filhote":
			Missoes.passo["filhote"] = 2
			campo.lugares.crias.repor(Vector2(56, -76))
			campo.lugares.crias._pontos_do_filhote()
			_por(51.5, -72.5, -0.95, -0.02, true)
		"c_bebedouro":
			Missoes.passo["filhote"] = 3
			campo.lugares.crias.repor(Vector2.INF)
			_por(81.5, -72.5, -1.15, 0.08, true)
		"c_trice", "c_trice2", "c_trice3":
			var k := campo.lugares.chifres
			var q := {"c_trice": [-87.0, 70.8, -0.25, true], "c_trice2": [-84.0, 63.0, 0.06, true], "c_trice3": [-79.0, 67.5, 0.35, false]}
			var o: Array = q[n]
			_por(o[0], o[1], o[2], -0.02, o[3])
			var p := campo.davi.global_position
			campo.davi._facho.visible = n == "c_trice2"
			for v: Array in [[k.macho, "Alerta" if n != "c_trice" else "Parado", 1.3], [k.femea, "Baixar", 3.0], [k.filhote, "Parado", 0.5]]:
				var u: Vulto = v[0]
				u.set_physics_process(false)
				u.ocupado = true
				if u == k.macho and n != "c_trice":
					u.colocar(Vector3(-84.6, 0, 55.5), p)
				u.anim.play(v[1])
				u.anim.seek(v[2], true)
				u.anim.pause()
		"c_mapa":
			for id in Missoes.LISTA:
				Missoes.achar(id)
			for l in Mundo.LUGARES:
				Missoes.visitar(l)
			Missoes.avancar("filhote", 0)
			Missoes.avancar("filhote", 1)
			Missoes.seguir("filhote")
			_ui.mapa.abrir(Vector2(50, -70), -1.2)
		"f_oeste": _por(-219.0, 49.5, 0.60, 0.20, true)
		"f_morto":
			_por(-213.4, 56.4, -0.62, -0.32, true)
			campo.davi._facho.visible = true
		"f_gerador", "f_cabine":
			var t17 := campo.lugares.torres
			t17.carga = 20.0
			t17._mostrar_carga(1, 3)
			_por(224.55, -50.2, 3.0, 0.03, true)
			if n == "f_gerador":
				_por(219.5, -44.0, 0.25, 0.02, true)
			var q17 := Vector3(221.6, 0, -41.5) if n == "f_cabine" else Vector3(211.5, 0, -58)
			t17.guarda.ativar(q17, Vector3(216, 0, -50))
			t17.guarda.set_physics_process(false)
			t17.guarda.agir("Farejar" if t17.guarda.anim.has_animation("Farejar") else "Alerta")
		"f_sul": _por(209.5, 70.4, 0.22, 0.42, true)
		"f_alto", "f_acesa":
			var t17 := campo.lugares.torres
			Missoes.torres = 3 if n == "f_alto" else 7
			t17.no_alto = n == "f_alto"
			t17.acertar()
			for k in 3:
				t17._luzes[k].light_energy = 9.0 if t17._luzes[k].visible else 0.0
			_por(208, 65, 1.2, 0.02, true)
			if n == "f_alto":
				campo.davi.global_position.y += Torres.ALTO
				campo.davi.set_physics_process(false)
			else:
				_por(212.5, 71.0, 0.50, 0.95, true)
		"p_corpo", "p_ladrao", "p_lampada":
			var pr := campo.lugares.promessa
			Missoes.passo["promessa"] = {"p_lampada": -1, "p_corpo": 0, "p_ladrao": 1}[n]
			pr.repor()
			if n == "p_ladrao":
				pr.ladrao.colocar(pr._chao(Vector2(-34, -44)), pr._chao(Vector2(-31, -40)))
				pr._brilho.global_position = pr.ladrao.global_position + pr.ladrao.frente() * 0.42 + Vector3.UP * 0.36
				_por(-32.6, -42.0, 0.6, -0.42, true)
			elif n == "p_corpo":
				_por(-29.6, -46.4, 0.95, -0.42, true)
			else:
				_por(-18.0, -52.6, 1.7, -0.30, true)
		"iris_barraca", "iris_perto":
			var q := campo.iris._g.to_global(Vector3(-0.6, 0, 6.4) if n == "iris_barraca" else Vector3(0.1, 0, 3.4))
			_por(q.x, q.z, 0.55 - (0.0 if n == "iris_barraca" else 0.28), -0.08, true)
		"h_pegadas": _por(100.4, 50.5, -2.35, -0.42, true)
		"h_elias", "h_chega", "h_velha", "h_dardo", "h_levaram":
			var er := campo.lugares.eremita
			Missoes.passo["homem"] = {"h_elias": 4, "h_chega": 1, "h_velha": 3, "h_dardo": 3, "h_levaram": 6}[n]
			Missoes.rastreador = "levaram" if n == "h_levaram" else ""
			er.repor()
			if n == "h_chega":
				er.velha.visible = true
				er.velha.colocar(er._chao(Vector2(111, 79.5)), er._chao(Vector2(124, 79.5)))
				er.velha.anim.play("Andar")
				er.velha.anim.seek(0.4, true)
				er.velha.anim.pause()
				_por(113.5, 70.0, 3.25, 0.12, true)
			elif n == "h_elias":
				er._virar(Vector3(117.7, 0, 73.9))
				_por(117.7, 73.9, -0.45, -0.02, true)
			elif n == "h_velha":
				_por(126.6, 77.6, -1.95, -0.05, true)
			elif n == "h_dardo":
				er.escuta = 2.0
				er._olhos(false)
				campo.davi.enlamear()
				_por(130.4, 77.0, -2.3, -0.13, true)
			else:
				_por(114.5, 75.0, -0.75, -0.10, true)
		"h_lama":
			campo.davi.enlamear()
			_por(113.4, 78.0, 0.15, -0.12)
		"f_mapa":
			for id in ["principal", "frequencia", "vozes"]:
				Missoes.achar(id)
			for l in Mundo.LUGARES:
				Missoes.visitar(l)
			Missoes.torres = 1
			Missoes.passo["frequencia"] = 1
			Missoes.onde_torre = Mundo.TORRES[1]
			Missoes.seguir("frequencia")
			_ui.mapa.abrir(Vector2(170, 10), -1.2)
		"n_vila": _por(-150, 48.5, 1.30, 0.03, true)
		"n_casa": _por(-163.4, 44.0, 0.42, 0.06, true)
		"n_festa": _por(-164.6, 38.2, 0.62, -0.16, true)
		"n_gigante":
			_ui.mapa.visible = false
			_por(-172.5, -31.5, 0.05, 0.10, true)
		"n_mirante": _por(-89.5, -68.5, 0.22, 0.10, true)
		"n_charneca": _por(108, 41, -0.95, 0.03, true)
		"n_estacao": _por(181.5, 9.5, -0.42, 0.10, true)
		"n_radio": _por(186.9, -2.0, 0.12, -0.08, true)
		"n_ossada": _por(158, -53.5, 0.90, 0.02, true)
		"n_placa": _por(t.call(82.2) + 1.6, 82.2, -0.12, 0.05, true)
		"n_bussola":
			_por(-122, 57, 1.15, 0.02, true)
			Missoes.achar("aniversario")
			_ui._objetivo = 5.0
		"n_mapa", "i_mapa":
			for id in ["foto", "posto", "aniversario", "gigante"]:
				Missoes.achar(id)
			for i in 3:
				Missoes.avancar("aniversario", i)
			Missoes.avancar("foto", 0)
			Missoes.avancar("principal", 0)
			for l in ["vila", "ossada", "charneca", "gigante"]:
				Missoes.visitar(l)
			Missoes.seguir("foto")
			_ui._aviso.modulate.a = 0
			_ui.mapa.abrir(Vector2(-60, 78), 1.2)
		"p_mata": _por(t.call(80), 80, 0.1, -0.05, true)
		"p_chao": _por(t.call(62), 62, 0.5, -0.45, true)
		"p_campo": _por(t.call(33), 33, 0.35, 0.03, true)
		"p_lanterna":
			_por(t.call(66), 66, 0.0, -0.06, true)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
		"p_rex":
			_por(t.call(30), 30, 0.1, 0.16, true)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			_bicho(campo._rex, -1.5, -9.0, "Parado", 0.6)
		"m_pedra", "m_gravador", "m_curativo":
			_por(t.call(80), 80, 0.1, -0.03, true)
			Mochila.por(n.trim_prefix("m_"), 1)
			Mochila.escolher(n.trim_prefix("m_"))
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			campo.davi.ferramentas._ergue_d = 1
		"p_maos":
			_por(t.call(80), 80, 0.1, -0.03, true)
			Mochila.por("sinalizador", 2)
			Mochila.escolher("sinalizador")
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			campo.davi.ferramentas._ergue_d = 1
			campo.davi.ferramentas._vista.position = Vector3(0.28, -0.235, -0.54)
		"p_raptor":
			_por(t.call(72), 72, 0.1, -0.03, true)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			_bicho(campo._raptores[0], 0.7, -3.6, "Alerta", 0.8)
		"inicio": _por(t.call(90), 90, campo.davi.cam.yaw)
		"raptor":
			_por(t.call(74), 74, 0.05, 0.02, true)
			campo._raptores[0].visible = true
			campo.davi.cam._process(0.016)
			campo._rng.seed = 3
			campo._rapt_prox = -1
			campo._espreitar(0.1, campo.davi.global_position)
			var r := campo._rapt_ativo.global_position
			campo.davi.cam.yaw = atan2(campo.davi.global_position.x - r.x, campo.davi.global_position.z - r.z) + 0.12
		"x_lado", "x_frente", "x_rugir", "x_morde", "x_morde2", "x_corre", "x_cara":
			var q: Array = {"x_lado": [-1.0, -13.0, "Andar", 0.3, 1.35], "x_frente": [-1.2, -11.0, "Andar", 0.9, 0.35], "x_rugir": [-1.0, -10.0, "Rugir", 1.6, 0.5], "x_morde": [0.2, -6.2, "Golpe", 0.40, 0.0],
				"x_morde2": [1.5, -8.0, "Golpe", 0.62, 1.4], "x_corre": [-1.0, -13.0, "Correr", 0.3, 1.2], "x_cara": [-1.5, -6.5, "Parado", 0.6, 0.6]}[n]
			_por(t.call(30), 30, 0.1, 0.30 if n == "x_cara" else (0.22 if n == "x_morde" else 0.10), true)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			_bicho(campo._rex, q[0], q[1], q[2], q[3])
			campo._rex.rotation.y += q[4]
		"l_vela", "l_brame", "l_bote", "l_vau", "l_perto":
			var q: Array = {"l_vela": [-20.5, -0.95, 0.02, 5.0, -26.0, "Nadar", 0.4, true], "l_brame": [-24.0, -1.45, 0.16, 3.0, -26.5, "Rugir", 1.5, false], "l_bote": [-26.5, -1.5, 0.12, -4.0, -26.8, "Golpe", 0.36, false],
				"l_vau": [-19.0, -0.35, -0.10, 8.0, -29.0, "Nadar", 0.4, true], "l_perto": [-22.0, -1.25, 0.10, 0.0, -25.0, "Parado", 0.4, false]}[n]
			_por(t.call(q[0]), q[0], q[1], q[2], true)
			campo.davi._facho.visible = n != "l_vela"
			var e: Espino = campo._espino
			e.ativar(Vector3(q[3], 0, q[4]), campo.davi.global_position)
			e.nadando = q[7]
			e.colocar(Vector3(q[3], 0, q[4]), campo.davi.global_position)
			if n in ["l_vela", "l_vau", "l_perto"]:
				e.rotation.y += 1.0
			e.set_physics_process(false)
			e.anim.play(q[5])
			e.anim.seek(q[6], true)
			e.anim.pause()
			for i in 3:
				campo.onda(e.global_position + e.frente() * (2.0 + i), 1.2)
		"d_lado", "d_frente", "d_calmo", "d_bravo", "d_bote":
			var q: Array = {"d_lado": [-0.3, -3.0, "Andar", 0.3, 1.45, 0.0], "d_frente": [-0.4, -2.8, "Parado", 0.6, 0.45, 0.0], "d_calmo": [-0.4, -2.6, "Alerta", 0.05, 1.0, 0.0],
				"d_bravo": [-0.4, -2.6, "Alerta", 0.9, 1.0, 1.0], "d_bote": [0.1, -2.4, "Golpe", 0.38, 0.35, 1.0]}[n]
			_por(t.call(30), 30, 0.1, -0.12, true)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			var r: Predador = campo._raptores[0]
			_bicho(r, q[0], q[1], q[2], q[3])
			r.rotation.y += q[4]
			r._por_penas(q[5])
		"rex":
			_por(t.call(40), 40, 0.12, 0.05)
			campo._rex.visible = true
			campo._rex.colocar(Vector3(t.call(40) - 3.5, 0, 17), Vector3(60, 0, 14))
			campo._rex.anim.play("Andar")
		"rex_ruge":
			_por(t.call(36), 36, 0.15, 0.08, true)
			campo._rex.visible = true
			campo._rex.colocar(Vector3(t.call(36) - 3, 0, 19), Vector3(t.call(36) + 5, 0, 36))
			campo._rex.ocupado = true
			campo._rex.anim.play("Rugir")
			campo._rex.anim.seek(1.6, true)
		"ptero": _por(t.call(-23), -23, 0.28, 0.06)
		"manada":
			_por(t.call(-86), -86, 0.1, -0.02)
			var k := 0
			for b in campo.get_children():
				if b.has_meta("manada"):
					b.visible = true
					b.colocar(Vector3(-38 + k * 17, 0, -122 - k % 2 * 9), Vector3(200, 0, -122 - k % 2 * 9))
					k += 1
		"cerco":
			_por(t.call(70), 70, 0.0, 0.0)
			campo.davi._facho.visible = true
			campo.davi.ferramentas._ergue_e = 1
			_bicho(campo._raptores[0], 1.6, -8.0, "Alerta", 0.8)
			_bicho(campo._raptores[1], -4.6, -6.0, "Andar", 0.3)
			_bicho(campo._raptores[2], 4.4, -4.6, "Correr", 0.2)
		"bote":
			_por(t.call(72), 72, 0.1, 0.02, true)
			campo.davi._facho.visible = true
			campo.davi.ferimentos = 1
			_bicho(campo._raptores[0], 0.5, -2.7, "Golpe", 0.42)
			_bicho(campo._raptores[1], -3.8, -8.0, "Parado", 0.2)
		"rex_caca":
			_por(t.call(30), 30, PI - 0.35, 0.02)
			campo.davi.cam.yaw = 0.25
			campo.davi.ferimentos = 1
			_bicho(campo._rex, -2.5, -11.0, "Correr", 0.2)
		"rex_morde":
			_por(t.call(30), 30, 0.1, 0.2, true)
			_bicho(campo._rex, 0.3, -6.6, "Golpe", 0.68)
		"morte":
			_por(t.call(68), 68, 0.6, -0.28)
			campo.davi.ferir(3, campo.davi.global_position + Vector3(1, 0, 1))
			campo.davi._anim.seek(1.1, true)
			campo.davi.cam._tombo = Vector3.ZERO
			campo.davi.cam.tremor = 0
			_bicho(campo._raptores[0], 1.4, -2.4, "Parado", 0.5)
			_bicho(campo._raptores[1], -2.2, -4.5, "Alerta", 0.8)
		"mira":
			_por(t.call(74), 74, 0.05, 0.12)
			Mochila.por("pedra", 3)
			Mochila.por("sinalizador", 2)
			Mochila.por("curativo", 1)
			Mochila.por("gravador", 1)
			campo.davi.ferramentas.mirando = true
			Input.action_press("usar")
			_bicho(campo._raptores[0], 1.0, -11.0, "Parado", 0.8)
		"fogo":
			_por(t.call(74), 74, 0.05, 0.0)
			Input.action_release("usar")
			campo.davi.ferramentas.mirando = false
			campo.davi.ferramentas.set_physics_process(true)
			Arremesso.lancar(campo, "sinalizador", campo.davi.global_position + Vector3(0.9, 0.5, -3.2), Vector3.ZERO)
			_bicho(campo._raptores[0], 2.0, -9.0, "Alerta", 0.8)
			_bicho(campo._raptores[1], -4.2, -8.0, "Parado", 0.3)
		"caixa":
			_por(t.call(87) + 1.0, 88.4, -0.75, -0.42, true)
			Mochila.por("pedra", 2)
		"pagina":
			var pg := get_child(1).pagina as Pagina
			Caderno.visto["trex"] = 1.0
			pg.i = 1
			pg.visible = true
			pg.queue_redraw()
		"corpo1", "corpo2", "corpo3", "corpo4", "corpo5", "corpo6":
			var b: Node3D = campo.fauna.corpos[int(n.right(1)) - 1]
			var de: Vector2 = Fauna.CORPOS[int(n.right(1)) - 1][6]
			var ate := Vector2(b.global_position.x, b.global_position.z)
			var o := ate + (de - ate).normalized() * 4.2
			_por(o.x, o.y, atan2(o.x - ate.x, o.y - ate.y), -0.28, true)
			campo.davi._facho.visible = true
		"roupa":
			_por(t.call(66), 66, 0.6, -0.12)
			campo.davi.cam.primeira = false
			campo.davi.sujo = 0.95
			campo.davi._sujar(0.0)
			campo.davi._facho.visible = false
		"lanterna":
			_por(t.call(66), 66, 0.0, -0.03)
			campo.davi._facho.visible = true

func _travessia(a: PackedStringArray) -> void:
	var v := Travessia.new()
	add_child(v)
	v.qualidade(2)
	var d := v.davi
	d.set_physics_process(false)
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		var q: Array = {"tra_mata": [0, 122, 0.12, 0.02, true, 0.0], "tra_antes": [-6, 84, 0.0, -0.10, true, 0.12], "tra_vista": [-6, 83, -0.12, -0.13, false, 1.0], "tra_manada": [-4, 82, 0.05, -0.24, true, 1.0], "tra_queda": [-4, 84, 0.62, -0.16, false, 1.0], "tra_baixo": [47, 14, 1.2, 0.10, true, 1.0]}[n]
		v._amanhecer(q[5])
		d.global_position = Vector3(q[0], (Vale.TOPO + 0.2) if absf(q[1] - 83) < 3 else v.altura(q[0], q[1]) + 0.05, q[1])
		d.rotation.y = q[2]
		d.cam.primeira = q[4]
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.reset_physics_interpolation()
		for i in 9:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _vale(a: PackedStringArray) -> void:
	var v := Vale.new()
	add_child(v)
	v.qualidade(2)
	v.set_physics_process(false)
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		v._amanhecer(0.0 if n == "v_antes" else 1.0)
		var q: Array = {"v_antes": [-6, 84, 0.0, -0.10], "v_mirante": [-5, 83, -0.05, -0.12], "v_cachoeira": [-4, 84, 0.85, -0.14], "v_vista": [-3, 81.5, -0.12, -0.32], "v_binoculo": [-3, 81.5, -0.12, -0.32], "v_descida": [72, 55, 1.1, -0.06], "v_filhote": [v.rio(-22) + 19, -22, -0.9, 0.05], "v_trice": [v.rio(-80) + 24, -76, -1.0, 0.0], "v_rio": [v.rio(20) + 17, 20, 0.35, 0.03]}[n]
		var d := v.davi
		var y := v.altura(q[0], q[1])
		d.global_position = Vector3(q[0], (Vale.TOPO + 0.2) if n in ["v_antes", "v_mirante", "v_cachoeira", "v_vista", "v_binoculo"] else y + 0.05, q[1])
		d.rotation.y = q[2]
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.reset_physics_interpolation()
		if n == "v_filhote":
			var f := v.filhote
			f.colocar(d.global_position + Basis(Vector3.UP, q[2]) * Vector3(1.3, 0, -3.9), d.global_position)
			f.ocupado = true
			f.anim.play("Baixar")
			f.anim.seek(4.0, true)
			f.anim.pause()
			v.mae.colocar(d.global_position + Basis(Vector3.UP, q[2]) * Vector3(-7, 0, -17), d.global_position + Vector3(20, 0, 0))
		if n == "v_binoculo":
			var ui := Interface.new()
			ui.cena = v
			add_child(ui)
			ui._preto.color.a = 0
			var b := v.manada[1]
			d.cam.yaw = atan2(d.global_position.x - b.global_position.x, d.global_position.z - b.global_position.z)
			d.cam.pitch = atan2(b.global_position.y + 4.5 - 31.7, Vector2(d.global_position.x - b.global_position.x, d.global_position.z - b.global_position.z).length())
			Input.action_press("binoculo")
			d.cam._troca = 0
			d.cam._perto = 1
			Caderno.visto["brachiosaurus"] = 0.41
		for i in 8:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _aldeia(a: PackedStringArray) -> void:
	Missoes.zerar()
	Missoes.passo["ficaram"] = 0
	var v := Aldeia.new()
	add_child(v)
	v.qualidade(2)
	for i in 6:
		await get_tree().physics_frame
	v.set_physics_process(false)
	for n in a[1].split(","):
		var c := v.CENTRO
		# x, z, yaw, pitch, noite, no alto
		var q: Array = {"a_mural": [14.6, -213.4, -1.4, 0.0, 0, 0], "a_regras": [9.6, -211.8, 0.5, -0.35, 0, 0], "a_portao": [c.x + 1, c.y + 40, 0.03, 0.0, 0, 0], "a_centro": [c.x + 3, c.y + 16, 0.35, -0.02, 0, 0], "a_tome": [v.tome.global_position.x + 0.2, v.tome.global_position.z + 2.3, 0.10, -0.03, 0, 0],
			"a_torre": [v.TORRE.x, v.TORRE.y, -PI / 2 + 0.35, -0.22, 0, 1], "a_noite": [v.TORRE.x, v.TORRE.y, -PI / 2 + 0.25, -0.18, 1, 1], "a_ela": [v.TORRE.x, v.TORRE.y, -0.15, -0.05, 1, 1], "a_enfermaria": [v.ENFERMARIA.x + 3.5, v.ENFERMARIA.y + 8, 0.35, 0.02, 1, 0],
			"a_caio": [v._ninho().x - 3.4, v._ninho().y - 3.4, -2.45, -0.10, 0, 0], "a_mae": [v._pista(1).x, v._pista(1).y, -1.45, 0.0, 0, 0], "a_mesa": [v.vigilia.MESA.x - 0.6, v.vigilia.MESA.y - 1.5, 3.45, -0.30, 0, 0], "a_vigia_portao": [v.vigilia.DAVI.x - 1.0, v.vigilia.DAVI.y - 2.6, 3.62, 0.0, 1, 0], "a_cruz": [v.vigilia.CRUZ.x + 0.2, v.vigilia.CRUZ.y + 2.7, 0.0, -0.22, 0, 0], "a_nilda": [v.nilda.global_position.x + 0.3, v.nilda.global_position.z + 2.2, 0.15, -0.03, 0, 0], "a_dentro": [v.ENFERMARIA.x, v.ENFERMARIA.y + 1.9, 0.15, -0.15, 0, 0]}[n]
		v._noite_em(q[4])
		v.no_alto = q[5] == 1
		var d := v.davi
		d.global_position = v._em(Vector2(q[0], q[1]), v.ALTO + 0.06 if q[5] else 0.05)
		d.rotation.y = q[2]
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.reset_physics_interpolation()
		v.caio.visible = n in ["a_caio", "a_mae"]
		v._vulto_branco.visible = n in ["a_ela", "a_mae"]
		if n in ["a_mesa", "a_cruz", "a_vigia_portao"]:
			for id in ["ficaram", "caio"]:
				Missoes.passo[id] = Missoes.total(id)
			Missoes.passo["promessa"] = {"a_mesa": 3, "a_vigia_portao": 4, "a_cruz": 7}[n]
			v.vigilia.repor()
			if n == "a_vigia_portao":
				v.nilda.colocar(v._em(Vector2(17.0, -177.5)), v._em(v.vigilia.LONGE))
				v._vulto_branco.colocar(v._em(Vector2(20.5, -160)), v.nilda.global_position)
				v._vulto_branco.visible = true
		if n == "a_ela":
			v._acender(false)
			v._vulto_branco.colocar(v._em(c + Vector2(3, -45)), v._em(c))
		if n == "a_mae":
			var l := Vector2(q[0] + 24, q[1] + 5)
			v._vulto_branco.colocar(v._em(l), d.global_position)
			v.caio.colocar(v._em(Vector2(q[0] + 5, q[1] + 0.5)), v._em(l))
			v.caio.passo = ""
		if n == "a_noite":
			v._acender(true)
			v.fogueiras["leste"].t = 99.0
			v.fogueiras["leste"].luz.light_energy = 5.0
			var x := v._novo("carnotaurus", v._em(c + Vector2(43, 0)))
			x.colocar(v._em(c + Vector2(43, 2)), v._em(c))
			for p in v.paras:
				p.rotation.y = atan2(p.global_position.x - x.global_position.x, p.global_position.z - x.global_position.z)
				p.agir("Alerta")
		for i in 14:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _sala(a: PackedStringArray) -> void:
	Mochila.zerar()
	Mochila.por("pedra", 2)
	var s := Sala.new()
	add_child(s)
	s.qualidade(2)
	s.ela.set_physics_process(false)
	var ui := Interface.new()
	ui.cena = s
	add_child(ui)
	ui._preto.color.a = 0
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		# x, z, yaw, pitch, 1a pessoa, ela x, ela z, olha para x, z, animacao, tempo
		var q: Array = {
			"s_entrada": [-5.2, 4.2, -0.78, 0.05, false, 1.4, -1.2, 0, 0, "Farejar", 1.0],
			"s_monte": [-3.2, 5.3, -0.45, 0.06, true, 0.5, -1.0, -4, 4, "Parado", 0.6],
			"s_gerador": [-5.0, -1.2, 0.95, -0.02, false, 5, 3, 0, 0, "Parado", 0.0],
			"s_fusivel": [5.6, 0.2, -2.0, -0.18, true, -5, -5, 0, 0, "Parado", 0.0],
			"s_perto": [3.4, 3.4, 0.55, 0.0, true, 1.9, 0.3, 3.4, 3.4, "Farejar", 1.4],
			"s_caca": [-6.0, 4.6, -0.75, 0.0, true, -2.4, 0.6, -6.0, 4.6, "Correr", 0.2],
			"s_luz": [-5.2, 4.2, -0.72, 0.03, false, -4.6, -2.4, -8, -2.6, "Atacar", 0.4],
			"s_porta": [3.4, -2.4, -0.45, 0.0, false, -5, 3, 0, 0, "Parado", 0.0],
		}[n]
		var d := s.davi
		d.global_position = Vector3(q[0], s.altura(q[0], q[1]) + 0.03, q[1])
		d.rotation.y = q[2]
		d.reset_physics_interpolation()
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.cam.primeira = q[4]
		d.cam._troca = 0.0 if q[4] else 1.0
		s.ela.colocar(Vector3(q[5], 0, q[6]), Vector3(q[7], 0, q[8]))
		s.ela.anim.play(q[9])
		s.ela.anim.seek(q[10], true)
		s.ela.anim.pause()
		d._facho.visible = n in ["s_caca", "s_perto"]
		if n == "s_luz":
			s.energia = true
			s._liberar()
			for i in s._luzes.size():
				s._luzes[i].visible = true
				s._acender_tubo(s._tubos[i], true)
		for i in 10:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

## t_<passo>: o acampamento de treino.
func _treino(a: PackedStringArray) -> void:
	var c := Treino.new()
	Mochila.bateria = 1.0
	add_child(c)
	c.qualidade(2)
	c.set_physics_process(false)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 4:
		await get_tree().physics_frame
	var d := c.davi
	for n in a[1].split(","):
		var q: Array = {"t_olhar": [0, 0.0, 6.0, 0.35, 0.0], "t_binoculo": [2, 0.0, -1.0, 1.35, 0.10], "t_lanterna": [4, 0.0, -9.0, 0.0, 0.0], "t_entrada": [5, 0.0, -6.0, 0.0, 0.05], "t_pular": [6, 0.0, -22.0, 0.0, -0.1], "t_agachar": [7, 0.0, -28.0, 0.0, -0.02],
			"t_correr": [9, 0.5, -41.5, -0.45, -0.08], "t_encarar": [10, 0.0, -47.0, -0.95, -0.04], "t_furtivo": [15, -3.0, -54.0, -0.5, 0.0], "t_agua": [16, 0.0, -76.5, 0.0, -0.12], "t_portao": [17, 0.0, -90.0, 0.0, 0.05]}[n]
		c.passo = q[0]
		c._pausa = 0
		c.aparece = 1.0
		c.quanto = 0.35
		d.global_position = Vector3(q[1], c.altura(q[1], q[2]) + 0.02, q[2])
		d.reset_physics_interpolation()
		d.cam.yaw = q[3]
		d.cam.pitch = q[4]
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.ferramentas._olhar = Vector2(q[3], q[4])
		d._facho.visible = q[0] in [4, 10]
		d.ferramentas._ergue_e = 1.0 if d._facho.visible else 0.0
		if q[0] in [9, 10]:
			c.preso.set_physics_process(false)
			c.preso.colocar(Vector3(5.3, 0, -49.5), d.global_position)
			c.preso._por_penas(1.0)
			c.preso.anim.play("Alerta")
			c.preso.anim.seek(0.9, true)
			c.preso.anim.pause()
		if n == "t_correr":
			ui._aneis.append([d.global_position + Vector3(0, 0, -2), 14.0, 1.0])
		for i in 9:
			await get_tree().process_frame
			c.aparece = 1.0
			for x in ui._aneis:
				x[2] = 0.75
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

## cerca_* e plan_*: a planicie.
func _passagem(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c: Passagem = Cerca.new() if a[1].begins_with("cerca_") else (Silencio.new() if a[1].begins_with("sil_") else _epilogo(a[1]) if a[1].begins_with("epi_") else Nucleo.new() if a[1].begins_with("voz_") else Complexo.new() if a[1].begins_with("com_") else Abrigo.new() if a[1].begins_with("abr_") else Antenas.new() if a[1].begins_with("ant_") else Nuvens.new() if a[1].begins_with("nuv_") else Dentro.new() if a[1].begins_with("den_") else Submerso.new() if a[1].begins_with("sub_") else Pantano.new() if a[1].begins_with("pantano_") else Sirene.new() if a[1].begins_with("sirene_") else Central.new() if a[1].begins_with("central_") else Centro.new() if a[1].begins_with("centro_") else Cidade.new() if a[1].begins_with("cidade_") else Planicie.new())
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	for n in a[1].split(","):
		# x, z, yaw, pitch, lanterna
		var q: Array = {"sirene_muro": [7.6, -57.6, -1.5, 0.0, 0], "sirene_livro": [-4.6, -65.4, 0.25, -0.35, 0], "sirene_rua": [1.0, 60, 0.05, 0, 0], "sub_maos": [-3.4, 26.4, 1.75, 0.0, 0], "sub_ficha": [4.6, 26.6, -2.7, -0.3, 0], "pantano_olhos": [-3.6, 71.0, 2.95, 0.02, 0], "pantano_livro": [10.4, -19.0, 3.6, -0.3, 0], "cidade_desenhos": [60.0, -18.2, 3.1, 0.0, 0], "cidade_carcaca": [39.5, -18.5, -1.1, -0.12, 0], "cidade_dilo": [-37.0, -20.0, 1.45, -0.02, 0], "cidade_muro": [2.5, -38, -1.57, 0.02, 0], "cidade_lampiao": [2.0, 41.2, -0.95, -0.04, 0], "centro_palco": [15.6, -80.5, -0.15, -0.05, 0], "centro_maos": [15.0, -27.0, -1.25, 0.04, 0], "centro_rua": [2.0, 26.0, 0.1, 0.0, 0], "plan_acampa": [2.6, -27.0, -0.75, -0.08, 0], "plan_barreira": [0.0, -80.0, 0.0, -0.04, 0], "plan_estrada": [1.0, 70.0, 0.1, 0.0, 0], "cidade_exame": [2.0, 41.2, -0.95, -0.04, 0], "cidade_exame_t": [2.0, 41.2, -0.95, -0.04, 0], "cidade_exame_m": [2.0, 41.2, -0.95, -0.04, 0], "cerca_inicio": [0, 26, 0.3, 0.0, 0], "cerca_portao": [1.5, -30, 0.05, 0.08, 0], "cerca_caixa": [7.0, -34.0, -0.6, -0.05, 0], "cerca_rombo": [35.0, -34.0, -0.35, 0.0, 0], "cerca_roubo": [30, -58, 0.6, -0.08, 1], "cerca_encara": [28, -60, 0.6, -0.05, 1],
			"plan_inicio": [0, 140, 0.0, 0.0, 0], "plan_viva": [2.6, 143.5, -0.62, 0.03, 0], "plan_caminhao": [-2.0, 28, -0.75, 0.0, 0], "plan_carga": [2.0, 24, 0.45, 0.02, 0], "plan_bate": [0.0, 24, -0.75, 0.0, 0], "plan_portao": [0.5, -109, 0.0, 0.05, 0], "plan_alicate": [3.3, 19.6, -1.35, -0.05, 0],
			"cidade_sino": [66.0, -19.4, -1.50, 0.06, 0], "cidade_banca": [2.4, -46.4, -1.42, 0.0, 0], "cidade_padaria": [-33.4, -18.6, 0.72, 0.06, 0], "cidade_morde": [-30.9, -15.4, 0.83, 0.05, 0], "cidade_dentro_p": [-39.6, -28.6, 0.05, -0.12, 0], "cidade_dentro_r": [42.0, -28.4, -0.10, -0.06, 0], "cidade_dentro_c": [-10.0, -49.2, 1.45, -0.05, 0], "cidade_porta_c": [5.2, -47.0, 1.34, 0.10, 0], "cidade_aberta": [-37.2, -20.6, 0.50, 0.0, 0], "cidade_inicio": [0.5, 72, 0.03, 0.03, 0], "cidade_casa": [-10.6, 47.6, 0.75, -0.18, 0], "cidade_porta": [-4.5, 50, 0.9, 0.03, 0], "cidade_praca": [12.4, 20.4, -0.95, -0.22, 0], "cidade_ninho": [27.0, 8.6, -0.35, -0.42, 0], "cidade_rex": [-2.0, 26, 0.02, 0.06, 0], "cidade_correio": [-11.5, -5.6, 1.45, -0.02, 0], "cidade_norte": [0.4, -62, 0.0, 0.06, 0], "cidade_fachada": [1, 6, 0.75, 0.10, 0], "sil_controles": [0.6, -33.6, 0.06, -0.12, 0], "sil_elevador": [-2.0, -34.5, 1.05, -0.02, 0], "sil_escuro": [5.6, -20.6, 0.45, 0.0, 1], "sil_tranca": [0.5, 3.2, 0.0, -0.05, 1], "sil_amp": [-18.6, -14.2, 1.15, -0.02, 0], "sil_fala": [0.8, -36.4, 0.1, -0.05, 0], "sil_tunel": [12.4, -34.5, 0.0, 0.0, 0], "sil_segue": [12.4, -57.0, 3.1, 0.0, 0], "sil_gruta": [12.6, -75.0, 0.0, 0.04, 0], "sil_pedra": [9.2, -85.6, -0.75, -0.08, 0], "sil_grade": [12.3, -67.4, 0.0, 0.02, 0], "epi_silencio": [14.6, -55.0, -0.2, -0.04, 0], "epi_porta": [14.6, -55.0, -0.15, 0.16, 0], "epi_coexistencia": [13.6, -57.2, -0.45, -0.08, 0], "voz_entrada": [-1.6, 35.6, -0.6, -0.15, 0], "voz_galeria": [3.4, 28.2, 0.2, -0.02, 0], "voz_lab": [-14.0, 22.4, 0.7, -0.2, 0], "voz_arquivo": [1.8, 7.0, 0.35, -0.12, 0], "voz_reator": [-6.5, -4.6, -0.45, 0.04, 0], "voz_porta": [5.6, -19.6, 0.5, -0.03, 0], "voz_nucleo": [2.6, -30.4, 0.25, -0.02, 0], "com_poco": [1.2, 26.4, 0.2, -0.05, 0], "com_salao": [-2.6, 19.8, -0.12, 0.0, 0], "com_ela": [-7.6, 17.6, -0.35, -0.02, 0], "com_energia": [-23.0, 15.6, 1.25, 0.0, 0], "com_trava": [-28.4, 3.2, -0.75, -0.05, 0], "com_vozes": [19.4, 17.6, -0.95, -0.08, 0], "com_cabine": [25.6, 22.2, 2.3, -0.12, 0], "com_bercario": [6.4, -9.0, -0.65, -0.05, 0], "com_dorme": [12.6, -15.6, -1.0, -0.12, 0], "com_porta": [1.2, 11.0, 0.12, 0.03, 0], "abr_inicio": [0, 56, 0.05, 0.02, 0], "abr_lago": [-9.5, 6, 0.55, 0.0, 0], "abr_cabana": [-3.5, -10.5, -0.5, 0.02, 0], "abr_sala": [3.4, -23.8, 0.45, -0.1, 0], "abr_desenhos": [2.6, -25.6, 1.57, 0.0, 0], "abr_mesa": [5.2, -24.6, 0.0, -0.45, 0], "abr_porta": [5.0, -25.4, 3.5, -0.1, 0], "abr_tumulo": [15.2, -55.5, -0.25, -0.04, 0], "abr_fim": [17.2, -57.6, 0.0, -0.12, 0], "ant_inicio": [0, 40, 0.0, 0.05, 0], "ant_posto": [1.6, 6.0, 1.35, -0.04, 0], "ant_oeste": [-44, 2, 0.35, 0.12, 0], "ant_caixa": [-48, -8.0, 0.0, -0.12, 0], "ant_carno": [-40, 4, 0.55, 0.06, 0], "ant_gelo": [-13, -68.5, 0.2, 0.05, 0], "ant_poco": [22, -84.5, 0.0, -0.22, 0], "ant_iara": [22, -87, 3.05, 0.0, 0], "ant_vista": [40, -10, 0.55, 0.06, 0], "nuv_base": [1.5, 37, 0.12, 0.10, 0], "nuv_parede": [2.0, 21.5, -0.1, 0.42, 0], "nuv_ronda": [4.5, 10.6, 1.15, 0.10, 0], "nuv_mergulho": [2.0, 4.0, 1.25, 0.22, 0], "nuv_chega": [6.0, 9.0, 0.75, 0.02, 0], "nuv_dentro": [1.0, -20.0, 0.12, 0.05, 0], "nuv_crista": [3.4, -24.5, 0.25, 0.02, 0], "nuv_ninho": [4.6, -61.5, -0.72, -0.10, 0], "nuv_torre": [2.6, -76, 0.16, 0.22, 0], "nuv_vista": [-7.4, -72, 1.45, -0.08, 0], "den_rombo": [-6, 18.2, 0.0, -0.12, 0], "den_curral": [-7.5, 11.4, -0.55, 0.0, 0], "den_cauda": [-12.7, 2.4, -1.25, -0.02, 0], "den_quebra": [-8.5, 5.6, 0.95, 0.02, 0], "den_vigia": [-15.5, 1.6, 1.40, -0.05, 0], "den_quarto": [7.6, -14.4, 0.28, -0.05, 0], "den_alturas": [8.6, -17.4, -1.45, 0.0, 0], "den_portao": [2.0, 3.4, -1.40, 0.02, 0], "den_fora": [16.5, 2.2, -1.50, 0.06, 0], "sub_vidro": [-0.6, 19.4, -0.55, 0.05, 0], "sub_borda": [-14.2, 13.4, -0.25, 0.05, 0], "sub_treino": [-17.5, 1.5, 1.45, 0.0, 0], "sub_arquivo": [-7, -17.5, -0.25, 0.0, 1], "sub_auditorio": [18, 3.0, -1.0, 0.03, 0], "sub_selada": [27.6, 0, -1.57, 0.06, 0], "sub_ataque": [-14.2, -9.0, -1.9, 0.10, 0], "pantano_gigante": [13.9, 2.1, -1.7, 0.12, 0], "pantano_inicio": [0.5, 63, 0.1, -0.05, 0], "pantano_pedras": [-2, 51.8, 0.35, -0.16, 0], "pantano_bombas": [13.9, 0.1, 0.35, -0.02, 0], "pantano_volante": [8.7, -17.3, -0.69, -0.35, 0], "central_cabo": [2.6, -12.2, -0.6, -0.5, 0], "abr_pecas": [4.5, -26.5, 0.0, -0.30, 0], "pantano_folhas": [-5.2, -26.0, 1.15, -0.20, 0], "pantano_espino": [-19.0, -38.0, 0.15, -0.02, 0], "pantano_predio": [-18, -50, -0.45, -0.03, 0], "pantano_teto": [-12, -62, -0.55, -0.14, 0], "sirene_poste": [-13, 3.5, 2.22, 0.14, 0], "sirene_rex": [-1.0, 7.5, -1.25, 0.10, 0], "sirene_quartel": [-8, -41, -0.5, 0.22, 0], "sirene_dentro": [-6, -64.5, -1.45, 0.02, 0], "sirene_patio": [-9.0, -72.5, -0.55, -0.08, 0], "sirene_janela": [-1.5, -60.5, 2.45, 0.08, 0], "central_entrada": [-1.5, -8.0, 2.45, 0.05, 0], "central_salao": [6.5, -10.2, 0.75, -0.06, 0], "central_mesa": [6.9, -17.0, 0.62, 0.02, 0], "central_baterias": [-10.5, -22.4, -0.9, -0.06, 0], "central_arquivo": [11.2, -22.0, 0.35, -0.05, 0], "central_quebra": [8.6, -13.2, -0.85, 0.06, 0], "central_escuro": [5.0, -11.0, 0.2, -0.02, 0], "centro_inicio": [0.5, 38, 0.1, 0.05, 0], "centro_farmacia": [-10.6, 27.5, 0.35, -0.08, 0], "centro_relogio": [-11.6, 21.6, -1.0, -0.1, 0], "centro_mercado": [11.4, -5, -0.35, -0.06, 0], "centro_cinema": [16.2, -69.5, 0.05, 0.02, 0], "centro_recepcao": [-12.5, -92, 0.75, -0.05, 0], "centro_janelas": [-11.6, -106.4, -0.35, 0.10, 0], "centro_central": [1.5, -138, 0.06, 0.14, 0], "centro_avenida": [-4, -64, 0.0, 0.05, 0], "cidade_hospital": [-40, -20, 1.57, 0.10, 0], "cidade_escola": [40, -20, -1.57, 0.10, 0], "cidade_capa": [-1.2, 29, 0.10, 0.13, 0], "cidade_fuga": [-9.4, 44.9, -1.75, 0.05, 0]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.05)
		d.rotation.y = q[2]
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.ferramentas._olhar = Vector2(q[2], q[3])
		d._facho.visible = q[4] == 1
		d.ferramentas._ergue_e = 1.0 if d._facho.visible else 0.0
		d.reset_physics_interpolation()
		Missoes.passo[c.missao] = {"sil_controles": 0, "sil_elevador": 9, "sil_escuro": 1, "sil_tranca": 3, "sil_amp": 5, "sil_fala": 8, "sil_tunel": 11, "sil_segue": 12, "sil_gruta": 13, "sil_pedra": 14, "sil_grade": 14, "epi_silencio": 15, "epi_porta": 15, "epi_coexistencia": 15, "cerca_caixa": 1, "cerca_rombo": 2, "cerca_roubo": 3, "cerca_encara": 4, "plan_caminhao": 2, "plan_carga": 2, "plan_bate": 3, "plan_alicate": 3, "plan_portao": 4, "cidade_casa": 2, "cidade_praca": 4, "cidade_ninho": 5, "cidade_rex": 6, "cidade_correio": 7, "cidade_norte": 8, "voz_galeria": 1, "voz_lab": 2, "voz_arquivo": 3, "voz_reator": 4, "voz_porta": 4, "voz_nucleo": 6, "com_salao": 1, "com_ela": 1, "com_energia": 1, "com_trava": 1, "com_vozes": 1, "com_cabine": 1, "com_bercario": 1, "com_dorme": 1, "com_porta": 2, "abr_lago": 0, "abr_cabana": 1, "abr_sala": 2, "abr_desenhos": 2, "abr_mesa": 4, "abr_porta": 2, "abr_tumulo": 5, "abr_fim": 6, "ant_posto": 5, "ant_oeste": 1, "ant_caixa": 1, "ant_carno": 2, "ant_gelo": 2, "ant_poco": 5, "ant_iara": 6, "ant_vista": 3, "nuv_base": 0, "nuv_parede": 1, "nuv_ronda": 2, "nuv_mergulho": 2, "nuv_chega": 2, "nuv_dentro": 3, "nuv_crista": 3, "nuv_ninho": 4, "nuv_torre": 4, "nuv_vista": 4, "den_rombo": 0, "den_curral": 1, "den_cauda": 1, "den_quebra": 2, "den_vigia": 2, "den_quarto": 4, "den_alturas": 4, "den_portao": 6, "den_fora": 6, "sub_vidro": 2, "sub_borda": 2, "sub_treino": 2, "sub_arquivo": 3, "sub_auditorio": 5, "sub_selada": 5, "sub_ataque": 3, "pantano_bombas": 1, "pantano_volante": 2, "abr_pecas": 3, "pantano_gigante": 1, "pantano_folhas": 3, "pantano_espino": 3, "pantano_predio": 3, "pantano_teto": 4, "sirene_quartel": 2, "sirene_dentro": 3, "sirene_janela": 4, "sirene_patio": 4, "central_salao": 3, "central_mesa": 6, "central_baterias": 2, "central_arquivo": 4, "central_quebra": 7, "centro_relogio": 1, "centro_mercado": 3, "centro_cinema": 5, "centro_recepcao": 7, "centro_janelas": 7, "centro_central": 8, "centro_avenida": 6}.get(n, 0 if c is Cerca else 1)
		var f := Vector2(-sin(q[2]), -cos(q[2]))
		var p := Vector2(q[0], q[1])
		if c is Silencio:
			Missoes.final = "silencio" if n in ["sil_escuro", "sil_tranca"] else "porta" if n in ["sil_amp", "sil_fala", "sil_elevador"] else "coexistencia"
		if c is Epilogo:
			c.repor()
			c._dia = c._sol_de_agora()
			c._por_sol()
			if n == "epi_porta":
				c._mudou()
			c.radio.visible = n != "epi_porta"
			for k in c._voo.size():
				c._voo[k].position = c._rota_de(k, 17.0)
				c._voo[k].rotation = Vector3(0, PI, 0)
			d.global_position = c._em(Vector2(q[0], q[1]), 0.05)
		if c is Nucleo:
			c.repor()
			if n == "sil_escuro":
				c.ela.colocar(Vector3(3.4, 0, -25.0), d.global_position)
			if n == "sil_tunel":
				c.ela.colocar(Vector3(12.0, 0, -45), Vector3(12.5, 0, -60))
			if n == "sil_segue":
				c.ela.colocar(Vector3(13.4, 0, -50.5), d.global_position)
			if n == "sil_gruta":
				c.ela.colocar(Vector3(22, 0, -94), Vector3(12.5, 0, -60))
			if n in ["sil_grade", "sil_pedra"]:
				c._grade.position.y = 0.0 if n == "sil_grade" else 2.6
				c._trancar_grade()
			c.ela.set_physics_process(false)
			if n == "voz_galeria":
				c.ela.colocar(Vector3(0.4, 0, 12.6), d.global_position)
			if n == "voz_porta":
				c.ela.colocar(Vector3(1.0, 0, -24.6), Vector3(-6, 0, -22))
		if c is Complexo:
			c.repor()
			if n == "com_ela":
				c.ela.colocar(Vector3(-4.2, 0, 11.6), d.global_position)
				c.ela.set_physics_process(false)
			if n == "com_porta":
				c.ela.colocar(Vector3(-2.6, 0, 6.2), Vector3(0, 0, 3))
				c.ela.set_physics_process(false)
				for k in 2:
					c._folhas[k].position.x = 1.9 if k else -1.9
		if c is Abrigo and not c is Epilogo:
			c.repor()
			d.global_position = c._em(Vector2(q[0], q[1]), 0.05)
			if n == "abr_lago":
				c.iara.colocar(c._em(Vector2(-10.5, -1)), d.global_position)
			if n in ["abr_mesa", "abr_porta", "abr_desenhos"]:
				c.iara.colocar(c._em(Vector2(7.4, -27.6), 0.03), d.global_position)
			c._dia = Abrigo.SOL[Missoes.passo[c.missao]]
			c._por_sol()
		if c is Antenas:
			c.prontas = 7 if n in ["ant_posto", "ant_poco", "ant_iara"] else 1 if n in ["ant_carno", "ant_gelo"] else 3 if n == "ant_vista" else 0
			c.repor()
			c.bicho.recolher()
			if n == "ant_caixa":
				c.grau[0] = 21.0
				c._por_prato(0)
				c.girando = 0
				c._mostrar(0)
			if n == "ant_carno":
				c.bicho.ativar(c._em(Vector2(-46.5, -6.5)), c._em(Vector2(-42, 0)))
				c.bicho.set_physics_process(false)
				c.bicho.anim.play("Rugir" if c.bicho.anim.has_animation("Rugir") else "Alerta")
				c.bicho.anim.seek(0.9, true)
				c.bicho.anim.pause()
			if n == "ant_iara":
				c._iara.colocar(c._em(Vector2(21.2, -80.5)), d.global_position)
				c._iara.visible = true
			c._process(0.0)
		if c is Nuvens:
			c.repor()
			var v: Planador = c.ave
			v.nuvem = func() -> float: return 1.0            # sem ataque na foto
			c.fase = {"nuv_chega": Nuvens.CLARO[2] - 2.2, "nuv_dentro": Nuvens.CLARO[2] + 8.0}.get(n, 0.5)
			if n in ["nuv_ronda", "nuv_vista"]:
				v._ang = 0.35 if n == "nuv_ronda" else 0.2
				if n == "nuv_ronda":
					v.rondar(Vector2(-24, 0), 11, 17)
			elif n == "nuv_mergulho":
				v.modo = Planador.MERGULHO
				v._de = Vector3(-26, 21, -6)
				v._tv = Planador.DESCE * 0.74
				v._alvo = c.davi.global_position
				v.global_position = Vector3(-10, 16, 1)
				v._voar(0.01)
				v.rotation.y = atan2(-1.0, -0.2)
				v.set_physics_process(false)
			elif n in ["nuv_dentro", "nuv_crista"]:
				v.no_chao(Vector2(-1.6, -31.5) if n == "nuv_dentro" else Vector2(-1.0, -35), [Vector2(6, -33), Vector2(6, -34)] as Array[Vector2])
				v.ir(Vector3(6, 0, -30), 1.9)
			for i in 30:
				await get_tree().physics_frame
			c._tempo(0.0)
			print("      nuvem ", c.nuvem, " fase ", c.fase)
		if c is Dentro:
			c.repor()
			var b: Couraca = c.bicho
			var q2: Array = {"den_rombo": [Vector2(-6, 7.6), Vector2(-6, 0), "Rugir", 0.8], "den_curral": [Vector2(1.5, 3.0), Vector2(-9, 8), "Alerta", 0.9], "den_cauda": [Vector2(-6.6, 0.3), Vector2(4, 0), "Rugir", 1.0], "den_quebra": [Vector2(-8.2, 0), Vector2(4, 0.6), "Golpe", 0.42], "den_fora": [Vector2(26, 0), Vector2(40, 0), "Andar", 0.5], "den_portao": [Vector2(9.5, 0), Vector2(20, 0), "Andar", 0.5]}.get(n, [Vector2(8, 3), Vector2(8, 9), "Parado", 0.1])
			b.colocar(c._em(q2[0]), c._em(q2[1]))
			b.set_physics_process(false)
			b.anim.play(q2[2])
			b.anim.seek(q2[3], true)
			b.anim.pause()
			if n == "den_quebra":
				c._poeira(Vector3(-13.2, 0, 0), 1.5)
				c._estilhacos(Vector3(-14, 1.2, 0), Vector2(1, 0), 18, Sala.velho("concreto"))
				for i in 14:
					await get_tree().physics_frame
		if c is Submerso:
			c.repor()
			c.espino.recolher()
			if n == "sub_ataque":
				d.global_position.y = 0.2
			c._facho.visible = n == "sub_auditorio"
			c.falante = 0 if n in ["sub_vidro", "sub_borda"] else -1
			var q2: Array = {"sub_vidro": [Vector2(4.6, 8.0), Vector2(3.0, 16), "Parado", false], "sub_borda": [Vector2(2, 4), Vector2(8, 14), "Nadar", true], "sub_ataque": [Vector2(-5.6, -4.0), Vector2(-10, -12), "Rugir", false]}.get(n, [])
			if q2.size():
				c.espino.ativar(c._em(q2[0]), c._em(q2[1]))
				c.espino.nadando = q2[3]
				c.espino.global_position.y = c.espino._nivel(q2[0].x, q2[0].y)
				c.espino.set_physics_process(false)
				c.espino.anim.play(q2[2])
				c.espino.anim.seek(1.0, true)
				c.espino.anim.pause()
		if c is Pantano:
			c.repor()
			c.espino.recolher()
			d.global_position.y = 0.2 if c.altura(q[0], q[1]) < 0 else d.global_position.y
			for q2: Array in [{"pantano_pedras": [Vector2(-13, 34), Vector2(4, 40), "Nadar", true], "pantano_espino": [Vector2(-24, -51), Vector2(-13, -42), "Rugir", false]}.get(n, [])]:
				if q2.size():
					c.espino.ativar(c._em(q2[0]), c._em(q2[1]))
					c.espino.nadando = q2[3]
					c.espino.global_position.y = c.espino._nivel(q2[0].x, q2[0].y)
					c.espino.set_physics_process(false)
					c.espino.anim.play(q2[2])
					c.espino.anim.seek(1.0, true)
					c.espino.anim.pause()
					c._cantar(0.0)
		if c is Sirene:
			c.repor()
			c.dono.recolher()
			for r: Cacador in c.raptores:
				r.recolher()
			for q2: Array in {"sirene_rex": [[c.dono, Vector2(19, 3), Vector2(4, 8), "Rugir", 0.9]], "sirene_poste": [[c.raptores[0], Vector2(-20.0, 8.6), Vector2(-13, 5), "Andar", 0.4]], "sirene_patio": [[c.raptores[0], Vector2(-5.0, -76.4), Vector2(-9, -72), "Andar", 0.4], [c.raptores[1], Vector2(2.6, -78), Vector2(-3, -70), "Andar", 0.7]], "sirene_janela": [[c.dono, Vector2(-7, -49.6), Vector2(-7, -60), "Golpe", 0.62]]}.get(n, []):
				q2[0].ativar(c._em(q2[1]), c._em(q2[2]))
				q2[0].set_physics_process(false)
				q2[0].anim.play(q2[3])
				q2[0].anim.seek(q2[4], true)
				q2[0].anim.pause()
				if q2[3] == "Golpe":
					q2[0]._inclinar(1.0, 1.0)
		if c is Central:
			c.repor()
			c.dono.recolher()
			var la: Array = {"central_quebra": [Vector2(16.4, -17.2), Vector2(6, -17.2), "Golpe"], "central_entrada": [Vector2(-5, 6.4), Vector2(-7, -3), "Rugir"]}.get(n, [])
			if la.size():
				c.dono.ativar(c._em(la[0]), c._em(la[1]))
				c.dono.set_physics_process(false)
				c.dono.anim.play(la[2])
				c.dono.anim.seek(0.62, true)
				c.dono.anim.pause()
				if la[2] == "Golpe":
					c.dono._inclinar(1.0, 1.0)
		if c is Centro:
			c.dono.recolher()
			var onde: Array = {"centro_relogio": [Vector2(-3.3, 20), Vector2(-9, 20), "Golpe"], "centro_janelas": [Vector2(-4.6, -109), Vector2(-9.0, -109), "Golpe"], "centro_avenida": [Vector2(1, -86), Vector2(-3, -60), "Andar"], "centro_inicio": [Vector2(1.5, -4), Vector2(3, 40), "Andar"]}.get(n, [])
			if onde.size():
				c.dono.ativar(c._em(onde[0]), c._em(onde[1]))
				c.dono.set_physics_process(false)
				c.dono.anim.play(onde[2])
				c.dono.anim.seek(0.62 if onde[2] == "Golpe" else 0.9, true)
				if onde[2] == "Golpe":
					c.dono._inclinar(1.0, 1.0)
				c.dono.anim.pause()
		if c is Cidade:
			c.repor()
			if n in ["cidade_banca", "cidade_padaria", "cidade_morde", "cidade_dentro_p", "cidade_dentro_r", "cidade_dentro_c", "cidade_porta_c", "cidade_aberta"]:
				Missoes.passo["mesa"] = Missoes.total("mesa")
				Missoes.seguida = "portas"
				Missoes.passo["portas"] = {"cidade_banca": 0, "cidade_padaria": 1, "cidade_aberta": 2, "cidade_morde": 1, "cidade_dentro_p": 2, "cidade_dentro_r": 3, "cidade_porta_c": 3}.get(n, 4)
				Missoes.portas = {"cidade_dentro_p": [0], "cidade_aberta": [0], "cidade_porta_c": [0, 1], "cidade_dentro_r": [0, 1], "cidade_dentro_c": [0, 1, 2]}.get(n, [])
				c.portas.repor()
				if n in ["cidade_padaria", "cidade_morde"]:
					for q3: Node3D in c.portas._piscas[0]:
						q3.visible = true
				if n in ["cidade_morde", "cidade_porta_c"]:
					var j: Array = c.portas._boca(0 if n == "cidade_morde" else 2)
					c.dono.ativar(j[0] - j[1] * 4.0, j[0])
					c.dono.set_physics_process(false)
					c.dono.anim.play("Golpe")
					c.dono.anim.seek(0.5, true)
					c.dono.anim.pause()
					c.dono._inclinar(1.0, 1.0)
			if n == "cidade_fuga":
				c.dono.ativar(c._em(Vector2(0.5, 40)), c._em(Vector2(-8, 47)))
				c.dono.set_physics_process(false)
			if n in ["cidade_rex", "cidade_capa"]:
				c.dono.ativar(c._em(Vector2(0.8, 12) if n == "cidade_rex" else Vector2(1.9, 17.5)), d.global_position)
				c.dono.set_physics_process(false)
				c.dono.anim.play("Rugir")
				c.dono.anim.seek(1.2, true)
				if n == "cidade_capa":
					c.dono.rotation.y += 0.75
					c.dono.anim.play("Andar")
					c.dono.anim.seek(0.9, true)
				c.dono.anim.pause()
			if n in ["cidade_praca", "cidade_ninho"]:
				for i in 9:
					var v: Vulto = c.pequenos[i]
					var q2: Vector2 = Vector2(14.4, 17.6) + Vector2(0.55 * (i % 3), 0.6 * (i / 3)) if n == "cidade_praca" else Cidade.NINHO + Vector2(-1.2 + 0.5 * (i % 4), -0.7 - 0.6 * (i / 3))
					v.colocar(c._em(q2), d.global_position if i % 2 else c._em(q2 + Vector2(3, i - 4)))
					v.anim.play(["Parado", "Baixar", "Alerta"][i % 3])
					v.anim.seek(0.5 + 0.1 * i, true)
					v.set_physics_process(false)
			c.set_physics_process(false)
		if c is Cerca:
			for v: Vulto in c.bichos:
				v.visible = false
			if n in ["cerca_roubo", "cerca_encara"]:
				var v: Vulto = c.bichos[0]
				v.visible = true
				var longe := 3.6 if n == "cerca_roubo" else 5.5
				v.colocar(c._em(p + f * longe), c._em(p + f * 9 + Vector2(-9, 3)) if n == "cerca_roubo" else d.global_position)
				if n == "cerca_roubo":
					c._por_saco(v)
				v.ericar(0.8)
				v._por_penas(0.8)
				v.set_physics_process(false)
				v.anim.play("Correr" if n == "cerca_roubo" else "Alerta")
				v.anim.seek(0.4, true)
				v.anim.pause()
		elif c is Planicie:
			var b: Cacador = c.bicho
			b.recolher()
			c._lona.rotation.z = 1.75 if n in ["plan_alicate", "plan_bate"] else 0.0
			if n in ["plan_carga", "plan_bate"]:
				b.ativar(c._em(p + f * 9.0) if n == "plan_carga" else c._em(Planicie.CAMINHAO + Vector2(-3.4, 0.5)), d.global_position if n == "plan_carga" else c._em(Planicie.CAMINHAO))
				b.set_physics_process(false)
				b.anim.play("Correr" if n == "plan_carga" else "Alerta")
				b.anim.seek(0.35, true)
				b.anim.pause()
		if n.begins_with("cidade_exame"):
			ui.exame.abrir({"tipo": "foto", "titulo": "Rua principal, domingo", "tex": "velha_rua", "verso": "x"} if n == "cidade_exame" else {"tipo": "muro", "titulo": "Na parede, a carvão", "tex": "muro_rex", "verso": ""} if n == "cidade_exame_m" else {"tipo": "texto", "titulo": "Plantão do hospital", "folhas": ["“01h. Apagamos tudo. Um paciente ri no escuro. Ele diz que a filha está chamando da rua. A filha dele está aqui, dormindo.”", "b", "c"]})
			ui.exame.ha = 1.0
			ui.exame._z = 1.0
		else:
			ui.exame.visible = false
		if n == "cidade_dilo":
			c.caos.set_physics_process(false)
			c.caos.ronda.ativar(c._em(Vector2(-46, -19)), d.global_position)
			c.caos.ronda.set_physics_process(false)
			c.caos.ronda.agir("Alerta")
		if n == "cidade_capa":              # a imagem da tela inicial, sem nada escrito
			ui.visible = false
		for i in 14:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _epilogo(n: String) -> Epilogo:
	Missoes.final = n.trim_prefix("epi_")
	return Epilogo.new()

func _vespera(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Vespera.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for n in a[1].split(","):
		# x, z, yaw, pitch, passo, na mao, fita
		var q: Array = {"ves_ambulancia": [-1.2, 21.5, 0.25, -0.12, 0, 0, ""], "ves_rua": [-8, 1.0, 1.35, 0.03, 1, 1, ""], "ves_balcao": [-39.4, 3.4, 1.35, -0.12, 2, 0, "febre"], "ves_ala": [-47.6, -5.0, 1.75, -0.08, 3, 1, ""],
			"ves_sala": [-52, 8.2, 2.2, -0.02, 5, 1, ""], "ves_corredor": [40.5, -2.5, 3.0, -0.03, 7, 1, ""], "ves_voto": [48.0, 9.6, -1.05, -0.05, 8, 0, "voto"], "ves_cadeira": [51.4, 3.2, 3.9, -0.42, 9, 0, ""], "ves_fone": [51.0, 5.6, 1.2, 0.0, 10, 0, "tome"]}[n]
		Missoes.passo["antes"] = q[4]
		c.seguro = Vector2(q[0], q[1])
		c.repor()
		c.na_mao = q[5] == 1
		c.aceso = n != "ves_rua"
		d.reviver(c._em(Vector2(q[0], q[1]), 0.05), q[2])
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.reset_physics_interpolation()
		c.acertar()
		for b in c.bichos:
			b.set_physics_process(false)
		c.dono.set_physics_process(false)
		if n == "ves_rua":
			c.dono.colocar(c._em(Vector2(-27, 0.5)), d.global_position)
		if n == "ves_ala":
			c.bichos[0].colocar(c._em(Vector2(-54.5, -3.6)), d.global_position)
		if n == "ves_corredor":
			c.bichos[1].colocar(c._em(Vector2(41.6, 6.0)), d.global_position)
		c.tocando = q[6]
		if q[6] != "":
			c._por_em_cena(q[6])
			c._quem = {"voto": 1, "febre": 0, "tome": 5}[q[6]]
			c._erguem = q[6] == "voto"
		for i in 200:
			c._levar_lampiao()
			c._queimar(0.02)
			c._mover_ecos(0.02)
		c.oleo = 0.86
		c._amb.ambient_light_energy = 0.36 if c.dentro(d.global_position) else 1.05
		for i in 14:
			c._mover_ecos(0.01)
			c._levar_lampiao()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _novidade(n: String) -> void:
	Missoes.arquivo = "user://teste_foto.dat"
	Missoes.zerar()
	Missoes.gravar = false
	Caderno.gravar = false
	_ui._preto.color.a = 0
	_ui._ajuda.visible = false
	campo.davi._facho.visible = n not in ["nov_gravador"]
	Mochila.zerar()
	for t: String in ["assobio", "rugido", "trombone", "canto"]:
		if Mochila.FITAS.has(t):
			Mochila.fita = t
	Mochila.por("gravador", 1)
	Mochila.por("pedra", 7)
	Mochila.por("sinalizador", 3)
	Mochila.por("curativo", 2)
	for id: String in ["cerca", "l_luz", "l_pedra", "l_agua"]:
		Missoes.passo[id] = Missoes.total(id)
	for id: String in ["foto", "vozes", "ovo", "rui", "balsa"]:
		Missoes.achar(id)
	Missoes.seguida = "principal"
	match n:
		"i_resumo":
			for k in 8:
				Caderno.visto[Caderno.ORDEM[k]] = 1.0 if k < 5 else 0.5
			Missoes.passo["principal"] = 2
			_ui.pagina.i = -1
			_ui.pagina.visible = true
			_ui.pagina.queue_redraw()
		"i_mapa":
			_por(Mundo.INICIO.x, Mundo.INICIO.y, -PI / 2, 0, true)
			for l: String in ["vila", "estacao", "gigante"]:
				Missoes.lugares[l] = true
			Missoes.esconder("ovo")
			Missoes.esconder("balsa")
			_ui.mapa.visible = true
			_ui.mapa.queue_redraw()
		"nov_marcas":
			_por(Mundo.INICIO.x + 6, Mundo.INICIO.y, -PI / 2 - 0.15, -0.2, true)
			Mochila.escolher("pedra")
		"nov_mansos":
			campo.mansos.vigiar(0.1, Vector3(Mundo.INICIO.x, 0, Mundo.INICIO.y))
			_por(-62.5, 77.5, 0.0, -0.05, true)
			for v in campo.mansos.grupo:
				v.set_physics_process(false)
		"nov_gravador":
			Mochila.escolher("gravador")
			_por(Mundo.INICIO.x + 6, Mundo.INICIO.y, -PI / 2, -0.12, true)
			Gravador.tocar(campo, "rugido", campo.davi.global_position + Vector3(6, 0, -1), 0)
			campo.davi._facho.visible = true
		"nov_radio":
			var q := Mundo.radio(0)
			_por(q.x + 0.6, q.y + 2.9, 0.2, -0.22, true)
		"nov_lupa":
			_por(120, 40, 0, -0.03, true)
			var c2: Cacador = campo.fauna.cacadores.filter(func(x: Cacador) -> bool: return x.especie == "dilophosaurus")[0]
			c2.ativar(campo.davi.global_position + Vector3(0, 0, -13), campo.davi.global_position + Vector3(9, 0, -13))
			c2.set_physics_process(false)
			Input.action_press("binoculo")
			await get_tree().create_timer(1.2).timeout
		"nov_pedras":
			Input.action_release("binoculo")
			Mochila.escolher("pedra")
			_por(Mundo.trilha(60), 60, 0.2, -0.3, true)
			await get_tree().create_timer(0.8).timeout
	_ui._objetivo = 9
	_ui._feito = 0.0
	_ui._aviso.text = ""

## rel_*: mapa de cada regiao, menu da pausa, clarao da vigia, manadas e gravador, dentro do jogo de verdade.
func _relato(a: PackedStringArray) -> void:
	Missoes.arquivo = "user://teste_foto.dat"
	Missoes.zerar()
	Missoes.gravar = false
	Caderno.gravar = false
	Partidas.pasta = "user://teste_f_"
	var cenas := {"rel_vale": 1, "rel_aldeia": 5, "rel_planicie": 7, "rel_cidade": 8, "rel_centro": 9, "rel_pausa": 8, "rel_controles": 8, "rel_praca": 8, "rel_manada": 7, "rel_vigia": 5, "rel_foge": 5, "rel_grava": 7, "rel_capta": 7, "rel_est0": 0, "rel_est8": 8, "rel_est5": 5, "rel_est12": 12, "rel_est15": 15, "rel_dentro": 5, "rel_mapa0": 0, "rel_mapa5": 0, "vento_balao": 7, "vento_bicho": 7, "vento_posto": 7, "vento_enche": 7, "vento_sobe": 7, "pingo_ruge": 7, "pingo_busca": 7, "pingo_dentro": 7, "pingo_serra": 7, "pingo_rex": 7, "pingo_guarita": 7}
	var ordem := {1: "amanhecer", 5: "ficaram", 7: "estrada", 8: "mesa", 9: "sirene"}
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	j.direto = true
	Bonde._avisou = true
	j.qual_cena = cenas[a[1].split(",")[0]]
	if j.qual_cena in [0, 12, 15]:
		Missoes.passo["pantano"] = 0
		for l: String in ["vila", "estacao", "aldeia", "gigante", "bebedouro", "campina", "ossada"]:
			Missoes.lugares[l] = true
	for id: String in ["cerca", "principal", "iara", "amanhecer", "ficaram", "caio", "estrada", "mesa"]:
		if id == ordem.get(j.qual_cena, ""):
			break
		Missoes.passo[id] = Missoes.total(id)
	add_child(j)
	Missoes.gravar = false
	await get_tree().create_timer(2.5).timeout
	for n in a[1].split(","):
		var c: Node3D = j.cena
		var d: Davi = c.davi
		j.ui._preto.color.a = 0
		j.ui._ajuda.visible = false
		j.ui._titulo.visible = false
		j.ui._sub.visible = false
		var por := func(x: float, z: float, yaw: float, pitch: float) -> void:
			d.global_position = Vector3(x, c.altura(x, z) + 0.05, z)
			d.rotation.y = yaw
			d.cam.yaw = yaw
			d.cam.pitch = pitch
			d.reset_physics_interpolation()
		j.ui.mapa.visible = false
		get_tree().paused = false
		match n:
			"rel_vale", "rel_aldeia", "rel_planicie", "rel_cidade", "rel_centro": j._mapa(true)
			"rel_pausa": j._pausar(true)
			"vento_balao", "vento_bicho", "vento_posto", "vento_enche", "vento_sobe":
				var v: Vento = c.vento
				Missoes.passo["estrada"] = 6
				Missoes.passo["vento"] = {"vento_balao": 0, "vento_bicho": 1, "vento_posto": 2, "vento_enche": 4, "vento_sobe": 5}[n]
				if n == "vento_balao":
					Missoes.passo["vento"] = 1
				Missoes.seguida = "vento"
				Missoes.itens.erase("balao_3")
				if n == "vento_bicho":
					Missoes.itens["balao_3"] = true
				c.repor()
				var q: Array = {"vento_balao": [Vento.BALOES["balao_3"] + Vector2(2.6, 2.6), 0.75, -0.22], "vento_bicho": [Vento.PASTO + Vector2(9, -13), 2.55, -0.05], "vento_posto": [Vento.POSTO + Vector2(4.5, 9.5), 0.42, 0.10], "vento_enche": [Vento.BALAO + Vector2(-0.9, 2.6), -0.25, 0.08], "vento_sobe": [Vento.BALAO + Vector2(-2.0, 5.0), -0.1, 0.42]}[n]
				por.call(q[0].x, q[0].y, q[1], q[2])
				if n == "vento_bicho":
					c.bicho.acordar(d.global_position)
				if n == "vento_enche":
					v.valvula.progresso = 0.7
					v._virou = true
				await get_tree().create_timer(1.5).timeout
				if n == "vento_sobe":
					v._decidir("soltou")
					v._voa = 5.0
			"pingo_ruge", "pingo_busca", "pingo_dentro", "pingo_serra", "pingo_rex", "pingo_guarita":
				var v: Patio = c.patio
				Missoes.passo["estrada"] = 6
				Missoes.passo["vento"] = 6
				Missoes.pingo = "solto" if n == "pingo_serra" else ""
				Missoes.passo["pingo"] = {"pingo_ruge": 1, "pingo_busca": 3, "pingo_dentro": 5, "pingo_serra": 6, "pingo_rex": 6, "pingo_guarita": 1}[n]
				Missoes.seguida = "pingo"
				Mochila.por("pedra", 6)
				j.ui._legenda.text = ""
				c.bicho.recolher()
				c.repor()
				var q: Array = {"pingo_ruge": [Vector2(31, 74), -2.35, 0.0], "pingo_busca": [Vector2(51.5, 70.5), -1.29, -0.01], "pingo_dentro": [Vector2(57.5, 72.5), -1.10, 0.03], "pingo_serra": [Vector2(80, 73), -1.02, 0.17], "pingo_rex": [Vector2(21, 40), -0.95, 0.13], "pingo_guarita": [Vector2(36.6, 82.5), 2.95, -0.02]}[n]
				por.call(q[0].x, q[0].y, q[1], q[2])
				var b: Pingo = v.pingo
				if n == "pingo_ruge":
					b.colocar(c._em(Vector2(37, 80)), d.global_position)
					b._encarar()
					await get_tree().create_timer(0.75).timeout
				elif n == "pingo_busca":
					b.colocar(c._em(Vector2(59, 68)), c._em(Patio.PORTA))
					b._buscar(c._em(Vector2(61.5, 66.8)))
					await get_tree().create_timer(1.5).timeout
				elif n == "pingo_guarita":
					b.recolher()
				elif n == "pingo_rex":
					var r: Rex = c._novo("trex", c._em(Vector2(30, 33.5)), 1.0, Rex.new())
					r.preparar(d)
					r.campo = Rect2(10, 20, 40, 40)
					r.ronda.append(c._em(Vector2(34, 36)))
					r.ativo = true
					r._parada = 60.0
					r.colocar(c._em(Vector2(30, 33.5)), d.global_position + Vector3(4, 0, 6))
					r.agir("Rugir", "rugido", 12)
					await get_tree().create_timer(1.3).timeout
			"rel_mapa0":
				j._mapa(true)
				await get_tree().create_timer(0.3).timeout
				j.ui.mapa.escolhido = Viagem.pontos(0)[2]
				j.ui.mapa.queue_redraw()
			"rel_mapa5":
				j._mapa(true)
				j.ui.mapa.abrir_folha(5)
			"rel_dentro":
				Engine.time_scale = 6.0
				c.bonde.partir(d)
				while c.bonde.caixa.position.z > -6.0:
					await get_tree().physics_frame
				Engine.time_scale = 0.05
				d.cam.yaw = 0.35
				d.cam.pitch = -0.1
			"rel_est0", "rel_est5", "rel_est8", "rel_est12", "rel_est15":
				var o: Vector2 = Bonde.ONDE[j.qual_cena][0]
				por.call(o.x + 4.6, o.y - 8.0, PI - 0.5, 0.06)
			"rel_controles":
				j._pausar(true)
				j._ver_controles()
			"rel_praca": por.call(8.5, 27.0, -1.65, -0.02)
			"rel_manada": por.call(-3.0, 106.0, 1.2, -0.02)
			"rel_grava", "rel_capta":
				por.call(-3.0, 106.0, 1.2, -0.02)
				Mochila.por("gravador", 1)
				for t: String in ["assobio", "rugido", "trombone"]:
					Mochila.fita = t
				Mochila.escolher("gravador")
				Mochila.captar = n == "rel_capta"
				if n == "rel_capta":
					await get_tree().create_timer(0.5).timeout
					d.ferramentas._ouvir_animal("", "alarme", d.global_position)
			"rel_vigia", "rel_foge":
				Missoes.passo["ficaram"] = 3
				c._noite_em(1)
				c._subir()
				c._comecar_vigia()
				c.turno = 2
				c._t_onda = 99.0
				await get_tree().create_timer(1.0).timeout
				var e: Dictionary = c.vindo[0]
				e.v.colocar(c._em(c._via(e.lado, c.RAIO + 11)), c._em(c.CENTRO))
				d.cam.yaw = atan2(-c.LADOS[e.lado].x, -c.LADOS[e.lado].y) - (0.30 if e.lado != "leste" else -0.32)
				d.cam.pitch = -0.12
				c.recarga = 0.0
				c._puxar(e.lado)
				await get_tree().create_timer(1.1 if n == "rel_vigia" else 3.2).timeout
				var fc: SpotLight3D = c.fogueiras[e.lado].facho
				print("WARN luz ", fc.light_energy, fc.visible, fc.global_position, -fc.global_basis.z, " bicho ", e.v.global_position, e.v.visible, e.v.anim.current_animation, " cam ", d.cam.global_position, " fumo ", c.fogueiras[e.lado].t)
		await get_tree().create_timer(0.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

## Um retrato de cada especie no lugar onde ela aparece, sem nada escrito. dino_<especie>,... (da mesma cena)
func _dinos(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	# cena, x, z, olhar, altura do olhar, distancia, para o lado, quanto vira, escala, animacao, instante, lanterna
	var onde := {
		"trex": ["cidade", -2.0, 26.0, 0.02, 0.20, 7.6, 0.7, 0.75, 1.0, "Rugir", 1.2, 0],
		"stegosaurus": ["cidade", -2.0, 26.0, 0.02, 0.0, 6.2, 0.2, 1.0, 1.0, "Parado", 0.6, 0],
		"compsognathus": ["cidade", -1.0, 30.0, 0.02, -0.20, 1.35, 0.0, 0.8, 1.05, "Alerta", 0.5, 0],
		"carnotaurus": ["planicie", 2.0, 24.0, 0.45, 0.08, 5.2, 0.2, 0.7, 1.0, "Rugir", 0.8, 0],
		"triceratops": ["vale", 24.0, -76.0, -1.0, -0.04, 6.2, 0.2, 0.8, 1.0, "Alerta", 0.6, 0],
		"brachiosaurus": ["vale", 24.0, -76.0, -1.0, 0.24, 15.0, 1.0, 0.9, 1.0, "Parado", 0.6, 0],
		"parasaurolophus": ["aldeia", 0.0, 0.0, 0.5, 0.03, 5.6, 0.1, 0.9, 1.0, "Alerta", 0.8, 0],
		"spinosaurus": ["pantano", -19.0, -38.0, 0.15, 0.10, 7.0, 0.0, 0.8, 1.0, "Rugir", 1.0, 1],
		"quetzalcoatlus": ["nuvens", 0.0, -24.0, 0.0, 0.26, 5.6, 0.2, 1.1, 1.12, "Alerta", 0.5, 1],
		"deinonychus": ["campo", 0.0, 72.0, 0.0, -0.08, 3.0, 0.2, 0.8, 1.3, "Alerta", 0.4, 1],
		"dilophosaurus": ["campo", 116.0, 32.0, -0.78, 0.05, 4.2, 0.2, 0.75, 1.0, "Rugir", 0.8, 1],
		"ankylosaurus": ["campo", 116.0, 32.0, -0.78, -0.16, 4.0, 0.1, 0.8, 1.0, "Alerta", 0.6, 1],
		"pachycephalosaurus": ["campo", -15.0, 68.0, 0.0, -0.02, 3.4, 0.1, 0.45, 1.0, "Alerta", 0.6, 1],
	}
	var c: Node3D = {"cidade": Cidade, "planicie": Planicie, "vale": Vale, "aldeia": Aldeia, "pantano": Pantano, "nuvens": Nuvens, "campo": Campo}[onde[a[1].split(",")[0].trim_prefix("dino_")][0]].new()
	add_child(c)
	c.qualidade(2)
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	if c is Vale:
		c._amanhecer(1.0)
	if c is Nuvens:
		c.fase = 0.5
		c._tempo(0.0)
	var d: Davi = c.davi
	d.set_physics_process(false)
	for v: Node3D in get_tree().get_nodes_in_group("animais"):
		v.visible = false
	for n in a[1].split(","):
		var e := n.trim_prefix("dino_")
		var q: Array = onde[e]
		var x: float = q[1] + (c.rio(q[2]) if c is Vale else 0.0)
		var z: float = q[2]
		if c is Aldeia:
			x = Aldeia.PASTO.x
			z = Aldeia.PASTO.y + 6.0
		if e == "deinonychus":
			x = c.trilha(z)
		d.global_position = Vector3(x, c.altura(x, z) + 0.05, z)
		d.rotation.y = q[3]
		d.cam.yaw = q[3]
		d.cam.pitch = q[4]
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.ferramentas._olhar = Vector2(q[3], q[4])
		d.ferramentas._bracos.scale = Vector3.ONE * 0.0001
		d._facho.visible = q[11] == 1
		d.reset_physics_interpolation()
		if e == "compsognathus":                                # agachado
			d.global_position.y -= 0.85
		if c is Pantano:
			d.global_position.y = maxf(d.global_position.y, 0.2)
		var postos := [[0.0, 0.0, 0.0]] if e != "compsognathus" else [[0.0, 0.0, 0.0], [-0.75, 0.5, -1.4], [0.7, 0.8, 0.9]]
		var novos := []
		for k: Array in postos:
			var p := d.global_position + Basis(Vector3.UP, q[3]) * Vector3(q[6] + k[0], 0, -q[5] - k[1])
			var v: Vulto = c._novo(e, Vector3(p.x, c.altura(p.x, p.z), p.z), q[8])
			v.colocar(p, d.global_position)
			v.rotation.y += q[7] + k[2]
			v.reset_physics_interpolation()
			v.set_physics_process(false)
			if c is Pantano:                                   # com agua pela barriga
				v.global_position.y = c.espino._nivel(p.x, p.z) + 1.1
			var nome: String = q[9] if v.anim.has_animation(q[9]) else "Parado"
			v.anim.play(nome)
			v.anim.seek(q[10] + absf(k[0]), true)
			v.anim.pause()
			novos.append(v)
		for i in 14:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
		for v: Vulto in novos:
			v.queue_free()
	get_tree().quit()

## As tres secundarias da mata. Uma cena por vez: "mat_c_...", "mat_m_...", "mat_e_..." e as entradas "mat_x_...".
func _mata(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	if a[1].begins_with("mat_x_"):
		for id: String in ["caio", "estrada", "mesa"]:
			Missoes.passo[id] = Missoes.total(id)
		if a[1] == "mat_x_filhote":
			Missoes.passo["especie"] = Missoes.total("especie")
		if a[1] == "mat_x_manada":
			Missoes.passo["meio"] = Missoes.total("meio")
			Missoes.cria = "salva"
		var v: Regiao = Planicie.new() if a[1] in ["mat_x_cerca", "mat_x_pegadas", "mat_x_manada"] else Cidade.new() if a[1] == "mat_x_radio" else Aldeia.new()
		add_child(v)
		var e: Vector2 = {"mat_x_cerca": Cercado.ONDE, "mat_x_pegadas": Meio.ONDE, "mat_x_manada": Meio.ONDE + Vector2(-14, 4), "mat_x_radio": Motor.ONDE, "mat_x_chocadeira": Ultima.ONDE, "mat_x_filhote": Ultima.ONDE}[a[1]]
		var o := e + (Vector2(-4.5, 3.5) if a[1] == "mat_x_radio" else Vector2(15, 9) if a[1] == "mat_x_manada" else Vector2(-0.5, 6.5))
		v.davi.reviver(v._em(o, 0.05), atan2(-(e.x - o.x), -(e.y - o.y)))
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + a[1] + ".png")
		get_tree().quit()
		return
	var c: Mata = Cercado.new() if a[1].begins_with("mat_c") else Motor.new() if a[1].begins_with("mat_m") else Meio.new() if a[1].begins_with("mat_d") else Ultima.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, onde, olha para, levanta o olhar]
		var q: Array = {"mat_c_rombo": [1, Vector2(1, 15), Cercado.ROMBO, 0.08], "mat_c_rex": [3, Vector2(-23, 3.4), Vector2(-9, 5), 0.10], "mat_c_abrigo": [5, Cercado.ABRIGO + Vector2(-0.4, 0.9), Vector2(0, 0), -0.03], "mat_c_grade": [6, Vector2(2.5, 7.5), Vector2(1, -5), 0.12],
			"mat_m_torre": [1, Vector2(4, -8), Motor.CABANA, 0.10], "mat_m_corpo": [2, Motor.FUSIVEIS[0] + Vector2(2.4, 2.4), Motor.FUSIVEIS[0], -0.22], "mat_m_janela": [5, Motor.CABANA + Vector2(0.4, 0.2), Motor.CABANA + Vector2(3, 0), 0.0], "mat_m_motor": [4, Motor.GERADOR + Vector2(3, 8), Motor.GERADOR, 0.0],
			"mat_d_casa": [1, Meio.CASA + Vector2(1.2, 1.4), Meio.CASA, -0.05], "mat_d_entra": [2, Vector2(3, 86), Vector2(2, 74), 0.16], "mat_d_meio": [4, Vector2.ZERO, Vector2.ZERO, 0.20], "mat_d_cabo": [4, Vector2.ZERO, Vector2.ZERO, 0.0], "mat_d_olga": [5, Meio.PEDRAS + Vector2(1.3, 2.0), Meio.PEDRAS + Vector2(0, -0.3), -0.2], "mat_d_pedras": [5, Meio.PEDRAS + Vector2(1.5, 6.5), Meio.PEDRAS, 0.10],
			"mat_e_ovo": [2, Ultima.LAB + Vector2(0.7, 1.7), Ultima.LAB + Vector2(0, -1.2), -0.12], "mat_e_fenda": [3, Vector2(-7, 42), Ultima.FENDAS[0], 0.0], "mat_e_ninho": [3, Vector2(5, -33), Ultima.NINHO, 0.02], "mat_e_nasce": [6, Ultima.NINHO + Vector2(-1.2, 4.6), Ultima.NINHO + Vector2(0.6, 0.5), -0.10]}[n]
		Missoes.passo[c.missao] = q[0]
		c.repor()
		c.davi.reviver(c._em(q[1], 0.05), 0)
		c.davi.cam.yaw = atan2(-(q[2].x - q[1].x), -(q[2].y - q[1].y))
		c.davi.cam.pitch = q[3]
		if n in ["mat_d_meio", "mat_d_cabo"]:
			if n == "mat_d_cabo":
				Missoes.cria = ""
				c.s = Meio.CABO
				for b in 5:
					c.bichos[b].colocar(c._em(c._lugar(b)), c._em(c._lugar(b) + c._rumo(c.s) * 6))
				c._prender()
				c.carnos[0].colocar(c.bichos[4].global_position + Vector3(-7, 0, -6), c.bichos[4].global_position)
				c.carnos[0].agir("Alerta")
			var r: Vector2 = c._rumo(c.s)
			var o: Vector2 = c._curva.sample_baked(c.s) - r * (10.0 if n == "mat_d_cabo" else 7.0)
			var olha: Vector2 = c._curva.sample_baked(c.s) + r * 4.0
			if n == "mat_d_cabo":
				olha = Vector2(c.bichos[4].global_position.x - 1.5, c.bichos[4].global_position.z)
			c.davi.reviver(c._em(o, 0.05), 0)
			c.davi.cam.yaw = atan2(-(olha.x - o.x), -(olha.y - o.y))
			c.davi.cam.pitch = q[3]
			for b in 4:
				c.bichos[b].anim.play("Andar")
		if n == "mat_c_rex":
			for l: Array in c._luzes[-1.0]:
				l[0].light_energy = 2.4
			c.bicho.visible = true
			c.bicho.colocar(c._em(Vector2(-10.5, 5.2)), c._em(q[1]))
			c.bicho.agir("Rugir")
		elif n == "mat_c_grade":
			c._sobe = 0.0
			c._portao.position.y = c.altura(0, 0)
			c.bicho.visible = true
			c.bicho.colocar(c._em(Vector2(0.5, -5)), c._em(q[1]))
		elif n in ["mat_m_janela", "mat_m_motor"]:
			for k in c.bichos.size():
				var b: Vulto = c.bichos[k]
				b.visible = true
				var o: Vector2 = Motor.CABANA + Vector2(4.6 + k * 0.4, k * 1.6 - 1.6) if n == "mat_m_janela" else Motor.GERADOR + Vector2.from_angle(k * 1.6 + 0.4) * 3.4
				b.colocar(c._em(o), c._em(Motor.CABANA if n == "mat_m_janela" else Motor.GERADOR))
				b.agir("Alerta" if k % 2 else "Golpe")
		elif n == "mat_e_ninho":
			c.tri.colocar(c._em(Vector2(4, -46)), c._em(q[1]))
			c.tri.agir("Alerta")
		for i in 24:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _isca(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	if a[1].begins_with("isc_aldeia"):
		Missoes.passo["caio"] = Missoes.total("caio")
		if a[1] == "isc_aldeia_velho":
			Missoes.passo["isca"] = Missoes.total("isca")
			Missoes.isca = "dilo"
		var v := Aldeia.new()
		add_child(v)
		v.davi.reviver(v._em(Isca.CORDA + Vector2(-1.5, 5.5), 0.05), -0.3)
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + a[1] + ".png")
		get_tree().quit()
		return
	var c := Isca.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, isca, onde, olha para, levanta o olhar]
		var q: Array = {"isc_corda": [1, "", Vector2(4, 56), Isca.INICIO + Vector2(0, 6), 0.08], "isc_velho": [2, "", Vector2(-15, 35), Isca.VELHO_Q, 0.02], "isc_dilo": [2, "", Vector2(16, 30), Isca.DILO_Q, -0.02], "isc_segue": [2, "", Vector2(1, 13), Vector2(-1.5, 19), 0.03],
			"isc_rex": [1, "", Vector2(0, 8), Isca.PEDRA, 0.03], "isc_come": [4, "velho", Vector2(-10.5, -20), Isca.PEDRA + Vector2(2, 0), 0.0], "isc_corpo": [4, "dilo", Vector2(-1, -18.5), Isca.PEDRA + Vector2(1, 0), -0.08], "isc_olha": [4, "dilo", Vector2(-11.5, -30), Isca.PEDRA + Vector2(4, 0), 0.10], "isc_gente": [4, "dilo", Isca.BOLSAO + Vector2(-0.6, 4.4), Isca.BOLSAO + Vector2(2.2, -3), -0.04], "isc_volta": [5, "dilo", Vector2(-8, -37), Isca.BOLSAO, 0.0]}[n]
		Missoes.passo["isca"] = q[0]
		Missoes.isca = q[1]
		c.repor()
		c.davi.reviver(c._em(q[2], 0.05), atan2(-(q[3].x - q[2].x), -(q[3].y - q[2].y)))
		c.davi.cam.yaw = atan2(-(q[3].x - q[2].x), -(q[3].y - q[2].y))
		c.davi.cam.pitch = q[4]
		if n == "isc_segue":
			c.velho.colocar(c._em(Vector2(-2, 19)), c._em(q[2]))
			c._soltar("sino")
		elif n == "isc_dilo":
			c.dilo.colocar(c._em(Vector2(20, 23)), c._em(q[2]))
			c._soltar("carne")
			c.dilo.agir("Alerta")
		elif n == "isc_rex":
			c.mae.colocar(c._em(Vector2(-2, -20)), c._em(q[2]))
			c.mae.agir("Rugir")
		elif n in ["isc_come", "isc_corpo"]:
			c.mae.rotation.x = -0.52
		elif n == "isc_olha":
			c.mae.rotation.y = atan2(-(q[2].x - c.mae.global_position.x), -(q[2].y - c.mae.global_position.z))
		elif n == "isc_volta":
			c.rosa.colocar(c._em(Vector2(-7, -42)), c._em(q[2]))
			c.abilio.colocar(c._em(Vector2(-5.6, -44)), c._em(q[2]))
		for i in 24:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _opcoes(a: PackedStringArray) -> void:
	Opcoes.gravar = false
	var j: Node = load("res://cenas/jogo.tscn").instantiate()
	if a[1].begins_with("opc_inicio"):
		Treino.marcar(true)
		Missoes.passo["principal"] = 2
	add_child(j)
	Missoes.gravar = false
	Caderno.gravar = false
	for n in a[1].split(","):
		if n == "opc_imagem":
			j._ajustes(0, 4)
		elif n == "opc_som":
			j._ajustes(1, 1)
		elif n == "opc_paginas":
			j._configuracoes()
		for i in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _carga(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Carga.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for b in c.manada + [c.mae, c.filhote]:
		b.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, z, yaw, pitch, distancia dela]
		var q: Array = {"car_foge": [2, -150.0, 0.16, -0.02, 15.0], "car_espelho": [2, -150.0, 0.62, -0.02, 13.0], "car_manada": [2, -414.0, -0.05, -0.02, 40.0], "car_gigante": [2, -578.0, -0.05, 0.10, 40.0], "car_ponte": [3, -776.0, 0.30, -0.04, 8.4], "car_janela": [6, -1262.0, 1.45, 0.10, 0.0], "car_tronco": [2, -240.0, -0.05, -0.02, 30.0], "car_fora": [2, -150.0, 0, 0, 14.0]}[n]
		Missoes.passo["carga"] = q[0]
		c.eventos["ck"] = q[1]
		c.repor()
		c._porta_bau.rotation.x = 2.2 if q[0] == 6 else 0.0
		c.mae.colocar(c._em(c._na_via(c.p.y + q[4], -2.3 if n != "car_ponte" else -0.9)), c._em(c.p))
		c.mae.anim.play("Correr" if n != "car_ponte" else "Andar")
		c.v = 9.0
		if n == "car_manada":
			for i in 5:
				c.manada[i].colocar(c._em(c._na_via(Carga.MANADA_Z - 6 + i * 3.0, -5.0 + i * 2.6)))
				c.manada[i].rotation.y = -PI / 2
				c.manada[i].anim.play("Andar")
		elif n == "car_janela":
			c.farol = false
			c._acender_farois()
			var w := c.carro.global_transform * Carga.JANELA
			c.mae.colocar(c._em(Vector2(w.x, w.z)), c.carro.global_transform * Vector3(0, 0, -2.3))
			c.mae.anim.play("Parado")
			c.mae.rotation.y += 0.32
			c.mae.rotation.x = Carga.BAIXA
			c._vela.light_energy = 0.7
		c.davi.cam.yaw = c.g + q[2]
		c.davi.cam.pitch = q[3]
		if n == "car_fora":
			c.davi.cam.set_process(false)
			c.davi.cam.global_transform = Transform3D(Basis(), c.carro.global_transform * Vector3(-7.5, 2.0, -9.0)).looking_at(c.carro.global_transform * Vector3(0, 2.3, 5.0))
		for i in 16:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _chamada(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Chamada.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for b in c.bichos:
		b.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["chamada"] = {"cha_cozinha": 4, "cha_fria": 4, "cha_despensa": 6, "cha_chamada": 7, "cha_corredor": 2, "cha_papel": 2, "cha_refeitorio": 2}.get(n, 1)
		c.repor()
		var q: Array = {"cha_entrada": [-20.8, 0.4, -PI / 2, 0.02, 1.6], "cha_corredor": [2.0, 0.3, -PI / 2, 0.03, 1.6], "cha_sala": [-11.6, -2.4, 0.55, -0.12, 1.6], "cha_papel": [7.6, -6.6, -1.0, -0.05, 1.6], "cha_refeitorio": [-12.0, 2.4, 2.8, -0.14, 1.6],
			"cha_cozinha": [6.2, 8.35, 0.95, 0.14, 0.95], "cha_fria": [4.6, 8.0, -0.12, -0.02, 1.25], "cha_despensa": [10.2, 7.6, -2.1, -0.10, 1.6], "cha_chamada": [13.1, -5.9, 0.12, -0.10, 1.6]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.03 + q[4] - 1.6)
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["cha_sala", "cha_papel", "cha_refeitorio"]
		if n == "cha_corredor":
			c.bichos[0].colocar(c._em(Vector2(12.6, 0.5)), c._em(Vector2(20, 0.5)))
			c.bichos[1].colocar(c._em(Vector2(9.0, -0.5)), c._em(Vector2(20, -0.5)))
			c.bichos[1].anim.play("Correr")
		elif n == "cha_cozinha":
			c.bichos[0].colocar(c._em(Vector2(1.6, 5.9)), d.global_position + Vector3(2, 0, 0))
			c.bichos[1].colocar(c._em(Vector2(0.6, 8.2)), c._em(Vector2(4, 8.2)))
		elif n == "cha_fria":
			c.bichos[0].colocar(c._em(Vector2(5.2, 3.2)), c._em(Vector2(3.6, 3.4)))
			c.bichos[1].colocar(c._em(Vector2(-4, 10)), c._em(Vector2(4, 6)))
		if n == "cha_chamada":
			for k in 19:
				c._lampadas[k].emission_enabled = true
				c._lampadas[k].emission = Color(0.30, 1.0, 0.50)
				c._lampadas[k].emission_energy_multiplier = 4.0
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _luzes(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Luzes.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for b in c.bichos:
		b.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["luzes"] = {"luz_transmissor": 3, "luz_escuro": 4}.get(n, 1)
		c.acesas = [] as Array[int]
		if n in ["luz_dorme", "luz_olho", "luz_centro"]:
			c.acesas.append(Luzes.DORMITORIO)
		elif n == "luz_lab":
			c.acesas.append(Luzes.LABORATORIO)
		c.apagou = n == "luz_escuro"
		c.acertar()
		var q: Array = {"luz_entrada": [0.6, 6.4, 0.05, 0.02], "luz_centro": [2.6, -1.6, 0.75, -0.08], "luz_dorme": [-6.2, -2.0, 1.0, -0.14], "luz_olho": [-9.4, -4.4, 0.03, -0.06], "luz_transmissor": [2.4, -13.0, 0.42, -0.06], "luz_escuro": [0.2, -13.0, PI, -0.06], "luz_lab": [6.4, -13.4, -1.1, -0.12]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.03)
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["luz_escuro", "luz_lab", "luz_olho"]
		if n == "luz_olho":
			c.bichos[0].colocar(c._em(Vector2(-10.1, -11.6)), d.global_position)
		elif n == "luz_escuro":
			c.bichos[0].colocar(c._em(Vector2(-0.4, -9.0)), d.global_position)
			c.bichos[1].colocar(c._em(Vector2(1.6, -5.5)), d.global_position)
			c.bichos[0].anim.play("Correr")
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

func _migracao(a: PackedStringArray) -> void:
	Missoes.zerar()
	Missoes.passo["migracao"] = 1
	var v := Migracao.new()
	add_child(v)
	v.qualidade(2)
	var d := v.davi
	d.set_physics_process(false)
	for i in 4:
		await get_tree().physics_frame
	for n in a[1].split(","):
		var p0 := v._lado(Migracao.POSTOS[0][0], 1.5)
		var p1 := v._lado(Migracao.PES[0][1], 2.4)
		var p2 := v._lado(Migracao.PES[1][1], 2.4)
		var p3 := v._lado(Migracao.PES[2][1], 2.4)
		var q: Array = {"mig_inicio": [51, 31, 0.75, 0.0, 0.0, 0], "mig_posto": [p0.x, p0.y + 1.0, 1.35, 0.0, 0.1, 0], "mig_pe1": [p1.x, p1.y, -PI / 2, -0.30, 0.2, 0], "mig_pe2": [p2.x, p2.y, -PI / 2, -0.30, 0.2, 0], "mig_pe3": [p3.x, p3.y, -PI / 2, -0.30, 0.2, 0],
			"mig_mato": [v._lado(-60, 0).x, -58, 0.0, -0.02, 0.35, 0], "mig_vista": [78.5, -52, PI / 2, -0.20, 0.9, 1], "mig_vista2": [76.6, -51, 1.0, -0.20, 0.9, 1], "mig_vista3": [76.6, -53, 2.2, -0.20, 0.9, 1], "mig_perto": [v._lado(-60, 4).x + 14, -62, PI / 2 + 0.3, 0.02, 1.0, 1]}[n]
		v._sol_t = q[4]
		if q[5] == 1:
			v._limpo = 1.0
			if v.fila.is_empty():
				await v._convocar()
				for i in 24:
					await get_tree().physics_frame
				for b in v.fila:
					v._andar_da_fila(Vector3(0, 500, 0))
		v._poente()
		d.global_position = Vector3(q[0], v.altura(q[0], q[1]) + 0.05, q[1])
		d.rotation.y = q[2]
		d.cam.primeira = n != "mig_vista"
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.reset_physics_interpolation()
		for i in 9:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _refeitorio(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Visitantes.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for b in c.bichos:
		b.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["refeitorio"] = {"ref_vulto": 2, "ref_corrente": 2, "ref_salao": 3, "ref_nara": 3, "ref_tres": 4, "ref_mesa": 4, "ref_porta": 4, "ref_cozinha": 5, "ref_despacho": 6, "ref_fuga": 7, "ref_garagem": 7, "ref_onibus": 7, "ref_capo": 8}.get(n, 1)
		c.repor()
		var q: Array = {"ref_saguao": [-11.5, 12.4, -0.75, -0.06, 1.6], "ref_vulto": [5.0, 9.0, 3.65, 0.0, 1.6], "ref_corrente": [-3.2, 3.0, 0.3, -0.12, 1.6], "ref_salao": [-4.0, -1.0, 0.0, -0.10, 1.6], "ref_nara": [-9.4, -15.2, 0.75, -0.22, 1.6],
			"ref_tres": [-6.0, -10.9, 3.35, -0.02, 1.05], "ref_mesa": [-4.6, -13.6, 3.0, 0.10, 0.95], "ref_porta": [2.0, -11.0, -1.75, -0.04, 1.6], "ref_cozinha": [16.4, -9.6, 0.95, -0.10, 1.6], "ref_despacho": [15.8, -5.6, 2.75, -0.08, 1.6],
			"ref_fuga": [21.0, -10.0, 3.14, -0.02, 1.6], "ref_garagem": [25.4, -14.6, 3.6, -0.04, 1.6], "ref_onibus": [25.0, 3.6, -0.9, -0.02, 1.6], "ref_capo": [29.62, 2.4, PI, -0.05, 2.2]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.03 + q[4] - 1.6)
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["ref_nara", "ref_despacho", "ref_cozinha"]
		var por := func(i: int, p: Vector2, olha: Vector2, anim: String, y := 0.0) -> void:
			var b := c.bichos[i]
			b.visible = true
			b.colocar(c._em(p), c._em(olha))
			b.global_position.y = y
			b.anim.play(anim)
			b.anim.seek(b.anim.get_animation(anim).length * 0.45, true)
		if n == "ref_vulto":
			por.call(0, Vector2(8.6, 15.3), Vector2(20, 15.3), "Andar")
		elif n == "ref_tres":
			por.call(0, Vector2(-4.4, -4.5), Vector2(-5.6, -10), "Alerta", 0.79)
			por.call(1, Vector2(-7.2, -3.0), Vector2(-8, -9), "Andar")
			por.call(2, Vector2(-1.2, -5.6), Vector2(4, -7), "Andar")
		elif n == "ref_mesa":
			por.call(0, Vector2(-5.0, -10.6), Vector2(-3.0, -14.0), "Parado")
			por.call(1, Vector2(-1.0, -8.5), Vector2(3, -8), "Andar")
			por.call(2, Vector2(3.0, -6.6), Vector2(-3, -7), "Andar")
		elif n == "ref_porta":
			por.call(0, Vector2(6.2, -6.2), Vector2(4, -10), "Andar")
		elif n == "ref_fuga":
			por.call(0, Vector2(20.6, -4.6), Vector2(21, -12), "Correr")
			por.call(1, Vector2(22.2, -2.6), Vector2(21, -12), "Correr")
			por.call(2, Vector2(19.8, -1.0), Vector2(21, -12), "Correr")
		elif n == "ref_capo":
			Missoes.passo["refeitorio"] = 8
			c.acertar()
			por.call(0, Vector2(29.35, 5.1), Vector2(29.3, 2.8), "Golpe", 1.30)
			c.bichos[0].rotation.x = -0.42
			por.call(1, Vector2(31.4, 1.8), Vector2(29.4, 2.4), "Alerta")
			for f in c._farol:
				f.light_energy = 9.0
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")
	get_tree().quit()

## Uma por processo: mom_nevoa, mom_janela, mom_abrigo, mom_apagao, mom_vale. A cena roda de verdade e a foto sai no meio dela.
func _momento(a: PackedStringArray) -> void:
	Missoes.zerar()
	Missoes.gravar = false
	Mochila.zerar()
	var n := a[1]
	var c: Regiao = Vale.new() if n == "mom_vale" else Complexo.new() if n == "mom_apagao" else Campo.new()
	add_child(c)
	c.qualidade(2)
	var d := c.davi
	d.cam.primeira = true
	d.cam._troca = 0.0
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	c.ver.connect(ui.exame.abrir)
	ui.filmar(not OS.has_environment("AVISOS"))
	for i in 5:
		await get_tree().physics_frame
	var bicho := func(e: String) -> Vulto: return c.get_children().filter(func(q: Node) -> bool: return q is Vulto and q.especie == e and not q.is_in_group("animais"))[-1]
	var olhar := func(p: Vector3, yaw: float, pitch: float) -> void:
		d.reviver(p, yaw)
		d.cam.pitch = pitch
		d.ferramentas._olhar = Vector2(yaw, pitch)
	c.set_physics_process(false)
	match n:
		"mom_nevoa":
			var z := 44.0
			olhar.call(Vector3(c.trilha(z), c.altura(c.trilha(z), z) + 0.05, z), 0.0, 0.07)
			d._facho.visible = true
			c._amb.fog_density = 0.030
			c._amb.fog_light_color = Color(0.055, 0.085, 0.092)
			var alvo := d.global_position + Vector3(1.5, 0, -17.0)
			var s: Vulto = c._novo("trex", alvo, c._rex.scale.x)
			s.colocar(alvo, alvo + Vector3(-8, 0, 1))
			Momentos.silhueta(s)
			s.anim.play("Andar")
			s.anim.seek(0.4, true)
			s.anim.pause()
			s.set_physics_process(false)
			s.vida.forcado = true
			var halo := Momentos.contraluz(c, s)
			for i in 40:
				await get_tree().process_frame
				if halo.light_energy > 2.6:
					break
		"mom_janela":
			var onde: Vector3 = c.lugares.cartao.global_position
			olhar.call(Vector3(onde.x + 0.2, onde.y - 0.88, onde.z + 1.2), 0.0, 0.0)
			Missoes.passo["aniversario"] = 1
			c.lugares.cartao.usado.emit()
			for i in 45:
				await get_tree().process_frame
				if ui.exame.visible:
					break
				await get_tree().create_timer(0.02).timeout
		"mom_abrigo":
			var g: Node3D = c.lembrancas._c
			var p := g.to_global(Vector3(0.3, 0.06, -0.6))
			var la := g.to_global(Vector3(1.2, 0, 4.6))
			olhar.call(p, atan2(-(la.x - p.x), -(la.z - p.z)), 0.12)
			Input.action_press("agachar")
			for q: Light3D in c.lembrancas._vela.find_children("*", "Light3D", true, false):
				q.light_energy = 0.25
			Momentos.luar(c, g)
			var w := g.to_global(Vector3(1.2, 0, 4.9))
			var b: Vulto = c._novo("dilophosaurus", w, 0.92)
			b.global_position = Vector3(w.x, c.altura(w.x, w.z), w.z)
			b.rotation.y = atan2(-(p.x - w.x), -(p.z - w.z)) + 0.35
			b.vida.forcado = true
			b.reset_physics_interpolation()
		"mom_apagao":
			Missoes.passo["cartoes"] = 1
			olhar.call(Vector3(0, 0.05, 18.5), 0.25, 0.0)
			c.apagado = true
			for q: Light3D in c.find_children("*", "Light3D", true, false):
				if not d.is_ancestor_of(q) and not d.cam.is_ancestor_of(q):
					q.light_energy = 0.0
			c._amb.ambient_light_energy *= 0.12
			var onde := Momentos.a_frente(c, 4.2)
			var v: Vulto = c._novo("imitadora", onde, 1.0)
			v.global_position = onde
			v.rotation.y = atan2(-(d.global_position.x - onde.x), -(d.global_position.z - onde.z))
			v.set_physics_process(false)
			v.reset_physics_interpolation()
			var l := OmniLight3D.new()
			l.light_color = Color(0.80, 0.90, 1.0)
			l.omni_range = 13.0
			l.light_energy = 3.2
			l.shadow_enabled = true
			c.add_child(l)
			l.global_position = onde.lerp(d.global_position, 0.72) + Vector3(0, 2.0, 0)
		"mom_vale":
			c._amanhecer(0.75)
			d.global_position = Vector3(-3, Vale.TOPO + 0.2, 81.5)
			olhar.call(d.global_position, -0.10, -0.26)
			for k in c.marcha.size():
				var b: Vulto = c.marcha[k]
				b.colocar(b.global_position + Vector3(-52, 0, 0), b.global_position + Vector3(-90, 0, 0))
				b.set_physics_process(false)
				b.anim.play("Andar")
				b.anim.seek(0.7 * k, true)
	for i in 14:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [a[0], n])
	get_tree().quit()

func _cheia(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Cheia.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for b: Vulto in c.bichos + [c.dono]:
		b.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["cheia"] = {"che_canal": 1, "che_grade": 1, "che_agachado": 2, "che_vazia": 3, "che_poco": 3, "che_bombas": 3, "che_cheia": 4, "che_flutua": 4, "che_medidores": 5, "che_come": 7, "che_onda": 8, "che_escada": 8, "che_fora": 9}[n]
		c.repor()
		for b: Vulto in c.bichos + [c.dono]:
			b.set_physics_process(false)
		var q: Array = {"che_canal": [-1.6, 31.0, -0.03, 0.10, 1.2], "che_grade": [0.8, 0.6, 0.05, 0.02, 0.0], "che_agachado": [0.6, -3.6, 0.0, -0.12, 0.0], "che_vazia": [0.8, -19.4, 0.42, -0.02, 0.0], "che_poco": [-10.6, -25.4, -0.95, -0.05, 0.0],
			"che_bombas": [-20.6, -41.2, PI + 0.42, 0.18, 0.0], "che_cheia": [-13.6, -31.0, -0.75, -0.12, 3.1], "che_flutua": [-6.6, -45.2, -1.95, -0.10, 3.1], "che_medidores": [16.4, -41.2, -0.65, -0.10, 3.1], "che_come": [12.8, -39.6, 1.45, -0.26, 3.1],
			"che_onda": [11.0, -73.6, PI + 0.03, 0.02, 0.0], "che_escada": [-15.0, -86.0, 0.0, 0.16, 0.0], "che_fora": [-15.0, -104.0, 0.0, 0.24, 3.4]}[n]
		d.global_position = Vector3(q[0], q[4] + 0.03, q[1])
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["che_vazia", "che_agachado", "che_poco"]
		c._t = 3.0
		c._chuva.visible = n in ["che_canal", "che_fora"]
		c._chuva.global_position = Vector3(q[0], q[4] + 9, q[1])
		c._chuva.restart()
		c._raio.light_energy = 1.6 if n in ["che_canal", "che_fora"] else 0.0
		if n in ["che_canal", "che_fora"]:
			c._amb.background_color = Color(0.10, 0.13, 0.16)
			c._amb.fog_light_color = Color(0.075, 0.10, 0.125)
		var por := func(b: Vulto, p: Vector3, olha: Vector2, anim: String, k := 0.45) -> void:
			b.visible = true
			b.colocar(p, Vector3(olha.x, p.y, olha.y))
			b.anim.play(anim)
			b.anim.seek(b.anim.get_animation(anim).length * k, true)
			b.anim.speed_scale = 0
		for b: Vulto in c.bichos + [c.dono]:
			b.visible = false
		match n:
			"che_vazia":
				por.call(c.bichos[0], c._em(Vector2(-1.6, -24.6)), Vector2(2.2, -20.2), "Andar")
				por.call(c.bichos[1], c._em(Vector2(-9.6, -28.4)), Vector2(-4, -20), "Andar")
			"che_poco":
				por.call(c.dono, Vector3(-0.6, -1.4, -31.4), Vector2(-12.0, -29.8), "Rugir", 0.4)
			"che_cheia":
				por.call(c.dono, Vector3(-4.5, c.nivel_c - 4.1, -36.5), Vector2(6, -44), "Nadar")
			"che_flutua":
				por.call(c.dono, Vector3(1.5, c.nivel_c - 1.9, -38.6), Vector2(-4.6, -43.6), "Rugir", 0.4)
			"che_come":
				por.call(c.dono, Vector3(1.6, -1.0, -34.6), Vector2(5.0, -41.0), "Rugir", 0.4)
				por.call(c.bichos[1], Vector3(4.2, 2.2, -39.4), Vector2(9, -41), "Correr")
				c.bichos[1].rotation.z = 1.2
				por.call(c.bichos[0], c._em(Vector2(9.4, -41.4)), Vector2(14, -38), "Correr")
			"che_onda", "che_escada":
				c.fuga = 8.0
				c.frente = 18.6 if n == "che_onda" else 52.0
				c.eventos["rompeu"] = true
				for k in 40:
					c._correr(0.016)
				if n == "che_onda":
					c.dono.visible = true
				c._mostrar_agua()
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join(n + ".png"))

## enc_<quem>[_vale]: a cena inteira, com uma foto em cada instante. Rodar com --fixed-fps 12.
func _encontro(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var quem := a[1].get_slice("_", 1)
	var c: Regiao = Cidade.new() if quem == "compy" else Cerca.new() if quem == "cerca" else Planicie.new() if quem == "carno" else (Vale.new() if a[1].ends_with("vale") else Campo.new())
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	var e := Encontros.criar(c, ui)
	e._espera = 999.0
	for i in 6:
		await get_tree().physics_frame
	var d := c.davi
	var v: Vulto
	var instantes: Array = []
	if quem == "rex":
		d.reviver(Vector3(c.trilha(26.0), c.altura(c.trilha(26.0), 26.0) + 0.05, 26), PI / 2)
		var ronda: Array[Vector3] = [Vector3(-34, 0, 16), Vector3(-46, 0, -4), Vector3(-70, 0, 6)]
		c._por_rex(false, Vector3(-34, 0, 18), ronda)
		v = c._rex
		instantes = [0.55, 2.4, 4.7]
	elif quem == "cerca":
		v = c.visita
		d.reviver(Vector3(-0.6, c.altura(-0.6, -28) + 0.05, -28), 0)
		instantes = [3.5, 5.1, 5.36, 6.8, 8.6]
	elif quem == "carno":
		v = c.bicho
		d.reviver(v.global_position + Vector3(6, 0.05, 24), 0)
		instantes = [2.3, 4.45]
	elif quem == "espino":
		v = c._espino
		d.reviver(Vector3(10, c.altura(10, -14.5) + 0.05, -14.5), 0)
		instantes = [1.2, 4.8]
	elif quem == "ptero":
		v = c._ptero
		d.reviver(Vector3(c.trilha(-17), c.altura(c.trilha(-17), -17) + 0.05, -17), 0)
		instantes = [1.05, 1.3, 3.0, 5.1, 6.6, 8.0, 9.0]
	elif quem == "deino":
		d.reviver(Vector3(c.trilha(-55), c.altura(c.trilha(-55), -55) + 0.05, -55), 0)
		v = c._raptores[0]
		v.ativar(Vector3(c.trilha(-69) + 0.8, 0, -69), d.global_position)
		instantes = [2.1, 3.1, 5.6, 7.2, 9.0]
	elif quem == "trice":
		var fam := e._familia()
		v = fam.macho
		var q := v.global_position + Vector3(1.0, 0, 18.0)
		d.reviver(Vector3(q.x, c.altura(q.x, q.z) + 0.05, q.z), 0)
		instantes = [1.9, 3.7, 5.3, 6.9, 9.2]
	elif quem == "dilo":
		v = c.fauna.cacadores[2]
		c.fauna.set_physics_process(false)
		var onde := e.livre_em_volta(Vector2(-80, -36), 13.0)
		v.ativar(Vector3(-80, 0, -36), onde)
		d.reviver(onde, 0)
		instantes = [1.4, 3.1, 4.36, 5.36, 5.75, 7.0, 9.1]
	elif quem == "revoo":
		await _revoo(a, c)
		return
	elif quem == "compy":
		v = c.pequenos[0]
		d.reviver(v.global_position + Vector3(0.6, 0.05, 5.0), 0)
		instantes = [0.9, 2.1, 4.0]
	else:
		if c is Vale:
			c.eventos["mirante"] = true
			c._amanhecer(1.0)
		v = c.manada[0] if c is Vale else c._novo("brachiosaurus", Vector3(-26, 0, 20), 1.0)
		var p := v.global_position + Vector3(17, 0, 7)
		d.reviver(Vector3(p.x, c.altura(p.x, p.z) + 0.05, p.z), 1.2)
		instantes = [0.6, 1.5, 2.3, 2.9, 3.9, 5.2]
	for i in 8:
		await get_tree().physics_frame
	if a[1].ends_with("_1"):                         # so um instante, para ver depressa
		instantes = [float(a[2])]
	if a.size() > 2 and a[2] == "filme":             # com --write-movie: a cena inteira, com som; o corte e no quadro escrito
		e._dica.visible = false
		if a.size() > 3 and a[3] == "limpo":         # sem o nome e a frase: entram depois, em cada lingua
			e._nome.visible = false
			e._frase.visible = false
		for i in 12:
			await get_tree().process_frame
		print("FILME DE ", Engine.get_process_frames())
		e.rodar(v, "cerca" if quem == "cerca" else "")
		var titulo := false
		while e.em_cena != "":
			if not titulo and e._nome.text != "":
				titulo = true
				print("TITULO ", Engine.get_process_frames())
			await get_tree().process_frame
		print("FILME ATE ", Engine.get_process_frames())
		return
	e.rodar(v, "cerca" if quem == "cerca" else "")
	for k in instantes.size():
		while e.em_cena != "" and e._relogio < instantes[k]:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join("%s_%d.png" % [a[1], k]))

## enc_revoo: o Quetzalcoatlus que so passa, em tres pontos do caminho.
func _revoo(a: PackedStringArray, c: Regiao) -> void:
	var d := c.davi
	d.reviver(Vector3(c.trilha(33), c.altura(c.trilha(33), 33) + 0.05, 33), 0)
	d.cam.yaw = 0.2
	var r := Revoo.criar(c)
	r.passar()
	for u: float in [0.20, 0.34, 0.45]:
		while r._t * Revoo.VOA / (Revoo.LONGE * 2.0) < u:
			await get_tree().physics_frame
		var q := r.ave.global_position - d.cam.global_position
		d.cam.yaw = atan2(-q.x, -q.z)
		d.cam.pitch = clampf(atan2(q.y, Vector2(q.x, q.z).length()) - 0.12, -0.2, 1.2)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join("%s_%d.png" % [a[1], int(u * 100)]))

func _represa(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Represa.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	c.bicho.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["represa"] = {"rep_patio": 0, "rep_escuro": 1, "rep_luz": 3, "rep_investe": 3, "rep_cheio": 4, "rep_comando": 5, "rep_planta": 5, "rep_quinta": 7, "rep_cabo": 7, "rep_silencio": 8, "rep_grade": 9, "rep_crista": 10, "rep_jaulas": 11, "rep_aberta": 11, "rep_portao": 11}[n]
		c.repor()
		c.bicho.set_physics_process(false)
		var q: Array = {"rep_patio": [-3.0, 41.0, 0.05, 0.14, 0.0], "rep_escuro": [-6.4, 6.6, -0.42, 0.02, 0.0], "rep_luz": [8.6, 2.6, 0.42, 0.02, 0.0], "rep_investe": [6.4, 0.6, 0.06, 0.02, 0.0], "rep_cheio": [10.6, 3.0, 0.28, 0.06, 0.0], "rep_comando": [-3.0, -60.6, PI, -0.14, 4.2], "rep_planta": [-2.6, -64.6, 0.18, 0.02, 4.2],
			"rep_quinta": [4.6, -84.6, 0.50, 0.06, -6.0], "rep_cabo": [-5.4, -87.4, 0.20, -0.06, -6.0], "rep_silencio": [-5.6, -49.8, PI + 0.16, 0.03, 0.0], "rep_grade": [9.7, 6.9, 0.10, 0.02, 0.0], "rep_crista": [-27.0, -133.0, -1.45, 0.05, 100.0], "rep_jaulas": [1.0, -137.2, 0.0, -0.40, 100.0],
			"rep_aberta": [6.2, -137.2, 0.02, -0.62, 100.0], "rep_portao": [24.0, -133.5, -PI / 2, 0.08, 100.0]}[n]
		d.global_position = Vector3(q[0], q[4] + 0.05, q[1])
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["rep_silencio"]
		c._chuva.emitting = n == "rep_patio"
		c._chuva.global_position = Vector3(q[0], 9, q[1])
		c._amb.fog_density = 0.004 if q[4] > 30 else 0.010
		var por := func(p: Vector2, olha: Vector2, anim: String, k := 0.45) -> void:
			c.bicho.visible = true
			c.bicho.colocar(c._em(p), c._em(olha))
			c.bicho.anim.play(anim)
			c.bicho.anim.seek(c.bicho.anim.get_animation(anim).length * k, true)
			c.bicho.anim.speed_scale = 0
		c.bicho.visible = false
		match n:
			"rep_escuro": por.call(Vector2(5.0, -13.0), Vector2(-3, -2), "Andar")
			"rep_luz": por.call(Vector2(-4.6, -13.4), Vector2(6, -2), "Andar", 0.2)
			"rep_investe": por.call(Vector2(5.6, -9.4), Vector2(6.4, 0.6), "Correr", 0.3)
			"rep_cheio": por.call(Vector2(5.4, -27.0), Vector2(9, 0), "Andar")
			"rep_silencio": por.call(Vector2(-2.2, -41.0), Vector2(-9, -44), "Parado")
			"rep_grade":
				c.mover("baixo", false)
				por.call(Vector2(9.3, 1.2), Vector2(9.7, 6), "Alerta", 0.5)
			"rep_jaulas", "rep_aberta": pass
		for i in 30 if q[4] > 30 else 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join(n + ".png"))

func _extincao(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Extincao.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["extincao"] = {"ext_comeco": 1, "ext_fuga": 1, "ext_barreira": 1, "ext_registro": 1, "ext_agua": 2, "ext_rex": 2, "ext_fumaca": 2, "ext_torre": 4, "ext_queda": 5, "ext_corrida": 5, "ext_porta": 5, "ext_dentro": 6, "ext_tela": 7, "ext_olha": 2}[n]
		c.repor()
		var q: Array = {"ext_comeco": [0.0, 88.0, 0.0, 0.05], "ext_fuga": [0.6, 76.0, 0.30, 0.02], "ext_barreira": [-1.0, 53.0, 0.0, 0.04], "ext_registro": [-13.6, 49.6, 0.95, -0.10], "ext_agua": [0.6, 46.5, 0.0, 0.08], "ext_rex": [2.0, 30.0, -0.18, 0.06], "ext_fumaca": [-8.0, 24.0, -0.6, 0.02], "ext_torre": [-3.0, -58.0, -0.32, 0.22],
			"ext_queda": [1.0, -72.5, 0.0, 0.04], "ext_corrida": [0.6, -99.0, PI + 0.05, 0.06], "ext_porta": [0.8, -112.5, 0.0, 0.05], "ext_dentro": [2.2, -127.6, 0.42, -0.08], "ext_tela": [1.2, -133.4, -0.42, -0.02], "ext_olha": [14.0, 8.0, 1.2, 0.05]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.05)
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d._facho.visible = n in ["ext_dentro"]
		var por := func(b: Vulto, p: Vector2, olha: Vector2, anim: String, k := 0.45) -> void:
			b.set_physics_process(false)
			b.visible = true
			b.colocar(c._em(p), c._em(olha))
			b.anim.play(anim)
			b.anim.seek(b.anim.get_animation(anim).length * k, true)
			b.anim.speed_scale = 0
		c.rex.set_physics_process(false)
		c.rex.visible = false
		match n:
			"ext_fuga":
				for i in 5:
					por.call(c._fuga[i], [Vector2(-6.0, 63), Vector2(1.5, 61), Vector2(6.0, 66), Vector2(-1.8, 64.5), Vector2(-9.6, 66.5)][i], Vector2(-60, 70), "Correr" if c._fuga[i].anim.has_animation("Correr") else "Andar", 0.2 + i * 0.13)
			"ext_rex": por.call(c.rex, Vector2(4.4, 16.0), Vector2(1.0, 27), "Rugir", 0.42)
			"ext_olha": por.call(c.rex, Vector2(-2.0, 2.4), Vector2(12, 20), "Andar", 0.3)
			"ext_torre": por.call(c.rex, Vector2(-12, -76), Vector2(2, -68), "Correr" if c.rex.anim.has_animation("Correr") else "Andar", 0.4)
			"ext_corrida": por.call(c.rex, Vector2(-0.4, -86.5), Vector2(0.6, -99), "Correr" if c.rex.anim.has_animation("Correr") else "Andar", 0.3)
			"ext_porta":
				c._porta_y = 1.3
		for i in 30:
			c._process(0.1)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join(n + ".png"))

func _navio(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Navio.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d := c.davi
	d.set_physics_process(false)
	for b in c.bichos:
		b.set_physics_process(false)
	for n in a[1].split(","):
		Missoes.passo["navio"] = {"nav_cais": 1, "nav_popa": 1, "nav_lista": 1, "nav_lastro": 2, "nav_porta": 3, "nav_porao": 3, "nav_carga": 4, "nav_dois": 4, "nav_cabine": 5, "nav_odete": 6, "nav_corrida": 7, "nav_rasgo": 7, "nav_fora": 7}.get(n, 1)
		c.repor()
		var q: Array = {"nav_cais": [1.0, 31.5, 0.0, 0.16, 1.6], "nav_popa": [-3.0, 24.5, -0.12, 0.24, 1.6], "nav_lista": [2.4, 23.4, -0.5, -0.38, 1.6], "nav_lastro": [2.6, 8.6, -0.95, -0.02, 1.6], "nav_porta": [2.6, 5.0, 0.95, 0.02, 1.6],
			"nav_porao": [-4.4, -1.2, -0.35, 0.0, 1.6], "nav_carga": [-5.8, -13.0, -0.98, -0.02, 1.6], "nav_dois": [-4.6, -19.6, -2.25 + PI / 2, -0.04, 1.6], "nav_cabine": [-3.9, -27.6, 1.05, -0.12, 1.6], "nav_odete": [-3.9, -26.4, 0.75, -0.20, 1.6],
			"nav_corrida": [3.4, -44.6, 0.05, 0.0, 1.6], "nav_rasgo": [-2.5, -57.8, -0.42, 0.02, 1.6], "nav_fora": [2.0, -76.0, PI + 0.1, 0.10, 1.6]}[n]
		d.global_position = c._em(Vector2(q[0], q[1]), 0.03 + q[4] - 1.6)
		d.cam.primeira = true
		d.cam._troca = 0.0
		d.cam.yaw = q[2]
		d.cam.pitch = q[3]
		d.rotation.y = q[2]
		d.cam.aderna = 0.075 * c.lado if q[1] < 12 and q[1] > -62 else 0.0
		for i in c._lampadas:
			i.rotation.z = 0.24 * c.lado
		c._poca.rotation.z = -0.014 * c.lado
		c._poca.position.y = 0.05 if n in ["nav_corrida", "nav_rasgo"] else -0.04
		d._facho.visible = n in ["nav_dois", "nav_porao", "nav_carga"]
		var por := func(i: int, p: Vector2, olha: Vector2, anim: String) -> void:
			var b := c.bichos[i]
			b.visible = true
			b.colocar(c._em(p), c._em(olha))
			b.anim.play(anim)
			b.anim.seek(b.anim.get_animation(anim).length * 0.45, true)
		for b in c.bichos:
			b.visible = false
		if n == "nav_porao":
			por.call(0, Vector2(1.6, -8.0), Vector2(-3.0, -5.0), "Andar")
		elif n == "nav_dois":
			por.call(0, Vector2(0.4, -25.4), Vector2(-4.6, -19.6), "Parado")
			por.call(1, Vector2(1.0, -19.6), Vector2(-4.6, -19.6), "Correr")
		elif n == "nav_corrida":
			c._por_carga(0.45)
		if n in ["nav_corrida", "nav_rasgo", "nav_fora"]:
			Missoes.passo["navio"] = 8
			c._barrar("proa", false)
			c.acertar()
			c.fuga = 1.0
		for i in 14:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].path_join(n + ".png"))

func _tirar(a: PackedStringArray, n: String, quadros := 16) -> void:
	for i in quadros:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")

## Cobras e bandos: cob_lago, cob_ninho, cob_pantano, cob_vale, cob_luz (a luz verde na floresta).
func _cobras(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	Fauna.sorteio = 0
	for n in a[1].split(","):
		var c: Node3D = Pantano.new() if n == "cob_pantano" else Vale.new() if n == "cob_vale" else Campo.new()
		add_child(c)
		if c.has_method("qualidade"):
			c.qualidade(2)
		for i in 6:
			await get_tree().physics_frame
		var d: Davi = c.davi
		if n == "cob_luz":
			d.reviver(Vector3(-80, c.altura(-80, 44) + 0.05, 44), atan2(10, 14))
			d.cam.pitch = 0.08
			c.fauna.ligados = false
		else:
			var q: Dictionary = c.cobras.todas[1 if n == "cob_ninho" else 0]
			var p: Vector2 = q.casa + (q.casa - q.refugio).normalized().rotated(0.7) * (2.4 if n == "cob_ninho" else 2.6)
			d.reviver(Vector3(p.x, c.altura(p.x, p.y) + 0.05, p.y), atan2(p.x - q.casa.x, p.y - q.casa.y))
			d.cam.pitch = -0.42
			if n != "cob_ninho":
				await get_tree().create_timer(1.0).timeout
			else:
				c.cobras.set_physics_process(false)
				q.v.visible = true
				q.v.process_mode = Node.PROCESS_MODE_INHERIT
		await _tirar(a, n)
		c.queue_free()
		await get_tree().process_frame

func _aurora(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	var c := Aurora.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, onde, olha para, levanta o olhar, ele, brilho, bando]
		var q: Array = {"aur_comeco": [1, Vector2(1, 80), Vector2(4, 62), 0.16, Vector2.INF, 0.9, Vector2(-2, 70)], "aur_cupula": [1, Vector2(2.4, 72), Aurora.CUPULA, 0.10, Vector2.INF, 1.0, Vector2(3, 58)],
			"aur_dentro": [1, Aurora.CUPULA + Vector2(-2.4, 0.2), Aurora.CUPULA + Vector2(0.4, -1.6), -0.08, Vector2.INF, 0.9, Vector2(3, 58)], "aur_maquina": [2, Vector2(-14.6, 35.4), Vector2(-17, 28), 0.06, Vector2(-13, 20), 1.0, Vector2(-20, 24)],
			"aur_bando": [2, Vector2(9, 21), Vector2(12, 12), -0.04, Vector2(20, -4), 1.0, Vector2(11, 14)], "aur_lago": [2, Vector2(1, -33), Vector2(3, -46), 0.10, Vector2(-9, -38), 1.0, Vector2(8, -34)],
			"aur_escuro": [3, Vector2(-8, -27), Vector2(-24, -21), 0.02, Vector2(4, -15), 0.0, Vector2.INF], "aur_dez": [3, Vector2(-37, 12), Vector2(-33, 30), 0.03, Vector2(-34, 38), 0.0, Vector2.INF],
			"aur_chapas": [4, Aurora.CUPULA + Vector2(0.3, -0.35), Aurora.CUPULA + Vector2(0.3, -2.5), 0.06, Vector2.INF, 0.9, Vector2.INF], "aur_fim": [5, Vector2(4.0, 64), Vector2(-16, 46), 0.10, Vector2(-9, 53), 1.0, Vector2(-3, 57)]}[n]
		Missoes.passo[c.missao] = q[0]
		c.repor()
		c.brilho = q[5]
		c._iluminar()
		if n == "aur_chapas":
			c._fotografar()
			await get_tree().create_timer(3.6).timeout
			c.reveladas = 3
			c.acertar()
		c.davi.reviver(c._em(q[1], 0.05), 0)
		c.davi.cam.yaw = atan2(-(q[2].x - q[1].x), -(q[2].y - q[1].y))
		c.davi.cam.pitch = q[3]
		if q[4] != Vector2.INF:
			c.rex.recolher()
			c.rex.colocar(c._em(q[4]), c._em(q[1]))
			c.rex.visible = true
		if q[6] != Vector2.INF:
			for i in c.bando.size():
				var o: Vector2 = q[6] + Vector2.from_angle(i * 2.4) * (0.9 + 0.5 * i)
				c.bando[i].colocar(c._em(o), c._em(q[4] if q[4] != Vector2.INF else q[1]))
				c.bando[i].anim.play("Alerta" if i % 3 == 0 else "Parado")
		elif n == "aur_dez":
			for i in c.bando.size():
				c.bando[i].colocar(c._em(Vector2(-36.5 + (i % 4) * 1.7, 25 + (i / 4) * 2.6)), c._em(q[1]))
		c.par = {"aur_dez": 4}.get(n, 0)
		for i in 9:
			c._pisca[i] = 3.0
			c._olhos[i].emission_energy_multiplier = lerpf(7.0, 1.2, q[5])
		c._olhos[-1].emission_energy_multiplier = lerpf(8.0, 1.4, q[5])
		c._piscar(0.0)
		for i in 9:
			c._luzir(i, 1.0 - q[5] * 0.85)
		await _tirar(a, n)

func _marcas(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	if a[1].begins_with("mrc_x"):
		Missoes.passo["pantano"] = Missoes.total("pantano")
		var v := Pantano.new()
		add_child(v)
		v.davi.reviver(v._em(Marcas.ONDE + Vector2(-2.6, 0.6), 0.05), 0)
		v.davi.cam.yaw = -1.7
		v.davi.cam.pitch = -0.14
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + a[1] + ".png")
		return
	var c := Marcas.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, onde, olha para, levanta o olhar, onde ela esta, animacao dela]
		var q: Array = {"mrc_comeco": [1, Vector2(2, 79), Vector2(-3, 66), -0.04, Vector2.INF, ""], "mrc_posto": [1, Marcas.POSTO + Vector2(3.4, 3.0), Marcas.POSTO, -0.02, Vector2.INF, ""], "mrc_pegadas": [2, Vector2(13.5, 39.4), Vector2(15, 36), -0.30, Vector2(17, 22), "Parado"], "mrc_riscos": [2, Vector2(-15.4, 22.0), Vector2(-16, 18), -0.04, Vector2(-20, 8), "Parado"], "mrc_botas": [2, Vector2(15.4, -2.2), Vector2(15, -6), -0.20, Vector2(12, -14), "Parado"],
			"mrc_perto": [2, Vector2(-2, 26), Vector2(-9, 21), 0.0, Vector2(-6.4, 22.6), "Farejar"], "mrc_leva": [2, Vector2(-14, -23), Vector2(-14, -28), 0.06, Vector2(-14, -26.0), "Farejar"], "mrc_vigia": [3, Marcas.VIGIA + Vector2(0, 0.1), Marcas.RODA, 0.0, Marcas.RODA + Vector2(-1.9, -2.8), "Farejar"], "mrc_pedras": [5, Marcas.RODA + Vector2(-1.0, 6.0), Marcas.RODA, -0.06, Vector2(3, -84), "Parado"]}[n]
		Missoes.passo[c.missao] = q[0]
		c.repor()
		c.davi.reviver(c._em(q[1], 0.05), 0)
		c.davi.cam.yaw = atan2(-(q[2].x - q[1].x), -(q[2].y - q[1].y))
		c.davi.cam.pitch = q[3]
		c.ela.visible = q[4] != Vector2.INF
		if c.ela.visible:
			c.ela.colocar(c._em(q[4]), c._em(q[1] if n != "mrc_vigia" else Marcas.RODA + Marcas.QUATRO[1]))
			c.ela.set_physics_process(false)
			c.ela.anim.play(q[5])
		c.modo = Marcas.OUVE if n in ["mrc_perto", "mrc_riscos"] else Marcas.ANDA
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")

func _contrafogo(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	if a[1].begins_with("ctf_x"):
		for id: String in ["estrada", "nuvens", "antenas", "abrigo", "extincao"]:
			Missoes.passo[id] = Missoes.total(id)
		var v := Abrigo.new()
		add_child(v)
		v.davi.reviver(v._em(Contrafogo.ONDE + Vector2(2.4, 3.2), 0.05), 0)
		v.davi.cam.yaw = atan2(2.4, 3.2)
		v.davi.cam.pitch = -0.16
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + a[1] + ".png")
		return
	var c := Contrafogo.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, onde, olha para, levanta o olhar, z do fogo, linha acesa]
		var q: Array = {"ctf_comeco": [1, Vector2(1, 90), Vector2(-3, 74), 0.0, 500.0, -1], "ctf_vale": [2, Vector2(1, 60), Vector2(-3, 90), 0.04, 78.0, -1], "ctf_ponta": [2, Vector2(3.2, 30.2), Vector2(1, 32.6), -0.16, 58.0, -1], "ctf_linha": [3, Vector2(4, 20), Vector2(0, 34), 0.02, 52.0, 0], "ctf_garra": [3, Vector2(0, 12), Vector2(-3, 18.5), -0.06, 27.0, -1],
			"ctf_parede": [4, Vector2(-6, -24), Vector2(2, -8), 0.06, -9.0, -1], "ctf_lona": [5, Vector2(0.2, -21.6), Vector2(-1.5, -25), -0.36, -10.0, 2], "ctf_dentro": [5, Contrafogo.LONA, Contrafogo.LONA + Vector2(5, 0), 0.1, -24.0, -1], "ctf_depois": [6, Vector2(-1, -25), Vector2(-9.5, -31), -0.10, 500.0, -1], "ctf_rebanho": [6, Vector2(1, -63), Contrafogo.OTAVIO + Vector2(-3, -5), -0.02, 500.0, -1], "ctf_otavio": [6, Contrafogo.OTAVIO + Vector2(-1.6, 3.4), Contrafogo.OTAVIO, -0.24, 500.0, -1]}[n]
		Missoes.passo[c.missao] = q[0]
		c.repor()
		c.davi.reviver(c._em(q[1], 0.05), 0)
		c.davi.cam.yaw = atan2(-(q[2].x - q[1].x), -(q[2].y - q[1].y))
		c.davi.cam.pitch = q[3]
		c.frente = q[4]
		c.espera = 0.0
		c._forca = 1.0 if q[4] < 400 else 0.0
		if q[5] >= 0:
			c.faixas[q[5]].forca = 1.0
			c.faixas[q[5]].queimada = 0.6
		for i in 2:
			c.bichos[i].visible = n == "ctf_garra"
			c.bichos[i].set_physics_process(false)
		if n == "ctf_garra":
			c.bichos[0].colocar(c._em(Vector2(-2.4, 16.8)), c._em(q[1]))
			c.bichos[1].colocar(c._em(Vector2(1.8, 20.5)), c._em(q[1]))
			c.bichos[0].anim.play("Alerta")
		if n == "ctf_dentro":
			c._cobrir()
			c._tenda_m.set_shader_parameter("fogo", 1.25)
			c._tenda_m.set_shader_parameter("vulto", 0.5)
			c._tenda_z.light_energy = 0.7
			c.frente = -24.0
			ui._preto.color.a = 0
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")

func _gelo(a: PackedStringArray) -> void:
	Missoes.zerar()
	Mochila.zerar()
	if a[1].begins_with("gel_x"):
		for id: String in ["estrada", "nuvens", "antenas"]:
			Missoes.passo[id] = Missoes.total(id)
		var v := Antenas.new()
		add_child(v)
		var o := Gelo.ONDE + Vector2(3.2, 4.2)
		v.davi.reviver(v._em(o, 0.05), 0)
		v.davi.cam.yaw = atan2(3.2, 4.2)
		v.davi.cam.pitch = -0.08
		for i in 30:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + a[1] + ".png")
		return
	var c := Gelo.new()
	add_child(c)
	c.qualidade(2)
	var ui := Interface.new()
	ui.cena = c
	add_child(ui)
	ui._preto.color.a = 0
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	for n in a[1].split(","):
		# [passo, onde, olha para, levanta o olhar]
		var q: Array = {"gel_comeco": [1, Vector2(1, 90), Vector2(1, 30), 0.0], "gel_casa": [1, Vector2(-3, 87), Gelo.CASA, 0.0], "gel_lago": [2, Vector2(3, 52), Vector2(0, 0), -0.02], "gel_fundo": [2, Vector2(13, 31), Vector2(14, 26), -0.62], "gel_fundo2": [2, Vector2(-5, -13), Vector2(-6.5, -19), -0.50],
			"gel_rebanho": [3, Vector2(-15.5, 2.5), Vector2(-8, 11), 0.08], "gel_rebanho2": [3, Vector2(9, 40), Vector2(0, 47), 0.08], "gel_crio": [3, Vector2(2.5, 42), Vector2(-3, 39), 0.02], "gel_cai": [3, Vector2(-1, -14), Vector2(-6, -21), 0.0], "gel_luz6": [4, Vector2(9.0, -29.5), Vector2(11.6, -33), -0.62], "gel_fim": [6, Vector2(4, -70), Vector2(-3, -80), 0.06], "gel_abrigo": [5, Gelo.ABRIGO + Vector2(-0.6, 0.8), Gelo.ABRIGO + Vector2(1, -0.6), 0.0]}[n]
		Missoes.passo[c.missao] = q[0]
		c.eventos["acesos"] = 3
		c.repor()
		if n in ["gel_rebanho", "gel_rebanho2"]:
			c.s = 62.0 if n == "gel_rebanho" else 30.0
			for i in c.bichos.size():
				var g: Vector2 = c._lugar(i)
				c.bichos[i].colocar(c._em(g), c._em(g + c._rumo(c.s + Gelo.REBANHO[i][0]) * 5))
				c.bichos[i].ir(c._em(g + c._rumo(c.s + Gelo.REBANHO[i][0]) * 60), 1.4)
		c.davi.reviver(c._em(q[1], 0.05), 0)
		c.davi.cam.yaw = atan2(-(q[2].x - q[1].x), -(q[2].y - q[1].y))
		c.davi.cam.pitch = q[3]
		c._neve.global_position = c.davi.global_position + Vector3(-7, 5, -1.5)
		c.rex.visible = n in ["gel_crio", "gel_cai"]
		c.rex.set_physics_process(false)
		if c.rex.visible:
			c.rex.colocar(c._em(q[2]), c._em(q[1] + (Vector2(4, 9) if n == "gel_crio" else Vector2.ZERO)))
			c.rex.anim.play("Rugir" if n == "gel_cai" else "Andar")
			for k in 14:
				var o: Vector2 = q[2].lerp(q[1], 0.35) + (q[1] - q[2]).normalized() * k * 0.8
				if n == "gel_crio":
					c._pisadas(Vector3(q[1].x - 4.0 + k * 0.8, 0, q[1].y - 2.6 - 0.1 * k))

			if n == "gel_cai":
				c._caiu_em = c.rex.global_position
				c._buraco(q[2], 2.6)
				c.rex.global_position.y = -1.75
				c.rex.rotation.x = 0.28
		for i in 40:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "/" + n + ".png")

## trl_incendio, trl_queimada: os planos de fogo do trailer, sem nada na tela. "PLANO n quadro" diz onde cada um comeca.
func _trailer(a: PackedStringArray) -> void:
	Missoes.gravar = false
	Missoes.zerar()
	Mochila.zerar()
	var c: Passagem = Extincao.new() if a[1] == "trl_incendio" else Contrafogo.new()
	add_child(c)
	c.qualidade(2)
	for i in 6:
		await get_tree().physics_frame
	c.set_physics_process(false)
	var d: Davi = c.davi
	d.set_physics_process(false)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.fov = 50
	add_child(cam)
	var brasa := OmniLight3D.new()              # o clarao das chamas no focinho de quem vem contra a luz
	brasa.light_color = Color(1, 0.52, 0.22)
	brasa.omni_range = 15.0
	brasa.light_energy = 0.0
	cam.add_child(brasa)
	brasa.position = Vector3(1.6, -0.4, -1.5)
	var t := [0.0]
	var solta := func(b: Vulto) -> void:
		b.set_physics_process(false)
		b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		b.visible = true
		b.ocupado = true
	var toca := func(b: Vulto, qual: String, de := 0.0, v := 1.0) -> void:
		b.anim.play(qual)
		b.anim.seek(b.anim.get_animation(qual).length * de, true)
		b.anim.speed_scale = v
	var plano := func(n: int, dura: float, cada: Callable) -> void:
		for i in 4:
			cada.call(0.0)
			await get_tree().process_frame
		print("PLANO %d %d" % [n, Engine.get_process_frames()])
		t[0] = 0.0
		while t[0] < dura:
			cada.call(t[0])
			await get_tree().process_frame
			t[0] += get_process_delta_time()
		print("ATE %d %d" % [n, Engine.get_process_frames()])
	if c is Extincao:
		var m := c as Extincao
		Missoes.passo["extincao"] = 2
		m.repor()
		d.visible = false
		cam.make_current()
		for i in 30:
			m._process(0.1)
		var rex: Vulto = m.rex
		rex.visible = false
		# 1: a manada foge na frente do fogo
		d.global_position = m._em(Vector2(1, 72), 0.05)
		for i in m._fuga.size():
			solta.call(m._fuga[i])
			toca.call(m._fuga[i], "Correr" if m._fuga[i].anim.has_animation("Correr") else "Andar", i * 0.17)
		m._fuga[0].falar("trombone", 6)
		cam.fov = 34
		await plano.call(1, 2.4, func(q: float) -> void:
			for i in m._fuga.size():
				var b := m._fuga[i]
				var p := Vector2(4.5 + i * 3.4 - q * [6.2, 5.8, 5.6, 5.4, 6.6][i], 57.0 + (i % 3) * 2.2)
				b.colocar(m._em(p), m._em(p + Vector2(-5, 0.6)))
			cam.look_at_from_position(m._em(Vector2(2.0 - q * 0.5, 71.0), 1.0), m._em(Vector2(-0.4 - q * 0.9, 57), 2.3)))
		cam.fov = 44
		for b in m._fuga:
			b.visible = false
		# 2: ele ruge diante das chamas
		solta.call(rex)
		d.global_position = m._em(Vector2(2, 0), 0.05)
		rex.colocar(m._em(Vector2(1.0, -13.5)), m._em(Vector2(0.4, 0)))
		toca.call(rex, "Rugir", 0.12)
		(rex as Predador).falar("rugido", 10)
		brasa.light_energy = 3.0
		await plano.call(2, 2.8, func(q: float) -> void:
			rex.colocar(m._em(Vector2(0.9, -15.0)), m._em(Vector2(-0.4, 0)))
			cam.look_at_from_position(m._em(Vector2(-1.7 + q * 0.25, -4.6 - q * 0.7), 0.8), m._em(Vector2(0.7, -14), 3.9)))
		# 3: e vem correndo, com a mata inteira queimando atras
		toca.call(rex, "Correr" if rex.anim.has_animation("Correr") else "Andar", 0.0, 1.0)
		(rex as Predador).falar("rosnado", 8)
		d.global_position = m._em(Vector2(0, -2), 0.05)
		await plano.call(3, 2.2, func(q: float) -> void:
			var z := -16.0 + q * 7.4
			rex.colocar(m._em(Vector2(0.3, z)), m._em(Vector2(0.3, z + 6)))
			var treme := Vector3(sin(q * 31.0), sin(q * 23.0 + 1.0), 0) * 0.035
			cam.look_at_from_position(m._em(Vector2(0.9, -1.2 + q * 1.4), 1.4) + treme, m._em(Vector2(0.3, z), lerpf(3.0, 4.3, smoothstep(0.8, 2.2, q))) + treme))
	else:
		var m := c as Contrafogo
		Missoes.passo[m.missao] = 3
		m.repor()
		d.reviver(m._em(Vector2(0, 12), 0.05), 0)
		d.cam.yaw = atan2(2.2, -7.0)
		d.cam.pitch = -0.02
		m.frente = 27.0
		m.espera = 0.0
		m._forca = 1.0
		for i in 2:
			solta.call(m.bichos[i])
		m.bichos[0].colocar(m._em(Vector2(-1.6, 17.6)), m._em(Vector2(0, 12)))
		m.bichos[1].colocar(m._em(Vector2(-4.4, 19.8)), m._em(Vector2(0, 12)))
		for i in 25:
			await get_tree().process_frame
		# 4: a tocha na mao, e eles entre ele e o fogo
		toca.call(m.bichos[0], "Alerta", 0.0)
		toca.call(m.bichos[1], "Andar", 0.3)
		m.bichos[0].falar("assobio", 8)
		await plano.call(4, 2.4, func(q: float) -> void:
			m.frente = 27.0 - q * 1.2
			d.global_position = m._em(Vector2(0, 12.0 - q * 0.5), 0.05)
			d.cam.yaw = atan2(2.4 + q * 0.3, -7.0)
			var p := Vector2(-3.0 + q * 0.4, 17.4 - q * 0.9)
			m.bichos[0].colocar(m._em(Vector2(-0.7, 15.3)), m._em(Vector2(0, 12)))
			m.bichos[1].colocar(m._em(p), m._em(Vector2(0, 12))))
	get_tree().quit()
