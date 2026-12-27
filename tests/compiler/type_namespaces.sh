#!/usr/bin/env bash
set -euo pipefail

seven=${1:-build/current-seven/bin/seven}
mkdir -p build
dir=$(mktemp -d build/type-namespaces.XXXXXXXX)
trap 'rm -rf -- "$dir"' EXIT
cat > "$dir/left.sev" <<'EOF'
modulo sample.left
molde Registro ::
  valor: Num
fecha
campo cria() -> Registro ::
  devolve Registro { valor: 42 }
fecha
EOF
cat > "$dir/right.sev" <<'EOF'
modulo sample.right
molde Registro ::
  valor: Texto
fecha
campo cria() -> Registro ::
  devolve Registro { valor: "seven" }
fecha
EOF
cat > "$dir/app.sev" <<'EOF'
modulo sample.app
usa sample.left como esq
usa sample.right como dir
campo inicio() -> Num ::
  guarda primeiro: esq.Registro := esq.cria()
  guarda segundo: dir.Registro := dir.cria()
  veja segundo.valor == "seven" ::
    devolve primeiro.valor
  fecha
  devolve 1
fecha
EOF
cat > "$dir/test.pkg" <<EOF
pacote type-namespaces
versao 1.0.0
criador Seven
entrada sample.app.inicio
alvo svbc
indice $dir/test.sources
EOF

reject() {
  local status=0
  "$seven" check "$dir/test.pkg" > "$dir/log" 2>&1 || status=$?
  if [[ $status != 1 ]] || ! grep -F "$1" "$dir/log"; then
    cat "$dir/log" >&2
    echo "Expected $1, got status $status" >&2
    exit 1
  fi
}

# The same short names must resolve identically in either source order.
for order in left right; do
  other=left
  if [[ $order == left ]]; then other=right; fi
  printf '%s\n' "$dir/$order.sev" "$dir/$other.sev" "$dir/app.sev" > "$dir/test.sources"
  "$seven" check "$dir/test.pkg"
  status=0
  "$seven" run "$dir/test.pkg" || status=$?
  test "$status" -eq 42
done

cp "$dir/app.sev" "$dir/valid.sev"
cat > "$dir/app.sev" <<'EOF'
modulo sample.app
usa sample.left
usa sample.right como dir
campo inicio() -> Num ::
  guarda dir: Registro := Registro { valor: 42 }
  devolve dir.valor
fecha
EOF
"$seven" check "$dir/test.pkg"
status=0
"$seven" run "$dir/test.pkg" || status=$?
test "$status" -eq 42

sed 's/primeiro: esq.Registro/primeiro: dir.Registro/' "$dir/valid.sev" > "$dir/app.sev"
reject SV-TIPO-INCOMPATIVEL
sed 's/devolve primeiro.valor/devolve segundo.valor/' "$dir/valid.sev" > "$dir/app.sev"
reject SV-TIPO-INCOMPATIVEL
cat > "$dir/app.sev" <<'EOF'
modulo sample.app
usa sample.left
usa sample.right
campo recebe(registro: Registro) -> Num ::
  devolve 1
fecha
campo inicio() -> Num ::
  devolve 0
fecha
EOF
reject SV-TIPO-AMBIGUO
cp "$dir/valid.sev" "$dir/app.sev"
cat > "$dir/duplicate.sev" <<'EOF'
modulo sample.left
molde Registro ::
  codigo: Num
fecha
EOF
printf '%s\n' "$dir/duplicate.sev" >> "$dir/test.sources"
reject SV-TIPO-DUPLICADO
cat > "$dir/duplicate.sev" <<'EOF'
modulo sample.left
molde Outro ::
  codigo: Num
  codigo: Num
fecha
EOF
reject SV-TIPO-MEMBRO-DUPLICADO
