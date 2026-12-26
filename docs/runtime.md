# Runtime da Seven 1.0

O programa `seven` distribuído para Windows x64 e Linux x64 usa o
[host Genesis](../bootstrap/host/v2) para executar imagens de bytecode. O
compilador Stage 2, o inicializador e as ferramentas Web ficam em `bin`.
O host procura essas imagens ao lado do executável. A biblioteca padrão
acompanha o pacote em `std`.

## Execução

Na raiz do repositório, com o pacote instalado, execute um exemplo conhecido.

```text
seven doctor
seven build examples/hello.sev hello.svbc
seven hello.svbc
```

Para compilar e executar de uma vez, use `seven run examples/hello.sev`.
A imagem temporária é exclusiva da invocação. O retorno de `inicio` define
o código de saída do programa.

## Componentes

| Caminho | Função |
| --- | --- |
| `bootstrap/host/v2/` | Execução das imagens de bootstrap e do compilador distribuído |
| `runtime/svbc/` | Decodificador, verificador e execução de [SVBC v1](bytecode.md) em Seven |
| `runtime/svbc0/` | Componentes do formato de bootstrap |
| `runtime/platform/` | Contratos de plataforma e implementações por alvo |
| `runtime/platform/native/` | Geração de executáveis x64 para os recursos cobertos pelo [contrato 1.x](stability.md) |

O host instalado utiliza os recursos da máquina, incluindo arquivos e
sockets. Execute somente programas e imagens de origem confiável. Os
testes de entradas inválidas verificam o tratamento de erros e limites
específicos. Programas que exigem isolamento precisam de um ambiente
separado com as permissões correspondentes.
