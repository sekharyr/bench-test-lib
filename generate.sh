#!/usr/bin/env bash
# Generate a large Jenkins shared library for the shared-library LOAD AXIS
# (STORAGE-OPTIONS.md §12.4): many small .groovy files the controller must
# check out (and write into JENKINS_HOME) on every build that references it.
#
# Files go in src/ (a package tree), NOT vars/: every vars/*.groovy is
# registered as a global pipeline step at library load, so 10k of them would
# make the controller do 10k eager registrations. src/ classes are compiled
# lazily (only when referenced), so 10k UNUSED src classes cost the checkout
# (the storage signal) without the parse/compile/memory blowup. A handful of
# real vars/ files are kept so the library is still callable.
#
# Usage: ./generate.sh [count] [per_package]
#   ./generate.sh 10000 100     # 10,000 classes across 100 packages of 100
set -euo pipefail

COUNT="${1:-10000}"
PER_PKG="${2:-100}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${ROOT}/src/org/bench/pad"

rm -rf "${SRC}"
mkdir -p "${SRC}"

pkgs=$(( (COUNT + PER_PKG - 1) / PER_PKG ))
n=0
for p in $(seq 0 $(( pkgs - 1 ))); do
    pkg=$(printf "p%04d" "${p}")
    dir="${SRC}/${pkg}"
    mkdir -p "${dir}"
    for _ in $(seq 1 "${PER_PKG}"); do
        [ "${n}" -ge "${COUNT}" ] && break
        cls=$(printf "Pad%05d" "${n}")
        cat > "${dir}/${cls}.groovy" <<EOF
package org.bench.pad.${pkg}
// Auto-generated padding class #${n} — shared-library file-count load
// (STORAGE-OPTIONS.md §12.4). Not referenced by any pipeline; exists to be
// checked out into JENKINS_HOME on every build that loads this library.
class ${cls} implements Serializable {
    int id() { return ${n} }
    String tag() { return '${cls}' }
}
EOF
        n=$(( n + 1 ))
    done
done

echo "Generated ${n} src classes under ${SRC} (${pkgs} packages of up to ${PER_PKG})"
