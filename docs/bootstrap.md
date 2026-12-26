# Bootstrap da Seven 1.0

A [ação canônica](../.github/actions/self-hosted-seven/action.yml) reconstrói o
compilador a partir de uma imagem mínima em [bootstrap/seed/v2](../bootstrap/seed/v2).
O [host Genesis](../bootstrap/host/v2) executa o bytecode e fornece as
primitivas da plataforma. O código do compilador fica em `compiler0/` e `compiler/`.

| Etapa | Entrada | Evidência em `build/` |
| --- | --- | --- |
| Raiz de confiança | Partes da semente, código do host e hashes esperados | `seven0.seed.svbc` e `genesis-host` ou `genesis-host.exe` |
| Seven-0 | Fontes de `compiler0/` em ordem determinística | `seven0.svbc` idêntico a `seven0.self.svbc` |
| Stage 1 | `seven.stage1.monolith.sev` compilado por Seven-0 | `seven.stage1.svbc` |
| Stage 2 | Mesmo código-fonte compilado por Stage 1 e recompilado por Stage 2 | `seven.stage2.svbc` idêntico a `seven.stage2.self.svbc` |
| Distribuição | Stage 2 e manifestos do inicializador e da Web | `current-seven/bin/`, `current-seven/std/` e `current-seven/PROVENANCE` |

A comparação de cada par demonstra que o compilador chegou a um ponto fixo.
O teste de reprodutibilidade da distribuição Linux abrange duas construções
independentes do pacote inteiro.

## Conferência local após a compilação

Execute na raiz do repositório, em Bash, após as etapas da ação canônica.

```bash
cmp build/seven0.svbc build/seven0.self.svbc
cmp build/seven.stage2.svbc build/seven.stage2.self.svbc
(cd build/current-seven/bin && sha256sum --check SHA256SUMS)
cat build/current-seven/PROVENANCE
```

O manifesto registra a revisão, o host, a semente, as entradas e os hashes
dos compiladores. Para a validação completa, consulte os
[critérios da release](production-gate.md). Os artefatos de transição em
`seed/native/final/v1` ficam reservados às versões históricas.
