extends Label


func _on_planificação_erro_limite_faces(houve_erro: bool, total_faces: int, limite: int, mensagem: String) -> void:
	if houve_erro == true:
		text = "Planificações não funciona para todos os objetos, objetos redondos utiliza muitas faces pois pra o computador não existe redondo, o limite  de faces é " + str(limite) + " e o objeto tem " + str(total_faces) + " faces."
		visible = true
	else:
		text = ""
		visible = false
