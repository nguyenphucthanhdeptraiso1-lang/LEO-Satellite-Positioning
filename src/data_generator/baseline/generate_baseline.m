%% BƯỚC 3: BỘ SINH DỮ LIỆU MÔ PHỎNG LEO BASELINE (L0 - CHUẨN 0.1-DRAFT)
clear; clc;

% 1. Thông số cấu hình chuẩn theo bảng chốt chung (Mục 1 HTML)
fc_hz       = 137.5e6;              % Tần số sóng mang (Hz)
fs_hz       = 8000.0;               % Tần số lấy mẫu I/Q (Hz)
alt_m       = 550000.0;             % Độ cao vệ tinh (m)
WGS84_A     = 6378137.0;
WGS84_F     = 1.0 / 298.257223563;
WGS84_E2    = WGS84_F * (2.0 - WGS84_F);
MU_EARTH    = 3.986004418e14;
OMEGA_E     = 7.2921159e-5;
C_LIGHT     = 299792458.0;

a_m         = WGS84_A + alt_m;
n_radps     = sqrt(MU_EARTH / a_m^3);
cn0_dbhz    = 49.03089986991944;    % Tương đương SNR 10 dB trên băng 8 kHz
el_mask_deg = 10.0;
rng(101, 'twister');                % Seed cố định để tái lập kết quả

% 2. Tọa độ máy thu thật (Hà Nội) & vector mặt phẳng quỹ đạo (nghiêng 53 deg)
rx_lat = 21.0285;
rx_lon = 105.8542;
rx_h   = 0.0;

lat_r = deg2rad(rx_lat); lon_r = deg2rad(rx_lon);
N_wgs = WGS84_A / sqrt(1.0 - WGS84_E2 * sin(lat_r)^2);
rx_ecef = [(N_wgs + rx_h)*cos(lat_r)*cos(lon_r), ...
           (N_wgs + rx_h)*cos(lat_r)*sin(lon_r), ...
           (N_wgs*(1.0 - WGS84_E2) + rx_h)*sin(lat_r)];
up_vec = rx_ecef / norm(rx_ecef);

p_vec = [-0.2917854605088092,  0.8978576328454552, 0.3297164178150948];
q_vec = [-0.5277356471221057, -0.43862207539626996, 0.727396564283666];

