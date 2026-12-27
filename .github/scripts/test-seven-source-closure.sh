#!/usr/bin/env bash
set -euo pipefail

resolver=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/seven-source-closure.sh
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
cd "$scratch"
mkdir -p app std extra
printf 'modulo app.main\nusa std.one como um\ncampo inicio() -> Num ::\n devolve 0\nfecha\n' > app/main.sev
printf 'modulo std.one\nusa std.two\n' > std/one.sev
printf 'modulo std.two\nusa std.one\n' > std/two_part00.sev
printf 'modulo std.two\n  usa std.three\n' > std/two_part01.sev
printf 'modulo std.three\n' > std/three.sev
printf 'modulo std.prelude\n' > std/prelude.sev
printf 'modulo extra.unrelated\ncampo inicio() -> Num :: devolve 0 fecha\n' > extra/unrelated.sev
printf '%s\n' app/main.sev std/*.sev extra/unrelated.sev > all.sources

bash "$resolver" all.sources app/main.sev selected.sources std/prelude.sev
printf '%s\n' app/main.sev std/one.sev std/prelude.sev std/three.sev std/two_part00.sev std/two_part01.sev > expected.sources
cmp expected.sources selected.sources
LC_ALL=C sort -r all.sources > reverse.sources
bash "$resolver" reverse.sources app/main.sev again.sources std/prelude.sev
cmp selected.sources again.sources

reject_closure() {
  if bash "$resolver" all.sources app/main.sev rejected.sources 2> failure.log; then
    echo "accepted invalid source graph: $1" >&2
    exit 1
  fi
  grep -F "$1" failure.log
  test ! -e rejected.sources
}

printf 'modulo std.one\nusa std.missing\n' > std/one.sev
reject_closure 'unresolved import std.missing'
printf 'modulo std.one\nusa extra.unrelated\n' > std/one.sev
reject_closure 'unexpected campo inicio'
printf 'std/one.sev\n' >> all.sources
reject_closure 'duplicate source in index'
echo 'Seven source closure: passed'
