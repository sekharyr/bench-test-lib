# bench-test-lib — large REAL Jenkins shared library (file-count load axis)

A large Jenkins shared library built from **real** open-source content for the
**shared-library load axis** (`STORAGE-OPTIONS.md` §12.4): it forces the controller
to check out **~10,000 `.groovy` files** into `JENKINS_HOME` on every build that
loads it.

## Source of the content
Derived from **[SAP/jenkins-library](https://github.com/SAP/jenkins-library)**
(Project Piper), **Apache-2.0** — see `LICENSE.piper`. Piper is a genuine, large,
actively-maintained enterprise shared library (192 `vars/` steps, 59 `src/`
classes, ~138 `resources/`), so the files have **real code entropy** — unlike
synthetic padding, they don't compress away under FSx's LZ4, keeping the
EBS/EFS/FSx comparison fair.

## Contents
```
vars/                     # 192 real Piper steps + benchLibInfo (a known entry point)
src/com/sap/piper/...     # 59 real Piper classes
src/_pad/copy0..copy169/  # 170 package-namespaced COPIES of Piper's src/ (real code)
resources/                # ~138 real Piper resources (yaml/templates)
replicate-from-piper.sh   # regenerate: PIPER_SRC=/path/to/piper ./replicate-from-piper.sh [copies]
LICENSE.piper             # Apache-2.0 (Piper)
```
Total: **~10,282 `.groovy` files, ~58 MB**. The `src/_pad` copies each live in a
unique package (`pad.copyN.com.sap.piper.*`) so class names don't collide; they're
never referenced (lazily compiled = never compiled), so they cost the **checkout**
(the storage signal) without a controller compile/memory blowup.

## Regenerate / resize
```bash
git clone --depth 1 https://github.com/SAP/jenkins-library /tmp/piper
PIPER_SRC=/tmp/piper ./replicate-from-piper.sh 170     # 170 copies ~= 10k files; raise for more
```

## Use it as a shared library
1. Push this directory as **its own git repo** (`vars/`, `src/`, `resources/` are at
   the repo root, as Jenkins expects):
   ```bash
   git remote add origin <your-new-repo-url>
   git branch -M main && git push -u origin main
   ```
2. Configure as a **Global Pipeline Library** `bench-test-lib` (CJOC/per-controller),
   SCM = that repo, default version `main`. **Disable the retrieval cache** (or use
   per-sweep tags) so every build re-checks-out all ~10k files (else the axis is
   understated — §12.4).
3. Load it alongside the real benchmark library:
   ```groovy
   @Library(['cjoc-storage-benchmark', 'bench-test-lib']) _
   echo benchLibInfo()
   ```

## Notes
- Kept OUT of the `cjoc-storage-benchmark` repo (its `.gitignore` ignores `test-library/`)
  so it doesn't bloat that repo — it lives as its own library repo.
- Because it includes real Piper `vars/` (192 steps), loading the library registers
  those steps — realistic, but if you want a pure checkout-only load with minimal
  registration, trim `vars/` down (keep `benchLibInfo`) and rely on `src/` for the count.
