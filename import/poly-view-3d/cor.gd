extends ColorPicker

signal faces_atualizadas()

@export var alvo_mesh: MeshInstance3D
@export var spin_box: SpinBox
@export var tornar_material_unico: bool = true
@export var spin_box_comeca_em_um: bool = true

@export_group("Animacao da Face (6 Pulsadas)")
@export var qtd_pulsadas: int = 6
@export var velocidade_pulsada: float = 8.0
@export var intensidade_pulso: float = 0.65
@export var cor_destaque_pulso: Color = Color(1.0, 0.95, 0.45, 1.0)

@export_group("Modo Explode")
@export var explode_ativo: bool = false
@export var distancia_explode: float = 0.65
@export var duracao_explode: float = 0.35

var _materiais_por_face: Array[StandardMaterial3D] = []
var face_atual: int = 0
var _usar_cor_por_vertice: bool = false
var _grupos_de_faces: Array[PackedInt32Array] = []
var _mesh_observado: Mesh = null
var _mesh_base_vertices: PackedVector3Array = PackedVector3Array()
var _centros_grupos: Array[Vector3] = []
var _centro_mesh: Vector3 = Vector3.ZERO
var _posicoes_superficies_base: Array[Vector3] = []

var _pulsando: bool = false
var _progresso_pulsadas: float = 0.0
var _fator_pulso: float = 0.0
var _ultima_cor_conhecida: Color = Color.WHITE

var _tween_explode: Tween
var _fator_explode: float = 0.0
var _pronto: bool = false

func _ready() -> void:
	_ultima_cor_conhecida = color

	if not color_changed.is_connected(_on_color_changed):
		color_changed.connect(_on_color_changed)

	if spin_box and not spin_box.value_changed.is_connected(_on_spin_box_value_changed):
		spin_box.value_changed.connect(_on_spin_box_value_changed)

	reconstruir_grupos()
	_fator_pulso = 0.0
	_pulsando = false
	_sincronizar_cor_da_face(face_atual)
	_aplicar_cor_sem_pulso()
	_pronto = true

func _process(delta: float) -> void:
	if alvo_mesh == null:
		return

	if alvo_mesh.mesh != _mesh_observado:
		reconstruir_grupos()
		_fator_pulso = 0.0
		_pulsando = false
		_sincronizar_cor_da_face(face_atual)
		_aplicar_cor_sem_pulso()
		return

	# Se a pessoa alterar a cor no ColorPicker (mesmo que o sinal dispare esquisito), para na hora!
	if not color.is_equal_approx(_ultima_cor_conhecida):
		_ultima_cor_conhecida = color
		if _pulsando:
			parar_animacao_face()
			_aplicar_pintura_direta(face_atual, color)

	if _pulsando:
		_progresso_pulsadas += delta * velocidade_pulsada
		var total_ciclos := float(maxi(1, qtd_pulsadas))

		if _progresso_pulsadas >= total_ciclos:
			_pulsando = false
			_progresso_pulsadas = 0.0
			_fator_pulso = 0.0
			_aplicar_cor_sem_pulso()
		else:
			# Onda senoidal positiva (0.0 -> 1.0 -> 0.0) em cada uma das 6 pulsadas
			var fase := _progresso_pulsadas * PI
			_fator_pulso = absf(sin(fase))
			_aplicar_cor_com_pulso()

func get_total_faces() -> int:
	if alvo_mesh == null or alvo_mesh.mesh == null:
		return 0
	if _usar_cor_por_vertice:
		return _grupos_de_faces.size()
	return alvo_mesh.mesh.get_surface_count()

func set_explode_ativo(ativo: bool) -> void:
	explode_ativo = ativo
	var alvo_fator := 1.0 if explode_ativo else 0.0
	if _tween_explode and _tween_explode.is_valid():
		_tween_explode.kill()
	_tween_explode = create_tween()
	_tween_explode.set_trans(Tween.TRANS_CUBIC)
	_tween_explode.set_ease(Tween.EASE_OUT)
	_tween_explode.tween_method(_aplicar_fator_explode, _fator_explode, alvo_fator, duracao_explode)

