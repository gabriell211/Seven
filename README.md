![Seven](brand/seven-logo.svg)

# Seven `.sev`

Seven é uma linguagem de programação de sistemas e aplicações criada por
**Gabriel Barcelos** (`gabriell211`). O compilador em Seven gera bytecode
SVBC. A distribuição executa esse bytecode no host Genesis escrito em C.

**A versão 1.0.0 está em validação.** As [versões publicadas](https://github.com/gabriell211/Seven/releases)
ficam separadas dos artefatos de teste do GitHub Actions. Veja os
[critérios da 1.0](docs/1.0-gate.md) e o [contrato de estabilidade](docs/stability.md)
antes de escolher os módulos para um projeto.

- Extensão oficial `.sev`
- CLI `seven`
- Plataformas de distribuição Windows x64 e Linux x64
- Alvos SVBC, WebAssembly e código nativo x64 para as operações cobertas

## Principios

- **Controle:** memoria, bytes, layout, ABI e binarios previsiveis.
- **Seguranca:** tipos fortes, falhas explicitas, efeitos e limites verificados.
- **Escala:** modulos, pacotes, compilacao, testes e ferramentas de projeto.
- **Produtividade:** sintaxe legivel, diagnosticos estaveis e biblioteca coerente.
- **Autonomia:** nenhuma ponte PowerShell implementa ou valida o nucleo oficial.

## Exemplo

```sev
modulo app

campo inicio() -> Num toca terminal ::
  guarda nome: Texto := "Seven"
  diga "linguagem: " + nome
  devolve 0
fecha
```

## Toolchain

```text
seven --version
seven check examples/hello.sev
seven build examples/hello.sev build/hello.svbc
seven run examples/hello.sev
seven doctor

# Superficie de preview no codigo-fonte
seven test
seven fmt
seven lsp
seven pkg verify
seven verify foundation
seven verify bootstrap
seven verify production
seven release
```

Para desenvolvimento Web no navegador:

```text
seven check examples/web_dev.sev
seven web build examples/web_dev.sev build/web-dev
seven web serve build/web-dev 7070

seven check examples/frontend-counter/app.sev
seven web build examples/frontend-counter/app.sev build/frontend-counter
seven web serve build/frontend-counter 7071

seven check examples/frontend-rich/app.sev
seven web build examples/frontend-rich/app.sev build/frontend-rich
seven web serve build/frontend-rich 7072
```

`examples/web_dev.sev` cobre a pagina Web basica. O starter
`examples/frontend-counter/app.sev` cobre UI interativa com DOM, CSS, evento,
`localStorage` e conversao `Texto`/`Num`, sem Node ou JavaScript manual.
`examples/frontend-rich/app.sev` valida CSS e HTML tipados pela std com runtime
de objetos/listas, `para cada`, tema, media query e keyframes no host Web
gerado. O guia pratico fica em
`docs/web-development.md`.

## Extensao VSCode

A extensao oficial de linguagem fica em:

```text
editors/vscode/seven-language
```

Ela registra arquivos `.sev`, inclui gramática TextMate, configuracao de
comentarios, pares, folding e manifesto VSCode pronto para desenvolvimento
local ou empacotamento VSIX:

```text
cd editors/vscode/seven-language
npx @vscode/vsce package --no-dependencies
```

O guia fica em `docs/vscode-extension.md`.

A cadeia oficial de bootstrap da Seven 1.0 e:

```text
bootstrap minimo auditavel
  -> Seven-0
  -> Stage 1
  -> Stage 2
  -> Stage 2 self
```

O Stage 2 recompila o próprio código. A validação compara as duas imagens
byte a byte. A cadeia atual começa na semente auditada em `bootstrap/seed/v2`.
O executável instalado usa as imagens da pasta `bin` que o acompanha.

## Instalação da candidata

Os artefatos para teste ficam no fluxo [Seven 1.0.0 Self-Hosted Release](https://github.com/gabriell211/Seven/actions/workflows/release.yml).
Confira o SHA-256 do pacote antes de instalar.

- No Windows x64, use o MSI. Ele instala em `%ProgramFiles%\Seven`, adiciona
  a pasta `bin` ao PATH e permite a remoção em Aplicativos instalados.
- No Linux x64, extraia o arquivo `tar.gz` e acrescente a pasta
  `seven-1.0.0-linux-x64/bin` ao PATH. Mantenha `std` ao lado de `bin`.
- O arquivo `.vsix` instala a extensão de linguagem no VS Code.

Para validar a instalação, abra outro terminal em uma pasta sem o repositório
e execute `seven --version` e `seven doctor`.

## Estrutura

- `compiler/`: compilador Seven.
- `compiler0/`: compilador minimo do bootstrap.
- `compiler/toolchain/`: CLI, formatter, testes, LSP, release e instaladores.
- `runtime/`: VM, host, launcher, decoder, verificador e plataforma nativa.
- `runtime/installer/`: entrada do instalador escrita em Seven.
- `std/`: biblioteca padrao.
- `conformance/`: testes de conformidade validos e invalidos.
- `tests/`: testes da toolchain e do runtime.
- `editors/`: integracoes de editor, incluindo a extensao VSCode.
- `seed/`: seed minimo auditavel.
- `brand/`: logo, marca SVG e icone ICO oficial.
- `docs/`: especificacao e arquitetura.

## Compilador

O pipeline implementado e:

```text
fonte .sev
  -> lexer
  -> tokens e diagnosticos
  -> parser
  -> AST
  -> simbolos, tipos, efeitos e memoria
  -> IR
  -> SVBC
  -> VM ou backend nativo
```

O front-end suporta declaracoes, genericos, moldes, selos, campos, contratos,
escopos, mutabilidade, retornos, chamadas, controle de fluxo, iteracao,
operacoes de memoria e recuperacao de erros.

## Biblioteca padrao

A biblioteca inclui superficies para:

- colecoes, texto, bytes, resultados e opcoes;
- arquivos, ambiente, processos e tempo;
- TCP, UDP, DNS, TLS, HTTP e WebSocket;
- JSON, XML, YAML, TOML, CSV e formatos binarios;
- banco de dados, Redis, filas e migracoes;
- criptografia, tokens e autenticacao;
- frontend, DOM, CSS, estado e cliente HTTP;
- testes, logs, metricas e tracing.

## Verificacao

A ação [self-hosted-seven](.github/actions/self-hosted-seven/action.yml) reconstrói
o compilador e as imagens da CLI. O fluxo [readiness](.github/workflows/readiness.yml)
confere a gramática, os diagnósticos, a execução e cada fonte do índice.
O fluxo [self-hosted-packages](.github/workflows/self-hosted-packages.yml) compila
separadamente a CLI, o host, o inicializador e o instalador para evitar a inclusão
de pontos de entrada independentes na mesma unidade.

## Documentacao principal

- `docs/language.md`: especificacao da linguagem.
- `docs/grammar.svbnf`: gramatica.
- `docs/compiler-architecture.md`: arquitetura do compilador.
- `docs/type-system.md`: sistema de tipos.
- `docs/memory-model.md`: modelo de memoria.
- `docs/effects.md`: efeitos.
- `docs/runtime.md`: runtime e VM.
- `docs/bytecode.md`: formato SVBC.
- `docs/toolchain.md`: comandos e ferramentas.
- `docs/targets.md`: alvos de compilacao.
- `docs/vscode-extension.md`: extensao VSCode oficial.
- `docs/bridge-retirement.md`: aposentadoria da ponte PowerShell.
- `docs/production-gate.md`: criterios de producao.
- `docs/enterprise-readiness.md`: prontidao corporativa.

## Compatibilidade

A [matriz de estabilidade](docs/stability.md) delimita os recursos da série 1.x.
Bancos de dados, protocolos de e-mail, SNMP, TLS e ARM64 continuam em avaliação.
Os testes de HTTP nativo cobrem uma aplicação de diagnóstico com requisições
limitadas. O servidor de desenvolvimento é destinado a testes locais.

## Licenca e autoria

Consulte `LICENSE`, `NOTICE` e `CITATION.cff`.
