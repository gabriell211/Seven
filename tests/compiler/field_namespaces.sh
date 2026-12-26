#!/usr/bin/env bash
set -euo pipefail

host=build/genesis-host
if [[ ${RUNNER_OS:-} == Windows ]]; then host+=.exe; fi
stage2=build/seven.stage2.svbc
out=build/field-namespaces
mkdir -p "$out"

cat > "$out/a.sev" <<'EOF_SEV'
modulo a
campo codigo_a() -> Num ::
  devolve codigo()
fecha
campo codigo() -> Num ::
  devolve 20
fecha
EOF_SEV
cat > "$out/b.sev" <<'EOF_SEV'
modulo b
campo codigo_b() -> Num ::
  devolve codigo()
fecha
campo codigo() -> Num ::
  devolve 22
fecha
EOF_SEV
cat > "$out/main.sev" <<'EOF_SEV'
modulo app
usa a
usa b
campo inicio() -> Num ::
  devolve codigo_a() + codigo_b()
fecha
EOF_SEV
cat > "$out/qualified.sev" <<'EOF_SEV'
modulo app
usa a como esquerda
usa b como direita
campo inicio() -> Num ::
  devolve esquerda.codigo() + direita.codigo()
fecha
EOF_SEV
cat > "$out/ambiguous.sev" <<'EOF_SEV'
modulo app
usa a
usa b
campo inicio() -> Num ::
  devolve codigo()
fecha
EOF_SEV
cat > "$out/app.pkg" <<EOF_PKG
pacote field-namespaces
versao 1.0.0
criador Gabriel Barcelos
entrada app.inicio
alvo svbc
indice $out/app.sources
EOF_PKG

verify_module_order() {
  local first=$1 second=$2 entry result
  echo "Field resolution: $first, $second"
  for entry in main qualified; do
    printf '%s\n' "$out/$entry.sev" "$out/$first.sev" "$out/$second.sev" > "$out/app.sources"
    rm -f "$out/app.svbc"
    "$host" "$stage2" "$out/app.pkg" "$out/app.svbc"
    result=0
    "$host" "$out/app.svbc" || result=$?
    if [[ $result != 42 ]]; then
      echo "expected 20 + 22 = 42, got $result" >&2
      exit 1
    fi
  done

  printf '%s\n' "$out/ambiguous.sev" "$out/$first.sev" "$out/$second.sev" > "$out/app.sources"
  if "$host" "$stage2" "$out/app.pkg" "$out/ambiguous.svbc" > "$out/ambiguous.log" 2>&1; then
    echo 'unqualified call with two matching imports was accepted' >&2
    exit 1
  fi
  cat "$out/ambiguous.log"
  grep -Fq 'SV-USO-AMBIGUO' "$out/ambiguous.log"
}

verify_module_order a b
verify_module_order b a
