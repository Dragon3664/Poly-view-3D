extends SubViewportContainer

func _ready() -> void:
	stretch = true
	_bater_pixel_exato()
	var janela := get_window()
	if janela != null and not janela.size_changed.is_connected(_bater_pixel_exato):
		janela.size_changed.connect(_bater_pixel_exato)

func _process(_delta: float) -> void:
	_bater_pixel_exato()

func _bater_pixel_exato() -> void:
	var rect := get_viewport().get_visible_rect()
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return

	var pos_alvo := rect.position
	var tam_alvo := rect.size

	if not position.is_equal_approx(pos_alvo):
		position = pos_alvo
	if not size.is_equal_approx(tam_alvo):
		size = tam_alvo
