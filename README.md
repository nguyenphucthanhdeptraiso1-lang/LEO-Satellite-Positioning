# LEO Satellite Positioning — Team 4B | Final code submission 18/12/2026

**Open `index.html` in a browser to explore the static educational website.** Technical deliverables: `docs/BASELINE_AGREEMENT.md`, `docs/DATA_GENERATOR.md`, `docs/ALGORITHM.md`. For instructions on committing to your existing GitHub repository, see `README_SUBMISSION_18_12.md`. Poster A3 is due separately by 23/12/2026.

**Privacy and verification:** Never publish blind-challenge truth or `private_challenge_config.json`. Baseline L0 was verified with the supplied samples; full L1–L4 challenge has been generated in MATLAB Online in the conversation but its end-to-end algorithm accuracy remains unverified. `--robust` is optional, not a complete L3/L4 correction.

---

# LEO Satellite Doppler Estimation and 3D Receiver Positioning

A Digital Signal Processing (DSP) project implementing a **3D Low Earth Orbit (LEO) satellite Doppler positioning system** compliant with the common **Interface v0.1-draft**, using **MATLAB** for synthetic I/Q signal generation and **Python** for two-stage Doppler estimation, 3D WGS-84 nonlinear least-squares positioning, and accuracy evaluation.

---

## 1. Project Overview

This project investigates how time-varying Doppler frequency shifts from a moving LEO satellite can be used to estimate the three-dimensional geographic coordinates $(\text{latitude}, \text{longitude}, \text{height})$ of a stationary ground receiver without conventional GNSS signals.

The processing pipeline consists of four modular stages:

1. **MATLAB Data Generation (`src/data_generator/`):** Simulate a 3D circular LEO orbit in the rotating Earth-Centered, Earth-Fixed (ECEF) WGS-84 frame, compute light-time propagation delays, and synthesize continuous-phase complex baseband I/Q samples (`iq.bin`) alongside satellite ephemeris (`ephemeris.csv`) and metadata (`meta.json`).
2. **Phase 1 – Doppler Estimation (`src/algorithm/estimate_doppler.py`):** Apply a two-stage **2D De-chirp FFT + Coherent Integration Optimization** over sliding windows to accurately track both Doppler frequency $\hat{f}(t)$ and Doppler rate $\dot{f}(t)$ throughout the entire satellite pass.
3. **Phase 2 – 3D Receiver Positioning (`src/algorithm/estimate_position.py`):** Interpolate satellite state vectors using Cubic Splines and solve a **Nonlinear Least-Squares (NLS)** optimization problem in WGS-84 coordinates (supporting both fixed-altitude 2D baseline mode and full 3D `(lat, lon, h)` estimation with clock bias/drift compensation).
4. **Python Evaluation (`src/evaluator/evaluate.py`):** Validate output formats and compute Doppler MAE/RMSE, local East-North-Up (ENU) horizontal error, and 3D ECEF positioning error against ground truth.

---

## 2. Baseline Simulation Parameters (Level L0)

| Parameter | Value | Description |
| :--- | :--- | :--- |
| **Interface Version** | `0.1-draft` | Standardized cross-team file interface |
| **Carrier Frequency ($f_c$)** | `137.5 MHz` | VHF LEO downlink band (e.g., Orbcomm/NOAA) |
| **Sampling Rate ($f_s$)** | `8,000 Hz` | Complex baseband I/Q (`float32` interleaved) |
| **Orbit Geometry** | Circular 3D, ECEF | Altitude `550 km`, inclination `53°`, rotating Earth ($\omega_E$) |
| **Satellite Speed** | `7,589 m/s` | Orbital period $\approx 95.5\text{ min}$ |
| **Observation Pass** | Elevation mask `10°` | Full visible pass ($\approx 489.75\text{ s}$, `3,917,975` samples, $\text{el}_{\max} \approx 60^\circ$) |
| **Signal Strength ($C/N_0$)** | `49.03 dB-Hz` | Equivalent to `10 dB` SNR across the `8 kHz` sampling bandwidth at TCA |
| **True Receiver Position** | `21.0285°N, 105.8542°E, 0.0 m` | Stationary ground station (Hanoi, WGS-84) |
| **Prior Search Region** | Radius `50 km` | Coarse initial guess (`21.1749°N, 105.7221°E`) to resolve mirror ambiguity |
| **DSP Window / Hop** | `0.5 s` (`4,000` samples) / `1.0 s` | `490` overlapping sliding windows, `NFFT = 16,384` |

