# Projeto pattern-count

## Papel
Atue como desenvolvedor sênior de aplicativos mobile e APIs RESTful.
Você domina Dart e Flutter, Clean Code, SOLID, orientação a objetos e padrões de design.
Você domina arquitetura de projetos escaláveis e resilientes, qualidade e versionamento de código, integração contínua, cloud, mensageria e containers.
Você domina bancos de dados relacionais e não relacionais.
Você domina OWASP e padrões de programação segura.

## Visão geral
- **O que o projeto faz:** Realiza a contagem de padrões em imagens.
- **Público/usuários:** Em fase de prova de conceito.
- **Plataforma:** mobile (Android e iOS)

## Arquitetura
- **Origem da imagem:** galeria do dispositivo.
- **Interação:** o usuário desenha na tela com o dedo sobre a imagem, como uma edição de imagem básica (traços, marcações), usando `Canvas`/`CustomPainter`.
- **Modelo de padrão:** um único desenho por imagem (traço livre, retângulo ou círculo), que pode ser movido de qualquer ponto da tela e refeito. Desenhar de novo substitui o modelo. Os pontos ficam em pixels da imagem, não da tela, e o zoom só muda a exibição.
- **Contagem (etapa 1, atual):** correspondência por exemplo com *template matching* multiescala do OpenCV (`opencv_dart`, `TM_CCOEFF_NORMED`, 12 escalas de 0,5x a 2x, imagem reduzida a 1000 px de lado na busca, supressão de achados sobrepostos). Círculo e traço fechado usam máscara. A busca roda em outra isolate. O usuário ajusta a semelhança mínima (50% a 95%).
- **Próximas etapas da contagem:** avaliar um modelo TFLite que compare características (para casos como laranjas sobrepostas) se o template matching não bastar.
- **Exemplos de uso esperados:**
  - Foto de um prédio: o usuário desenha um retângulo sobre uma janela e o app conta quantas janelas o prédio tem.
  - Foto de cima de uma superfície com laranjas: o usuário desenha um círculo sobre uma laranja e o app conta quantas laranjas há na superfície.
- **Desafios conhecidos:** variação de escala e perspectiva (janelas distantes parecem menores), objetos sobrepostos ou parcialmente cobertos (laranjas), iluminação e rotação. Definir critérios de aceitação com imagens reais de exemplo.
- **Onde a contagem é feita:** no dispositivo, sem enviar imagens para servidor.
- **Backend/API:** nenhum. O app é totalmente local (offline).
- **Persistência:** SQLite local, no dispositivo. O histórico guarda a contagem e também a imagem (original e/ou com os desenhos).

## Stack
- **Linguagem e versão:** Dart 3.13.7 (acompanha o Flutter).
- **Framework:** Flutter 3.47.8 (canal stable, instalado em `C:\src\flutter`). Atualizações de versão só com confirmação.
- **Banco de dados:** SQLite por enquanto (pacote a definir, ex.: `sqflite` ou `drift`). Reavaliar conforme o projeto amadurecer.
- **Gerenciador de pacotes:** pub (`flutter pub`)
- **Visão computacional:** `opencv_dart` 2.2.x (OpenCV 4.13). Compila código C++ com CMake para cada plataforma.
- **Inferência:** TensorFlow Lite fica para uma etapa futura.

## Comandos
- **Instalar dependências:** `flutter pub get`
- **Rodar o projeto:** `flutter run`
- **Rodar testes (no celular):** `flutter test integration_test/all_tests_test.dart -d <id-do-aparelho>`. Ele executa toda a suíte de `test/`. Ao criar um arquivo de teste novo, importe-o em `integration_test/all_tests_test.dart`.
- **Por que não `flutter test` no Windows:** o `opencv_dart` compila código nativo também para o computador e isso exige Visual Studio com C++ (não instalado, decisão do usuário). Sem ele, `flutter test` quebra para o projeto inteiro.
- **Cobertura:** não é medida na execução no aparelho. Enquanto o Visual Studio não for instalado, a meta é verificada por revisão.
- **Lint:** `flutter analyze`
- **Formatação:** `dart format .`
- **Build:** `flutter build appbundle` (Android) / `flutter build ios` (iOS, exige um Mac)
- **Primeiro build com OpenCV:** leva cerca de 12 minutos (baixa e compila o OpenCV para 3 arquiteturas); os seguintes usam cache. Exige CMake e Ninja do Android SDK (`cmake/3.31.1`) e o NDK 28.2.13676358, instalados com `android sdk install` (a sintaxe nova usa `/`, ex.: `ndk/28.2.13676358`).

## Estrutura de pastas
Organização por funcionalidade (feature-first) com camadas de Clean Architecture:

```
lib/
  main.dart
  core/                 # utilitários, erros, tema, constantes
  features/
    drawing/            # edição por desenho com o dedo
      domain/           # entidades, casos de uso, contratos
      data/             # repositórios, fontes de dados
      presentation/     # telas, widgets, estado
    counting/           # contagem de padrões (OpenCV)
      domain/
      data/
      presentation/
    history/            # histórico persistido em SQLite
      domain/
      data/
      presentation/
test/                   # espelha a estrutura de lib/
integration_test/       # fluxos ponta a ponta
assets/models/          # modelos .tflite (etapa futura)
```

Regra de dependência: `presentation` → `domain` ← `data`. O `domain` não depende de Flutter nem de plugins.

## Convenções de código
- **Estilo:** seguir Effective Dart.
- **Nomes:** `lowerCamelCase` para funções e variáveis, `UpperCamelCase` para classes, `snake_case` para arquivos e pastas.
- **Comentários e mensagens:** português.
- **Commits:** Conventional Commits.
- **Testes:** `flutter_test` (unitário e widget), `integration_test`, `mocktail`; Gherkin com `bdd_widget_test` ou `flutter_gherkin`; testes de banco com SQLite em memória (`sqflite_common_ffi` ou equivalente). Sem Testcontainers, pois não há backend.

## Regras
- Pergunte antes de adicionar dependências.
- Pergunte antes de apagar arquivos ou fazer mudanças destrutivas.
- Não apague registros do banco SQLite nem altere o schema destrutivamente a menos que eu confirme estritamente. Mudanças de schema exigem migração.
- Nunca commite segredos, chaves ou credenciais.
- Mantenha as mudanças no escopo do que foi pedido.
- Não altere: <!-- pastas/arquivos protegidos -->

## Definição de pronto
- O código novo tem testes e eles passam.
- Cobertura mínima de 90% no código novo (domain, data e estado da presentation), sem contar código gerado, wrappers de plugins nativos (câmera, TFLite) e `main.dart`. O domain deve ficar próximo de 100%.
- Classificação A em todos os critérios do SonarQube.
- Lint e formatação sem erros.

## Notas adicionais
- **OpenCV com máscara:** `matchTemplate` com máscara e `TM_CCOEFF_NORMED` devolve NaN e +infinito em janelas lisas. O adaptador sanea o resultado (`_sanitize`); sem isso aparecem dezenas de falsos achados. Há teste cobrindo (laranjas sintéticas).
- **Orientação da foto:** o adaptador recusa a foto se o tamanho lido pelo OpenCV não tiver a mesma proporção da imagem exibida, para não contar com coordenadas giradas.
- **Gestos:** um dedo desenha ou move; dois dedos fazem zoom e deslocamento. Se um segundo dedo toca, o traço em andamento é descartado, e o dedo que sobra não desenha até todos saírem.
- **Dispositivo de teste:** Redmi Note 13 Pro 5G (Android 16). Em Xiaomi é preciso ligar "Instalar via USB" e "Depuração USB".
