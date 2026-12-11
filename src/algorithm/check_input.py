import json
import csv
import numpy as np

CASE_DIR = "data/baseline/base_L0/input"

# 1. Đọc cấu hình meta.json
with open(f"{CASE_DIR}/meta.json", "r", encoding="utf-8") as f:
    meta = json.load(f)

print("=== 1. META.JSON ===")
print(f"Tần số sóng mang (f_c): {meta['fc_hz'] / 1e6:.2f} MHz")
print(f"Tần số lấy mẫu (f_s)  : {meta['fs_hz']} Hz")
print(f"Số mẫu I/Q khai báo   : {meta['num_samples']}")
print(f"Độ cao máy thu đã biết: {meta['rx_height_m']} m")

# Hỗ trợ cả dạng meta.json phẳng (HTML) lẫn dạng lồng nhau (mẫu base_L0)
prior_lat = meta.get("prior_lat_deg", meta.get("prior", {}).get("lat_deg"))
prior_lon = meta.get("prior_lon_deg", meta.get("prior", {}).get("lon_deg"))
print(f"Vị trí ước chừng prior: ({prior_lat:.4f}°N, {prior_lon:.4f}°E)")

# 2. Đọc quỹ đạo vệ tinh ephemeris.csv
t_eph, pos_eph, vel_eph = [], [], []
with open(f"{CASE_DIR}/ephemeris.csv", "r", encoding="utf-8") as f:
    reader = csv.DictReader(f)
    for row in reader:
        t_eph.append(float(row["t_s"]))
        pos_eph.append([float(row["x_m"]), float(row["y_m"]), float(row["z_m"])])
        vel_eph.append([float(row["vx_mps"]), float(row["vy_mps"]), float(row["vz_mps"])])

print("\n=== 2. EPHEMERIS.CSV ===")
print(f"Số mốc quỹ đạo : {len(t_eph)} dòng (từ {t_eph[0]}s đến {t_eph[-1]}s)")
print(f"Vị trí vệ tinh tại t=0: {pos_eph[1]} m")

# 3. Đọc tín hiệu phức iq.bin (float32 little-endian interleaved)
iq = np.fromfile(f"{CASE_DIR}/iq.bin", dtype="<c8")
print("\n=== 3. IQ.BIN ===")
print(f"Số mẫu đọc được: {len(iq)} mẫu phức (thời lượng: {len(iq)/meta['fs_hz']:.2f} giây)")
print(f"3 mẫu đầu tiên : {iq[:3]}")