func alternar_explode() -> void:
	set_explode_ativo(not explode_ativo)

func parar_animacao_face() -> void:
	_pulsando = false
	_progresso_pulsadas = 0.0
	_fator_pulso = 0.0

func iniciar_6_pulsadas() -> void:
	if not _pronto or alvo_mesh == null or alvo_mesh.mesh == null:
		return
	_pulsando = true
	_progresso_pulsadas = 0.0
	_fator_pulso = 0.0

func _aplicar_cor_sem_pulso() -> void:
	_fator_pulso = 0.0
	_aplicar_cor_com_pulso()

func _aplicar_cor_com_pulso() -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null:
		return

	if _usar_cor_por_vertice:
		_renderizar_cores_vertice_com_pulso()
	else:
		_renderizar_materiais_com_pulso()

func _cor_com_pulso(cor_base: Color) -> Color:
	if _fator_pulso <= 0.0001:
		return cor_base
	var mistura := clampf(_fator_pulso * intensidade_pulso, 0.0, 1.0)
	return cor_base.lerp(cor_destaque_pulso, mistura)

func _renderizar_materiais_com_pulso() -> void:
	if _materiais_por_face.is_empty():
		return
	var idx_ativa := clampi(face_atual, 0, _materiais_por_face.size() - 1)
	for i in range(_materiais_por_face.size()):
		var mat := _materiais_por_face[i]
		var cor_real: Color = mat.get_meta("cor_base", mat.albedo_color)
		if i == idx_ativa and _fator_pulso > 0.0001:
			mat.albedo_color = _cor_com_pulso(cor_real)
		else:
			mat.albedo_color = cor_real

func _renderizar_cores_vertice_com_pulso() -> void:
	if _grupos_de_faces.is_empty() or alvo_mesh.mesh.get_surface_count() == 0:
		return

	var arrays := alvo_mesh.mesh.surface_get_arrays(0)
	var vertices_raw = arrays[Mesh.ARRAY_VERTEX]
	if vertices_raw == null:
		return
	var vertices: PackedVector3Array = vertices_raw
	if vertices.is_empty():
		return

	var cores_base := _obter_cores_base_vertice(vertices.size())
	var cores_final := cores_base.duplicate()

	if _fator_pulso > 0.0001:
		var idx_ativa := clampi(face_atual, 0, _grupos_de_faces.size() - 1)
		var indices_ativos: PackedInt32Array = _grupos_de_faces[idx_ativa]
		for v_idx in indices_ativos:
			if v_idx >= 0 and v_idx < cores_final.size():
				cores_final[v_idx] = _cor_com_pulso(cores_base[v_idx])

	arrays[Mesh.ARRAY_COLOR] = cores_final
	_atualizar_array_mesh_sem_reconstruir(arrays)

func _obter_cores_base_vertice(qtd_vertices: int) -> PackedColorArray:
	var cores_base := PackedColorArray()
	if alvo_mesh.mesh.has_meta("cores_base_vertice"):
		var salva: PackedColorArray = alvo_mesh.mesh.get_meta("cores_base_vertice")
		if salva.size() == qtd_vertices:
			return salva.duplicate()

	var arrays := alvo_mesh.mesh.surface_get_arrays(0)
	var cores_raw = arrays[Mesh.ARRAY_COLOR]
	if cores_raw != null and (cores_raw as PackedColorArray).size() == qtd_vertices:
		cores_base = (cores_raw as PackedColorArray).duplicate()
	else:
		for _i in range(qtd_vertices):
			cores_base.append(Color.WHITE)

	alvo_mesh.mesh.set_meta("cores_base_vertice", cores_base.duplicate())
	return cores_base

