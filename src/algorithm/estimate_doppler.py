import os
import sys
import json
import csv
import time
import numpy as np
from scipy.optimize import minimize


def estimate_doppler_from_case(case_dir: str = "data/baseline/base_L0"):
    t_start = time.perf_counter()

    # 1. Đọc thông số cấu hình & tín hiệu I/Q từ input/
    with open(f"{case_dir}/input/meta.json", "r", encoding="utf-8") as f:
        meta = json.load(f)

    fs = float(meta["fs_hz"])
    iq = np.fromfile(f"{case_dir}/input/iq.bin", dtype="<c8")

    # Cấu hình cửa sổ trượt: dài 0.5s (4000 mẫu), bước trượt 1.0s
    win_len = int(round(0.5 * fs))
    hop_len = int(round(1.0 * fs))
    n_win = (len(iq) - win_len) // hop_len + 1

    # Trục thời gian cục bộ căn giữa mỗi cửa sổ
    t_local = (np.arange(win_len, dtype=np.float64) - (win_len - 1) / 2.0) / fs
    hann = np.hanning(win_len)
    nfft = 16384
    freqs = np.fft.fftfreq(nfft, d=1.0 / fs)

    # Lưới quét f_dot ban đầu cho cửa sổ đầu tiên (-50 đến +5 Hz/s)
    init_fdot_grid = np.linspace(-50.0, 5.0, 56)
    init_bank = np.exp(-1j * np.pi * np.outer(init_fdot_grid, t_local**2)) * hann[None, :]

    os.makedirs(f"{case_dir}/output", exist_ok=True)
    out_csv = f"{case_dir}/output/doppler_estimates.csv"

    prev_fdot = None
    rows = []

    for k in range(n_win):
        start = k * hop_len
        seg = iq[start : start + win_len].astype(np.complex128)
        t_center = (start + win_len / 2.0) / fs

        # 2. Quét thô 2D (De-chirp + FFT)
        if prev_fdot is None:
            fdot_grid = init_fdot_grid
            bank = init_bank
        else:
            # Bám theo cửa sổ trước để giảm khối lượng tính toán (chạy nhẹ máy)
            fdot_grid = np.linspace(prev_fdot - 4.0, prev_fdot + 4.0, 17)
            bank = np.exp(-1j * np.pi * np.outer(fdot_grid, t_local**2)) * hann[None, :]

        specs = np.abs(np.fft.fft(bank * seg[None, :], n=nfft, axis=1))
        r_idx, c_idx = divmod(int(np.argmax(specs)), nfft)
        f0 = float(freqs[c_idx])
        fd0 = float(fdot_grid[r_idx])

        # 3. Tinh chỉnh (Fine search) cực đại hóa tích phân kết hợp
        def neg_coherent_mag(params):
            f_val, fd_val = params
            phase = -2.0 * np.pi * (f_val * t_local + 0.5 * fd_val * t_local**2)
            return -np.abs(np.dot(seg, np.exp(1j * phase)))

        opt = minimize(
            neg_coherent_mag,
            x0=[f0, fd0],
            method="Nelder-Mead",
            options={"xatol": 1e-6, "fatol": 1e-6},
        )
        f_hat, fdot_hat = float(opt.x[0]), float(opt.x[1])
        prev_fdot = fdot_hat

        # Tính SNR sau tích phân kết hợp
        sig_pow = (-opt.fun / win_len) ** 2
        tot_pow = float(np.mean(np.abs(seg) ** 2))
        noise_pow = max(tot_pow - sig_pow, 1e-15)
        snr_db = float(10.0 * np.log10(sig_pow / noise_pow) + 10.0 * np.log10(win_len))

        rows.append([round(t_center, 6), f_hat, fdot_hat, round(snr_db, 4), 1])

    # 4. Xuất file output/doppler_estimates.csv đúng chuẩn Interface
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(["t_s", "f_hat_hz", "fdot_hzps", "snr_db", "used"])
        writer.writerows(rows)

    elapsed = time.perf_counter() - t_start
    print(f"Hoàn tất Phase 1 trên '{case_dir}' trong {elapsed:.2f}s -> Đã xuất {len(rows)} mốc ra '{out_csv}'.")
    print(f"Mẫu đầu (t={rows[0][0]}s): f_hat = {rows[0][1]:.4f} Hz | Mẫu cuối (t={rows[-1][0]}s): f_hat = {rows[-1][1]:.4f} Hz")


if __name__ == "__main__":
    target_case = sys.argv[1] if len(sys.argv) > 1 else "data/baseline/base_L0"
    estimate_doppler_from_case(target_case)