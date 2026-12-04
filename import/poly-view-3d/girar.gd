extends MeshInstance3D

var arrastando: bool = false
var velocidade_rotacao: Vector2 = Vector2.ZERO
@export var atrito: float = 4.0 # Controla a inércia (desaceleração)
@export var sensibilidade: float = 0.003 # Velocidade suave do giro

func _input(event: InputEvent) -> void:
	# 1. Detecta o clique do mouse
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		arrastando = event.pressed
		if arrastando:
			velocidade_rotacao = Vector2.ZERO # Zera a inércia ao clicar de novo
		
	# 2. Enquanto arrasta, calcula a velocidade na direção correta do mouse
	if event is InputEventMouseMotion and arrastando:
		# Sem o sinal de menos, o objeto acompanha perfeitamente para onde o cursor vai
		velocidade_rotacao = Vector2(event.relative.y * sensibilidade, event.relative.x * sensibilidade)
		
		global_rotate(Vector3.RIGHT.normalized(), velocidade_rotacao.x)
		global_rotate(Vector3.UP.normalized(), velocidade_rotacao.y)

func _process(delta: float) -> void:
	# 3. Mantém a inércia suave após soltar o mouse
	if not arrastando:
		if velocidade_rotacao.length() > 0.00001:
			global_rotate(Vector3.RIGHT.normalized(), velocidade_rotacao.x)
			global_rotate(Vector3.UP.normalized(), velocidade_rotacao.y)
			
			# Desaceleração suave
			velocidade_rotacao = velocidade_rotacao.lerp(Vector2.ZERO, atrito * delta)
