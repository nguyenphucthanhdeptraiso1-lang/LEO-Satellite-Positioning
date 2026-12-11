import os
import sys
import json
import csv
import numpy as np

WGS84_A = 6378137.0
WGS84_F = 1.0 / 298.257223563
WGS84_E2 = WGS84_F * (2.0 - WGS84_F)


def lla_to_ecef(lat_deg: float, lon_deg: float, h_m: float) -> np.ndarray:
    lat, lon = np.deg2rad(lat_deg), np.deg2rad(lon_deg)
    sin_lat, cos_lat = np.sin(lat), np.cos(lat)
    N = WGS84_A / np.sqrt(1.0 - WGS84_E2 * sin_lat**2)
    return np.array([
        (N + h_m) * cos_lat * np.cos(lon),
        (N + h_m) * cos_lat * np.sin(lon),
        (N * (1.0 - WGS84_E2) + h_m) * sin_lat,
    ], dtype=np.float64)


def ecef_diff_to_enu(d_ecef: np.ndarray, ref_lat_deg: float, ref_lon_deg: float) -> np.ndarray:
    """Chuyển vector sai lệch ECEF (dx, dy, dz) sang hệ tọa độ cục bộ ENU (East, North, Up)."""
    lat, lon = np.deg2rad(ref_lat_deg), np.deg2rad(ref_lon_deg)
    slat, clat = np.sin(lat), np.cos(lat)
    slon, clon = np.sin(lon), np.cos(lon)

    R = np.array([
        [-slon,        clon,       0.0],
        [-slat * clon, -slat * slon, clat],
        [clat * clon,  clat * slon, slat],
    ], dtype=np.float64)
    return R @ d_ecef


def evaluate_case(case_dir: str = "data/baseline/base_L0"):
    # 1. Kiểm tra điều kiện hợp lệ (tồn tại đủ file output)
    est_dop_path = f"{case_dir}/output/doppler_estimates.csv"
    est_pos_path = f"{case_dir}/output/result.json"
    true_dop_path = f"{case_dir}/truth/truth_doppler.csv"
    true_pos_path = f"{case_dir}/truth/ground_truth.json"

    for p in [est_dop_path, est_pos_path, true_dop_path, true_pos_path]:
        if not os.path.exists(p):
            raise FileNotFoundError(f"Thiếu file bắt buộc để chấm điểm: {p}")

    # 2. Đọc dữ liệu Doppler thật & ước lượng
    t_true, f_true = [], []
    with open(true_dop_path, "r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            t_true.append(float(row["t_s"]))
            # Hỗ trợ cả tên cột f_inst_hz (HTML) lẫn f_doppler_hz
            f_val = row.get("f_inst_hz", row.get("f_D_hz", row.get("f_doppler_hz")))
            f_true.append(float(f_val))

    t_est, f_est = [], []
    with open(est_dop_path, "r", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if int(row.get("used", 1)) == 1:
                t_est.append(float(row["t_s"]))
                f_est.append(float(row["f_hat_hz"]))

    t_true = np.array(t_true, dtype=np.float64)
    f_true = np.array(f_true, dtype=np.float64)
    t_est = np.array(t_est, dtype=np.float64)
    f_est = np.array(f_est, dtype=np.float64)

    # Nội suy tuyến tính f_inst tại đúng các mốc thời gian t_k của thuật toán (Mục 8 HTML)
    f_true_interp = np.interp(t_est, t_true, f_true)
    doppler_err = f_est - f_true_interp
    doppler_mae = float(np.mean(np.abs(doppler_err)))
    doppler_rmse = float(np.sqrt(np.mean(doppler_err**2)))

    # 3. Đọc tọa độ thật & tọa độ ước lượng
    with open(true_pos_path, "r", encoding="utf-8") as f:
        gt = json.load(f)
    with open(est_pos_path, "r", encoding="utf-8") as f:
        res = json.load(f)

    true_lat = float(gt["rx_lat_deg"])
    true_lon = float(gt["rx_lon_deg"])
    true_h = float(gt["rx_h_m"])
    r_true = np.array(gt.get("rx_ecef_m", lla_to_ecef(true_lat, true_lon, true_h)), dtype=np.float64)

    est_lat = float(res["lat_deg"])
    est_lon = float(res["lon_deg"])
    est_h = float(res["h_m"])
    r_est = lla_to_ecef(est_lat, est_lon, est_h)

    # Tính sai số ENU (East, North, Up) & sai số 3D ECEF
    d_ecef = r_est - r_true
    d_enu = ecef_diff_to_enu(d_ecef, true_lat, true_lon)
    east_err = float(d_enu[0])
    north_err = float(d_enu[1])
    up_err = float(d_enu[2])
    horiz_err = float(np.hypot(east_err, north_err))
    err_3d = float(np.linalg.norm(d_ecef))

    metrics = {
        "valid": True,
        "case_dir": case_dir,
        "n_doppler_used": int(len(t_est)),
        "doppler_mae_hz": doppler_mae,
        "doppler_rmse_hz": doppler_rmse,
        "position_error_horizontal_m": horiz_err,
        "position_error_3d_m": err_3d,
        "east_error_m": east_err,
        "north_error_m": north_err,
        "up_error_m": up_err,
    }

    metrics_path = f"{case_dir}/output/metrics.json"
    with open(metrics_path, "w", encoding="utf-8") as f:
        json.dump(metrics, f, indent=2)

    print(f"================ BÁO CÁO ĐÁNH GIÁ ({case_dir}) ================")
    print(f"1. Doppler MAE        : {doppler_mae:.6f} Hz")
    print(f"2. Doppler RMSE       : {doppler_rmse:.6f} Hz")
    print(f"3. Sai số ngang (ENU) : {horiz_err:.3f} m  (Đông: {east_err:+.3f} m, Bắc: {north_err:+.3f} m)")
    print(f"4. Sai số độ cao (Up) : {up_err:+.3f} m")
    print(f"5. Sai số không gian 3D: {err_3d:.3f} m")
    print(f"-> Đã lưu chi tiết tại '{metrics_path}'")


if __name__ == "__main__":
    target_case = sys.argv[1] if len(sys.argv) > 1 else "data/baseline/base_L0"
    evaluate_case(target_case)