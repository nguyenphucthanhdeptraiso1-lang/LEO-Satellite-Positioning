import os
import sys
import json
import csv
import time
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.optimize import least_squares

# Hằng số Trái Đất WGS-84 & Tốc độ ánh sáng
WGS84_A = 6378137.0
WGS84_F = 1.0 / 298.257223563
WGS84_E2 = WGS84_F * (2.0 - WGS84_F)
C_LIGHT = 299792458.0


def lla_to_ecef(lat_deg: float, lon_deg: float, h_m: float) -> np.ndarray:
    """Chuyển đổi tọa độ địa lý (Lat, Lon, H) sang tọa độ vuông góc ECEF (m)."""
    lat, lon = np.deg2rad(lat_deg), np.deg2rad(lon_deg)
    sin_lat, cos_lat = np.sin(lat), np.cos(lat)
    N = WGS84_A / np.sqrt(1.0 - WGS84_E2 * sin_lat**2)
    return np.array([
        (N + h_m) * cos_lat * np.cos(lon),
        (N + h_m) * cos_lat * np.sin(lon),
        (N * (1.0 - WGS84_E2) + h_m) * sin_lat,
    ], dtype=np.float64)


def estimate_position_from_case(case_dir: str = "data/baseline/base_L0", solve_3d: bool = False, robust: bool = False):
    t_start = time.perf_counter()

    # 1. Đọc meta.json (hỗ trợ cả cấu trúc phẳng lẫn lồng nhau)
    with open(f"{case_dir}/input/meta.json", "r", encoding="utf-8") as f:
        meta = json.load(f)

    fc_hz = float(meta["fc_hz"])
    rx_h_known = float(meta.get("rx_height_m", 0.0))
    prior_lat = float(meta.get("prior_lat_deg", meta.get("prior", {}).get("lat_deg")))
    prior_lon = float(meta.get("prior_lon_deg", meta.get("prior", {}).get("lon_deg")))

    # 2. Đọc ephemeris.csv và tạo hàm nội suy CubicSpline
    t_eph, pos_eph, vel_eph = [], [], []
    with open(f"{case_dir}/input/ephemeris.csv", "r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            t_eph.append(float(row["t_s"]))
            pos_eph.append([float(row["x_m"]), float(row["y_m"]), float(row["z_m"])])
            vel_eph.append([float(row["vx_mps"]), float(row["vy_mps"]), float(row["vz_mps"])])

    cs_pos = CubicSpline(np.array(t_eph), np.array(pos_eph))
    cs_vel = CubicSpline(np.array(t_eph), np.array(vel_eph))

    # 3. Đọc kết quả ước lượng Doppler từ Phase 1 (output/doppler_estimates.csv)
    t_obs, f_obs = [], []
    with open(f"{case_dir}/output/doppler_estimates.csv", "r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if int(row.get("used", 1)) == 1:
                t_obs.append(float(row["t_s"]))
                f_obs.append(float(row["f_hat_hz"]))

    t_obs = np.array(t_obs, dtype=np.float64)
    f_obs = np.array(f_obs, dtype=np.float64)
    if len(t_obs) < (8 if solve_3d else 6):
        raise ValueError("Not enough valid Doppler observations for position estimation.")

    # Chuẩn hóa thời gian về [-1, 1] để ước lượng trôi đồng hồ ổn định số học
    t_mid = 0.5 * (t_obs[0] + t_obs[-1])
    t_half = max(0.5 * (t_obs[-1] - t_obs[0]), 1e-6)
    t_norm = (t_obs - t_mid) / t_half

    # Hàm dự đoán tần số Doppler hình học (có tính trễ truyền ánh sáng)
    def predict_doppler(rx_ecef: np.ndarray) -> np.ndarray:
        tau = np.zeros_like(t_obs)
        for _ in range(4):
            r_sat = cs_pos(t_obs - tau)
            tau = np.linalg.norm(r_sat - rx_ecef, axis=1) / C_LIGHT
        t_tx = t_obs - tau
        r_sat = cs_pos(t_tx)
        v_sat = cs_vel(t_tx)
        los = r_sat - rx_ecef
        dist = np.linalg.norm(los, axis=1)
        v_rad = np.sum(v_sat * (los / dist[:, None]), axis=1)
        return -(fc_hz / C_LIGHT) * v_rad

    # 4. Giải bài toán tối ưu hóa bình phương tối thiểu phi tuyến
    if not solve_3d:
        # Chế độ Baseline L0: h đã biết, tìm (lat, lon, c0, c1)
        x0 = np.array([prior_lat, prior_lon, 0.0, 0.0], dtype=np.float64)

        def residuals_2d(params):
            rx = lla_to_ecef(params[0], params[1], rx_h_known)
            return (predict_doppler(rx) + params[2] + params[3] * t_norm) - f_obs

        opt = least_squares(residuals_2d, x0, method="lm", xtol=1e-12, ftol=1e-12)
        if robust:
            # Optional challenge mode: re-fit with robust loss after L2-compatible
            # clock-offset/drift least-squares initialization. Protects against
            # occasional corrupted Doppler windows; not a full L3/L4 correction.
            opt = least_squares(residuals_2d, opt.x, method="trf",
                                loss="soft_l1", f_scale=0.15,
                                x_scale=[0.1, 0.1, 10.0, 10.0],
                                max_nfev=500, xtol=1e-12, ftol=1e-12)
        lat_est, lon_est, c0, c1 = opt.x
        h_est = rx_h_known
    else:
        # Chế độ 3D đầy đủ: giải đồng thời (lat, lon, h, c0, c1)
        x0 = np.array([prior_lat, prior_lon, rx_h_known, 0.0, 0.0], dtype=np.float64)

        def residuals_3d(params):
            rx = lla_to_ecef(params[0], params[1], params[2])
            return (predict_doppler(rx) + params[3] + params[4] * t_norm) - f_obs

        opt = least_squares(residuals_3d, x0, method="trf", x_scale=[0.1, 0.1, 100.0, 1.0, 1.0])
        if robust:
            opt = least_squares(residuals_3d, opt.x, method="trf",
                                loss="soft_l1", f_scale=0.15,
                                x_scale=[0.1, 0.1, 100.0, 10.0, 10.0],
                                max_nfev=500)
        lat_est, lon_est, h_est, c0, c1 = opt.x

    rx_ecef_est = lla_to_ecef(lat_est, lon_est, h_est)
    rms_hz = float(np.sqrt(np.mean(opt.fun**2)))
    elapsed = time.perf_counter() - t_start

    # 5. Xuất kết quả ra output/result.json đúng chuẩn Interface HTML
    result = {
        "success": bool(opt.success),
        "lat_deg": float(lat_est),
        "lon_deg": float(lon_est),
        "h_m": float(h_est),
        "ecef_m": rx_ecef_est.tolist(),
        "df_hz": float(c0),
        "clock_rate_coef_hz": float(c1),
        "rms_hz": rms_hz,
        "n_used": int(len(t_obs)),
        "runtime_s": float(elapsed),
        "interface_version": meta.get("interface_version", "0.1-draft"),
        "robust_mode": bool(robust),
    }

    out_json = f"{case_dir}/output/result.json"
    with open(out_json, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2)

    print(f"Hoàn tất Phase 2 trên '{case_dir}' trong {elapsed:.3f}s -> Đã lưu '{out_json}'.")
    print(f"Tọa độ ước lượng: Lat = {lat_est:.6f}°N, Lon = {lon_est:.6f}°E, H = {h_est:.2f} m")
    print(f"Sai số khớp đường cong Doppler (RMS): {rms_hz:.6f} Hz")


if __name__ == "__main__":
    target_case = sys.argv[1] if len(sys.argv) > 1 else "data/baseline/base_L0"
    is_3d = "--3d" in sys.argv
    robust_mode = "--robust" in sys.argv
    estimate_position_from_case(target_case, solve_3d=is_3d, robust=robust_mode)