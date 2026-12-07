
# C++ Positioning Algorithm

This directory contains the C++ implementation of
the LEO Satellite Positioning algorithm.

## Phase 1: Doppler Estimation

Input:
- Time samples
- I/Q signal measurements

Processing:
- Hann window
- FFT / STFT
- Frequency peak detection

Output:
- Estimated Doppler frequency over time

## Phase 2: Position Estimation

Input:
- Estimated Doppler
- Satellite position and velocity information

Processing:
- Geometric Doppler model
- Grid Search

Output:
- Estimated receiver position

## Current Status

C++ implementation is in progress.
