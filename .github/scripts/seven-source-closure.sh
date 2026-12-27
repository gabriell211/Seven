#!/usr/bin/env bash
set -euo pipefail

if (( $# < 3 )); then
  echo 'usage: seven-source-closure.sh <all.sources> <entry.sev> <output.sources> [prelude.sev ...]' >&2
  exit 2
fi

source_index=$1
entry=$2
output=$3
shift 3
export LC_ALL=C
scratch=$(mktemp)
trap 'rm -f "$scratch"' EXIT

# Read the index once. A module may be split across multiple source files,
# each contributing its own imports. Cycles visit each module only once.
awk -v roots="$entry $*" '
  function fail(message) {
    print "seven-source-closure: " message > "/dev/stderr"
    failed = 1
    exit 1
  }
  /^[[:space:]]*(#|$)/ { next }
  {
    file = $1
    if (NF != 1 || file !~ /^([A-Za-z0-9_-]+\/)*[A-Za-z0-9_.-]+\.sev$/)
      fail("invalid source path: " $0)
    if (file in modules) fail("duplicate source in index: " file)
    module = ""
    while ((status = (getline line < file)) > 0) {
      sub(/^[[:space:]]+/, "", line)
      split(line, tokens)
      if (tokens[1] == "modulo") {
        if (module != "") fail("duplicate module declaration: " file)
        module = tokens[2]
      } else if (tokens[1] == "usa") {
        imports[file, ++counts[file]] = tokens[2]
      } else if (line ~ /^campo[[:space:]]+inicio[[:space:]]*\(/) {
        entries[file]++
      }
    }
    close(file)
    if (status < 0) fail("cannot read " file)
    if (module == "") fail("missing module declaration: " file)
    modules[file] = module
    members[module, ++sizes[module]] = file
  }
  END {
    if (failed) exit 1
    count = split(roots, root)
    for (i = 1; i <= count; i++) {
      if (!(root[i] in modules)) fail("source missing from index: " root[i])
      queue[++tail] = modules[root[i]]
    }
    if (entries[root[1]] != 1) fail("expected one campo inicio in " root[1])
    for (i = 1; i <= tail; i++) {
      module = queue[i]
      if (seen[module]++) continue
      for (j = 1; j <= sizes[module]; j++) {
        file = members[module, j]
        if (file != root[1] && entries[file]) fail("unexpected campo inicio in " file)
        print file
        for (k = 1; k <= counts[file]; k++) {
          dep = imports[file, k]
          if (!(dep in sizes)) fail("unresolved import " dep " in " file)
          queue[++tail] = dep
        }
      }
    }
  }
' "$source_index" | sort > "$scratch"

test -s "$scratch"
mv -f "$scratch" "$output"
