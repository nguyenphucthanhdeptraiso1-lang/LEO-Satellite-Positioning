# Tài liệu kỹ thuật Algorithm — Nhóm 4B

## 1. Mục tiêu

Từ tín hiệu IQ và ephemeris của một lần vệ tinh LEO đi qua, ước lượng đường Doppler rồi suy ra vị trí máy thu tĩnh. Giữ **tách biệt** giữa hai pha ước lượng và evaluator, không đọc `truth/` để giải.

## 2. Phase 1 — Ước lượng Doppler

- Đọc `input/meta.json` để biết `fs_hz`, sau đó đọc `input/iq.bin` như mảng complex64 little-endian.
- Chia cửa sổ 0.5 giây (4000 mẫu ở 8kHz), hop 1 giây; dùng Hann window.
- Tại mỗi cửa sổ, quét Doppler rate `f_dot`, thực hiện **dechirp** `s'(τ)=s(τ)·exp(-jπ f_dot τ²)`, FFT 16,384 điểm để tìm vùng có năng lượng tập trung.
- Tinh chỉnh đồng thời tần số và tốc độ thay đổi tần số qua tối đa hóa `|Σ s(τ) exp[-j2π(fτ+0.5 f_dot τ²)]|` bằng Nelder–Mead; tiếp tục bám theo cửa sổ trước để giảm độ phức tạp.
- Xuất `output/doppler_estimates.csv`: `t_s,f_hat_hz,fdot_hzps,snr_db,used`.

**Giới hạn:** FFT/dechirp vẫn có thể nhầm cực đại khi SNR thấp, có scintillation hoặc nhiều tín hiệu. Thuật toán không tự giải điều chế dữ liệu thực, không có acquisition đa vệ tinh.

## 3. Phase 2 — Ước lượng vị trí

- Nội suy tọa độ và vận tốc trong `input/ephemeris.csv` bằng cubic spline; lặp trễ truyền để lấy trạng thái vệ tinh tại thời điểm phát.
- Từ một vị trí ứng viên `p_rx`, tính Doppler: `f_pred=-(fc/c) v_sat·(r_sat-p_rx)/||r_sat-p_rx||`.
- Tối ưu theo phương pháp nonlinear least squares để giảm `Σ[f_pred(t_k;p_rx)+c_0+c_1·t_norm(t_k)-f_hat(t_k)]²`. Hai hệ số hiệu chỉnh hấp thu offset tần số không đổi và drift tuyến tính; `t_norm` chuẩn hóa thời gian cho ổn định số.
- Baseline L0: `h=rx_height_m` biết trước; tìm lat/lon/c0/c1. Full 3D: tìm lat/lon/h/c0/c1, cần hình học quan sát đủ tốt và dễ suy biến hơn.
- **Nâng cấp tùy chọn `--robust`:** sau nghiệm least-squares thường, tái tối ưu với soft-L1 robust loss (`f_scale=0.15 Hz`) giảm tác động cửa sổ Doppler ngoại lệ. Đây là cải tiến cho L1/L2 hoặc lỗi tracking riêng lẻ; không phải phép sửa chính xác mọi sai lệch L3/L4.

## 4. Khả năng xử lý challenge L1–L4

| Tác động | Năng lực hiện có | Giới hạn |
|---|---|---|
| L1 biên độ | Doppler estimator tối đa hóa năng lượng sau tích phân; robust tùy chọn hỗ trợ khi cửa sổ lỗi | SNR thấp có thể mất tracking |
| L2 clock | Ước lượng `c0, c1` trong position fit | Chỉ mô hình offset + drift tuyến tính; không hỗ trợ clock ngẫu nhiên phức tạp |
| L3 ephemeris | Input theo interface vẫn xử lý được | **Không tự khôi phục quỹ đạo thật**; bias RIC tạo sai số hệ thống trong vị trí |
| L4 điện ly | Hấp thu phần chậm biến thiên vào clock + robust fit | **Không có bộ ước lượng VTEC độc lập**; biến thiên phi tuyến còn gây bias |

Kết luận: **hệ thống có thể chạy thử dữ liệu tổng hợp**, nhưng chưa có chứng cứ đạt ngưỡng accuracy trước khi test và kiểm tra từng trường hợp. Không nên ghi “đã giải hoàn toàn L1–L4”.

## 5. Interface, lệnh và đánh giá

```bash
python -m pip install -r requirements.txt
python src/algorithm/check_input.py data/baseline/base_L0
python src/algorithm/estimate_doppler.py data/baseline/base_L0
python src/algorithm/estimate_position.py data/baseline/base_L0
python src/evaluator/evaluate.py data/baseline/base_L0
# Optional challenge-style robust fitting:
python src/algorithm/estimate_position.py path/to/case --robust
# Optional experimental unknown-height mode:
python src/algorithm/estimate_position.py path/to/case --3d --robust
```

Evaluator nội bộ (có `truth/`) so sánh `f_hat_hz` với `truth_doppler.csv:f_inst_hz` và vị trí dự đoán với `ground_truth.json`. Doppler MAE = `mean|f_hat-f_truth|`, RMSE = `sqrt(mean[(f_hat-f_truth)^2])`. Sai số ngang `sqrt(E²+N²)` và 3D ECEF `||p_est-p_true||`. Không đọc `truth/` ở hai pha algorithm.

## 6. Kết quả baseline đã chạy (theo terminal nhóm 4B)

| Dữ liệu | Doppler MAE | Doppler RMSE | Sai số ngang |
|---|---:|---:|---:|
| MATLAB L0 nhóm 4B | 0.041879 Hz | 0.046697 Hz | 12.325 m |
| Baseline L0 nhóm 4A | 0.003173 Hz | 0.003963 Hz | 2.220 m |

Đây là **hai ca kiểm tra L0**, không được suy diễn thành độ chính xác trung bình trên Challenge L1–L4. Độ cao L0 đã biết nên sai số Up ~0 không chứng minh chế độ 3D.

## 7. Hạn chế và cải thiện trong tương lai

Thử nghiệm 10–20 seeds khác nhau, đánh giá outlier sensitivity, regularize bias RIC theo nhiều pass, hiệu chỉnh ionosphere theo tần số hoặc VTEC độc lập, thống nhất metric và ngưỡng pass/fail với giảng viên. Trước blind challenge, ghi lại commit hash và không sửa algorithm sau khi nhìn dữ liệu chính thức.
