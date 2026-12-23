# Algorithm — Team 4B (Final Implemented Pipeline)

> Updated 23 December 2026 to document the implementation used for the 15-case self-test and cross-test. This documentation update does not imply that the source code or experimental data were changed. The original baseline agreement is preserved separately in `docs/baseline_agreement.md`.

## 1. Objective and architecture

Estimate a stationary ground receiver's position from the Doppler shift of one LEO satellite pass. The algorithm consumes **public** challenge inputs only; the private `truth/` directory is used solely by the independent MATLAB evaluator.

```
case/input/iq.bin + input/meta.json
    -> Python Phase 1: src/algorithm/estimate_doppler.py
    -> case/output/doppler_estimates.csv

case/output/doppler_estimates.csv + input/ephemeris.csv + input/meta.json
    -> Python Phase 2: src/algorithm/estimate_position.py
    -> case/output/result.json

case/output/* + case/truth/* (private; evaluator only)
    -> MATLAB: src/evaluator/evaluate_all_4B.m
    -> case/output/metrics.json and evaluation summary CSV
```

## 2. Phase 1 — Doppler estimation

**Source:** `src/algorithm/estimate_doppler.py` (Python, NumPy, SciPy).

1. Read `input/meta.json` and the interleaved little-endian float32 `I,Q,I,Q,...` samples in `input/iq.bin`.
2. Process each approximately **0.5 s** Hann-windowed segment, with **1.0 s** hop at 8 kHz sample rate.
3. Coarse-search Doppler frequency and Doppler rate using a de-chirp bank and zero-padded FFT (`NFFT = 16384`). Track the previous window's Doppler rate to reduce subsequent searches.
4. Refine frequency and rate by maximizing coherent integration magnitude via **Nelder–Mead** optimization.
5. Output `output/doppler_estimates.csv` with columns `t_s,f_hat_hz,fdot_hzps,snr_db,used`.

Mathematical core for a local window:

\[
\hat f,\widehat{\dot f}=\arg\max_{f,\dot f}\left|\sum_n x[n]\,e^{-j2\pi(f t_n+\frac12\dot f\,t_n^2)}\right|.
\]

**Limitations:** A single tracked peak can be wrong in severe noise, scintillation, or multipath; no multi-satellite acquisition or signal demodulation is implemented.

## 3. Phase 2 — Receiver position estimation

**Source:** `src/algorithm/estimate_position.py` (Python, NumPy, SciPy).

1. Read the Doppler observations and the satellite ECEF position/velocity series from `input/ephemeris.csv`.
2. Interpolate satellite state vectors using cubic splines, including an iterative **light-time correction**.
3. Convert candidate WGS-84 geodetic coordinates to ECEF and calculate the predicted Doppler:

\[
f_{\rm pred}(t)=-\frac{f_c}{c}\,\mathbf v_{\rm sat}(t_{\rm tx})\cdot\frac{\mathbf r_{\rm sat}(t_{\rm tx})-\mathbf r_{\rm rx}}{\|\mathbf r_{\rm sat}(t_{\rm tx})-\mathbf r_{\rm rx}\|}.
\]

4. Minimize Doppler residuals using nonlinear least squares, with a constant frequency offset and linear clock term:

\[
\min_{\theta}\sum_k\big[f_{\rm pred}(t_k;\theta)+c_0+c_1\tilde t_k-\hat f_k\big]^2.
\]

Here, `c0` is referenced to the **midpoint of the observation period**, and `c1` multiplies normalized time; it is not directly an unscaled Hz/s drift.

**Modes**

| Mode | Position variables | Optimizer | Evaluation status |
|---|---|---|---|
| Default, fixed receiver height | latitude, longitude, `c0`, `c1` | Levenberg–Marquardt least squares | Used in the reported 15-case self-test/cross-test |
| `--3d` | latitude, longitude, height, `c0`, `c1` | Trust-region least squares | Implemented; not systematically validated on all 15 cases |
| `--robust` | As in selected mode | Additional `soft_l1` fit | Implemented; not a demonstrated correction for L3/L4 |

`result.json` in the current **source file** provides `success`, `lat_deg`, `lon_deg`, `h_m`, `ecef_m`, `df_hz`, `clock_rate_coef_hz`, `rms_hz`, `n_used`, `runtime_s`, `interface_version`, and `robust_mode`.

**Important interface distinction:** The source's `runtime_s` measures Phase 2 only. During the reported experiments, an external runner measured Phase 1 **plus** Phase 2 and updated the submitted result files. The source currently exports `rms_hz`, whereas the MATLAB evaluator expects `residual_rms_hz`; the evaluator therefore records `NaN` for that field unless a compatible result file is supplied. The `success` field reports solver convergence, **not** an accuracy pass/fail threshold.

## 4. Commands — run from repository root

Install Python dependencies:

```bash
python -m pip install -r requirements.txt
```

For a prepared challenge directory containing `input/iq.bin`, `input/ephemeris.csv`, and `input/meta.json`:

```bash
python src/algorithm/estimate_doppler.py /path/to/g4b_001_l0
python src/algorithm/estimate_position.py /path/to/g4b_001_l0
```

Optional modes, not part of the reported default-mode 15-case measurements:

```bash
python src/algorithm/estimate_position.py /path/to/g4b_001_l0 --robust
python src/algorithm/estimate_position.py /path/to/g4b_001_l0 --3d
```

The scripts use positional `sys.argv` arguments; they do **not** require an `argparse` command-line parser. Do not use the old, removed `check_input.py` or Python `evaluate.py` commands.

## 5. Validation and representative results

The project performed **15 cases per pairing** across L0–L4 (3 variants per level). Four pairings were organized: 4A algorithm/4A data, 4A algorithm/4B data, 4B algorithm/4A data, and 4B algorithm/4B data. Not every pairing's metric table is stored in this Git repository.

On **Team 4B data**, mean horizontal position error by level (metres):

| Level | Algorithm 4A on Data 4B | Algorithm 4B on Data 4B |
|---|---:|---:|
| L0 | 12.16 | 12.37 |
| L1 | 12.08 | 12.35 |
| L2 | 11.98 | 12.31 |
| L3 | 217.06 | 214.40 |
| L4 | 215.66 | 1306.50 |

The 4B self-test Doppler RMSE stayed around **0.047 Hz** across the levels, while positioning error rose at L3/L4. Reported **end-to-end** runtime for 4B self-test was roughly **3.83–4.07 s/case**, measured externally; do not interpret the `runtime_s` generated by an unwrapped Phase 2 execution as this end-to-end runtime.

## 6. Known limitations and next steps

- The generator's I/Q phase derivative and published instantaneous Doppler truth are not perfectly consistent. A small systematic Doppler mismatch can bias an otherwise converged position fit. Quantitative attribution of the entire baseline ~12 m error to that mismatch has **not** been established solely from these measurements.
- L3 perturbs **published ephemeris** while the signal follows the true orbit. Phase 2 does not explicitly estimate ephemeris bias.
- L4 adds ionospheric phase effects. Phase 2 does not include an independent ionosphere/VTEC model.
- The optional robust and full-3D modes require separate systematic testing.
- An integration cleanup should harmonize residual field names and end-to-end runtime semantics, but these changes were **not** applied to the source version corresponding to the reported runs.

For data-generation details, see `docs/DATA_GENERATOR.md`. For the original baseline agreement, see `docs/baseline_agreement.md`.
