# LEO Satellite Doppler Estimation and Receiver Positioning

A Digital Signal Processing project implementing a simplified LEO satellite positioning baseline using MATLAB, C++, and Python.

## 1. Project Overview

This project investigates how Doppler frequency shifts from a moving Low Earth Orbit (LEO) satellite can be used to estimate the position of a stationary ground receiver.

The processing pipeline consists of four stages:

1. **MATLAB Data Generation:** Simulate satellite motion, Doppler frequency shifts, and noisy complex I/Q measurements.
2. **Phase 1 – Doppler Estimation (C++):** Apply a Short-Time Fourier Transform (STFT) to estimate Doppler frequencies.
3. **Phase 2 – Receiver Positioning (C++):** Estimate receiver position using Doppler-based grid search.
4. **Python Evaluation:** Measure Doppler estimation and positioning errors against simulated ground truth.

## 2. Simulation Parameters

| Parameter | Value |
|---|---|
| Satellite altitude | 500 km |
| Satellite horizontal speed | 7,500 m/s |
| Carrier frequency | 1 GHz |
| Sampling frequency | 50 kHz |
| Signal duration | 2 seconds |
| Signal-to-noise ratio | 10 dB |
| True receiver position (current test) | 1,000 m |
| STFT window | 10,000 samples |
| STFT hop size | 5,000 samples |
| FFT length | 16,384 |
| Position search range | −5,000 to +5,000 m |
| Grid search step | 10 m |

The model assumes a satellite moving horizontally at constant speed and constant altitude. The receiver's unknown horizontal coordinate is estimated in a simplified two-dimensional geometry.

## 3. Project Structure

```text
LEO-Satellite-Positioning/
├── algorithm/
│   ├── stft.cpp
│   ├── position.cpp
│   └── README.md
├── data/
│   ├── stft_measurements.csv
│   ├── stft_ground_truth.csv
│   ├── cpp_estimated_doppler.csv
│   └── cpp_estimated_position.csv
├── data_generator/
│   └── leo_stft_generator.m
├── reference_matlab/
│   ├── leo_stft_step5.m
│   └── leo_position_step6.m
├── evaluator/
│   └── evaluate.py
├── docs/
├── .gitignore
└── README.md
```

## 4. Methodology

### 4.1 Doppler Signal Generation

The simulated satellite position is:

\[
x_s(t)=vt
\]

The distance between the satellite and the stationary receiver is:

\[
R(t)=\sqrt{(x_s(t)-x_r)^2+h^2}
\]

The radial velocity is:

\[
v_r(t)=v\frac{x_s(t)-x_r}{R(t)}
\]

The Doppler frequency is modeled as:

\[
f_D(t)=-\frac{f_c}{c}v_r(t)
\]

Complex I/Q measurements are generated from the accumulated Doppler phase, with additive Gaussian noise.

### 4.2 Doppler Estimation Using STFT

The C++ implementation divides the received signal into overlapping windows, applies a Hann window, and computes the FFT.

The dominant spectral peak of each window is used as the Doppler frequency estimate.

### 4.3 Doppler-Based Receiver Positioning

The receiver's horizontal position is estimated by searching candidate positions from −5,000 m to +5,000 m.

For each candidate, the predicted Doppler frequencies are compared with the estimated Doppler measurements.

The position minimizing the mean squared Doppler error is selected.

## 5. How to Run

Run the commands from the repository root.

### Step 1 – Generate Data in MATLAB

Run:

```matlab
data_generator/leo_stft_generator.m
```

The generated CSV files are:

- `stft_measurements.csv`: timestamps and complex I/Q samples.
- `stft_ground_truth.csv`: timestamps and true Doppler frequencies.

Place both files in the `data/` directory before running the C++ programs.

The repository already includes a dataset for the receiver position of 1,000 m.

### Step 2 – Compile and Run C++ Doppler Estimation

```bash
g++ -std=c++17 -O2 algorithm/stft.cpp -o stft
./stft
```

Output: `data/cpp_estimated_doppler.csv`

### Step 3 – Compile and Run C++ Receiver Positioning

```bash
g++ -std=c++17 -O2 algorithm/position.cpp -o position
./position
```

Output: `data/cpp_estimated_position.csv`

### Step 4 – Evaluate Results Using Python

```bash
python3 evaluator/evaluate.py
```

The Python evaluator reads the estimated results and compares them with the simulated ground truth.

When changing the receiver position in the MATLAB generator, update `true_position` in `evaluator/evaluate.py` accordingly.

## 6. Experimental Results

The following results were obtained with the simulated receiver at \(x_r = 1000\) m.

| Metric | Result |
|---|---|
| Number of Doppler estimates | 19 |
| Doppler MAE | 0.731 Hz |
| Doppler RMSE | 0.849 Hz |
| True receiver position | 1,000 m |
| Estimated receiver position | 1,000 m |
| Absolute positioning error | 0 m |

An additional test with the receiver at 0 m also recovered the correct position.

These results demonstrate the feasibility of the proposed baseline under the selected simulation conditions.

## 7. Limitations

- This is a simplified two-dimensional geometry with one unknown receiver coordinate, rather than full three-dimensional satellite navigation.
- The satellite trajectory and velocity are assumed to be known.
- The satellite moves at constant speed and altitude.
- The evaluation uses synthetic data rather than real satellite measurements.
- Positioning accuracy has not been systematically tested across a broad range of receiver locations, noise levels, or orbital conditions.
- A zero positioning error in the selected tests does not establish zero error in general.

## 8. Technologies

- **MATLAB:** Synthetic signal generation and reference algorithms.
- **C++:** FFT-based Doppler estimation and grid-search positioning.
- **Python:** Error evaluation.
- **Git and GitHub:** Version control and collaboration.