---

## 3. Repository Structure

```text
.
├── GROUP_INFO.md                     # Team members, roles, and interface version
├── AI_USAGE.md                       # AI usage declaration and verification
                                      log
├── README.md                         # Project documentation and run
                                      instructions
├── configs/
│   └── project.yaml                  # Project configuration
├── docs/
│   ├── data-model.md                 # Physical & signal mathematical models
│   ├── interface.md                  # Input/output file specifications
                                      (v0.1-draft)
│   └── usage.md                      # Detailed usage guide
├── src/
│   ├── data_generator/
│   │   └── baseline/
│   │       └── generate_baseline.m   # MATLAB 3D LEO orbit & complex I/Q
                                      generator
│   ├── algorithm/
│   │   ├── check_input.py            # Input data & binary I/Q sanity
                                      checker
│   │   ├── estimate_doppler.py       # Phase 1: 2D De-chirp FFT Doppler
                                      tracker
│   │   └── estimate_position.py      # Phase 2: 3D WGS-84 NLS receiver
                                      positioner
│   └── evaluator/
│       └── evaluate.py               # Metrics evaluator (Doppler & ENU/3D errors)
├── data/
│   ├── baseline/
│   │   └── base_L0/                  # Standard L0 baseline dataset (input/truth/output)
│   ├── advanced/                     # Team-generated advanced datasets (L1–L4)
│   └── tests/
│       └── sim_L0/                   # Synthetic test cases generated via MATLAB
├── reports/                          # Technical report and appendices
├── slides/                           # Presentation slides
├── logs/
│   ├── meetings/                     # Team meeting minutes
│   └── work/                         # Individual and team work logs
└── artifacts/                        # Plots, run outputs, and verification
                                      evidence
```

## Challenge data for other teams

