#!/usr/bin/env bash
# Rebuild this library from a clone of SAP/jenkins-library (Project Piper,
# Apache-2.0) for the shared-library LOAD AXIS (STORAGE-OPTIONS.md §12.4):
#   - real vars/ (192 steps) + src/ (59 classes) + resources/ (~138) from Piper
#   - plus N package-namespaced COPIES of Piper's src/ under src/_pad/copyN/
#     to reach a large, REALISTIC file count (real, varied, code-entropy content
#     — unlike synthetic padding, so it doesn't LZ4-compress away on FSx).
# The copies are unused classes (lazily compiled = never compiled), so they cost
# the CHECKOUT (the storage signal) without a controller compile/memory blowup.
#
# Usage:
#   git clone --depth 1 https://github.com/SAP/jenkins-library /tmp/piper
#   PIPER_SRC=/tmp/piper ./replicate-from-piper.sh 170
set -euo pipefail

COPIES="${1:-170}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PIPER="${PIPER_SRC:?set PIPER_SRC to a cloned SAP/jenkins-library checkout}"

# portable in-place sed (GNU vs BSD/macOS)
if sed --version >/dev/null 2>&1; then SED_INPLACE=(-i); else SED_INPLACE=(-i ''); fi

# real base (usable library)
rm -rf "${ROOT}/vars" "${ROOT}/src" "${ROOT}/resources"
cp -r "${PIPER}/vars"      "${ROOT}/vars"
cp -r "${PIPER}/src"       "${ROOT}/src"
cp -r "${PIPER}/resources" "${ROOT}/resources"
[ -f "${PIPER}/LICENSE" ] && cp "${PIPER}/LICENSE" "${ROOT}/LICENSE.piper"

# our own callable step (so pipelines have a known entry point)
cat > "${ROOT}/vars/benchLibInfo.groovy" <<'EOF'
// Real content derives from SAP/jenkins-library (Project Piper), Apache-2.0.
def call() { return 'bench-test-lib: real Piper content, replicated for file-count load axis' }
EOF

# padding: N copies of Piper's real src, each in a unique package namespace so
# fully-qualified class names don't collide across copies.
for c in $(seq 0 $((COPIES-1))); do
    d="${ROOT}/src/_pad/copy${c}"
    mkdir -p "${d}"
    cp -r "${PIPER}/src/." "${d}/"
    find "${d}" -name '*.groovy' -print0 \
      | xargs -0 sed "${SED_INPLACE[@]}" "s/^package /package pad.copy${c}./"
done

echo "Rebuilt from Piper: $(find "${ROOT}" -name '*.groovy' | wc -l | tr -d ' ') groovy files, $(du -sh "${ROOT}" | awk '{print $1}') on disk"
