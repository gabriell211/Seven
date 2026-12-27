# Ferramentas da Seven 1.0

A candidata para Windows x64 e Linux x64 distribui o compilador em Seven
como `seven.stage2.svbc`. O executável `seven` é o host Genesis, compilado
em C. Ele carrega as imagens da pasta do próprio executável. Mantenha
`bin`, `std`, `PROVENANCE` e `SHA256SUMS` juntos na raiz da instalação.

## Primeira execução

Confira o SHA-256 do pacote. No Windows, o MSI instala em
`%ProgramFiles%\Seven` e acrescenta `bin` ao PATH da máquina. Abra outro
terminal após a instalação. No Linux, extraia o `tar.gz` e acrescente
`seven-1.0.0-linux-x64/bin` ao PATH.

Execute estes comandos a partir de uma cópia do repositório para usar os
exemplos incluídos no código-fonte.

```text
seven --version
seven doctor
seven check examples/hello.sev
seven build examples/hello.sev hello.svbc
seven run examples/hello.sev
seven web build examples/web_dev.sev web-dev
```

| Comando | Resultado esperado |
| --- | --- |
| `--version` | Exibe a versão do pacote |
| `doctor` | Confere as imagens do compilador e da Web e a presença da biblioteca padrão |
| `check` | Valida o código sem gravar o programa compilado |
| `build` | Gera a imagem [SVBC v1](bytecode.md) no caminho indicado |
| `run` | Compila e executa o programa, devolvendo o código de saída de `inicio` |
| `web build` | Gera o WebAssembly, o manifesto, o carregador e o HTML da aplicação |

Para uma aplicação externa ao repositório, substitua os caminhos dos exemplos
pelos seus arquivos. `check`, `build` e `run` também aceitam o manifesto
`.pkg` de uma aplicação. O índice `seven.sources` da raiz reúne fontes de
vários executáveis. O comando `seven check` na raiz usa o manifesto
`seven.pkg` e o índice `seven-cli.sources`, restrito à CLI e às suas dependências.
O CI regenera esse índice e verifica a igualdade dos dois arquivos.
Para reconstruir a CLI, siga o [bootstrap](bootstrap.md)
e os testes de [pacotes individuais](../tests/compiler/self_hosted_packages.sh).

## Desenvolvimento Web e recursos em avaliação

Use `seven web serve web-dev 7070` para abrir o resultado em
[localhost](http://127.0.0.1:7070/) durante o desenvolvimento. Veja o
[guia Web](web-development.md) e o [contrato de estabilidade](stability.md).

O código-fonte em `compiler/toolchain/` inclui operações experimentais para
testes, formatação, LSP, gestão de pacotes e publicação. Consulte `seven --help`
para ver os comandos do pacote instalado. A extensão VSIX fornece gramática
TextMate e configuração do editor. A publicação dos pacotes oficiais é feita
pelo [fluxo de release](../.github/workflows/release.yml).

## Remoção

No Windows, remova a Seven em Aplicativos instalados. No Linux, retire
a pasta `bin` do PATH e remova o diretório extraído depois de preservar
eventuais arquivos pessoais. A extensão do VS Code é instalada e removida
separadamente.
