
# LEO Satellite Positioning – Baseline Draft Agreement

## 1. Objective

Estimate the position of a stationary receiver using
Doppler measurements from a moving satellite.

## 2. Baseline Model

- Simplified 2D geometry
- Satellite moves horizontally at constant velocity
- Receiver is stationary
- One unknown receiver coordinate (x)
- Known satellite trajectory and velocity
- Ideal carrier with complex Gaussian noise

## 3. Simulation Parameters

| Parameter | Value |
|---|---|
| Carrier frequency | 1 GHz |
| Sampling frequency | 50,000 Hz |
| Satellite altitude | 500,000 m |
| Satellite velocity | 7,500 m/s |
| Observation duration | 2 seconds |
| I/Q samples | 100,000 |
| SNR | 10 dB |
| STFT window | 10,000 samples |
| STFT hop | 5,000 samples |

## 4. Data Generator (MATLAB)

Input:
- Satellite parameters
- Receiver position
- Sampling parameters
- Noise level

Output:
- data/stft_measurements.csv
- data/stft_ground_truth.csv

Measurement CSV columns:
Time_s,I,Q

Ground truth CSV columns:
Time_s,Doppler_Hz

## 5. Algorithm Phase 1 (C++)

Input:
- I/Q measurements
- Sampling frequency

Processing:
- Hann window
- FFT / STFT
- Spectral peak detection

Output:
- estimated_doppler.csv

Columns:
Time_s,Estimated_Doppler_Hz

## 6. Algorithm Phase 2 (C++)

Input:
- Estimated Doppler
- Satellite position and velocity
- Carrier frequency and geometry parameters

Processing:
- Predict Doppler for candidate receiver positions
- Minimize mean squared Doppler error using Grid Search

Output:
- Estimated receiver x coordinate (meters)

## 7. Evaluator

Metrics:
- Doppler MAE (Hz)
- Doppler RMSE (Hz)
- Position error (m)

Ground truth must only be used by the evaluator.

## 8. Limitations

This is a simplified 1D positioning problem within
a 2D geometry. It does not model realistic orbital
dynamics, receiver clock errors, or 3D positioning.

## 9. Status

Internal baseline draft.
Subject to team agreement and instructor approval.
