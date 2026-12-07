
clc;
clear;
close all;

%% 1. Read input data
data = readtable('stft_measurements.csv');

t = data.Time_s;
x = data.I + 1j*data.Q;

fs = 50000;

%% 2. STFT parameters
window_size = 10000;     % 0.2 seconds
hop_size = 5000;        % 0.1 seconds

% Hann window (implemented without toolbox)
n = (0:window_size-1)';
w = 0.5 - 0.5*cos(2*pi*n/(window_size-1));

% Frequency axis
f_axis = (-window_size/2:window_size/2-1) ...
    * (fs/window_size);

%% 3. Prepare output arrays
num_windows = floor((length(x)-window_size) ...
    / hop_size) + 1;

estimated_fd = zeros(num_windows,1);
time_stft = zeros(num_windows,1);

%% 4. Perform FFT in each window
for k = 1:num_windows

    start_idx = (k-1)*hop_size + 1;
    end_idx = start_idx + window_size - 1;

    % Extract a short segment
    segment = x(start_idx:end_idx);

    % Apply window
    segment = segment .* w;

    % FFT
    X = fftshift(fft(segment));

    % Find frequency peak
    [~, idx] = max(abs(X));

    estimated_fd(k) = f_axis(idx);

    % Center time of current window
    center_idx = floor((start_idx + end_idx)/2);
    time_stft(k) = t(center_idx);
end

%% 5. Evaluation (ground truth only)
truth = readtable('stft_ground_truth.csv');

true_fd = interp1( ...
    truth.Time_s, ...
    truth.Doppler_Hz, ...
    time_stft);

error = estimated_fd - true_fd;

MAE = mean(abs(error));
RMSE = sqrt(mean(error.^2));

%% 6. Plot comparison
figure;

plot(truth.Time_s, truth.Doppler_Hz, ...
    'b-', 'LineWidth', 1.8);
hold on;

plot(time_stft, estimated_fd, ...
    'ro-', 'LineWidth', 1.3);

xlabel('Time (s)');
ylabel('Doppler Shift (Hz)');
title('STFT Doppler Tracking');
legend('True Doppler','Estimated Doppler');
grid on;

%% 7. Print results
fprintf('Number of STFT windows: %d\n',num_windows);
fprintf('Frequency bin spacing: %.2f Hz\n', ...
    fs/window_size);
fprintf('MAE: %.2f Hz\n', MAE);
fprintf('RMSE: %.2f Hz\n', RMSE);

%% 8. Save estimated Doppler
results = table(time_stft, estimated_fd, ...
    'VariableNames', {'Time_s','Estimated_Doppler_Hz'});

writetable(results,'estimated_doppler.csv');
