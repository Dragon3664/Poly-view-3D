extends Button

@export var chave_pix: String = "petrus.scds@gmail.com"
@export var texto_normal: String = "Copiar chave Pix 📋"
@export var texto_copiado: String = "Chave copiada! ✅"
@export var label_status_path: NodePath

func _ready() -> void:
	text = texto_normal
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)

func _on_pressed() -> void:
	if chave_pix.strip_edges().is_empty():
		return

	DisplayServer.clipboard_set(chave_pix)
	text = texto_copiado

	if not label_status_path.is_empty():
		var lbl := get_node_or_null(label_status_path) as Label
		if lbl != null:
			lbl.text = "Chave Pix copiada para a área de transferência."
