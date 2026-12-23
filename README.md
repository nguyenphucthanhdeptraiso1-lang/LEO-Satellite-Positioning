# LEO Satellite Doppler Positioning — Team 4B

**Digital Signal Processing Project | December 2026**

This repository contains Team 4B's tested LEO satellite Doppler positioning pipeline: **MATLAB challenge data generator → Python Doppler estimator → Python receiver-position estimator → MATLAB evaluator**. The repository's `main` branch was reorganized after the original submission to make the final implementation easier to inspect; the original commit history is retained.

> **Important:** Reported 15-case experiments use the **default fixed-height (2D latitude/longitude) solver**. The optional `--3d` and `--robust` modes are implemented but not systematically evaluated in those results. Known model-consistency and output-interface limitations are documented below.

## 1. Problem and architecture

The aim is to estimate the position of a stationary ground receiver from Doppler observations of a passing Low Earth Orbit satellite. The estimator uses **complex baseband I/Q** and **published satellite ephemeris**, without accessing private reference answers.

```text
MATLAB: generate_challenges_4B.m
 ├─ PUBLIC:  input/iq.bin, input/ephemeris.csv, input/meta.json
 └─ PRIVATE: truth/ground_truth.json, truth/truth_doppler.csv
                      │
                      ▼
Python Phase 1: estimate_doppler.py
 └─ output/doppler_estimates.csv
                      │
                      ▼
Python Phase 2: estimate_position.py  (+ published ephemeris)
 └─ output/result.json
                      │
                      ▼
MATLAB: evaluate_all_4B.m  (+ PRIVATE truth)
 ├─ output/metrics.json per case
 └─ G4B_EVALUATION_SUMMARY.csv
```

**Public/private rule:** Ground truth and private generator parameters must not be supplied to an algorithm during blind cross-testing. The public input package is shared separately from truth.

## 2. Repository layout

```text
src/
├── algorithm/
│   ├── estimate_doppler.py          # Phase 1: I/Q → Doppler frequency estimates
│   └── estimate_position.py         # Phase 2: Doppler + ephemeris → position
├── data_generator/
│   └── generate_challenges_4B.m     # 15 cases, L0–L4
└── evaluator/
    └── evaluate_all_4B.m           # MATLAB evaluator for 4A-on-4B results

docs/                                # Existing agreements and technical notes
README.md
requirements.txt
AI_USAGE.md
.gitignore
```

Legacy 1D C++ programs, old simulation CSVs, and former Python evaluator have been removed from the cleaned working tree. They remain retrievable from Git history. Some historical documents in `docs/` may reference earlier file paths.

## 3. MATLAB challenge generator

**File:** `src/data_generator/generate_challenges_4B.m`

Baseline settings: carrier **137.5 MHz**, complex sampling rate **8 kHz**, nominal satellite height **550 km**, elevation mask **10°**, reference **C/N0 ≈ 49.03 dB-Hz**. The current script configures `levels_to_generate = 0:4` and `variants_to_generate = 1:3`: **15 cases** with cumulative impairments.

| Level | Added condition |
|---|---|
| L0 | Geometric Doppler + complex Gaussian noise |
| L1 | L0 + time-varying received amplitude |
| L2 | L1 + receiver clock frequency offset and drift |
| L3 | L2 + errors in the **published** ephemeris |
| L4 | L3 + simulated ionospheric phase effect |

Run the script using MATLAB Desktop or MATLAB Online (upload the `.m` file if needed). From a MATLAB session with the repository as current folder:

```matlab
run('src/data_generator/generate_challenges_4B.m')
```

The output root is `fullfile(pwd, 'G4B_CHALLENGE')`: it depends on the **current MATLAB working directory**. The script may overwrite files in that root, so generate into a fresh working directory when preserving evaluated data. Each case has a public `input/` and private `truth/`, with case IDs such as `g4b_001_l0`, `g4b_021_l1`, and `g4b_081_l4`.

## 4. Python algorithm

**Phase 1 — Doppler estimation:** `estimate_doppler.py` processes overlapping complex-I/Q windows with a **de-chirp bank and zero-padded FFT**, then fine-tunes Doppler frequency/rate by **Nelder–Mead coherent integration**. It writes `output/doppler_estimates.csv` with columns `t_s,f_hat_hz,fdot_hzps,snr_db,used`.

**Phase 2 — Position estimation:** `estimate_position.py` interpolates satellite state vectors with cubic splines, uses iterative **light-time correction**, predicts geometric Doppler, and fits receiver position plus clock-frequency offset/trend by **nonlinear least squares**. The geometric term uses an approaching-positive convention:

$$
f_D(t)=-\frac{f_c}{c}\,\mathbf v_{sat}(t_{tx})\cdot
\frac{\mathbf r_{sat}(t_{tx})-\mathbf r_{rx}}
{\|\mathbf r_{sat}(t_{tx})-\mathbf r_{rx}\|}.
$$

**Default mode** estimates latitude/longitude with a known receiver altitude. Optional `--3d` estimates altitude as well; optional `--robust` runs a robust refinement. The final 15-case results below used the **default** mode.

### Installation and commands

Python dependencies are listed in `requirements.txt` (`numpy`, `scipy`):

```bash
python3 -m pip install -r requirements.txt
```

Run commands from the repository root, always specifying the real case directory:

```bash
python3 src/algorithm/estimate_doppler.py /path/to/g4b_001_l0
python3 src/algorithm/estimate_position.py /path/to/g4b_001_l0

# Optional modes, not used for the reported 15-case results:
python3 src/algorithm/estimate_position.py /path/to/g4b_001_l0 --3d
python3 src/algorithm/estimate_position.py /path/to/g4b_001_l0 --robust
```

