# Aposentadoria da ponte PowerShell

O compilador atual usa o [bootstrap da Seven](bootstrap.md). Os antigos
arquivos `tools/seven-dev.ps1`, `tools/seven-lsp.ps1`,
`tools/verify-foundation.ps1` e `tools/Seven.Foundation.psm1` foram removidos.

O fluxo [Foundation](../.github/workflows/foundation.yml) verifica a fronteira
entre os fontes da linguagem e o host mínimo em C. No Windows, o
[empacotamento](../.github/workflows/release.yml) usa PowerShell para chamar
o WiX e testar o ciclo de instalação do MSI. O compilador e o verificador
de tipos continuam sendo construídos a partir dos arquivos Seven.

## Migração de instruções antigas

| Instrução antiga | Caminho atual |
| --- | --- |
| Executar exemplos com `seven-dev.ps1` | Use `seven check`, `seven build` ou `seven run` conforme o [guia da CLI](toolchain.md). |
| Validar com `verify-foundation.ps1` | Consulte o [mapa de validação](production-gate.md) e os resultados da revisão testada. |
| Usar o antigo servidor PowerShell de linguagem | Instale a [extensão do VS Code](vscode-extension.md) para a gramática e a configuração de edição. O LSP continua em avaliação. |
| Instalar um executável de transição | Use o MSI de máquina no Windows ou o pacote portátil `tar.gz` no Linux. |
