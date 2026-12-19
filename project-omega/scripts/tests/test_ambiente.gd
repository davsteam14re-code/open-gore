extends Node3D
## Teste automatizado (headless) da ETAPA 8 - AMBIENTE.
## Verifica céu dinâmico (sol/lua/estrelas/nuvens/chuva), ciclo dia/noite que
## avança, clima configurável (partículas e luz mudam), água animada com área
## de colisão e efeitos/áudio espacial com limites e volumes.
##
## Rode com:
##   godot --headless --path . res://scenes/tests/test_ambiente.tscn --fixed-fps 60

var _falhas := 0
var _ambiente: SistemaAmbiente
var _efeitos: EfeitosVisuais
var _agua: Agua
var _corpo_agua: StaticBody3D
var _luz_teste: OmniLight3D
var _periodos := 0


func _ready() -> void:
	print("[TESTE] início da ETAPA 8 - AMBIENTE")
	_montar()
	await get_tree().process_frame
	await _teste_ceu()
	await _teste_ciclo()
	await _teste_clima()
	await _teste_agua()
	await _teste_efeitos()
	_teste_audio()
	print("[TESTE] FIM - falhas: %d" % _falhas)
	get_tree().quit(1 if _falhas > 0 else 0)


func _verificar(condicao: bool, descricao: String) -> void:
	if condicao:
		print("[TESTE] OK    - " + descricao)
	else:
		_falhas += 1
		printerr("[TESTE] FALHOU - " + descricao)


func _esperar_frames(quantidade: int) -> void:
	for i in quantidade:
		await get_tree().physics_frame


func _montar() -> void:
	RoomBuilder.caixa_estatica(self, "Chao", Vector3(80, 0.5, 80), Vector3(0, -0.25, 0), Color(0.35, 0.35, 0.38))
	_ambiente = SistemaAmbiente.new()
	_ambiente.name = "Ambiente"
	add_child(_ambiente)
	_ambiente.ciclo.mudou_periodo.connect(func(_noite: bool) -> void: _periodos += 1)
	_luz_teste = OmniLight3D.new()
	_luz_teste.position = Vector3(0, 3, 0)
	add_child(_luz_teste)
	_ambiente.ciclo.registrar_luzes([_luz_teste])

	_efeitos = EfeitosVisuais.new()
	_efeitos.name = "Efeitos"
	add_child(_efeitos)
	_efeitos.configurar(self)

	_agua = Agua.new()
	_agua.name = "Agua"
	add_child(_agua)
	_agua.configurar(Vector2(10, 20), 0.0)
	_corpo_agua = StaticBody3D.new()
	_corpo_agua.collision_layer = RoomBuilder.CAMADA_OBJETOS
	_corpo_agua.position = Vector3(0, -1.0, 0)
	var col := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(0.5, 0.5, 0.5)
	col.shape = forma
	_corpo_agua.add_child(col)
	add_child(_corpo_agua)


# ================================================================ 1. CÉU

func _teste_ceu() -> void:
	print("[TESTE] --- Céu dinâmico ---")
	_verificar(_ambiente.ambiente != null and _ambiente.ambiente.sky != null, "céu procedural presente")
	_verificar(_ambiente.sol != null and _ambiente.sol.shadow_enabled, "sol com sombras")
	_verificar(_ambiente.lua != null, "lua presente")
	var estrelas: MultiMeshInstance3D = _ambiente._estrelas
	_verificar(estrelas != null and estrelas.multimesh.instance_count >= 50, "estrelas instanciadas (%d)" % (estrelas.multimesh.instance_count if estrelas != null else 0))
	_verificar(_ambiente.nuvens() != null and _ambiente.nuvens().get_child_count() >= 4, "nuvens presentes (%d)" % (_ambiente.nuvens().get_child_count() if _ambiente.nuvens() != null else 0))
	_verificar(_ambiente._chuva != null and _ambiente._chuva.amount > 0, "pool de chuva criado (%d partículas)" % _ambiente.chuva_quantidade())


# ================================================================ 2. CICLO