Challenge datasets must be uploaded to the shared [Google Drive folder](https://drive.google.com/drive/folders/1ITuDtuFODzus5bAaQVihR5sXhCHIapS5?usp=sharing).

Inside that shared folder, use the following structure:
```text
Projects/
└── Project-1/
    ├── Team-01/
    ├── Team-02/
    ├── Team-03/
    └── ...
```

Each team must:

1. Create one folder named `Team-xx` inside `Projects/Project-1/`.
2. Upload its challenge datasets into that team folder.
3. Keep the folder name consistent with the team ID in `GROUP_INFO.md`.
4. Include a short `README.md` or `manifest` describing each dataset, its configuration, its expected format, and the reason why the simulated cases are realistic.
5. Do not upload passwords, tokens, personal data, or unrelated files.

The repository should contain the generator and documentation for the challenge data; the shared Drive folder stores the data files used to challenge the other teams.

## Important rules

- Do not commit passwords, tokens, personal data, or local environment files.
- Every important simulated dataset must have a description and justification in the documentation.
- Commits do not replace work logs. Logs should record what was tried, what happened, and what decisions were made.
- Every component must include instructions for reproducing its results.
- Ask the instructor before using Git LFS or external storage for large files.

## 4. Methodology

### 4.1 3D Orbit & Continuous-Phase Signal Generation

Satellite position $\mathbf{r}_{\text{sat}}(t)$ and velocity $\mathbf{v}_{\text{sat}}(t)$ are propagated along a 3D circular orbit and transformed into the rotating ECEF frame. Accounting for light-time propagation delay $\tau = \|\mathbf{r}_{\text{sat}}(t_{\text{rx}} - \tau) - \mathbf{r}_{\text{rx}}\|_2 / c$, the instantaneous Doppler frequency follows the approaching-positive convention:

$$
f_D(t_{\text{rx}}) = -\frac{f_c}{c} \frac{\mathbf{v}_{\text{sat}}(t_{\text{tx}}) \cdot \left(\mathbf{r}_{\text{sat}}(t_{\text{tx}}) - \mathbf{r}_{\text{rx}}\right)}{\left\|\mathbf{r}_{\text{sat}}(t_{\text{tx}}) - \mathbf{r}_{\text{rx}}\right\|_2}
$$

Complex baseband samples $x[n] = \exp(j\phi[n]) + w[n]$ are synthesized using continuous accumulated phase $\phi(t) = -2\pi\frac{f_c}{c}[R(t) - R(0)]$ and additive white complex Gaussian noise $w[n] \sim \mathcal{CN}(0, N_0 f_s)$.

### 4.2 Phase 1 – Two-Stage De-chirp FFT Doppler Estimation

Near the Time of Closest Approach (TCA), the Doppler rate reaches $|\dot{f}_D| \approx 36\text{–}48\text{ Hz/s}$, causing spectral smearing in standard STFT. For each $0.5\text{ s}$ Hann-windowed segment:

1. **Coarse 2D Search:** Multiply the signal by a bank of linear de-chirp reference signals $e^{-j\pi \dot{f} t^2}$ and compute zero-padded FFTs (`NFFT = 16,384`) to locate initial peak estimates $(f_0, \dot{f}_0)$.
2. **Fine Coherent Optimization:** Refine $(\hat{f}, \hat{\dot{f}})$ via Nelder-Mead optimization to maximize coherent integration magnitude, exporting results to `output/doppler_estimates.csv`.

### 4.3 Phase 2 – 3D WGS-84 Nonlinear Least-Squares Positioning

Candidate receiver geodetic coordinates $(\text{lat}, \text{lon}, h)$ are converted to ECEF on the WGS-84 ellipsoid. Using Cubic Spline interpolation of `ephemeris.csv` and iterative light-time correction, the solver minimizes the residual between measured and predicted Doppler frequencies:

$$
\min_{\text{lat}, \text{lon}, h, c_0, c_1} \sum_{k=1}^{K} \left[ f_{\text{pred}}(t_k; \text{lat}, \text{lon}, h) + c_0 + c_1 \tilde{t}_k - \hat{f}(t_k) \right]^2
$$

where $(c_0, c_1)$ jointly absorb receiver clock frequency offset and linear clock drift. Starting from `prior` avoids convergence to the symmetric mirror ambiguity across the satellite ground track.

## 5. How to Run

Run all Python commands from the **repository root directory**.

### Step 1 – Install Environment Dependencies

```bash
pip install numpy scipy
```

### Step 2 – Generate Synthetic Data in MATLAB
Open MATLAB (Desktop or MATLAB Online) and run:
```bash
run('src/data_generator/baseline/generate_baseline.m')
```
This generates folder sim_L0:
```text
sim_L0/
└── input/
    ├── iq.bin/
    ├── doppler.csv/
    ├── meta.json/
└── truth/
    ├── truth_doppler.csv/
    ├── ground_truth.json/
```
Place the generated folder inside:
```text
data/
└── tests/
    └── sim_L0/
```
### Step 3 – Run Phase 1: Doppler Frequency Estimation
```bash
python src/algorithm/estimate_doppler.py data/baseline/base_L0
```
Output: data/baseline/base_L0/output/doppler_estimates.csv (490 time-frequency estimates).

### Step 4 – Run Phase 2: Receiver Positioning (2D Baseline or Full 3D)
Baseline 2D mode (known receiver altitude rx_height_m from meta.json):
```bash
python src/algorithm/estimate_position.py data/baseline/base_L0
```
Full 3D mode (jointly estimates lat_deg, lon_deg, and h_m):
```bash
python src/algorithm/estimate_position.py data/baseline/base_L0 --3d
```
Output: data/baseline/base_L0/output/result.json.

### Step 5 – Evaluate Performance Against Ground Truth
```bash
python src/algorithm/estimate_position.py data/baseline/base_L0
```
Output: data/baseline/base_L0/output/metrics.json and console accuracy report.
#### (To test another dataset, simply replace data/baseline/base_L0 with any case directory such as data/tests/sim_L0.)

## 6. Experimental Results

Evaluated on the `base_L0` baseline pass (`489.75 s`, `490` Doppler windows, `C/N0 = 49.03 dB-Hz`):

| Metric | 2D Baseline Mode (`h` fixed) | Full 3D Mode (`--3d`) | Unit |
| :--- | :---: | :---: | :---: |
| **Doppler Windows Used** | `490` | `490` | windows |
| **Doppler Curve Fit RMS** | `0.003855` | `0.003855` | `Hz` |
| **Estimated Latitude** | `21.028512°N` | `21.028546°N` | `deg` |
| **Estimated Longitude** | `105.854183°E` | `105.854133°E` | `deg` |
| **Estimated Altitude ($h$)** | `0.00` (fixed) | `3.33` | `m` |
| **Horizontal Position Error (ENU)** | `2.2` | `8.8` | `m` |
| **3D Position Error (ECEF)** | `2.2` | `9.4` | `m` |
| **Positioning Solver Runtime** | `0.052` | `0.105` | `s` |