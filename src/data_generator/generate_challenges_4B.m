%% LEO SATELLITE POSITIONING - TEAM 4B - 15 CASES BY LEVEL L0-L4
% Generates 15 distinct cases: 3 each of levels L0,L1,L2,L3,L4.
% CUMULATIVE levels: L0 baseline, L1 +amplitude, L2 +clock, L3 +ephemeris, L4 +ionosphere.
% For each case, output input/ is public and truth/ is private.
% DO NOT share source or private/ before cross-testing is complete.
% MATLAB R2021a+ recommended (script local functions, jsonencode PrettyPrint).
% Never share truth/ or the private parameters in this source before evaluation.
clear; clc;

%% 1. Common baseline parameters (interface 0.1-draft)
fc_hz       = 137.5e6;
fs_hz       = 8000.0;
alt_m       = 550000.0;
WGS84_A     = 6378137.0;
WGS84_F     = 1.0 / 298.257223563;
WGS84_E2    = WGS84_F * (2.0 - WGS84_F);
MU_EARTH    = 3.986004418e14;
OMEGA_E     = 7.2921159e-5;
C_LIGHT     = 299792458.0;
a_m         = WGS84_A + alt_m;
n_radps     = sqrt(MU_EARTH / a_m^3);
cn0_dbhz    = 49.03089986991944; % reference C/N0 at closest approach
el_mask_deg = 10.0;

% Set `levels_to_generate = 0:4` for all cases or e.g. 4 for L4 only.
levels_to_generate = 0:4;
variants_to_generate = 1:3;
root_dir = fullfile(pwd, 'G4B_CHALLENGE');
if ~exist(root_dir,'dir'), mkdir(root_dir); end
manifest_file = fullfile(root_dir,'manifest_public.csv');
manifest_fid = fopen(manifest_file,'w');
assert(manifest_fid>=0,'Cannot open manifest');
fprintf(manifest_fid,'case_id,error_level,interface_version,fc_hz,fs_hz,num_samples,description\n');
fclose(manifest_fid);

for level = levels_to_generate
for variant = variants_to_generate
    % Three cases with distinct actual noise realizations, true RX position,
    % clock biases, orbit biases, and VTEC (when enabled).
    case_number = level*20 + variant;
    case_id = sprintf('g4b_%03d_l%d', case_number, level);
    out_dir = fullfile(root_dir, case_id);
input_dir = fullfile(out_dir, 'input');
truth_dir = fullfile(out_dir, 'truth');
if ~exist(input_dir, 'dir'), mkdir(input_dir); end
if ~exist(truth_dir, 'dir'), mkdir(truth_dir); end

% All values in THIS block are private challenge-generation parameters.
seed = 2471 + 101*level + 17*variant;
rng(seed, 'twister');
% L2: receiver clock offset and linear frequency drift (Hz, Hz/s)
clock_offset_hz = (30 + 10*variant) * (level >= 2);
clock_drift_hzps = (0.025 + 0.01*variant) * (level >= 2);
% L3: fixed orbit errors in local radial/in-track/cross-track axes (meters)
eph_error_ric_m = [40+20*variant, 100+25*variant, -35-8*variant] * (level >= 3);
% L4: simple spherical thin-shell ionosphere, constant VTEC (TECU)
iono_shell_height_m = 350000.0;
vtec_tecu = (15 + 5*variant) * (level >= 4);
TECU = 1e16;            % 1 TECU = 1e16 electrons/m^2
IONO_K = 40.3;          % group-path coefficient, SI convention

%% 2. True receiver and orbit (identical to the working L0 baseline)
rx_lat = 21.0285 + (variant-2)*0.002;
rx_lon = 105.8542 + (variant-2)*0.002;
rx_h   = 0.0;
lat_r = deg2rad(rx_lat); lon_r = deg2rad(rx_lon);
N_wgs = WGS84_A / sqrt(1.0 - WGS84_E2 * sin(lat_r)^2);
rx_ecef = [(N_wgs + rx_h)*cos(lat_r)*cos(lon_r), ...
           (N_wgs + rx_h)*cos(lat_r)*sin(lon_r), ...
           (N_wgs*(1.0 - WGS84_E2) + rx_h)*sin(lat_r)];
% Local geodetic up, rather than geocentric radial, for elevation angles.
up_vec = [cos(lat_r)*cos(lon_r), cos(lat_r)*sin(lon_r), sin(lat_r)];
p_vec = [-0.2917854605088092,  0.8978576328454552, 0.3297164178150948];
q_vec = [-0.5277356471221057, -0.43862207539626996, 0.727396564283666];