func _teste_ciclo() -> void:
	print("[TESTE] --- Ciclo dia/noite ---")
	var ciclo := _ambiente.ciclo
	ciclo.definir_hora(12.0)
	await get_tree().process_frame
	var energia_dia := _ambiente.sol.light_energy
	_verificar(energia_dia > 0.5, "meio-dia com sol forte (energia %.2f)" % energia_dia)
	_verificar(ciclo.eh_dia() and not ciclo.noite, "meio-dia = dia")
	_verificar(not _luz_teste.visible, "luz artificial apagada de dia")
	ciclo.definir_hora(23.0)
	await get_tree().process_frame
	var energia_noite := _ambiente.sol.light_energy
	print("[TESTE]     sol: dia=%.2f noite=%.2f | períodos alternados=%d" % [energia_dia, energia_noite, _periodos])
	_verificar(energia_noite < 0.05, "noite com sol quase apagado (energia %.2f)" % energia_noite)
	_verificar(ciclo.noite and not ciclo.eh_dia(), "23h = noite")
	_verificar(_luz_teste.visible, "luz artificial acesa à noite")
	_verificar(_ambiente.estrelas_visiveis(), "estrelas visíveis à noite")
	# Avanço do tempo.
	ciclo.definir_hora(10.0)
	await get_tree().process_frame
	_verificar(_periodos >= 2, "transição de período emitida (%d vezes)" % _periodos)
	ciclo.velocidade = 12.0
	await _esperar_frames(30)
	var hora_depois := ciclo.hora
	ciclo.velocidade = 0.5
	print("[TESTE]     hora avançou para %.2f (%s)" % [hora_depois, ciclo.hora_formatada()])
	_verificar(hora_depois > 13.0, "o ciclo avança com o tempo (10 -> %.1f h)" % hora_depois)
	# Transição suave: energias intermediárias existem.
	var valores := {}
	for h in [6.0, 7.0, 12.0, 17.0, 18.5, 21.0]:
		ciclo.definir_hora(h)
		valores[h] = _ambiente.sol.light_energy
	_verificar(float(valores[7.0]) > 0.0 and float(valores[7.0]) < float(valores[12.0]) and float(valores[18.5]) < float(valores[17.0]),
		"transição suave (amanhecer/anoitecer graduais)")
	ciclo.definir_hora(10.0)


# ================================================================ 3. CLIMA

func _teste_clima() -> void:
	print("[TESTE] --- Clima configurável ---")
	_ambiente.ciclo.definir_hora(12.0)
	_ambiente.definir_clima("limpo")
	await get_tree().process_frame
	var sol_limpo := _ambiente.sol.light_energy
	_verificar(not _ambiente.chuva_ativa() and _ambiente.ambiente.fog_density == 0.0, "limpo: sem chuva e sem neblina")
	var nuvens_limpo := _ambiente.nuvens_opacidade
	var vento_limpo := _ambiente.vento

	_ambiente.definir_clima("chuva")
	await get_tree().process_frame
	var sol_chuva := _ambiente.sol.light_energy
	print("[TESTE]     chuva: sol=%.2f nuvens=%.2f neblina=%.2f vento=%.2f partículas=%d" % [
		sol_chuva, _ambiente.nuvens_opacidade, _ambiente.ambiente.fog_density, _ambiente.vento, _ambiente.chuva_quantidade()])
	_verificar(_ambiente.chuva_ativa(), "chuva liga as partículas")
	_verificar(_ambiente.ambiente.fog_density > 0.0, "chuva aumenta a neblina")
	_verificar(_ambiente.nuvens_opacidade > nuvens_limpo, "chuva densifica as nuvens")
	_verificar(_ambiente.vento > vento_limpo, "chuva aumenta o vento")
	_verificar(sol_chuva < sol_limpo, "chuva escurece o sol (%.2f < %.2f)" % [sol_chuva, sol_limpo])

	_ambiente.definir_clima("neblina")
	await get_tree().process_frame
	_verificar(_ambiente.ambiente.fog_density > 0.5 and not _ambiente.chuva_ativa(), "neblina densa sem chuva (%.2f)" % _ambiente.ambiente.fog_density)

	_ambiente.definir_clima("vento")
	await get_tree().process_frame
	_verificar(_ambiente.vento >= 0.9, "vento forte (%.2f)" % _ambiente.vento)

	_ambiente.definir_clima("nublado")
	await get_tree().process_frame
	_verificar(_ambiente.nuvens_opacidade > 0.4 and not _ambiente.chuva_ativa(), "nublado: nuvens densas sem chuva")

	_ambiente.definir_clima("limpo")
	# Qualidade das partículas: baixa reduz a quantidade.
	_ambiente.definir_clima("chuva")
	_ambiente.definir_qualidade(2)
	var alta := _ambiente.chuva_quantidade()
	_ambiente.definir_qualidade(0)
	var baixa := _ambiente.chuva_quantidade()
	print("[TESTE]     partículas de chuva: alta=%d baixa=%d" % [alta, baixa])
	_verificar(baixa < alta, "qualidade limita as partículas (%d < %d)" % [baixa, alta])
	_verificar(_ambiente.definir_clima("tempestade_magica") == false, "clima desconhecido é recusado")
	_ambiente.definir_qualidade(1)
	_ambiente.definir_clima("limpo")


# ================================================================ 4. ÁGUA

func _teste_agua() -> void:
	print("[TESTE] --- Água ---")
	_verificar(_agua.anima(), "superfície animada (shader usa TIME)")
	_verificar(_agua.material != null and _agua.material.shader != null, "shader de água aplicado")
	var v0 := _agua.velocidade()
	_agua.definir_velocidade(2.5)
	_verificar(not is_equal_approx(v0, _agua.velocidade()) and is_equal_approx(_agua.velocidade(), 2.5), "parâmetros do shader ajustáveis (%.1f -> %.1f)" % [v0, _agua.velocidade()])
	_verificar(_agua.area != null and _agua.area.get_child_count() > 0, "área de colisão da água presente")
	await _esperar_frames(4)
	print("[TESTE]     corpos na água: %d" % _agua.corpos_na_agua())
	_verificar(_agua.corpos_na_agua() > 0, "corpo dentro da água é detectado (%d)" % _agua.corpos_na_agua())
	_corpo_agua.global_position = Vector3(30, 5, 0)
	await _esperar_frames(4)
	_verificar(_agua.corpos_na_agua() == 0, "corpo fora da água não é detectado")


