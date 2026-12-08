
clc;
clear;
close all;

%% 1. Satellite parameters
c = 3e8;
fc = 1e9;
h = 500e3;
v = 7500;

%% 2. Sampling
fs = 50000;
duration = 2;
N = fs * duration;

t = -1 + (0:N-1)/fs;

%% 3. Calculate true Doppler
// xs = v*t;
// R = sqrt(xs.^2 + h^2);
// vr = v*xs ./ R;
// fd = -(fc/c)*vr;

% True receiver position
xr_true = 1000;   % meters

% Satellite position
xs = v*t;

% Relative horizontal distance
dx = xs - xr_true;

% Distance and radial velocity
R = sqrt(dx.^2 + h^2);
vr = v*dx ./ R;

% True Doppler
fd = -(fc/c)*vr;

%% 4. Generate I/Q signal
phi = 2*pi*cumsum(fd)/fs;

signal = exp(1j*phi);

%% 5. Add Gaussian noise
SNR_dB = 10;
rng(42);

signal_power = mean(abs(signal).^2);
noise_power = signal_power / 10^(SNR_dB/10);

noise = sqrt(noise_power/2) * ...
    (randn(size(signal)) + 1j*randn(size(signal)));

rx_signal = signal + noise;

%% 6. Export input measurements
measurements = table( ...
    t(:), ...
    real(rx_signal(:)), ...
    imag(rx_signal(:)), ...
    'VariableNames', {'Time_s','I','Q'});

writetable(measurements, 'stft_measurements.csv');

%% 7. Export ground truth separately
ground_truth = table( ...
    t(:), ...
    fd(:), ...
    'VariableNames', {'Time_s','Doppler_Hz'});

writetable(ground_truth, 'stft_ground_truth.csv');

%% 8. Plot true Doppler
figure;
plot(t, fd, 'LineWidth', 2);
xlabel('Time (s)');
ylabel('Doppler (Hz)');
title('True Doppler - 2 seconds');
grid on;

fprintf('Number of samples: %d\n', N);
fprintf('Minimum Doppler: %.2f Hz\n', min(fd));
fprintf('Maximum Doppler: %.2f Hz\n', max(fd));
