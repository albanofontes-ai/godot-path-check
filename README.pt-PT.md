# Godot Path Check

Deteta ficheiros em falta e diferenças entre maiúsculas e minúsculas antes de exportares um jogo em Godot 4. Funciona localmente, sem pacotes adicionais.

[English](README.md) · [Licença MIT](LICENSE)

Uma cena pode apontar para `res://icons/face.png` e o ficheiro chamar-se `res://Icons/Face.png`. No Windows, o erro pode passar despercebido até exportares o jogo. O relatório indica o ficheiro e a linha a corrigir.

```text
res://ui/player.tscn:4  case_mismatch  res://icons/face.png
    On disk: res://Icons/Face.png
```

## Usar no editor

1. Copia a pasta `addons/godot_path_check` para a pasta `addons` do jogo. Mantém a licença MIT nas cópias que distribuíres.
2. Em **Project → Project Settings → Plugins**, ativa **Godot Path Check**.
3. Guarda as alterações e abre **Project → Tools → Check resource paths**.
4. Confere o relatório. O botão **Copy report** copia o texto. A ferramenta não altera os ficheiros do jogo.

## Usar no terminal

Na pasta principal desta ferramenta, abre o PowerShell. Substitui os caminhos pelos do executável de consola do Godot e da pasta do jogo que contém `project.godot`.

```powershell
& "C:\Tools\Godot_console.exe" --headless --path . --script check.gd -- "D:\Jogos\O Meu Jogo"
```

Se o comando `godot` estiver disponível no terminal, podes guardar o relatório em JSON.

```sh
godot --headless --no-header --path . --script check.gd -- "../O Meu Jogo" --json > relatorio.json
```

O caminho depois de `--` identifica o jogo. Um caminho relativo parte da pasta desta ferramenta. Sem caminho, a ferramenta verifica o seu próprio projeto. No terminal, a análise lê os ficheiros sem abrir o jogo, importar recursos ou executar os seus scripts.

| Código de saída | Significado |
| --- | --- |
| 0 | Todos os caminhos verificados coincidem |
| 1 | Existe pelo menos uma ocorrência |
| 2 | Argumentos ou projeto inválidos, ou análise incompleta |

## Interpretar o relatório

| Resultado | O que verificar |
| --- | --- |
| `missing` | O caminho não consta dos ficheiros analisados. Confirma se o recurso foi movido ou está numa pasta ignorada. |
| `case_mismatch` | Compara as maiúsculas e minúsculas com o nome indicado em **On disk**. |
| `ambiguous_case` | Há vários nomes que diferem apenas em maiúsculas e minúsculas. Dá-lhes nomes distintos no editor. |
| `outside_project` | Um caminho com `..` ultrapassa a pasta do jogo. |

A análise abrange declarações `[ext_resource]` escritas numa linha em ficheiros `.tscn` e `.tres`, incluindo caminhos relativos. Em `project.godot`, verifica os caminhos explícitos `res://` da cena inicial, do ícone, da imagem de arranque e dos scripts de carregamento automático.

O Godot pode resolver um caminho antigo através de um UID. A ferramenta ignora referências apenas por UID, ligações simbólicas, pastas de controlo de versões e de cache, pastas com `.gdignore`, recursos binários, expressões em scripts e filtros de exportação. Só lê ficheiros guardados. Em projetos grandes, usa o terminal para evitar bloquear o editor durante a análise. Testa também o jogo depois de exportado.

Testado com Godot 4.8 em Linux. Para executar os testes automáticos, consulta a [secção de testes](README.md#tests-and-contributions).
