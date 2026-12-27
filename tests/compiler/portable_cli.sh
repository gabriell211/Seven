#!/usr/bin/env bash
set -euo pipefail
root=$PWD
tmp=$(mktemp -d)
trap 'cd "$root" && rm -rf -- "$tmp"' EXIT
cp -R build/current-seven "$tmp/Seven test"
export PATH="$tmp/Seven test/bin:$PATH"
mkdir -p "$tmp/project/build" "$tmp/project/bin"
cd "$tmp/project"

# Untrusted project files must never replace the installed compiler or launcher.
for dir in . bin build; do
  for image in launcher stage2 webbuild webserve; do
    printf 'invalid' > "$dir/seven.$image.svbc"
  done
done
for file in .seven-run.svbc .seven-check.svbc; do printf 'keep' > "$file"; done
cat > 'first program.sev' <<'SEV'
modulo first
campo inicio() -> Num ::
  devolve 42
fecha
SEV

seven --version | grep -F 'Seven 1.0.0'
seven doctor
seven check 'first program.sev'
seven check 'first program.sev' &
pid=$!
status=0
seven run 'first program.sev' || status=$?
wait "$pid"
test "$status" = 42
test "$(cat .seven-run.svbc)" = keep
test "$(cat .seven-check.svbc)" = keep
printf ' \n' > empty.sev
printf 'pacote bad\n' > empty.pkg
printf 'SVBC' > truncated.svbc
printf 'SVBC\000\000\000\001\377\377\377\377' > oversized.svbc
reject() {
  local expected=$1 code=0
  shift
  seven "$@" > result.log 2>&1 || code=$?
  test "$code" = 1
  grep -F "$expected" result.log
}
cat > missing-operand.sev <<'SEV'
modulo missing_operand
campo inicio() -> Num ::
  devolve sys_num_mod(42)
fecha
SEV
reject 'missing syscall argument' run missing-operand.sev
reject SV-FONTE-VAZIA check empty.sev
reject SV-FONTE-VAZIA check empty.pkg
reject SV-FONTE-AUSENTE check missing.sev
reject 'truncated bytecode' truncated.svbc
reject 'invalid section length' oversized.svbc
mv "$tmp/Seven test/bin/seven.stage2.svbc" "$tmp/compiler.svbc"
reject 'cannot read bytecode' doctor
reject 'cannot read bytecode' check 'first program.sev'
