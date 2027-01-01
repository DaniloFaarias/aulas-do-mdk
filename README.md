# Aulas do MDK

Mundo aberto de terror com a turma do MDK. Feito no Godot 4.8.

## Abrir no seu PC
1. Baixe o **Godot 4.8** (versão Standard) em godotengine.org e descompacte.
2. No Godot, clique em **Importar** e escolha o `project.godot` desta pasta. A primeira vez demora um pouco.
3. Aperte **F5** para jogar.
4. No VS Code, use **Arquivo > Abrir Pasta** nesta mesma pasta. Aceite a extensão **godot-tools** quando ele sugerir e, nas configurações dela, aponte o caminho do Godot. Depois disso, **Terminal > Executar Tarefa** tem "Jogar" e "Testar com o robô".

## Pôr no GitHub e usar a nuvem
1. No VS Code, abra **Controle do Código-Fonte** e clique em **Publicar no GitHub**. Escolha repositório **privado**.
2. Conecte o GitHub ao Claude em claude.ai/code. Se você já usa o `gh`, basta `/web-setup` no terminal do Claude Code.
3. Mande uma tarefa para a nuvem pelo terminal do VS Code:
   `claude --cloud "Leia o CLAUDE.md e faça a etapa 2 de docs/ETAPAS.md"`
4. Para trazer a sessão de volta ao PC: `claude --teleport`.

A nuvem escreve código e roda o robô de teste. Quem sente se está gostoso de jogar é você, no seu PC.

## Jogar no navegador
A cada envio, o GitHub roda o robô e publica o jogo em https://danilofaarias.github.io/aulas-do-mdk/. O arquivo é `.github/workflows/pagina.yml`. Aparece sempre a última branch enviada. O canto da tela mostra o dia e a hora da versão no começo e no mapa. O site é público.

No navegador, agache com o C, porque Ctrl+W fecha a aba. Para exportar na mão: `bash ferramentas/web.sh`.

## Teclas
| Tecla | Ação |
|---|---|
| WASD, Shift, Ctrl | andar ou dirigir, correr, agachar |
| Espaço | pular e subir em obstáculo baixo; no carro, freio de mão para derrapar |
| Clique ou J | soco (o terceiro seguido é o forte) |
| Espaço ou Enter | pula a cutscene |
| Botão direito ou X | esquiva: cambalhota para onde você anda, ou passo para trás |
| E | entrar e sair do carro, começar missão, usar |
| M | mapa (clique marca um ponto) |
| G | chamar ou dispensar a turma |
| Q, R, V | poderes de quem você está jogando |
| Alt (segurar) ou LT no controle | mostra os poderes e a recarga |
| 1 a 0 | trocar de personagem |
| F, H | lanterna, buzina |
| T | esperar até a noite ou até de manhã |
| Esc, F5 | soltar o mouse, recomeçar |

## Obsidian
O diário fica em `docs/diario`, em Markdown. Dá para apontar o seu cérebro para essa pasta. Não ponha o cofre inteiro no repositório.