%% 3. Visible pass (10-degree elevation mask)
t_scan = linspace(-400, 400, 8001)';
[r_scan, ~] = prop_leo(t_scan, a_m, n_radps, p_vec, q_vec, OMEGA_E);
los_scan = r_scan - rx_ecef;
el_scan = rad2deg(asin((los_scan*up_vec') ./ vecnorm(los_scan,2,2)));
vis_idx = find(el_scan >= el_mask_deg);
assert(~isempty(vis_idx), 'No satellite pass above the elevation mask.');
t_start_orb = t_scan(vis_idx(1));
duration_s = t_scan(vis_idx(end)) - t_start_orb;
num_samples = floor(duration_s*fs_hz);
fprintf('Pass duration: %.2f s; %d complex I/Q samples.\n', duration_s, num_samples);

%% 4. TRUE ephemeris and L3 CORRUPTED ephemeris
% The receiver's physical signal follows true orbit. Only the SHARED
% ephemeris is perturbed. This is essential for a meaningful L3 challenge.
t_eph = (-1:1:ceil(duration_s)+1)';
[r_eph, v_eph] = prop_leo(t_eph+t_start_orb, a_m, n_radps, p_vec, q_vec, OMEGA_E);

% Build orthonormal R/I/C basis from the uncorrupted state.
eR = r_eph ./ vecnorm(r_eph,2,2);
eC0 = cross(r_eph, v_eph, 2);
eC = eC0 ./ vecnorm(eC0,2,2);
eI = cross(eC, eR, 2);
xyz_bias = eph_error_ric_m(1)*eR + eph_error_ric_m(2)*eI + eph_error_ric_m(3)*eC;
r_eph_shared = r_eph + xyz_bias;

% Velocity includes derivative of the time-varying ECEF bias to be
% consistent with positions in the published ephemeris table.
v_bias = zeros(size(xyz_bias));
for j = 1:3
    v_bias(:,j) = gradient(xyz_bias(:,j), 1.0);
end
v_eph_shared = v_eph + v_bias;

eph_names = {'t_s','x_m','y_m','z_m','vx_mps','vy_mps','vz_mps'};
eph_shared = table(t_eph, r_eph_shared(:,1), r_eph_shared(:,2), r_eph_shared(:,3), ...
    v_eph_shared(:,1), v_eph_shared(:,2), v_eph_shared(:,3), 'VariableNames',eph_names);
writetable(eph_shared, fullfile(input_dir,'ephemeris.csv'));
% True orbit must remain PRIVATE, never included in input/.
eph_true = table(t_eph, r_eph(:,1), r_eph(:,2), r_eph(:,3), ...
    v_eph(:,1), v_eph(:,2), v_eph(:,3), 'VariableNames',eph_names);
writetable(eph_true, fullfile(truth_dir,'true_ephemeris.csv'));

%% 5. Smooth propagation range and L4 ionospheric carrier phase
% Retarded light-time model is kept from the validated L0 generator.
t_coarse = linspace(-0.05, duration_s+0.05, 5000)';
[~, r_coarse] = calc_doppler(t_coarse, rx_ecef, t_start_orb, a_m, n_radps, ...
    p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT);

% Ionospheric carrier PHASE ADVANCE (opposite sign to group delay).
% Thin-shell elevation mapping (spherical approximation):
% M(E) = 1/sqrt(1 - (R*cos(E)/(R+shell_h))^2).
% STEC(t) = VTEC * M(E(t)); iono phase = +2*pi*fc/c*40.3*STEC/fc^2.
iono_phase_coarse = calc_iono_phase(t_coarse, rx_ecef, up_vec, t_start_orb, ...
    a_m, n_radps, p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT, ...
    WGS84_A, iono_shell_height_m, vtec_tecu, TECU, IONO_K);

%% 6. PRIVATE truth: physical Doppler and observed instantaneous frequency
% The evaluator compares f_hat_hz with f_inst_hz (not f_D_hz).
t_truth = (0:0.1:duration_s)';
[f_truth, ~] = calc_doppler(t_truth, rx_ecef, t_start_orb, a_m, n_radps, ...
    p_vec, q_vec, OMEGA_E, fc_hz, C_LIGHT);
f_clock_truth = clock_offset_hz + clock_drift_hzps*t_truth;
% Differentiate exactly the SAME spline phase model used to create IQ.
dt_diff = 0.01;
phase_plus = interp1(t_coarse, iono_phase_coarse, t_truth+dt_diff, 'spline');
phase_minus = interp1(t_coarse, iono_phase_coarse, t_truth-dt_diff, 'spline');
f_iono_truth = (phase_plus-phase_minus)/(4*pi*dt_diff);
f_inst_truth = f_truth + f_clock_truth + f_iono_truth;
truth_table = table(round(t_truth,4), f_truth, f_inst_truth, ...
    'VariableNames',{'t_s','f_D_hz','f_inst_hz'});
writetable(truth_table, fullfile(truth_dir,'truth_doppler.csv'));

%% 7. Generate complex IQ with active effects for selected level
% Uses bounded-memory block writes to avoid huge MATLAB Online arrays.
% The physical orbit is NOT L3-corrupted here; only published ephemeris is.
range_ref_m = min(r_coarse); % reference for L1; refined below in block loop
% Determine closest approach at high temporal resolution.
t_range_ref = linspace(0,duration_s,20001)';
range_ref_m = min(interp1(t_coarse,r_coarse,t_range_ref,'spline'));
snr_lin_tca = 10^((cn0_dbhz-10*log10(fs_hz))/10);
sigma = sqrt(1/(2*snr_lin_tca));

file_iq = fullfile(input_dir,'iq.bin');
fid = fopen(file_iq,'wb','ieee-le');
assert(fid >= 0, 'Cannot open iq.bin for binary writing.');
block_n = 160000; % 20 seconds per block at 8 kHz
for start_idx = 1:block_n:num_samples
    stop_idx = min(num_samples,start_idx+block_n-1);
    ii = (start_idx:stop_idx)';
    t_blk = (ii-1)/fs_hz;
    range_blk = interp1(t_coarse,r_coarse,t_blk,'spline');
    if level >= 1
        amp_blk = range_ref_m ./ range_blk; % L1
    else
        amp_blk = ones(size(range_blk));
    end
    phi_d = -2*pi*(fc_hz/C_LIGHT)*(range_blk-r_coarse(1));
    phi_clk = 2*pi*(clock_offset_hz*t_blk + ...
        0.5*clock_drift_hzps*t_blk.^2);                           % L2
    phi_iono_blk = interp1(t_coarse,iono_phase_coarse,t_blk,'spline');
    phi_all = phi_d + phi_clk + (phi_iono_blk-iono_phase_coarse(1)); % L4
    znoise = sigma*(randn(numel(ii),1)+1j*randn(numel(ii),1));
    iq_blk = amp_blk.*exp(1j*phi_all) + znoise;
    iql = zeros(2*numel(ii),1,'single');
    iql(1:2:end) = single(real(iq_blk));
    iql(2:2:end) = single(imag(iq_blk));
    n_written = fwrite(fid,iql,'float32');
    assert(n_written==numel(iql),'Partial write to iq.bin.');
end
fclose(fid);

%% 8. PUBLIC metadata: only what algorithms are allowed to know
% No real clock offset, drift, ephemeris biases, VTEC, seed or truth coords.
% Public error level identifies the maximum cumulative enabled effect.
meta = struct('interface_version','0.1-draft', ...
    'case_id',case_id,'error_level',sprintf('L%d',level), ...
    'fc_hz',fc_hz,'fs_hz',fs_hz,'num_samples',num_samples, ...
    'rx_height_m',rx_h, ...
    'prior_lat_deg',rx_lat+0.1464, ...
    'prior_lon_deg',rx_lon-0.1321, ...
    'prior_radius_m',50000.0, ...
    'cn0_dbhz_tca',cn0_dbhz, ...
    'el_mask_deg',el_mask_deg, ...
    'doppler_sign_convention','approaching_positive');
write_json(fullfile(input_dir,'meta.json'),meta);

%% 9. PRIVATE truth (ground truth and generator challenge settings)
gt = struct('rx_lat_deg',rx_lat,'rx_lon_deg',rx_lon,'rx_h_m',rx_h, ...
    'rx_ecef_m',rx_ecef,'seed',seed, ...
    'clock_offset_hz',clock_offset_hz, ...
    'clock_drift_hzps',clock_drift_hzps, ...
    'ephemeris_bias_ric_m',eph_error_ric_m, ...
    'ionosphere_shell_height_m',iono_shell_height_m, ...
    'ionosphere_vtec_tecu',vtec_tecu, ...
    'l1_range_reference_m',range_ref_m, ...
    'duration_s',duration_s, ...
    'enabled_effects',{enabled_effects_for_level(level)});
write_json(fullfile(truth_dir,'ground_truth.json'),gt);

% Sanity checks: data byte count and truth consistency.
d = dir(file_iq);
assert(d.bytes == 8*num_samples, 'iq.bin must contain 2 float32 per complex sample.');
assert(all(isfinite(f_inst_truth)), 'Non-finite instantaneous frequency truth.');
fprintf('\nFinished %s at level L%d.\n',case_id,level);
fprintf('Case: %s | %.2f s | %d samples | %.1f MB IQ\n', ...
    case_id,duration_s,num_samples,d.bytes/1e6);
fprintf('PUBLIC  (send ONLY this folder): %s\n',input_dir);
fprintf('PRIVATE (for evaluation only): %s\n',truth_dir);
fprintf('Clock offsets, ephemeris biases and ionosphere parameters are private.\n');
manifest_fid = fopen(manifest_file,'a');
fprintf(manifest_fid,'%s,L%d,0.1-draft,%.0f,%.0f,%d,%s\n', ...
    case_id,level,fc_hz,fs_hz,num_samples,level_description(level));
fclose(manifest_fid);
end
end
fprintf('\nFinished requested G4B challenge cases. Keep truth/ PRIVATE.\n');

%% -------- LOCAL FUNCTIONS (kept compatible with baseline 4B) --------
function [r_ecef, v_ecef] = prop_leo(t_orb,a_m,n_radps,p_vec,q_vec,OMEGA_E)
    u = n_radps*t_orb;
    r_eci = a_m*(cos(u)*p_vec + sin(u)*q_vec);
    v_eci = (a_m*n_radps)*(-sin(u)*p_vec + cos(u)*q_vec);
    th = OMEGA_E*t_orb;
    ct = cos(th); st = sin(th);
    x = ct.*r_eci(:,1) + st.*r_eci(:,2);
    y = -st.*r_eci(:,1) + ct.*r_eci(:,2);
    z = r_eci(:,3);
    r_ecef = [x,y,z];
    vx_r = ct.*v_eci(:,1) + st.*v_eci(:,2);
    vy_r = -st.*v_eci(:,1) + ct.*v_eci(:,2);
    v_ecef = [vx_r+OMEGA_E.*y, vy_r-OMEGA_E.*x, v_eci(:,3)];
end

function [f_dop,dist] = calc_doppler(t_rx,rx_ecef,t_start_orb,a_m,n_radps, ...
            p_vec,q_vec,OMEGA_E,fc_hz,C_LIGHT)
    tau = zeros(size(t_rx));
    for k = 1:4
        [r_s,~] = prop_leo(t_rx-tau+t_start_orb,a_m,n_radps,p_vec,q_vec,OMEGA_E);
        tau = vecnorm(r_s-rx_ecef,2,2)/C_LIGHT;
    end
    [r_s,v_s] = prop_leo(t_rx-tau+t_start_orb,a_m,n_radps,p_vec,q_vec,OMEGA_E);
    los = r_s-rx_ecef;
    dist = vecnorm(los,2,2);
    f_dop = -(fc_hz/C_LIGHT)*sum(v_s.*(los./dist),2);
end

function phi_iono = calc_iono_phase(t,rx_ecef,up_vec,t_start_orb, ...
           a_m,n_radps,p_vec,q_vec,OMEGA_E,fc_hz,C_LIGHT, ...
           R_earth,shell_h,vtec_tecu,TECU,IONO_K)
    % Use satellite direction at receive time for mapping function; the
    % light-time effect on elevation mapping is negligible at this fidelity.
    [r_s,~] = prop_leo(t+t_start_orb,a_m,n_radps,p_vec,q_vec,OMEGA_E);
    los = r_s-rx_ecef;
    los_unit = los./vecnorm(los,2,2);
    sin_el = max(-1,min(1,los_unit*up_vec'));
    cos_el = sqrt(max(0,1-sin_el.^2));
    mapping = 1./sqrt(1-(R_earth*cos_el/(R_earth+shell_h)).^2);
    stec = vtec_tecu*TECU.*mapping;  % electrons/m^2
    carrier_path_advance_m = IONO_K*stec/(fc_hz^2);
    phi_iono = 2*pi*(fc_hz/C_LIGHT)*carrier_path_advance_m;
end

function write_json(filename,record)
    f = fopen(filename,'w');
    assert(f >= 0,'Cannot write JSON: %s',filename);
    fwrite(f,jsonencode(record,'PrettyPrint',true),'char');
    fclose(f);
end

function effects = enabled_effects_for_level(level)
    all = {'L1_amplitude','L2_clock','L3_ephemeris','L4_ionosphere'};
    effects = all(1:level);
end

function description = level_description(level)
    descriptions = {'L0_baseline','L1_amplitude','L2_clock','L3_ephemeris','L4_ionosphere'};
    description = descriptions{level+1};
end