func _atualizar_array_mesh_sem_reconstruir(arrays: Array) -> void:
	var novo_mesh := ArrayMesh.new()
	novo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if alvo_mesh.mesh.has_meta("cores_base_vertice"):
		var salva: PackedColorArray = alvo_mesh.mesh.get_meta("cores_base_vertice")
		novo_mesh.set_meta("cores_base_vertice", salva.duplicate())
	_mesh_observado = novo_mesh
	alvo_mesh.mesh = novo_mesh

	var mat := _obter_ou_criar_material(0)
	mat.vertex_color_use_as_albedo = true
	alvo_mesh.set_surface_override_material(0, mat)
	if _materiais_por_face.is_empty():
		_materiais_por_face.append(mat)
	else:
		_materiais_por_face[0] = mat

func _atualizar_spin_box() -> void:
	if spin_box == null:
		return

	var total := maxi(1, get_total_faces())
	spin_box.step = 1.0

	if spin_box_comeca_em_um:
		spin_box.min_value = 1.0
		spin_box.max_value = float(total)
		var valor_ui := clampi(face_atual + 1, 1, total)
		spin_box.set_block_signals(true)
		spin_box.value = float(valor_ui)
		spin_box.set_block_signals(false)
	else:
		spin_box.min_value = 0.0
		spin_box.max_value = float(total - 1)
		var valor_ui := clampi(face_atual, 0, total - 1)
		spin_box.set_block_signals(true)
		spin_box.value = float(valor_ui)
		spin_box.set_block_signals(false)

func reconstruir_grupos() -> void:
	_materiais_por_face.clear()
	_grupos_de_faces.clear()
	_centros_grupos.clear()
	_posicoes_superficies_base.clear()
	_usar_cor_por_vertice = false
	_mesh_base_vertices = PackedVector3Array()

	if alvo_mesh == null or alvo_mesh.mesh == null:
		_mesh_observado = null
		_atualizar_spin_box()
		faces_atualizadas.emit()
		return

	_centro_mesh = alvo_mesh.mesh.get_aabb().get_center()
	var total_superficies := alvo_mesh.mesh.get_surface_count()

	if total_superficies <= 1:
		_usar_cor_por_vertice = true
		if total_superficies == 1:
			_preparar_faces_coplanares()

		var mat_unico := _obter_ou_criar_material(0)
		mat_unico.vertex_color_use_as_albedo = true
		if not mat_unico.has_meta("cor_base"):
			mat_unico.set_meta("cor_base", Color.WHITE)
		alvo_mesh.set_surface_override_material(0, mat_unico)
		_materiais_por_face.append(mat_unico)
		_mesh_observado = alvo_mesh.mesh
		_aplicar_fator_explode(_fator_explode)
		_atualizar_spin_box()
		faces_atualizadas.emit()
		return

	for i in range(total_superficies):
		var mat := _obter_ou_criar_material(i)
		if not mat.has_meta("cor_base"):
			mat.set_meta("cor_base", mat.albedo_color)
		alvo_mesh.set_surface_override_material(i, mat)
		_materiais_por_face.append(mat)
		var surf_aabb: AABB = alvo_mesh.mesh.surface_get_aabb(i)
		_posicoes_superficies_base.append(surf_aabb.get_center())

	_mesh_observado = alvo_mesh.mesh
	_aplicar_fator_explode(_fator_explode)
	_atualizar_spin_box()
	faces_atualizadas.emit()

func _obter_ou_criar_material(superficie_idx: int) -> StandardMaterial3D:
	var mat := alvo_mesh.get_surface_override_material(superficie_idx) as StandardMaterial3D
	if mat == null and alvo_mesh.mesh and superficie_idx < alvo_mesh.mesh.get_surface_count():
		mat = alvo_mesh.mesh.surface_get_material(superficie_idx) as StandardMaterial3D

	if mat == null:
		mat = StandardMaterial3D.new()
	elif tornar_material_unico:
		mat = mat.duplicate() as StandardMaterial3D

	return mat

