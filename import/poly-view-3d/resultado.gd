extends Label

@export var alvo_mesh: MeshInstance3D
@export var spin_box_path: NodePath
@export var option_button_path: NodePath
@export var botao_fechar_path: NodePath

var _multiplicador_spin: float = 1.0
var _unidade_id: int = 3
var _ultima_escala: Vector3 = Vector3.INF
var _ultimo_tamanho_base: Vector3 = Vector3.INF

const FATORES_METROS: Dictionary = {
	0: 0.001,              # mm
	1: 0.01,               # cm
	2: 0.1,                # dm
	3: 1.0,                # m
	4: 10.0,               # dam
	5: 100.0,              # hm
	6: 1000.0,             # km
	7: 0.0254,             # polegada
	8: 0.3048,             # pé
	9: 0.9144,             # jarda
	10: 1609.344,          # milha terrestre
	11: 1852.0,            # milha nautica
	12: 9460730472580800.0 # ano luz
}

const SIGLAS_UNIDADE: Dictionary = {
	0: "mm",
	1: "cm",
	2: "dm",
	3: "m",
	4: "dam",
	5: "hm",
	6: "km",
	7: "pol",
	8: "pé",
	9: "yd",
	10: "mi",
	11: "nmi",
	12: "ly"
}

func _ready() -> void:
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if not spin_box_path.is_empty():
		var sb := get_node_or_null(spin_box_path) as SpinBox
		if sb != null:
			_multiplicador_spin = maxf(_sanitizar_float(sb.value), 0.0)
			if not sb.value_changed.is_connected(_on_spin_box_value_changed):
				sb.value_changed.connect(_on_spin_box_value_changed)

	if not option_button_path.is_empty():
		var ob := get_node_or_null(option_button_path) as OptionButton
		if ob != null:
			var id_atual := ob.get_selected_id()
			if id_atual == -1 and ob.item_count > 0 and ob.selected >= 0:
				id_atual = ob.get_item_id(ob.selected)
			if id_atual != -1:
				_unidade_id = id_atual
			if not ob.item_selected.is_connected(_on_option_button_item_selected):
				ob.item_selected.connect(_on_option_button_item_selected)

	if not botao_fechar_path.is_empty():
		var btn := get_node_or_null(botao_fechar_path) as BaseButton
		if btn != null and not btn.pressed.is_connected(hide):
			btn.pressed.connect(hide)

	atualizar_tela(true)

func _process(_delta: float) -> void:
	if visible:
		atualizar_tela(false)

func abrir_tela() -> void:
	show()
	atualizar_tela(true)

func _on_spin_box_value_changed(value: float) -> void:
	_multiplicador_spin = maxf(_sanitizar_float(value), 0.0)
	atualizar_tela(true)

func _on_option_button_item_selected(index: int) -> void:
	if not option_button_path.is_empty():
		var ob := get_node_or_null(option_button_path) as OptionButton
		if ob != null and index >= 0 and index < ob.item_count:
			_unidade_id = ob.get_item_id(index)
	else:
		_unidade_id = index
	atualizar_tela(true)

func _sanitizar_float(valor: float) -> float:
	if is_nan(valor) or is_inf(valor):
		return 0.0
	return valor

func _obter_tamanho_base(m: Mesh) -> Vector3:
	if m == null:
		return Vector3.ONE
	if m is BoxMesh:
		var s: Vector3 = (m as BoxMesh).size
		return Vector3(_sanitizar_float(s.x), _sanitizar_float(s.y), _sanitizar_float(s.z))
	var tam := m.get_aabb().size
	if tam.length_squared() < 0.000001:
		return Vector3.ONE
	return Vector3(_sanitizar_float(tam.x), _sanitizar_float(tam.y), _sanitizar_float(tam.z))

func _formatar_numero(valor: float, casas: int = 6) -> String:
	var limpo: float = _sanitizar_float(valor)
	var arred: float = round(limpo)
	if abs(limpo - arred) < 0.0000001 and abs(arred) < 1e15:
		return str(int(arred))
	var fmt_str := "%." + str(casas) + "f"
	var texto := (fmt_str % limpo).replace(".", ",")
	while texto.contains(",") and (texto.ends_with("0") or texto.ends_with(",")):
		texto = texto.substr(0, texto.length() - 1)
	if texto == "" or texto == "-":
		return "0"
	return texto

func atualizar_tela(forcar: bool = false) -> void:
	var sigla: String = SIGLAS_UNIDADE.get(_unidade_id, "m")
	var fator_m: float = FATORES_METROS.get(_unidade_id, 1.0)
	var mult: float = _multiplicador_spin if not spin_box_path.is_empty() else 1.0

	if alvo_mesh == null or alvo_mesh.mesh == null:
		var lado_unid: float = maxf(mult, 0.0)
		var lado_m: float = lado_unid * fator_m

		var area_unid: float = 6.0 * lado_unid * lado_unid
		var area_m2: float = 6.0 * lado_m * lado_m

		var vol_unid: float = lado_unid * lado_unid * lado_unid
		var vol_m3: float = lado_m * lado_m * lado_m
		var litros: float = vol_m3 * 1000.0

		text = (
			"Lado: %s %s (%s m)\n"
			+ "Área total: %s %s² | %s m²\n"
			+ "Volume: %s %s³ | %s m³\n"
			+ "Capacidade: %s L"
		) % [
			_formatar_numero(lado_unid, 6),
			sigla,
			_formatar_numero(lado_m, 6),
			_formatar_numero(area_unid, 8),
			sigla,
			_formatar_numero(area_m2, 8),
			_formatar_numero(vol_unid, 8),
			sigla,
			_formatar_numero(vol_m3, 8),
			_formatar_numero(litros, 6)
		]
		return

	var base := _obter_tamanho_base(alvo_mesh.mesh)
	var escala := Vector3(
		_sanitizar_float(alvo_mesh.scale.x),
		_sanitizar_float(alvo_mesh.scale.y),
		_sanitizar_float(alvo_mesh.scale.z)
	)

	if not forcar and base.is_equal_approx(_ultimo_tamanho_base) and escala.is_equal_approx(_ultima_escala):
		return

	_ultimo_tamanho_base = base
	_ultima_escala = escala

	var dx: float = abs(base.x * escala.x * mult)
	var dy: float = abs(base.y * escala.y * mult)
	var dz: float = abs(base.z * escala.z * mult)

	var mx: float = dx * fator_m
	var my: float = dy * fator_m
	var mz: float = dz * fator_m

	var area_unid: float = 2.0 * (dx * dy + dx * dz + dy * dz)
	var area_m2: float = 2.0 * (mx * my + mx * mz + my * mz)

	var vol_unid: float = dx * dy * dz
	var vol_m3: float = mx * my * mz
	var litros: float = vol_m3 * 1000.0

	text = (
		"Medidas: %s × %s × %s %s\n"
		+ "Em metros: %s × %s × %s m\n"
		+ "Área total: %s %s² | %s m²\n"
		+ "Volume: %s %s³ | %s m³\n"
		+ "Capacidade: %s L"
	) % [
		_formatar_numero(dx, 6),
		_formatar_numero(dy, 6),
		_formatar_numero(dz, 6),
		sigla,
		_formatar_numero(mx, 6),
		_formatar_numero(my, 6),
		_formatar_numero(mz, 6),
		_formatar_numero(area_unid, 8),
		sigla,
		_formatar_numero(area_m2, 8),
		_formatar_numero(vol_unid, 8),
		sigla,
		_formatar_numero(vol_m3, 8),
		_formatar_numero(litros, 6)
	]
