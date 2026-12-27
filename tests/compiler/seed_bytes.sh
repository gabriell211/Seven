#!/usr/bin/env bash
set -euo pipefail

seven=${1:-build/current-seven/bin/seven}
seven0=${2:-build/seven0.svbc}
mkdir -p build
dir=$(mktemp -d build/seed-bytes.XXXXXXXX)
trap 'rm -rf -- "$dir"' EXIT

# Include both zero bytes and 0xff in the constant table of the emitted image.
cat > "$dir/input.sev" <<'EOF_SEV'
modulo seed_input
campo inicio() -> Num ::
  devolve 65535 - 65493
fecha
EOF_SEV

cat > "$dir/runner.sev" <<EOF_SEV
modulo seed_bytes
usa seven.runtime.seed.runner
campo inicio() -> Num toca disco, terminal ::
  devolve roda_seed_compilacao("seed/genesis.svhex", "$dir/input.sev", "$dir/output.svbc")
fecha
EOF_SEV

"$seven" run "$dir/runner.sev"
"$seven" "$seven0" "$dir/input.sev" "$dir/reference.svbc"
cmp "$dir/reference.svbc" "$dir/output.svbc"
test "$(od -An -tx1 -N8 "$dir/output.svbc" | tr -d ' \n')" = 5356423000000001
status=0
"$seven" "$dir/output.svbc" || status=$?
if [[ $status != 42 ]]; then
  echo "expected SVB0 exit code 42, got $status" >&2
  exit 1
fi
echo 'SVS0 and Seven-0 produced identical, executable SVB0 images'
