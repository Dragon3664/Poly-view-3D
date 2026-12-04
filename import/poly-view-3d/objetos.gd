extends MenuButton

@export var alvo_mesh: MeshInstance3D
@export var formas_extras: Array[Mesh] = []

const CONE_MESH: Mesh = preload("res://cone.obj")

var _popup: PopupMenu
var _opcoes: Array[Dictionary] = []

func _ready() -> void:
	_popup = get_popup()
	_montar_menu()
	_popup.id_pressed.connect(_on_opcao_selecionada)

func _montar_menu() -> void:
	# Exclui tudo que já existia nas opções do menu primeiro
	_popup.clear()
	_opcoes.clear()

	_adicionar_opcao("Cubo", func() -> Mesh:
		var m := BoxMesh.new()
		m.size = Vector3.ONE
		return m
	)
	_adicionar_opcao("Esfera", func() -> Mesh:
		return SphereMesh.new()
	)
	_adicionar_opcao("Cilindro", func() -> Mesh:
		return CylinderMesh.new()
	)
	_adicionar_opcao("Cápsula", func() -> Mesh:
		return CapsuleMesh.new()
	)
	_adicionar_opcao("Prisma", func() -> Mesh:
		return PrismMesh.new()
	)
	_adicionar_opcao("Torus", func() -> Mesh:
		return TorusMesh.new()
	)
	_adicionar_opcao("Cone", func() -> Mesh:
		return CONE_MESH.duplicate()
	)

	# Se você arrastar outras meshes prontas no Array exportado, adiciona também
	for mesh_extra in formas_extras:
		if mesh_extra != null:
			var nome_item := mesh_extra.resource_name
			if nome_item.is_empty():
				nome_item = mesh_extra.resource_path.get_file().get_basename()
			if nome_item.is_empty():
				nome_item = mesh_extra.get_class()
			var copia_base: Mesh = mesh_extra
			_adicionar_opcao(nome_item, func() -> Mesh:
				return copia_base.duplicate()
			)

func _adicionar_opcao(rotulo: String, criador: Callable) -> void:
	var idx := _opcoes.size()
	_opcoes.append({
		"nome": rotulo,
		"criador": criador
	})
	_popup.add_item(rotulo, idx)

func _on_opcao_selecionada(id: int) -> void:
	if alvo_mesh == null:
		push_warning("Ei parceiro, esqueceu de atribuir o alvo_mesh no Inspector!")
		return

	if id < 0 or id >= _opcoes.size():
		return

	var criador: Callable = _opcoes[id]["criador"]
	alvo_mesh.mesh = criador.call()
