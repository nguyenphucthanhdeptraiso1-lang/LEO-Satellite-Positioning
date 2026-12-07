
clc;
clear;
close all;

%% 1. Satellite information
c = 3e8;
fc = 1e9;
h = 500e3;
v = 7500;

%% 2. Read Doppler estimates from Phase 1
data = readtable('estimated_doppler.csv');

t = data.Time_s;
fd_measured = data.Estimated_Doppler_Hz;

%% 3. Satellite positions
xs = v*t;

%% 4. Grid Search receiver position
candidate_positions = -5000:10:5000;

cost = zeros(size(candidate_positions));

for k = 1:length(candidate_positions)

    xr = candidate_positions(k);

    % Satellite-receiver distance
    R = sqrt((xs-xr).^2 + h^2);

    % Predicted Doppler
    fd_predicted = -(fc/c) * ...
        (v*(xs-xr)./R);

    % Mean squared error
    cost(k) = mean((fd_measured-fd_predicted).^2);
end

%% 5. Find best position
[minimum_cost, idx] = min(cost);

estimated_position = candidate_positions(idx);

fprintf('Estimated receiver position: %.2f m\n', ...
    estimated_position);

fprintf('Minimum cost: %.4f Hz^2\n', minimum_cost);

%% 6. Plot cost function
figure;

plot(candidate_positions, cost, 'LineWidth', 2);

xlabel('Receiver Position (m)');
ylabel('Mean Squared Doppler Error (Hz^2)');
title('Receiver Position Estimation by Grid Search');
grid on;

xline(estimated_position, '--r', ...
    'Estimated Position');

%% 7. Evaluate against known simulation truth
true_position = 0;

position_error = abs(estimated_position - true_position);

fprintf('True receiver position: %.2f m\n', true_position);
fprintf('Position error: %.2f m\n', position_error);
