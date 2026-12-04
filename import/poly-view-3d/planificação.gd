extends Control

signal erro_limite_faces(houve_erro: bool, total_faces: int, limite: int, mensagem: String)

@export var alvo_mesh: MeshInstance3D
@export var cor_borda: Color = Color(0.2, 0.9, 0.6, 1.0)
@export var cor_preenchimento: Color = Color(0.2, 0.9, 0.6, 0.18)
@export var cor_aviso: Color = Color(1.0, 0.82, 0.35, 1.0)
@export var espessura: float = 2.5
@export var tolerancia_normal: float = 0.25
@export var limite_faces: int = 48
@export var mensagem_limite: String = "Muitas faces para gerar planificação, por favor tentar outro objeto"

var erro_por_faces: bool = false

var _poligonos_2d: Array[PackedVector2Array] = []
var _ultimo_mesh: Mesh
var _ultimo_tamanho: Vector3 = Vector3.INF
var _ultima_escala: Vector3 = Vector3.INF
var _muitas_faces: bool = false

class _Face3D:
	var normal: Vector3
	var centro: Vector3
	var eixo_u: Vector3
	var eixo_v: Vector3
	var pontos_3d: PackedVector3Array
	var pontos_2d: PackedVector2Array
	var visitada: bool = false

func _ready() -> void:
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	if not visibility_changed.is_connected(_on_visibility_changed):
		visibility_changed.connect(_on_visibility_changed)
	_atualizar_planificacao(true)

func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_atualizar_planificacao(true)

func _process(_delta: float) -> void:
	_atualizar_planificacao(false)

func tem_erro_por_faces() -> bool:
	return erro_por_faces

func _registrar_erro_faces(quantidade: int) -> void:
	_muitas_faces = true
	erro_por_faces = true
	erro_limite_faces.emit(true, quantidade, limite_faces, mensagem_limite)

func _registrar_sucesso_faces(quantidade: int) -> void:
	_muitas_faces = false
	erro_por_faces = false
	erro_limite_faces.emit(false, quantidade, limite_faces, "")

func _limpar_erro_faces() -> void:
	_muitas_faces = false
	erro_por_faces = false

func _atualizar_planificacao(forcar: bool) -> void:
	if alvo_mesh == null or alvo_mesh.mesh == null:
		if not _poligonos_2d.is_empty() or _muitas_faces or erro_por_faces:
			_poligonos_2d.clear()
			_limpar_erro_faces()
		_ultimo_mesh = null
		_ultimo_tamanho = Vector3.INF
		_ultima_escala = Vector3.INF
		queue_redraw()
		return

	var tamanho_atual := _obter_tamanho_mesh(alvo_mesh.mesh)
	var escala_atual := alvo_mesh.scale

	if (
		forcar
		or alvo_mesh.mesh != _ultimo_mesh
		or not tamanho_atual.is_equal_approx(_ultimo_tamanho)
		or not escala_atual.is_equal_approx(_ultima_escala)
	):
		_ultimo_mesh = alvo_mesh.mesh
		_ultimo_tamanho = tamanho_atual
		_ultima_escala = escala_atual
		_gerar_planificacao_cruz(alvo_mesh.mesh, escala_atual)
		queue_redraw()

func _obter_tamanho_mesh(m: Mesh) -> Vector3:
	if m == null:
		return Vector3.ZERO
	if m is BoxMesh:
		return (m as BoxMesh).size
	return m.get_aabb().size

func _contar_faces_estimadas(m: Mesh) -> int:
	if m == null or m.get_surface_count() == 0:
		return 0

	var mdt := MeshDataTool.new()
	if mdt.create_from_surface(m, 0) == OK and mdt.get_face_count() > 0:
		return mdt.get_face_count()

	var arrays := m.surface_get_arrays(0)
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return 0

	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices = arrays[Mesh.ARRAY_INDEX]
	if indices != null and indices.size() >= 3:
		return int(indices.size() / 3)
	if verts.size() >= 3:
		return int(verts.size() / 3)
	return 0

