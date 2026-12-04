extends LineEdit

@export var alvo_mesh: MeshInstance3D
@export var alterar_escala_em_vez_de_size: bool = false

func _ready() -> void:
	# Conecta o sinal de quando você aperta Enter (ou pode usar text_changed se quiser tempo real)
	text_submitted.connect(_on_text_submitted)

func _on_text_submitted(novo_texto: String) -> void:
	if alvo_mesh == null:
		push_warning("Ei parceiro, esqueceu de atribuir o alvo_mesh no Inspector!")
		return

	# Troca vírgula por ponto caso alguém digite "2,5" e converte pra float
	var texto_limpo := novo_texto.strip_edges().replace(",", ".")
	if not texto_limpo.is_valid_float():
		push_warning("Digite um número válido aí, chefia!")
		return

	var valor_x := texto_limpo.to_float()
	if valor_x <= 0.0:
		push_warning("O tamanho X precisa ser maior que zero!")
		return

	if alterar_escala_em_vez_de_size:
		alvo_mesh.scale.x = valor_x
	elif alvo_mesh.mesh is BoxMesh:
		# Duplica o mesh se quiser evitar alterar outros cubos que compartilham o mesmo recurso
		var box := alvo_mesh.mesh as BoxMesh
		box.size.x = valor_x
	else:
		# Fallback caso o mesh não seja um BoxMesh
		alvo_mesh.scale.x = valor_x
