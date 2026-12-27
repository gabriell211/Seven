#!/usr/bin/env bash
set -euo pipefail

# Only the installed bundle and copied application sources are visible here.
root=$(cd "$1" && pwd)
origin=$PWD
smoke=$(mktemp -d "${TMPDIR:-/tmp}/seven smoke.XXXXXXXX")
trap 'cd "$origin" && rm -rf -- "$smoke"' EXIT
cp examples/web_dev.sev "$smoke/web.sev"
(
  cd "$root"
  sha256sum --check --strict --quiet SHA256SUMS
  grep -Fxq 'transition_seed nao' PROVENANCE
  grep -Fxq 'stage2_fixed_point sim' PROVENANCE
  digest=$(sha256sum bin/seven.stage2.svbc | cut -d' ' -f1)
  grep -Fxq "stage2_sha256 $digest" PROVENANCE
  grep -Fxq "stage2_self_sha256 $digest" PROVENANCE
)

cd "$smoke"
export PATH="$root/bin:$PATH"
case "$(command -v seven)" in
  "$root/bin/seven"|"$root/bin/seven.exe") ;;
  *) echo "Wrong Seven installation on PATH" >&2; exit 1 ;;
esac
cat > app.sev <<'EOF'
modulo smoke.app

usa std.base.texto

campo inicio() -> Num ::
  veja junta("se", "ven") == "seven" ::
    devolve 42
  fecha
  devolve 1
fecha
EOF

seven --version | tr -d '\r' | grep -Fx "Seven $SEVEN_VERSION"
seven doctor
seven check app.sev
seven build app.sev app.svbc
test "$(od -An -tx1 -N4 app.svbc | tr -d ' \n')" = '53564243'

expect_42() {
  local code=0
  "$@" || code=$?
  if test "$code" -ne 42; then
    echo "$* returned $code, expected 42" >&2
    exit 1
  fi
}
expect_42 seven run app.sev
expect_42 seven app.svbc
seven web build web.sev web
test -s web/seven.web.json
test "$(od -An -tx1 -N4 web/app.wasm | tr -d ' \n')" = '0061736d'