func _extrair_triangulos(m: Mesh, escala_no: Vector3) -> Array:
	var tri: Array = []
	if m == null or m.get_surface_count() == 0:
		return tri

	var mdt := MeshDataTool.new()
	if mdt.create_from_surface(m, 0) == OK and mdt.get_face_count() > 0:
		for f in range(mdt.get_face_count()):
			var v0 := mdt.get_vertex(mdt.get_face_vertex(f, 0)) * escala_no
			var v1 := mdt.get_vertex(mdt.get_face_vertex(f, 1)) * escala_no
			var v2 := mdt.get_vertex(mdt.get_face_vertex(f, 2)) * escala_no
			tri.append([v0, v1, v2])
		return tri

	var arrays := m.surface_get_arrays(0)
	if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
		return tri

	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices = arrays[Mesh.ARRAY_INDEX]
	if indices != null and indices.size() >= 3:
		for i in range(0, indices.size() - 2, 3):
			tri.append([
				verts[indices[i]] * escala_no,
				verts[indices[i + 1]] * escala_no,
				verts[indices[i + 2]] * escala_no
			])
	elif verts.size() >= 3:
		for i in range(0, verts.size() - 2, 3):
			tri.append([
				verts[i] * escala_no,
				verts[i + 1] * escala_no,
				verts[i + 2] * escala_no
			])

	return tri

func _gerar_planificacao_cruz(m: Mesh, escala_no: Vector3) -> void:
	_poligonos_2d.clear()
	_limpar_erro_faces()

	if m == null or m.get_surface_count() == 0:
		erro_limite_faces.emit(false, 0, limite_faces, "")
		return

	var faces_estimadas := _contar_faces_estimadas(m)
	if faces_estimadas > limite_faces:
		_registrar_erro_faces(faces_estimadas)
		return

	var triangulos := _extrair_triangulos(m, escala_no)
	if triangulos.is_empty():
		erro_limite_faces.emit(false, 0, limite_faces, "")
		return

	var grupos: Array[Dictionary] = []
	for t in triangulos:
		var v0: Vector3 = t[0]
		var v1: Vector3 = t[1]
		var v2: Vector3 = t[2]
		var n := (v1 - v0).cross(v2 - v0)
		if n.length_squared() < 0.000001:
			continue
		n = n.normalized()

		var idx := -1
		for i in range(grupos.size()):
			if grupos[i]["normal"].distance_to(n) < tolerancia_normal:
				idx = i
				break

		if idx == -1:
			grupos.append({"normal": n, "verts": [v0, v1, v2]})
		else:
			grupos[idx]["verts"].append_array([v0, v1, v2])

	if grupos.size() > limite_faces:
		_registrar_erro_faces(grupos.size())
		return

	var faces: Array[_Face3D] = []
	for g in grupos:
		var n: Vector3 = g["normal"]
		var ref_up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		var u := n.cross(ref_up).normalized()
		var v := n.cross(u).normalized()

		var unicos_3d: Array[Vector3] = []
		var coords_uv: Array[Vector2] = []
		for vert in g["verts"]:
			var p3: Vector3 = vert
			var ja_tem := false
			for ex in unicos_3d:
				if ex.distance_to(p3) < 0.02:
					ja_tem = true
					break
			if not ja_tem:
				unicos_3d.append(p3)
				coords_uv.append(Vector2(p3.dot(u), p3.dot(v)))

		if unicos_3d.size() < 3:
			continue

		var centro_2d := Vector2.ZERO
		for c in coords_uv:
			centro_2d += c
		centro_2d /= float(coords_uv.size())

		var ordem: Array[int] = []
		for i in range(coords_uv.size()):
			ordem.append(i)
		ordem.sort_custom(func(i1: int, i2: int) -> bool:
			var a1 := atan2(coords_uv[i1].y - centro_2d.y, coords_uv[i1].x - centro_2d.x)
			var a2 := atan2(coords_uv[i2].y - centro_2d.y, coords_uv[i2].x - centro_2d.x)
			return a1 < a2
		)

		var face := _Face3D.new()
		face.normal = n
		face.eixo_u = u
		face.eixo_v = v
		var soma_3d := Vector3.ZERO
		for i in ordem:
			face.pontos_3d.append(unicos_3d[i])
			soma_3d += unicos_3d[i]
		face.centro = soma_3d / float(face.pontos_3d.size())
		faces.append(face)

	if faces.is_empty():
		erro_limite_faces.emit(false, 0, limite_faces, "")
		return

	var f0 := faces[0]
	f0.visitada = true
	f0.pontos_2d = PackedVector2Array()
	for p3 in f0.pontos_3d:
		var rel := p3 - f0.centro
		f0.pontos_2d.append(Vector2(rel.dot(f0.eixo_u), rel.dot(f0.eixo_v)))

	var fila: Array[_Face3D] = [f0]
	var iteracoes := 0
	var max_iteracoes := faces.size() * 12

	while not fila.is_empty() and iteracoes < max_iteracoes:
		iteracoes += 1
		var atual: _Face3D = fila.pop_front()

		for i in range(atual.pontos_3d.size()):
			var a3 := atual.pontos_3d[i]
			var b3 := atual.pontos_3d[(i + 1) % atual.pontos_3d.size()]
			var a2 := atual.pontos_2d[i]
			var b2 := atual.pontos_2d[(i + 1) % atual.pontos_2d.size()]

			for viz in faces:
				if viz.visitada:
					continue
				var match_info := _encontrar_aresta_3d(viz.pontos_3d, a3, b3)
				if match_info["indice"] != -1:
					_posicionar_vizinha_na_aresta(viz, atual, match_info["indice"], match_info["invertida"], a2, b2)
					viz.visitada = true
					fila.append(viz)

	var offset_extra_x := 0.0
	for face in faces:
		if face.pontos_2d.is_empty():
			face.pontos_2d = PackedVector2Array()
			for p3 in face.pontos_3d:
				var rel := p3 - face.centro
				face.pontos_2d.append(Vector2(rel.dot(face.eixo_u) + offset_extra_x, rel.dot(face.eixo_v)))
			offset_extra_x += 1.5
		_poligonos_2d.append(face.pontos_2d)

	_registrar_sucesso_faces(faces.size())

