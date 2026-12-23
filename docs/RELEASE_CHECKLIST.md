# Release & Reproducibility Checklist — Team 4B

**Documentation update:** 23 December 2026, after the original 18 December 2026 code deadline. This is a transparent repository cleanup, **not** a claim that updated files were committed before the deadline. Existing Git history remains intact.

## A. Implemented source files

- [x] Phase 1 Python source: `src/algorithm/estimate_doppler.py`.
- [x] Phase 2 Python source: `src/algorithm/estimate_position.py`.
- [x] MATLAB 15-case L0–L4 generator: `src/data_generator/generate_challenges_4B.m`.
- [x] MATLAB 4A-on-4B evaluator: `src/evaluator/evaluate_all_4B.m`.
- [x] Python requirements: `numpy`, `scipy` in `requirements.txt`.
- [x] Historical baseline agreement preserved: `docs/baseline_agreement.md`.
- [x] Legacy C++/old STFT generator/Python evaluator removed from the **working main branch** (prior Git history retained).

## B. Test evidence and meaning

- [x] 15 Team 4B data cases generated (L0–L4, three variants each).
- [x] Algorithm 4B run on all 15 Team 4B cases (self-test).
- [x] Algorithm 4A run on all 15 Team 4B cases (cross-test).
- [x] Algorithm 4B run on all 15 Team 4A cases (cross-test).
- [ ] Include the 4A-on-4A summary in the repository **only if** authorized, obtained, and appropriate for public sharing.
- [x] End-to-end runtime captured by an external runner during testing, rather than by the Phase 2 script alone.
- [x] Known I/Q phase versus ground-truth Doppler discrepancy documented.
- [ ] Verify that all four paired summary tables and corresponding evidence have accessible, authorized archival locations outside the public code repository.
- [ ] Verify optional `--3d` and `--robust` modes separately if reporting performance claims for those modes.

## C. Reproduction and interfaces

- [x] README updated to distinguish Python algorithm stages from MATLAB evaluation.
- [x] MATLAB evaluator documented as reading case files from a configured folder; its current source targets 4A-on-4B results.
- [ ] Verify a clean run of Phase 1 and Phase 2 using the *new repository layout* on at least one nonprivate case.
- [ ] Harmonize `rms_hz` versus `residual_rms_hz` in a **future version**, or document current difference (documented; code unchanged).
- [ ] Harmonize end-to-end `runtime_s` with command-line execution in a **future version**, or use the measured external runner (current experiment used runner).
- [ ] Confirm all public paths and filenames in docs match actual tracked files.

## D. GitHub hygiene and release

- [x] Create local rollback branch `backup-before-final-cleanup` before cleanup.
- [ ] Inspect staged deletions and new files with `git status` / `git diff --cached`.
- [ ] Confirm no large data, `truth/`, secrets or temporary scripts are staged; inspect `git status` and `git diff --cached --name-only`.
- [ ] Ensure accidental `.DS_Store` files and local scripts do not enter the commit.
- [ ] Inspect `README.md`, `docs/ALGORITHM.md`, `docs/DATA_GENERATOR.md` and links from `index.html` for obsolete paths.
- [ ] Commit updated sources and docs to `main` with a truthful post-deadline message.
- [ ] Push `main` and verify the resulting file tree and commit hash on GitHub.
- [ ] Inform instructor that this is a **post-deadline repository cleanup** if the submission rules require disclosure.

## Notes

- `success=true` in result output means solver convergence, **not** position accuracy PASS.
- The default evaluated positioning mode uses known height; full 3D is implemented as an optional mode.
- Do not rewrite commit timestamps or alter source/data retrospectively to make experimental evidence appear earlier or cleaner than it was.