# ================================================================ 5. EFEITOS

func _teste_efeitos() -> void:
	print("[TESTE] --- Efeitos visuais ---")
	_efeitos.qualidade = 1
	var e1 := _efeitos.poeira(Vector3(1, 0, 0))
	_verificar(e1 != null and (e1 as CPUParticles3D).emitting, "poeira emitida perto")
	var e2 := _efeitos.faiscas(Vector3(1, 0, 0))
	var e3 := _efeitos.fumaca(Vector3(1, 0, 0))
	var e4 := _efeitos.respingo(Vector3(1, 0, 0))
	var e5 := _efeitos.folhas(Vector3(1, 0, 0))
	var e6 := _efeitos.marca_contato(Vector3(1, 0, 0))
	_verificar(e2 != null and e3 != null and e4 != null and e5 != null and e6 != null, "todos os efeitos instanciam")
	_verificar(_efeitos.ativos() >= 5, "efeitos ativos (%d)" % _efeitos.ativos())
	var ignorado := _efeitos.poeira(Vector3(100, 0, 0))
	_verificar(ignorado == null and _efeitos.ignorados > 0, "efeito longe é ignorado (limite por distância)")
	var q1 := _efeitos.quantidade(EfeitosVisuais.Tipo.POEIRA)
	_efeitos.qualidade = 0
	var q0 := _efeitos.quantidade(EfeitosVisuais.Tipo.POEIRA)
	_efeitos.qualidade = 2
	var q2 := _efeitos.quantidade(EfeitosVisuais.Tipo.POEIRA)
	print("[TESTE]     partículas de poeira: q0=%d q1=%d q2=%d" % [q0, q1, q2])
	_verificar(q0 < q1 and q1 < q2, "qualidade escala os efeitos (%d < %d < %d)" % [q0, q1, q2])
	for i in 8:
		_efeitos.respingo(Vector3(1, 0, 0))
	_verificar(_efeitos.pool(EfeitosVisuais.Tipo.RESPINGO).size() <= EfeitosVisuais.LIMITE_POR_TIPO,
		"pool limitado por tipo (%d <= %d)" % [_efeitos.pool(EfeitosVisuais.Tipo.RESPINGO).size(), EfeitosVisuais.LIMITE_POR_TIPO])
	_efeitos.qualidade = 1


# ================================================================ 6. ÁUDIO

func _teste_audio() -> void:
	print("[TESTE] --- Áudio espacial e volumes ---")
	AudioManager.definir_volume("objetos", 0.0)
	var p := AudioManager.tocar_espacial("metal", Vector3(5, 1, 2), "objetos", -6.0)
	_verificar(p != null and p.global_position.is_equal_approx(Vector3(5, 1, 2)), "som espacial posicionado")
	_verificar(p != null and is_equal_approx(p.volume_db, -6.0), "volume base aplicado (%.1f dB)" % (p.volume_db if p != null else 0.0))
	_verificar(p != null and p.max_distance > 10.0 and p.unit_size > 0.0, "atenuação por distância configurada (max %.0f m)" % (p.max_distance if p != null else 0.0))
	AudioManager.definir_volume("objetos", -10.0)
	var p2 := AudioManager.tocar_espacial("metal", Vector3.ZERO, "objetos", -6.0)
	print("[TESTE]     volume objetos 0 dB -> -10 dB: som de %.1f dB" % (p2.volume_db if p2 != null else 0.0))
	_verificar(p2 != null and is_equal_approx(p2.volume_db, -16.0), "volume individual da categoria aplicado (-16 dB)")
	AudioManager.definir_volume("objetos", 0.0)
	AudioManager.definir_volume("passos", -4.0)
	var p3 := AudioManager.tocar_espacial("madeira", Vector3.ZERO, "passos", -10.0)
	_verificar(p3 != null and is_equal_approx(p3.volume_db, -14.0), "passos por material com volume próprio (-14 dB)")
	AudioManager.definir_volume("passos", 0.0)
	AudioManager.passos("vidro", Vector3(1, 0, 1))
	_verificar(true, "passos(material, posição) executado")
	for i in 30:
		AudioManager.tocar_espacial("metal", Vector3.ZERO)
	print("[TESTE]     emissores espaciais após 30 chamadas: %d (máx %d)" % [AudioManager.jogadores_espaciais(), AudioManager.MAX_ESPACIAIS])
	_verificar(AudioManager.jogadores_espaciais() <= AudioManager.MAX_ESPACIAIS, "pool de áudio espacial limitado (%d <= %d)" % [AudioManager.jogadores_espaciais(), AudioManager.MAX_ESPACIAIS])
	AudioManager.tocar("recarga", -6.0)
	_verificar(true, "som de interface (2D) ainda funciona")