func _encontrar_aresta_3d(verts: PackedVector3Array, a3: Vector3, b3: Vector3) -> Dictionary:
	var n := verts.size()
	for i in range(n):
		var v1 := verts[i]
		var v2 := verts[(i + 1) % n]
		if v1.distance_to(a3) < 0.04 and v2.distance_to(b3) < 0.04:
			return {"indice": i, "invertida": false}
		if v1.distance_to(b3) < 0.04 and v2.distance_to(a3) < 0.04:
			return {"indice": i, "invertida": true}
	return {"indice": -1, "invertida": false}

func _posicionar_vizinha_na_aresta(viz: _Face3D, atual: _Face3D, indice_aresta: int, invertida: bool, alvo_p1: Vector2, alvo_p2: Vector2) -> void:
	var locais: PackedVector2Array = PackedVector2Array()
	for p3 in viz.pontos_3d:
		var rel := p3 - viz.centro
		locais.append(Vector2(rel.dot(viz.eixo_u), rel.dot(viz.eixo_v)))

	var n := locais.size()
	var idx1 := indice_aresta
	var idx2 := (indice_aresta + 1) % n

	var origem_local := locais[idx2] if invertida else locais[idx1]
	var destino_local := locais[idx1] if invertida else locais[idx2]

	var dir_local := destino_local - origem_local
	var dir_alvo := alvo_p2 - alvo_p1
	if dir_local.length() < 0.0001 or dir_alvo.length() < 0.0001:
		viz.pontos_2d = locais
		return

	var rot := atan2(dir_alvo.y, dir_alvo.x) - atan2(dir_local.y, dir_local.x)
	var transformados: PackedVector2Array = PackedVector2Array()
	for p in locais:
		transformados.append((p - origem_local).rotated(rot) + alvo_p1)

	var centro_atual := Vector2.ZERO
	for p in atual.pontos_2d:
		centro_atual += p
	centro_atual /= float(atual.pontos_2d.size())

	var centro_viz := Vector2.ZERO
	for p in transformados:
		centro_viz += p
	centro_viz /= float(transformados.size())

	var direcao_abertura := (alvo_p2 - alvo_p1).orthogonal().normalized()
	var lado_atual := (centro_atual - alvo_p1).dot(direcao_abertura)
	var lado_viz := (centro_viz - alvo_p1).dot(direcao_abertura)

	if absf(lado_atual) > 0.0001 and absf(lado_viz) > 0.0001 and signf(lado_atual) == signf(lado_viz):
		var reta_dir := (alvo_p2 - alvo_p1).normalized()
		var espelhados: PackedVector2Array = PackedVector2Array()
		for p in transformados:
			var rel := p - alvo_p1
			var proj := reta_dir * rel.dot(reta_dir)
			var perp := rel - proj
			espelhados.append(alvo_p1 + proj - perp)
		viz.pontos_2d = espelhados
		return

	viz.pontos_2d = transformados

