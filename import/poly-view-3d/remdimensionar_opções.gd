@tool
extends FoldableContainer

@export var largura_alvo: float = 311.0:
	set(valor):
		largura_alvo = valor
		_aplicar_layout()

@export var margem_x: float = 16.0:
	set(valor):
		margem_x = valor
		_aplicar_layout()

@export var margem_baixo: float = 0.0:
	set(valor):
		margem_baixo = valor
		_aplicar_layout()

@export var ancorar_na_direita: bool = true:
	set(valor):
		ancorar_na_direita = valor
		_aplicar_layout()

@export var topo_y: float = 0.0:
	set(valor):
		topo_y = valor
		_aplicar_layout()

func _enter_tree() -> void:
	_aplicar_layout()

func _ready() -> void:
	_aplicar_layout()
	call_deferred("_aplicar_layout")

	if not resized.is_connected(_aplicar_layout):
		resized.connect(_aplicar_layout)
	if not folding_changed.is_connected(_on_folding_changed):
		folding_changed.connect(_on_folding_changed)

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_aplicar_layout):
		vp.size_changed.connect(_aplicar_layout)

func _on_folding_changed(_folded: bool) -> void:
	_aplicar_layout()
	call_deferred("_aplicar_layout")

func _aplicar_layout() -> void:
	if not is_inside_tree():
		return

	var tamanho_tela := get_viewport_rect().size
	if tamanho_tela.x <= 0.0 or tamanho_tela.y <= 0.0:
		return

	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	anchor_bottom = 0.0

	position.y = topo_y

	# Eixo X: tenta largura_alvo (311.0) sem estourar a tela
	var largura_final := minf(largura_alvo, maxf(tamanho_tela.x - margem_x, 0.0))
	custom_minimum_size.x = largura_final
	size.x = largura_final

	if ancorar_na_direita:
		position.x = tamanho_tela.x - largura_final
	else:
		position.x = clampf(position.x, 0.0, maxf(tamanho_tela.x - largura_final, 0.0))

	# Eixo Y: expande do topo_y até encostar lá embaixo na tela
	var altura_ate_embaixo := maxf(tamanho_tela.y - topo_y - margem_baixo, 0.0)
	custom_minimum_size.y = altura_ate_embaixo
	size.y = altura_ate_embaixo
