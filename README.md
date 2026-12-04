# Poly View 3D

Programa de visualização de polígonos 3D feito na **Godot**, com algumas ferramentas úteis como planificação, pintura de faces e conversão de medidas.

## Avisos importantes
- Disponível **apenas em pt-BR** (sem suporte a outros idiomas no momento).
- A versão **HTML** precisa rodar em `localhost` e **não há garantia de que funcione**.
- **Não há garantia de que funcione em todos os dispositivos**.

## Recursos
- Visualização de polígonos 3D na Godot
- Planificação e edição de cores por face
- Conversão de unidades de medida
- Painel de licenças e opção de apoio ao projeto

## Como rodar

### Windows
- Clique duas vezes no arquivo `.exe` e abra o programa.

### Linux
- Abra o terminal na pasta do arquivo, dê permissão de execução com `chmod +x` no binário `.x86_64` e rode `./Poly\ view\ 3D` (ou o nome exato do executável).

### Versão HTML (via Python no localhost)
- **Linux:** abra o terminal na pasta dos arquivos exportados e rode `python3 -m http.server`.
- **Windows:** abra o Prompt de Comando (`cmd`) ou PowerShell na pasta dos arquivos exportados e rode `python -m http.server` (ou `py -m http.server`).
- **macOS:** abra o Terminal na pasta dos arquivos exportados e rode `python3 -m http.server`.

- **Executar** Depois abra no navegador `http://localhost:8000/Poly%20view%203D` (ou o nome/HTML correspondente na porta exibida no terminal).

### Projeto na Godot
- Abra o `project.godot` na **Godot** e execute o projeto.

## Licença
Sob **Apache License 2.0** (veja `LICENSE`). Modificações distribuídas devem indicar que vêm do projeto original **Poly View 3D**.