func _desenhar_mensagem_limite() -> void:
	var fonte := ThemeDB.fallback_font
	if fonte == null:
		return

	var tamanho_fonte := 14
	var largura_max := maxf(size.x - 24.0, 60.0)
	var palavras := mensagem_limite.split(" ")
	var linhas: PackedStringArray = PackedStringArray()
	var linha_atual := ""

	for palavra in palavras:
		var teste := palavra if linha_atual.is_empty() else linha_atual + " " + palavra
		if fonte.get_string_size(teste, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x <= largura_max:
			linha_atual = teste
		else:
			if not linha_atual.is_empty():
				linhas.append(linha_atual)
			linha_atual = palavra

	if not linha_atual.is_empty():
		linhas.append(linha_atual)

	var altura_linha := fonte.get_height(tamanho_fonte)
	var altura_bloco := altura_linha * float(linhas.size())
	var y_inicial := (size.y - altura_bloco) * 0.5 + fonte.get_ascent(tamanho_fonte)

	for i in range(linhas.size()):
		var texto := linhas[i]
		var largura_texto := fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte).x
		var x_pos := (size.x - largura_texto) * 0.5
		var y_pos := y_inicial + float(i) * altura_linha
		draw_string(fonte, Vector2(x_pos, y_pos), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho_fonte, cor_aviso)

func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return

	if _muitas_faces:
		_desenhar_mensagem_limite()
		return

	if _poligonos_2d.is_empty():
		return

	var min_p := Vector2(INF, INF)
	var max_p := Vector2(-INF, -INF)
	for poly in _poligonos_2d:
		for p in poly:
			min_p.x = minf(min_p.x, p.x)
			min_p.y = minf(min_p.y, p.y)
			max_p.x = maxf(max_p.x, p.x)
			max_p.y = maxf(max_p.y, p.y)

	var tam_total := max_p - min_p
	if tam_total.x <= 0.0001 or tam_total.y <= 0.0001:
		return

	var margem := 12.0
	var area_disp := size - Vector2(margem * 2.0, margem * 2.0)
	if area_disp.x <= 2.0 or area_disp.y <= 2.0:
		return

	var escala := minf(area_disp.x / tam_total.x, area_disp.y / tam_total.y)
	var offset := Vector2(margem, margem) + (area_disp - tam_total * escala) * 0.5

	for poly in _poligonos_2d:
		var pontos_tela := PackedVector2Array()
		for p in poly:
			pontos_tela.append(offset + (p - min_p) * escala)

		if pontos_tela.size() >= 3:
			draw_colored_polygon(pontos_tela, cor_preenchimento)
			for i in range(pontos_tela.size()):
				var a := pontos_tela[i]
				var b := pontos_tela[(i + 1) % pontos_tela.size()]
				draw_line(a, b, cor_borda, espessura, true)
