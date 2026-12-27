#!/usr/bin/env bash
set -euo pipefail

host=build/genesis-host
if [[ ${RUNNER_OS:-} == Windows ]]; then host+=.exe; fi
stage2=build/seven.stage2.svbc
cmp "$stage2" build/seven.stage2.self.svbc
out=build/packages
mkdir -p "$out"

# Indexed packages bypass fonte_carrega_preludio in compiler/source.sev.
prelude=(std/base/{lista,resultado,talvez,mapa,texto}.sev std/mem/bytes.sev)
compile_package() {
  local entry=$1 name=$2 module=$3 base="$out/seven-$2"
  bash .github/scripts/seven-source-closure.sh seven.sources "$entry" "$base.sources" "${prelude[@]}"
  if grep -q '^compiler0/' "$base.sources"; then
    echo "bootstrap compiler unexpectedly included in $name" >&2
    exit 1
  fi
  echo "$name: $(wc -l < "$base.sources") sources"
  cat > "$base.pkg" <<EOF_PKG
pacote seven-$name
versao 1.0.0
criador Gabriel Barcelos
entrada $module.inicio
alvo svbc
indice $base.sources
EOF_PKG
  rm -f "$base.svbc"
  "$host" "$stage2" "$base.pkg" "$base.svbc"
  test "$(od -An -tx1 -N8 "$base.svbc" | tr -d ' \n')" = 5356424300000001
}

compile_package compiler/seven.sev cli seven.compiler
compile_package runtime/host/seven.sev host seven.runtime.host
compile_package runtime/launcher/seven.sev launcher seven.runtime.launcher
compile_package runtime/installer/seven.sev installer seven.runtime.installer

# Explicit image paths exercise compiler/toolchain/cli.sev, not the host dispatch.
cli=("$host" "$out/seven-cli.svbc")
"${cli[@]}" --version | grep -F 'Seven 1.0.0'
"${cli[@]}" doctor
"${cli[@]}" check examples/hello.sev
"${cli[@]}" check conformance/valid/forward_types.sev
"${cli[@]}" check conformance/valid/frontend_effect_explicit.sev
expect_diagnostic() {
  local file=$1 expected=$2
  if "${cli[@]}" check "$file" > "$out/invalid.log" 2>&1; then
    echo "accepted an invalid source: $file" >&2
    exit 1
  fi
  cat "$out/invalid.log"
  grep -Fq "$expected" "$out/invalid.log"
}
expect_diagnostic conformance/invalid/unknown_name.sev SV-NOME-INEXISTENTE
expect_diagnostic conformance/invalid/duplicate_type.sev SV-TIPO-DUPLICADO
expect_diagnostic conformance/invalid/frontend_effect_leak.sev SV-EFEITO-VAZOU

cat > "$out/proof.sev" <<'EOF_SEV'
modulo proof
campo inicio() -> Num ::
  devolve 42
fecha
EOF_SEV
"${cli[@]}" build "$out/proof.sev" "$out/proof.svbc"
expect_42() {
  local result=0
  "$@" || result=$?
  if [[ $result != 42 ]]; then
    echo "expected exit code 42, received $result" >&2
    exit 1
  fi
}
expect_42 "$host" "$out/proof.svbc"
expect_42 "${cli[@]}" run "$out/proof.sev"
"${cli[@]}" web build examples/web_dev.sev "$out/web"
test "$(od -An -tx1 -N4 "$out/web/app.wasm" | tr -d ' \n')" = 0061736d