% 3. Tìm cửa sổ thời gian vệ tinh nằm trên góc ngẩng 10 độ
t_scan = linspace(-400, 400, 8001)';
[r_scan, ~] = prop_leo(t_scan, a_m, n_radps, p_vec, q_vec, OMEGA_E);
los_scan = r_scan - rx_ecef;
el_scan  = rad2deg(asin((los_scan * up_vec') ./ vecnorm(los_scan, 2, 2)));

vis_idx     = find(el_scan >= el_mask_deg);
t_start_orb = t_scan(vis_idx(1));
duration_s  = t_scan(vis_idx(end)) - t_start_orb;
num_samples = floor(duration_s * fs_hz);

% Tạo thư mục output chuẩn Interface
mkdir('sim_L0/input');
mkdir('sim_L0/truth');

% 4. Xuất input/ephemeris.csv (bước 1s)
t_eph = (-1 : 1 : ceil(duration_s) + 1)';
[r_eph, v_eph] = prop_leo(t_eph + t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E);
eph_tbl = table(t_eph, r_eph(:,1), r_eph(:,2), r_eph(:,3), v_eph(:,1), v_eph(:,2), v_eph(:,3), ...
    'VariableNames', {'t_s','x_m','y_m','z_m','vx_mps','vy_mps','vz_mps'});
writetable(eph_tbl, 'sim_L0/input/ephemeris.csv');

% 5. Xuất truth/truth_doppler.csv (bước 0.1s, có tính trễ light-time)
t_truth = (0 : 0.1 : duration_s)';
[f_truth, ~] = calc_doppler(t_truth, rx_ecef, t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT);
truth_tbl = table(round(t_truth, 4), f_truth, f_truth, 'VariableNames', {'t_s','f_D_hz','f_inst_hz'});
writetable(truth_tbl, 'sim_L0/truth/truth_doppler.csv');

% 6. Tổng hợp tín hiệu phức I/Q (nội suy cự ly mượt để tích phân pha chính xác)
t_coarse = linspace(-0.05, duration_s + 0.05, 5000)';
[~, r_coarse] = calc_doppler(t_coarse, rx_ecef, t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT);
t_iq = (0 : num_samples - 1)' / fs_hz;
r_iq = interp1(t_coarse, r_coarse, t_iq, 'spline');

phi = -2 * pi * (fc_hz / C_LIGHT) * (r_iq - r_iq(1));
snr_lin = 10^((cn0_dbhz - 10*log10(fs_hz)) / 10);
sigma   = sqrt(1 / (2 * snr_lin));
noise   = sigma * (randn(num_samples, 1) + 1j * randn(num_samples, 1));
iq      = exp(1j * phi) + noise;

% Ghi file nhị phân input/iq.bin (float32 little-endian interleaved I0, Q0, I1, Q1...)
iq_interleaved = zeros(2 * num_samples, 1, 'single');
iq_interleaved(1:2:end) = single(real(iq));
iq_interleaved(2:2:end) = single(imag(iq));
fid = fopen('sim_L0/input/iq.bin', 'wb', 'ieee-le');
fwrite(fid, iq_interleaved, 'float32');
fclose(fid);

% 7. Xuất input/meta.json & truth/ground_truth.json
meta = struct('interface_version', '0.1-draft', 'case_id', 'sim_L0', 'error_level', 'L0', ...
    'fc_hz', fc_hz, 'fs_hz', fs_hz, 'num_samples', num_samples, 'rx_height_m', rx_h, ...
    'prior_lat_deg', rx_lat + 0.1464, 'prior_lon_deg', rx_lon - 0.1321, 'prior_radius_m', 50000.0, ...
    'cn0_dbhz_tca', cn0_dbhz, 'el_mask_deg', el_mask_deg, 'doppler_sign_convention', 'approaching_positive');
fid = fopen('sim_L0/input/meta.json', 'w');
fwrite(fid, jsonencode(meta, 'PrettyPrint', true), 'char');
fclose(fid);

gt = struct('rx_lat_deg', rx_lat, 'rx_lon_deg', rx_lon, 'rx_h_m', rx_h, ...
    'rx_ecef_m', rx_ecef, 'seed', 101, 'clock_offset_hz', 0.0, 'duration_s', duration_s);
fid = fopen('sim_L0/truth/ground_truth.json', 'w');
fwrite(fid, jsonencode(gt, 'PrettyPrint', true), 'char');
fclose(fid);

fprintf('Hoàn tất sinh dữ liệu MATLAB: %d mẫu I/Q (%.2f s) trong thư mục sim_L0/\n', num_samples, duration_s);

%% --- CÁC HÀM PHỤ TRỢ QUỸ ĐẠO & DOPPLER ---
function [r_ecef, v_ecef] = prop_leo(t_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E)
    u = n_radps * t_orb;
    r_eci = a_m * (cos(u) * p_vec + sin(u) * q_vec);
    v_eci = (a_m * n_radps) * (-sin(u) * p_vec + cos(u) * q_vec);
    th = OMEGA_E * t_orb;
    ct = cos(th); st = sin(th);
    x = ct .* r_eci(:,1) + st .* r_eci(:,2);
    y = -st .* r_eci(:,1) + ct .* r_eci(:,2);
    z = r_eci(:,3);
    r_ecef = [x, y, z];
    vx_r = ct .* v_eci(:,1) + st .* v_eci(:,2);
    vy_r = -st .* v_eci(:,1) + ct .* v_eci(:,2);
    v_ecef = [vx_r + OMEGA_E .* y, vy_r - OMEGA_E .* x, v_eci(:,3)];
end

function [f_dop, dist] = calc_doppler(t_rx, rx_ecef, t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT)
    tau = zeros(size(t_rx));
    for k = 1:4
        [r_s, ~] = prop_leo(t_rx - tau + t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E);
        tau = vecnorm(r_s - rx_ecef, 2, 2) / C_LIGHT;
    end
    [r_s, v_s] = prop_leo(t_rx - tau + t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E);
    los = r_s - rx_ecef;
    dist = vecnorm(los, 2, 2);
    f_dop = -(fc_hz / C_LIGHT) * sum(v_s .* (los ./ dist), 2);
end