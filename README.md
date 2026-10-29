# pattern-count

Aplicativo Flutter (Android e iOS) que **conta padrões repetidos em uma imagem**.
Você escolhe uma foto, marca um exemplo do padrão e o app encontra os outros
iguais. Tudo roda no próprio aparelho, sem servidor e sem enviar imagens.

> Estado: **projeto concluído** como prova de conceito (decisão de 29/10/2026,
> veja [Encerramento do projeto](#encerramento-do-projeto)). Testado em Android;
> o iOS está configurado, mas nunca foi compilado (exige um Mac).

## Exemplos de uso

- **Janelas de um prédio:** desenhe um retângulo sobre uma janela e o app conta
  quantas janelas o prédio tem.
- **Laranjas sobre uma superfície:** desenhe um círculo sobre uma laranja e o app
  conta quantas há na foto.

## Como usar

1. Toque em **Escolher imagem da galeria**.
2. Escolha a ferramenta e desenhe o modelo sobre um exemplo do padrão:

   | Ferramenta | Como desenhar |
   |---|---|
   | Traço livre | Arraste o dedo contornando o padrão. |
   | Retângulo | Arraste de um canto ao canto oposto. |
   | Círculo | Toque no centro e arraste até a borda. |
   | Mover | Arraste em qualquer ponto da tela para reposicionar o modelo. |

3. Use **dois dedos** (ou os botões `+`, `-` e "ajustar à tela") para dar zoom e
   mover a imagem, e posicione o modelo com precisão.
4. Ajuste a **semelhança mínima** (50% a 95%, padrão 75%): quanto maior, mais
   parecido o trecho precisa ser para contar.
5. Toque em **Contar**. Os padrões encontrados aparecem em verde e o total é
   mostrado embaixo. O total inclui o próprio modelo.

Só existe um modelo por imagem: desenhar de novo substitui o anterior. **Desfazer**
reverte desenhos e movimentos, e **Limpar** também pode ser desfeito.

## Como funciona

A contagem usa *template matching* do OpenCV (`opencv_dart`):

- O modelo é recortado da imagem e comparado com ela em 12 tamanhos (de 0,5x a
  2x), para achar padrões mais perto ou mais longe.
- Círculos e traços fechados usam uma máscara, para ignorar o fundo ao redor.
- Fotos grandes são reduzidas a 1000 px de lado para a busca, e os resultados
  voltam na escala original.
- Achados que se sobrepõem ou que estão contidos em outro são descartados.
- A busca roda em outra isolate, então a tela não trava.

Todos os desenhos ficam em **pixels da imagem**, não da tela, então o resultado
não depende do tamanho do aparelho nem do zoom.

### Limitações conhecidas

- Objetos sobrepostos ou parcialmente cobertos, forte perspectiva e iluminação
  muito desigual podem reduzir a precisão.
- Se isso for um problema nos testes reais, a próxima etapa prevista é um modelo
  TensorFlow Lite que compare características em vez de pixels.
- O histórico de contagens (SQLite) ainda não foi implementado.

## Encerramento do projeto

**Decisão (29/10/2026):** o projeto foi dado como concluído na fase de prova de
conceito. Os testes com fotos reais no aparelho (Redmi Note 13 Pro 5G, Android 16)
tiveram impressões positivas e satisfatórias, e o *template matching* multiescala
atendeu ao objetivo da prova de conceito.

**Onde paramos, se voltarmos a ele:**

- **Ajuste conhecido, não feito:** o resultado melhoraria com tratamento da
  **perspectiva** da imagem (padrões distantes aparecem menores e deformados, e
  a busca só varia a escala, não a deformação). É o primeiro ponto a atacar.
- **Não implementado:** histórico de contagens em SQLite (previsto na arquitetura).
- **Não implementado:** modelo TensorFlow Lite para casos como objetos
  sobrepostos; só vale avaliar se o template matching não bastar.
- **Não validado:** build e execução no iOS (exige um Mac).
- **Pendente:** instalar o Visual Studio com C++ permitiria rodar `flutter test`
  e medir cobertura no computador; hoje os testes rodam só no aparelho.

## Requisitos

| Item | Versão |
|---|---|
| Flutter | 3.47.8 (canal stable) |
| Dart | 3.13.7 (vem com o Flutter) |
| Android SDK | plataforma 36 |
| Android NDK | 28.2.13676358 |
| CMake e Ninja (do Android SDK) | cmake 3.31.1 |

O `opencv_dart` compila código C++ com CMake para cada plataforma, por isso o
NDK e o CMake são necessários. O **primeiro build leva cerca de 12 minutos**
(baixa e compila o OpenCV para 3 arquiteturas); os seguintes usam cache.

Para instalar o NDK e o CMake pelo novo Android CLI (a sintaxe usa `/`):

```
android sdk install ndk/28.2.13676358
android sdk install cmake/3.31.1
```

Em celulares Xiaomi/Redmi, ative também **Depuração USB** e **Instalar via USB**
nas opções do desenvolvedor.

## Comandos

```
flutter pub get                              # instala as dependências
flutter run -d <id-do-aparelho>              # roda no celular
flutter analyze                              # lint
dart format .                                # formatação
flutter build apk --release --split-per-abi # APKs de release, um por arquitetura
```

### Testes

Os testes rodam **no celular**, com ele conectado e desbloqueado:

```
flutter test integration_test/all_tests_test.dart -d <id-do-aparelho>
```

Esse arquivo executa toda a suíte de `test/`. Ao criar um teste novo, importe-o
nele. O `flutter test` comum, no Windows, não funciona neste projeto: o
`opencv_dart` também compila código nativo para o computador, e isso exige o
Visual Studio com C++ (não instalado). Com ele instalado, `flutter test
--coverage` volta a funcionar.

## Estrutura

Organização por funcionalidade, com camadas de Clean Architecture
(`presentation` → `domain` ← `data`):

```
lib/
  main.dart
  features/
    drawing/        # galeria, desenho, mover, zoom
      domain/       # Stroke, Region, ContainMapping, ViewTransform...
      data/         # seleção de imagem da galeria
      presentation/ # tela, controller, painter
    counting/       # contagem de padrões
      domain/       # PatternCounter, CountResult, supressão de duplicados
      data/         # adaptador do OpenCV
      presentation/ # CountingController
    history/        # reservado para o histórico em SQLite
test/               # espelha lib/
integration_test/   # executor que roda a suíte no aparelho
```

## Publicação

O APK de release é assinado com a chave de debug do Flutter e usa o
identificador padrão `com.example.pattern_count`. Serve para testes, mas **não
pode ser publicado** na Play Store: antes, crie uma chave de assinatura própria e
troque o identificador.

## Convenções

Detalhes de estilo, regras e definição de pronto estão no
[CLAUDE.md](CLAUDE.md).