func _preparar_faces_coplanares() -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null or alvo_mesh.mesh.get_surface_count() == 0:
		return

	var st := SurfaceTool.new()
	st.create_from(alvo_mesh.mesh, 0)
	st.deindex()

	var arrays := st.commit_to_arrays()
	var vertices_raw = arrays[Mesh.ARRAY_VERTEX]
	if vertices_raw == null:
		return

	var vertices: PackedVector3Array = vertices_raw
	if vertices.is_empty():
		return

	_mesh_base_vertices = vertices.duplicate()
	_centro_mesh = alvo_mesh.mesh.get_aabb().get_center()

	var cores_raw = arrays[Mesh.ARRAY_COLOR]
	var cores := PackedColorArray()
	if cores_raw != null and (cores_raw as PackedColorArray).size() == vertices.size():
		cores = (cores_raw as PackedColorArray).duplicate()
	else:
		for _v in range(vertices.size()):
			cores.append(Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = cores

	var grupos_dict: Dictionary = {}
	var ordem_chaves: Array[String] = []

	for i in range(0, vertices.size() - 2, 3):
		var v0: Vector3 = vertices[i]
		var v1: Vector3 = vertices[i + 1]
		var v2: Vector3 = vertices[i + 2]

		var n: Vector3 = (v1 - v0).cross(v2 - v0)
		if n.length_squared() < 0.000001:
			continue
		n = n.normalized()

		var centro: Vector3 = (v0 + v1 + v2) / 3.0
		var dist_plano := n.dot(centro)

		if dist_plano < -0.0001:
			n = -n
			dist_plano = -dist_plano

		var nx := snappedf(n.x, 0.05)
		var ny := snappedf(n.y, 0.05)
		var nz := snappedf(n.z, 0.05)
		var dp := snappedf(dist_plano, 0.05)

		var chave := "%.2f_%.2f_%.2f_%.2f" % [nx, ny, nz, dp]

		if not grupos_dict.has(chave):
			grupos_dict[chave] = PackedInt32Array()
			ordem_chaves.append(chave)

		var grupo: PackedInt32Array = grupos_dict[chave]
		for offset in range(3):
			grupo.append(i + offset)
		grupos_dict[chave] = grupo

	for chave in ordem_chaves:
		var indices_g: PackedInt32Array = grupos_dict[chave]
		_grupos_de_faces.append(indices_g)

		var soma := Vector3.ZERO
		var qtd := 0
		for v_idx in indices_g:
			if v_idx >= 0 and v_idx < _mesh_base_vertices.size():
				soma += _mesh_base_vertices[v_idx]
				qtd += 1
		_centros_grupos.append((soma / float(qtd)) if qtd > 0 else _centro_mesh)

	var novo_mesh := ArrayMesh.new()
	novo_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	novo_mesh.set_meta("cores_base_vertice", cores.duplicate())
	_mesh_observado = novo_mesh
	alvo_mesh.mesh = novo_mesh

func _aplicar_fator_explode(fator: float) -> void:
	_fator_explode = clampf(fator, 0.0, 1.0)
	if alvo_mesh == null or alvo_mesh.mesh == null:
		return

	if _usar_cor_por_vertice:
		if _mesh_base_vertices.is_empty() or _grupos_de_faces.is_empty() or alvo_mesh.mesh.get_surface_count() == 0:
			return
		var arrays := alvo_mesh.mesh.surface_get_arrays(0)
		var verts_animados := _mesh_base_vertices.duplicate()
		var deslocamento_total := distancia_explode * _fator_explode

		for g_idx in range(_grupos_de_faces.size()):
			var centro_g: Vector3 = _centros_grupos[g_idx] if g_idx < _centros_grupos.size() else _centro_mesh
			var dir: Vector3 = centro_g - _centro_mesh
			if dir.length_squared() < 0.000001:
				dir = Vector3.UP
			else:
				dir = dir.normalized()
			var offset_g: Vector3 = dir * deslocamento_total

			for v_idx in _grupos_de_faces[g_idx]:
				if v_idx >= 0 and v_idx < verts_animados.size():
					verts_animados[v_idx] = _mesh_base_vertices[v_idx] + offset_g

		arrays[Mesh.ARRAY_VERTEX] = verts_animados
		_atualizar_array_mesh_sem_reconstruir(arrays)
		_aplicar_cor_com_pulso()

func _sincronizar_cor_da_face(indice: int) -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null:
		return

	var cor_alvo := Color.WHITE
	if _usar_cor_por_vertice:
		cor_alvo = _obter_cor_da_face_isolada(indice)
	elif not _materiais_por_face.is_empty():
		var idx := clampi(indice, 0, _materiais_por_face.size() - 1)
		cor_alvo = _materiais_por_face[idx].get_meta("cor_base", _materiais_por_face[idx].albedo_color)

	_ultima_cor_conhecida = cor_alvo
	set_block_signals(true)
	color = cor_alvo
	set_block_signals(false)

func _aplicar_pintura_direta(face_idx: int, cor: Color) -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null:
		return

	if _usar_cor_por_vertice:
		_pintar_face_isolada(face_idx, cor)
		return

	if _materiais_por_face.is_empty():
		reconstruir_grupos()

	if not _materiais_por_face.is_empty():
		var idx := clampi(face_idx, 0, _materiais_por_face.size() - 1)
		_materiais_por_face[idx].set_meta("cor_base", cor)
		_aplicar_cor_sem_pulso()

func _on_color_changed(cor: Color) -> void:
	_ultima_cor_conhecida = cor
	parar_animacao_face()
	_aplicar_pintura_direta(face_atual, cor)

func _on_face_item_selected(index: int) -> void:
	face_atual = max(0, index)
	_sincronizar_cor_da_face(face_atual)
	_aplicar_cor_sem_pulso()
	_atualizar_spin_box()
	iniciar_6_pulsadas()

func _on_spin_box_value_changed(value: float) -> void:
	var val_int := int(round(value))
	var indice_face := (val_int - 1) if spin_box_comeca_em_um else val_int
	face_atual = max(0, indice_face)
	_sincronizar_cor_da_face(face_atual)
	_aplicar_cor_sem_pulso()
	iniciar_6_pulsadas()

func _obter_cor_da_face_isolada(face_idx: int) -> Color:
	if _grupos_de_faces.is_empty() or alvo_mesh.mesh.get_surface_count() == 0:
		return Color.WHITE

	var arrays := alvo_mesh.mesh.surface_get_arrays(0)
	var verts_raw = arrays[Mesh.ARRAY_VERTEX]
	if verts_raw == null:
		return Color.WHITE
	var qtd_verts: int = (verts_raw as PackedVector3Array).size()

	var cores_base := _obter_cores_base_vertice(qtd_verts)
	var idx_grupo := clampi(face_idx, 0, _grupos_de_faces.size() - 1)
	var indices: PackedInt32Array = _grupos_de_faces[idx_grupo]
	if indices.is_empty() or indices[0] >= cores_base.size():
		return Color.WHITE

	return cores_base[indices[0]]

func _pintar_face_isolada(face_idx: int, cor: Color) -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null or alvo_mesh.mesh.get_surface_count() == 0:
		return

	if _grupos_de_faces.is_empty():
		_preparar_faces_coplanares()
		if _grupos_de_faces.is_empty():
			return

	var arrays := alvo_mesh.mesh.surface_get_arrays(0)
	var vertices_raw = arrays[Mesh.ARRAY_VERTEX]
	if vertices_raw == null:
		return

	var vertices: PackedVector3Array = vertices_raw
	if vertices.is_empty():
		return

	var cores_base := _obter_cores_base_vertice(vertices.size())
	var idx_grupo := clampi(face_idx, 0, _grupos_de_faces.size() - 1)
	var indices_da_face: PackedInt32Array = _grupos_de_faces[idx_grupo]

	for v_idx in indices_da_face:
		if v_idx >= 0 and v_idx < cores_base.size():
			cores_base[v_idx] = cor

	alvo_mesh.mesh.set_meta("cores_base_vertice", cores_base.duplicate())
	_aplicar_cor_sem_pulso()
