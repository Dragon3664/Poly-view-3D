extends Button

@export var margem_esquerda: float = 16.0
@export var margem_inferior: float = 16.0

func _ready() -> void:
	visible = true
	call_deferred("_posicionar_no_node2d")

	if not resized.is_connected(_on_mudou):
		resized.connect(_on_mudou)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_mudou):
		vp.size_changed.connect(_on_mudou)

func _on_mudou() -> void:
	call_deferred("_posicionar_no_node2d")

func _posicionar_no_node2d() -> void:
	var vp := get_viewport()
	if vp == null:
		return

	var tam_tela: Vector2 = vp.get_visible_rect().size
	var tam_btn: Vector2 = size
	if tam_btn.x <= 1.0 or tam_btn.y <= 1.0:
		tam_btn = get_combined_minimum_size()

	# Canto inferior esquerdo: X com margem à esquerda, Y subindo a altura do botão + margem inferior
	var x: float = margem_esquerda
	var y: float = tam_tela.y - tam_btn.y - margem_inferior
	position = Vector2(x, y)
