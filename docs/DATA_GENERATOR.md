# Data Generator — Team 4B (15-Case L0–L4 Implementation)

> Updated 23 December 2026. This document describes the actual MATLAB generator that produced the evaluation challenges. It replaces the obsolete description of a separate L0 generator and one combined L1–L4 case. **The generator source is unchanged.**

## 1. Implemented source and outputs

- **Source:** `src/data_generator/generate_challenges_4B.m` (MATLAB; also executed in MATLAB Online).
- **Purpose:** Generate 15 synthetic LEO Doppler-positioning challenges: **five cumulative levels**, **three variants per level**.
- **Root output:** `G4B_CHALLENGE/` under MATLAB's current working directory (`pwd`).
- **Case IDs:** `g4b_001_l0`–`g4b_003_l0`, `g4b_021_l1`–`g4b_023_l1`, `g4b_041_l2`–`g4b_043_l2`, `g4b_061_l3`–`g4b_063_l3`, and `g4b_081_l4`–`g4b_083_l4`.

The script sets:

```matlab
levels_to_generate = 0:4;
variants_to_generate = 1:3;
root_dir = fullfile(pwd, 'G4B_CHALLENGE');
```

Each case supplies public input and private reference truth:

```text
G4B_CHALLENGE/
├── manifest_public.csv
├── g4b_001_l0/
│   ├── input/
│   │   ├── iq.bin                 # complex baseband I/Q: interleaved little-endian float32
│   │   ├── ephemeris.csv         # published satellite state vectors in ECEF
│   │   └── meta.json             # sample/carrier frequency, receiver prior and interface metadata
│   └── truth/                    # private evaluation reference; NOT algorithm input
│       ├── ground_truth.json
│       ├── truth_doppler.csv
│       └── true_ephemeris.csv
└── ... (14 other case directories)
```

The algorithm creates `output/doppler_estimates.csv` and `output/result.json`. The separate MATLAB evaluator creates `output/metrics.json` and a summary CSV.

**Sharing policy:** The public challenge package for a blind exchange contains public inputs, interface information and manifest, **not** truth. After cross-testing concludes, code can be published with an explicit statement that publicly shared source parameters are no longer secret; still do not upload private truth datasets inadvertently.

## 2. Baseline physical and signal model

| Parameter | Generator configuration |
|---|---|
| Carrier frequency | `137.5e6` Hz |
| I/Q sampling rate | `8000` samples/s |
| Nominal LEO altitude | `550000` m |
| Earth model | WGS-84 |
| Earth rotation | `7.2921159e-5` rad/s |
| Elevation mask | `10` degrees |
| Reference C/N0 at closest approach | `49.03089986991944` dB-Hz |

A circular orbit is propagated through ECI and converted to Earth-fixed coordinates. Light-time iteration uses `tau ≈ range/c`. The generator synthesizes complex samples from geometric range phase, optional clock/ionosphere phase, variable amplitude and complex Gaussian noise:

\[
x(t)=A(t)e^{j[\phi_D(t)+\phi_{\rm clk}(t)+\phi_{\rm iono}(t)]}+w(t),
\qquad \phi_D(t)=-2\pi\frac{f_c}{c}[\rho(t)-\rho(0)].
\]

A separate analytical Doppler calculation contributes to `truth_doppler.csv`, with `f_D_hz` for geometric Doppler and `f_inst_hz` including clock and ionosphere terms.

## 3. Cumulative levels

| Level | Added effect | Application |
|---|---|---|
| **L0** | Baseline orbit geometry + complex Gaussian noise | I/Q and reference truth |
| **L1** | Range-dependent amplitude | I/Q amplitude |
| **L2** | Frequency offset and clock drift | I/Q phase and instantaneous truth |
| **L3** | Radial / in-track / cross-track (RIC) ephemeris perturbation | **Published** ephemeris; I/Q retains true orbit |
| **L4** | Thin-shell ionospheric phase perturbation | I/Q and instantaneous truth |

Effects are **cumulative** (for example L4 contains the effects enabled in earlier levels). Each level has three variants with distinct realizations/parameters. L3 makes the public orbit inconsistent with the true orbit used to form the received signal by design.

## 4. How to generate the challenge cases

Open MATLAB Desktop or MATLAB Online and make the working directory the folder in which you want `G4B_CHALLENGE/` to be created. Ensure `generate_challenges_4B.m` is accessible, then execute:

```matlab
run('generate_challenges_4B.m')
```

Alternatively, use a full path to the `.m` source if it is not in the current MATLAB directory. **Do not run `generate_challenge.m` or `generate_baseline.m`; those are removed legacy files.**

After generation, inspect:

```matlab
root = fullfile(pwd, 'G4B_CHALLENGE');
dir(fullfile(root, 'g4b_*'))
readtable(fullfile(root, 'manifest_public.csv'))
```

For each case, expected I/Q binary size is **8 bytes × `num_samples`** (float32 real + float32 imaginary), and ephemeris timestamp ordering must be consistent with the algorithm interface. Generator output is substantial; it is not checked into this repository.

## 5. Evaluator and metrics

The MATLAB evaluator source is `src/evaluator/evaluate_all_4B.m`. The specific saved version reads `/MATLAB Drive/G4B_CHALLENGE` and was used for **4A algorithm × 4B data** evaluation. It uses private `truth/` data and estimates, calculates Doppler error against `truth_doppler.csv:f_inst_hz`, computes ECEF/ENU position error, writes per-case `metrics.json`, and exports `G4B_EVALUATION_SUMMARY.csv`.

This evaluator **does not execute the Python algorithm** or measure runtime. It reads `runtime_s` already present in `result.json`. Evaluating 4B self-test outputs stored elsewhere required a separate evaluation setup; the current file should not be presented as a one-command evaluator for all four pairings.

## 6. Known consistency issue and limitations

**Known issue discovered during cross-test:** the Doppler frequency implied by differentiating the generated I/Q phase is not identical to the analytical Doppler `f_inst_hz` in the reference file. Light-time/range differentiation is one plausible technical mechanism, but the precise contribution to observed position bias still needs independent numerical verification. Do **not** silently alter the generator formula and then claim that it produced the original 15 datasets.

Other limitations include a simplified orbital/propagation model, approximate thin-shell ionosphere, and lack of real RF acquisition or multiple satellites. The data are synthetic, not recordings from a physical satellite receiver.

For implementation and positioning details, see `docs/ALGORITHM.md`; the historical agreed baseline remains in `docs/baseline_agreement.md`.
