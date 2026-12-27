# Seven Bytecode — SVBC v1

A CLI da série 1.x grava o formato `SVBC` ao compilar uma aplicação. A imagem
`SVB0` pertence ao [bootstrap](bootstrap.md) e possui outro conjunto de instruções.

## Estrutura binária

Os inteiros de vários bytes usam a ordem big-endian. Um texto é um tamanho
`u32` em bytes seguido da sequência UTF-8. A imagem começa pelos quatro bytes
ASCII `SVBC` e pela versão `u32` de valor 1.

As seções seguintes são obrigatórias e aparecem nesta ordem. Cada seção
começa por uma contagem `u32`. Os índices são baseados em zero.

| Seção | Estrutura de uma entrada |
| --- | --- |
| Nomes | Texto |
| Constantes | Tag de um byte e carga conforme a tabela abaixo |
| Campos | Índice do nome `u32`, endereço da primeira instrução `u64`, quantidade de locais `u32`, parâmetros `u32`, quantidade de efeitos `u32` e um índice de nome `u32` por efeito |
| Código | Opcode de um byte, três operandos `u32` e posição de instrução `u64`, totalizando 21 bytes |

| Tag de constante | Carga |
| --- | --- |
| 0 | `nulo`, sem carga |
| 2 | `Bit`, um byte com valor 0 ou 1 |
| 3 | `Num`, padrão de 64 bits |
| 4 | `Texto`, com tamanho em bytes |

## Instruções

A ordem dos nomes em cada linha corresponde aos valores do intervalo.

| Valor | Operação |
| --- | --- |
| 0–3 | PARE, CONST, CARREGA, GUARDA |
| 4–7 | SOMA, SUB, MUL, DIV |
| 8–13 | IGUAL, DIFERENTE, MENOR, MENOR_IGUAL, MAIOR, MAIOR_IGUAL |
| 14–17 | SALTA, SALTA_SE_NAO, CHAMA, VOLTA |
| 18–22 | CAIXA, MARCA_BYTE, PEGA_BYTE, EFEITO, SYSCALL |

`CHAMA` usa o índice do campo no primeiro operando e a quantidade de
argumentos no segundo. `SYSCALL` usa um índice de nome e a quantidade de
argumentos. Os destinos de salto representam índices de instruções.

## Compatibilidade e verificação

Alterações incompatíveis no formato exigem uma nova versão identificável
pelo leitor e o tratamento descrito na [política de compatibilidade](stability.md).
Os recursos disponíveis durante a execução dependem do alvo.

Compare o [emissor](../compiler/bytecode.sev), o
[decodificador](../runtime/svbc/decoder.sev) e o
[leitor do host](../bootstrap/host/v2/genesis-host.part02.inc) ao alterar
o formato. Os testes de [entradas inválidas](../conformance/runtime/invalid)
e da [CLI portátil](../tests/compiler/portable_cli.sh) exercitam imagens
truncadas, cabeçalhos incorretos e tamanhos fora de limite.
