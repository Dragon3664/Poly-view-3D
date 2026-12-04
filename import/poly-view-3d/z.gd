extends LineEdit

@export var alvo_mesh: MeshInstance3D
@export var alterar_escala_em_vez_de_size: bool = false

func _ready() -> void:
	text_submitted.connect(_on_text_submitted)

func _on_text_submitted(novo_texto: String) -> void:
	if alvo_mesh == null:
		push_warning("Ei parceiro, esqueceu de atribuir o alvo_mesh no Inspector!")
		return

	var texto_limpo := novo_texto.strip_edges().replace(",", ".")
	if not texto_limpo.is_valid_float():
		push_warning("Digite um número válido aí, chefia!")
		return

	var valor_z := texto_limpo.to_float()
	if valor_z <= 0.0:
		push_warning("O tamanho Z precisa ser maior que zero!")
		return

	if alterar_escala_em_vez_de_size:
		alvo_mesh.scale.z = valor_z
	elif alvo_mesh.mesh is BoxMesh:
		var box := alvo_mesh.mesh as BoxMesh
		box.size.z = valor_z
	else:
		alvo_mesh.scale.z = valor_z
