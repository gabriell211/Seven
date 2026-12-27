# Validação de produção da Seven 1.0

Os [critérios G01 a G15](1.0-gate.md) se aplicam ao mesmo commit candidato.
A lista abaixo indica onde conferir as evidências no GitHub Actions.

| Critérios | Evidências |
| --- | --- |
| G01–G02 | A [ação de bootstrap](../.github/actions/self-hosted-seven/action.yml) compara as recompilações de Seven-0 e Stage 2 byte a byte e registra a origem em `PROVENANCE`. |
| G03–G04 | [CLI portátil](../.github/workflows/self-hosted-cli.yml), [pacotes](../.github/workflows/self-hosted-packages.yml) e [conformidade](../.github/workflows/readiness.yml) exercitam comandos, diagnósticos, importações e executáveis. |
| G05–G07 | Os fluxos de [compilação nativa](../.github/workflows/native-aot.yml) e [rede](../.github/workflows/native-network.yml) exercitam os alvos x64. O teste HTTP verifica respostas 200, 404 e 413 e o fechamento da conexão. |
| G08 | O [teste WebAssembly](../tests/compiler/web_source_e2e.sh) compara programas diferentes e executa os módulos em Node. O [teste no Chrome](../tests/compiler/web_browser_e2e.sh) verifica o carregador, DOM, estilos, cliques, armazenamento e a rejeição de um módulo truncado. O [teste de Stage 2](../.github/workflows/stage1-compiler-probe.yml) também serve o resultado pelo servidor local. |
| G09 | Os fluxos [bytes](../.github/workflows/native-bytes.yml), [objetos](../.github/workflows/native-objects.yml), [console](../.github/workflows/native-console.yml) e [arquivos](../.github/workflows/native-fs.yml) exercitam o runtime nativo. |
| G10 e G14 | O [contrato 1.x](stability.md) identifica as superfícies estáveis, as experimentais e a política de migração. |
| G11–G12 | O [empacotamento](../.github/workflows/release.yml) compara dois arquivos Linux gerados em ambientes limpos, verifica o MSI instalado e a remoção, inspeciona o VSIX e confere SHA-256. |
| G13 | As [entradas inválidas da CLI](../tests/compiler/portable_cli.sh), os [casos negativos da VM](../conformance/runtime/invalid) e o [teste HTTP](../tests/native/http_health.sh) cobrem regressões específicas. O [servidor web](../.github/workflows/stage1-compiler-probe.yml) deve rejeitar acessos fora da pasta publicada, inclusive por links simbólicos. |
| G15 | A [verificação de publicação](../packaging/verify-release.sh) consulta os fluxos e as issues bloqueadoras no GitHub. |

## Como decidir sobre uma candidata

1. Confira a revisão testada e os resultados de cada fluxo. A [auditoria da 1.0](../.github/workflows/one-zero-readiness.yml) verifica a estrutura da integração contínua. A execução dos testes e a inspeção dos pacotes ficam nos fluxos da tabela.
2. Verifique os pacotes do mesmo commit, os diagnósticos e a cobertura dos critérios. Registre qualquer lacuna antes da promoção. Uma execução cancelada ou pendente deixa a evidência em aberto.
3. Resolva os bloqueios e confira as issues #36, #38 e #50 antes de criar a tag. O pull request e o disparo manual do fluxo `release.yml` geram artefatos de teste.
4. A publicação é reservada ao envio da tag `v1.0.0` em um commit da `main`. O fluxo confere se o commit pertence ao histórico da branch, exige os resultados da mesma referência e verifica novamente o destino da tag antes da publicação. Uma release existente é preservada.

A compatibilidade com a série 1.x e a homologação de um ambiente corporativo
têm escopos distintos. Consulte também a [avaliação para empresas](enterprise-readiness.md).
