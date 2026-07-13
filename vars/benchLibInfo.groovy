// Real, callable global step so this padded library is still usable:
//   @Library('bench-test-lib') _
//   echo benchLibInfo()
// The 10,000 src/ classes alongside it are pure file-count padding for the
// shared-library load axis (STORAGE-OPTIONS.md §12.4) — they are checked out
// on every build that loads this library but are never referenced.
def call() {
    return 'bench-test-lib: padded shared library (src/ package tree = file-count load axis)'
}
