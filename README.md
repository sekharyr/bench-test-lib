# bench-test-lib — padded Jenkins shared library (file-count load axis)

A deliberately large Jenkins shared library for the **shared-library load axis**
(see `STORAGE-OPTIONS.md` §12.4 in the benchmark repo): it forces the controller
to check out **10,000+ small `.groovy` files** into `JENKINS_HOME` on every build
that loads it, generating controller-side small-file write pressure that scales
with the job-sprawl / build-frequency axes.

## Contents
```
vars/benchLibInfo.groovy          # a real, callable step (so the library is usable)
src/org/bench/pad/p0000..p0099/   # 10,000 padding classes (100 packages x 100)
    PadNNNNN.groovy               #   trivial Serializable classes, never referenced
generate.sh                       # regenerate: ./generate.sh [count] [per_package]
```

**Why `src/`, not `vars/`:** every `vars/*.groovy` is registered as a global
pipeline step at library load, so 10k in `vars/` would make the controller do 10k
eager registrations. `src/` classes compile lazily (only when referenced), so 10k
*unused* classes cost the **checkout** (the storage signal we want) without a
parse/compile/memory blowup on the controller. Regenerate a different size with
`./generate.sh 20000 200`, etc.

## Use it as a shared library
1. Push this directory as **its own git repo** (it is a self-contained library —
   `vars/` and `src/` are at the repo root, as Jenkins expects):
   ```bash
   cd test-library
   git init && git add -A && git commit -m "bench-test-lib: 10k-file padded library"
   git remote add origin <your-new-repo-url>     # e.g. github.com/sekharyr/bench-test-lib
   git branch -M main && git push -u origin main
   ```
2. Configure it as a **Global Pipeline Library** (CJOC or per-controller):
   name `bench-test-lib`, SCM = that repo, default version `main`.
   **Disable the retrieval cache** (or reference a per-sweep tag) so every build
   re-checks-out all 10k files instead of reusing one cached copy — otherwise the
   axis is understated (§12.4).
3. Reference it from a benchmark pipeline:
   ```groovy
   @Library('bench-test-lib') _
   echo benchLibInfo()
   ```

## Notes
- ~39 MB on disk / 10,001 `.groovy` files. Kept OUT of the `cjoc-storage-benchmark`
  repo (see its `.gitignore`) so it doesn't bloat that repo — it lives as its own
  library repo.
- To sweep the axis at multiple sizes, generate + tag several versions
  (`lib-10000files`, `lib-20000files`, …) and reference `@Library('bench-test-lib@<tag>')`.
