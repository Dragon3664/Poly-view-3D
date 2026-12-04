extends Camera3D

@export var alvo: MeshInstance3D
@export var distancia_base: float = 2.0
@export var fator_zoom: float = 2.5
@export var suavidade: float = 10.0
@export var altura_offset: float = 0.0

func _process(delta: float) -> void:
	if not alvo or not alvo.mesh:
		return

	var dt := _process_delta_seguro(delta)

	# 1. Tamanho real considerando a escala do MeshInstance3D
	var aabb := alvo.mesh.get_aabb()
	var tamanho_real := aabb.size * alvo.scale.abs()
	var tamanho_maximo := maxf(maxf(tamanho_real.x, tamanho_real.y), tamanho_real.z)

	# 2. Distância ideal com base no maior eixo do objeto
	var distancia_alvo := distancia_base + (tamanho_maximo * fator_zoom)

	# 3. Posição alvo e posição recuada no eixo Z (com opcional de altura)
	var posicao_alvo := alvo.global_position
	var nova_posicao := posicao_alvo + Vector3(0.0, altura_offset, distancia_alvo)

	# Evita bug de colinearidade se a posição ficar alinhada verticalmente com o alvo
	if is_equal_approx(nova_posicao.x, posicao_alvo.x) and is_equal_approx(nova_posicao.z, posicao_alvo.z):
		nova_posicao.z += 0.001

	# 4. Interpola com suavidade estável e olha pro centro do objeto
	var peso := 1.0 - exp(-suavidade * dt)
	global_position = global_position.lerp(nova_posicao, peso)
	look_at(posicao_alvo, Vector3.UP)

func _process_delta_seguro(delta: float) -> float:
	# Evita saltos bruscos em quedas de FPS ou pauses
	return clampf(delta, 0.0, 0.05)
