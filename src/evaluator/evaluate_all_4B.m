%% EVALUATE ALL 15 CASES - GROUP 4B
% Evaluates Group 4A algorithm outputs against Group 4B Ground Truth.
% No accuracy PASS/FAIL thresholds are imposed.

clear; clc;

root = '/MATLAB Drive/G4B_CHALLENGE';

cases = dir(fullfile(root, 'g4b_*'));
cases = cases([cases.isdir]);
[~, order] = sort({cases.name});
cases = cases(order);

assert(numel(cases) == 15, 'Expected exactly 15 cases.');

% WGS-84 constants
a = 6378137.0;
f = 1 / 298.257223563;
e2 = f * (2 - f);

records = struct([]);
completed = 0;

for k = 1:numel(cases)

    case_id = cases(k).name;
    case_dir = fullfile(root, case_id);

    fprintf('\n========== %s ==========\n', case_id);

    % 1. Read files
    gt = jsondecode(fileread(fullfile( ...
        case_dir, 'truth', 'ground_truth.json')));

    res = jsondecode(fileread(fullfile( ...
        case_dir, 'output', 'result.json')));

    td = readtable(fullfile( ...
        case_dir, 'truth', 'truth_doppler.csv'));

    ed = readtable(fullfile( ...
        case_dir, 'output', 'doppler_estimates.csv'));

    % 2. Select valid Doppler measurements
    if ismember('used', ed.Properties.VariableNames)
        used = ed.used == 1;
    else
        used = true(height(ed), 1);
    end

    t_est = ed.t_s(used);
    f_est = ed.f_hat_hz(used);

    assert(~isempty(t_est), 'No valid Doppler measurements.');
    assert(all(isfinite(t_est)) && all(isfinite(f_est)), ...
        'Non-finite Doppler measurements.');
    assert(all(diff(td.t_s) > 0), ...
        'Ground Truth timestamps must be increasing.');
    assert(all(t_est >= min(td.t_s) & ...
               t_est <= max(td.t_s)), ...
        'Estimated times outside Ground Truth range.');

    % 3. Evaluate Doppler against instantaneous frequency
    f_true = interp1(td.t_s, td.f_inst_hz, t_est, 'linear');
    err = f_est - f_true;

    doppler_mae = mean(abs(err));
    doppler_rmse = sqrt(mean(err.^2));
    doppler_bias = mean(err);

    % 4. Convert truth position to WGS-84 ECEF
    lat_t = deg2rad(gt.rx_lat_deg);
    lon_t = deg2rad(gt.rx_lon_deg);
    h_t = gt.rx_h_m;

    N_t = a / sqrt(1 - e2*sin(lat_t)^2);

    r_true = [
        (N_t+h_t)*cos(lat_t)*cos(lon_t);
        (N_t+h_t)*cos(lat_t)*sin(lon_t);
        (N_t*(1-e2)+h_t)*sin(lat_t)
    ];

    % 5. Convert estimated position to WGS-84 ECEF
    lat_e = deg2rad(res.lat_deg);
    lon_e = deg2rad(res.lon_deg);
    h_e = res.h_m;

    N_e = a / sqrt(1 - e2*sin(lat_e)^2);

    r_est = [
        (N_e+h_e)*cos(lat_e)*cos(lon_e);
        (N_e+h_e)*cos(lat_e)*sin(lon_e);
        (N_e*(1-e2)+h_e)*sin(lat_e)
    ];

    % 6. Position errors in ECEF and local ENU
    d = r_est - r_true;

    R = [
        -sin(lon_t), cos(lon_t), 0;
        -sin(lat_t)*cos(lon_t), ...
        -sin(lat_t)*sin(lon_t), cos(lat_t);
        cos(lat_t)*cos(lon_t), ...
        cos(lat_t)*sin(lon_t), sin(lat_t)
    ];

    enu = R * d;

    east_error = enu(1);
    north_error = enu(2);
    up_error = enu(3);

    horizontal_error = hypot(east_error, north_error);
    position_3d_error = norm(d);

    % 7. Additional metrics
    residual_rms = NaN;
    if isfield(res, 'residual_rms_hz')
        residual_rms = double(res.residual_rms_hz);
    end

    runtime = NaN;
    if isfield(res, 'runtime_s')
        runtime = double(res.runtime_s);
    end

    algorithm_success = false;
    if isfield(res, 'success')
        algorithm_success = logical(res.success);
    end

    level_token = regexp(case_id, '_l([0-4])$', ...
        'tokens', 'once');
    assert(~isempty(level_token), 'Invalid case ID.');
    error_level = ['L', level_token{1}];

    % 8. Save per-case metrics.json
    metrics = struct( ...
        'case_id', case_id, ...
        'error_level', error_level, ...
        'success', algorithm_success, ...
        'position_error_horizontal_m', horizontal_error, ...
        'position_error_3d_m', position_3d_error, ...
        'east_error_m', east_error, ...
        'north_error_m', north_error, ...
        'up_error_m', up_error, ...
        'doppler_mae_hz', doppler_mae, ...
        'doppler_rmse_hz', doppler_rmse, ...
        'doppler_bias_hz', doppler_bias, ...
        'residual_rms_hz', residual_rms, ...
        'n_used', numel(t_est), ...
        'n_total', height(ed), ...
        'runtime_s', runtime ...
    );

    metrics_file = fullfile(case_dir, ...
        'output', 'metrics.json');

    fid = fopen(metrics_file, 'w');
    assert(fid >= 0, 'Cannot write metrics.json.');

    fprintf(fid, '%s', jsonencode(metrics, ...
        'PrettyPrint', true));
    fclose(fid);

    % 9. Store summary row
    if isempty(records)
        records = metrics;
    else
        records(end+1) = metrics;
    end

    completed = completed + 1;

    fprintf('Doppler RMSE     : %.6f Hz\n', doppler_rmse);
    fprintf('Horizontal Error: %.3f m\n', horizontal_error);
    fprintf('3D Error        : %.3f m\n', position_3d_error);
    fprintf('METRICS CREATED : %s\n', metrics_file);

end

% 10. Export summary CSV
summary = struct2table(records);

summary_file = fullfile(root, 'G4B_EVALUATION_SUMMARY.csv');
writetable(summary, summary_file);

fprintf('\n======================================\n');
fprintf('EVALUATION COMPLETED: %d/15 cases\n', completed);
fprintf('SUMMARY FILE: %s\n', summary_file);
fprintf('======================================\n');

% Display important metrics
disp(summary(:, { ...
    'case_id', ...
    'error_level', ...
    'doppler_rmse_hz', ...
    'position_error_horizontal_m', ...
    'position_error_3d_m', ...
    'n_used' ...
}));