Both scripts use positional `sys.argv` arguments. Their no-argument fallback refers to an old `data/baseline/base_L0` path that is **not present in this cleaned repository**.

**Runtime caveat:** The `runtime_s` field written directly by `estimate_position.py` measures **Phase 2 only**. For the submitted experimental outputs, a separate execution wrapper measured and updated **Phase 1 + Phase 2 end-to-end runtime**. Do not compare these two timings as if they were defined identically.

## 5. MATLAB evaluator and metrics

**File:** `src/evaluator/evaluate_all_4B.m`

The checked-in evaluator was used for **Team 4A's algorithm on Team 4B's data**. It currently uses the fixed MATLAB Online path:

```matlab
root = '/MATLAB Drive/G4B_CHALLENGE';
```

It expects exactly 15 `g4b_*` case folders, each with truth and the corresponding returned algorithm outputs. It writes per-case `output/metrics.json` plus `G4B_EVALUATION_SUMMARY.csv` under that root. The 4B-on-4B self-evaluation used the **same metric definitions in a separate MATLAB workflow and folder layout**; this exact file is **not** a one-command evaluator for every test combination.

Definitions:

- **Doppler MAE/RMSE/bias:** compare valid (`used=1`) `f_hat_hz` estimates with `truth_doppler.csv` **`f_inst_hz`**, interpolated at the estimated timestamps.
- **Horizontal position error:** `sqrt(east_error_m² + north_error_m²)` in local ENU coordinates.
- **3D position error:** ECEF distance between estimated and true receiver positions.
- **`success`:** solver convergence status, **not** an accuracy PASS/FAIL decision.
- **Runtime:** the evaluator reads `runtime_s` from `result.json`; it does not time the algorithms itself.

**Field mismatch:** The Python Phase 2 code exports its curve-fit residual as `rms_hz`; this MATLAB evaluator reads `residual_rms_hz` when available. Without a separately normalized output, the residual metric is reported as unavailable (`NaN`). This is a documented interface limitation, not a fixed behavior.

## 6. Test design and results

Four algorithm/data combinations were involved in the exchange: **4A→4A** (4A self-test), **4A→4B** (4A algorithm on 4B challenges), **4B→4A** (4B algorithm on 4A challenges), and **4B→4B** (4B self-test).

The table below compares the **two implementations on Team 4B's 15 challenge cases**, grouped as the mean of three variants per level. It is **not** a full four-way results table.

| Level | 4A algorithm → 4B data: horizontal error (m) | 4B algorithm → 4B data: horizontal error (m) |
|---|---:|---:|
| L0 | 12.16 | 12.37 |
| L1 | 12.08 | 12.35 |
| L2 | 11.98 | 12.31 |
| L3 | 217.06 | 214.40 |
| L4 | 215.66 | 1306.50 |

On the **4B→4B** self-test, Doppler RMSE against published instantaneous-frequency truth was approximately **0.047 Hz** across levels. Measured total wall-clock runtime for Phase 1 + Phase 2 was approximately **3.83–4.07 seconds/case** in the reported environment.

**Interpretation:** On Team 4B data, both algorithms showed position errors around 12 m on L0–L2; errors increased at L3 when the public ephemeris was perturbed. The Team 4B default solver showed especially severe degradation on L4 because it did not explicitly model the ionospheric effect. Numerical optimizer success does not guarantee positional accuracy. The detailed 4B-on-4A and 4A-on-4A evaluation tables are not reproduced here, so no unsupported numerical comparison is claimed.

## 7. Known limitations

1. **I/Q–truth model consistency:** Cross-testing identified a small discrepancy between instantaneous frequency implied by synthesized I/Q phase, the separately generated published Doppler truth, and the prediction model. Differences of a few hundredths of a hertz may contribute to position bias; the exact contribution to each error has **not** been independently isolated and proven.
2. **Ephemeris and ionosphere:** The default solver treats published ephemeris as known and does not directly estimate ephemeris perturbations or an ionosphere state. Advanced-level positioning error can be large.
3. **Benchmark scope:** Reported results are fixed-height estimates. Robust and 3D modes have not been systematically benchmarked on these 15 cases.
4. **Output interface:** Curve-fit residual (`rms_hz` vs `residual_rms_hz`), clock-parameter naming, and Phase 2-only versus end-to-end runtime require consistent interpretation.
5. **MATLAB paths:** The generator writes beneath MATLAB `pwd`, while this evaluator hard-codes `/MATLAB Drive/G4B_CHALLENGE`. Paths should be adjusted carefully for another environment.

No retrospective claim is made that these problems were corrected in the originally evaluated model.

## 8. Future improvements

- Derive instantaneous-frequency truth from **the identical phase model** used to synthesize I/Q; verify consistency numerically before releasing cases.
- Add ephemeris-error-aware and ionosphere-aware estimation models.
- Benchmark `--robust` and `--3d` under the same evaluator across all challenges.
- Unify residual fields and end-to-end timing in one documented machine-readable interface.
- Parameterize the MATLAB evaluator and add reproducible automated regression tests.

## 9. Supporting documentation

See `docs/` for the existing technical notes, release checklist, and agreement with Team 4A; some are historical and may reference pre-cleanup paths. See `AI_USAGE.md` for the separate AI-use declaration. Original scripts and development artifacts remain accessible through Git history.
