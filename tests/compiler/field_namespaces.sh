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
  devolve ParteA
fecha
const ParteA: Num := 20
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
cat > "$out/mixed.sev" <<'EOF_SEV'
modulo app
usa b como direita
usa a
campo inicio() -> Num ::
  devolve codigo() + direita.codigo()
fecha
EOF_SEV
cat > "$out/reference.sev" <<'EOF_SEV'
modulo app
usa a como esquerda
usa b como direita
campo inicio() -> Num ::
  guarda primeiro := esquerda.codigo
  guarda segundo := direita.codigo_b
  devolve primeiro() + segundo()
fecha
EOF_SEV
cat > "$out/ambiguous_reference.sev" <<'EOF_SEV'
modulo app
usa a
usa b
campo inicio() -> Num ::
  guarda f := codigo
  devolve f()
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
  for entry in main qualified mixed reference; do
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

  for entry in ambiguous ambiguous_reference; do
    printf '%s\n' "$out/$entry.sev" "$out/$first.sev" "$out/$second.sev" > "$out/app.sources"
    if "$host" "$stage2" "$out/app.pkg" "$out/$entry.svbc" > "$out/$entry.log" 2>&1; then
      echo "unqualified reference with two matching imports was accepted ($entry)" >&2
      exit 1
    fi
    cat "$out/$entry.log"
    grep -Fq 'SV-USO-AMBIGUO' "$out/$entry.log"
  done
}

verify_module_order a b
verify_module_order b a

# Typed literal keys must distinguish text, numbers, bits and the empty string.
cat > "$out/literals.sev" <<'EOF_SEV'
modulo literals
const Repetido: Num := 42
const MesmoValor: Num := 42
campo inicio() -> Num ::
  guarda texto_numero := "42"
  guarda flag := sim
  veja texto_numero != texto(Repetido) :: devolve 1 fecha
  veja sys_texto_tamanho("") != 0 :: devolve 2 fecha
  veja flag != sim :: devolve 3 fecha
  veja MesmoValor != 42 :: devolve 4 fecha
  devolve Repetido
fecha
EOF_SEV
for build in first repeat; do
  "$host" "$stage2" "$out/literals.sev" "$out/$build.svbc"
done
cmp "$out/first.svbc" "$out/repeat.svbc"
result=0
"$host" "$out/first.svbc" || result=$?
test "$result" = 42
