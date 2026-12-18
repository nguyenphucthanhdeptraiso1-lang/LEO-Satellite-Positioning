# Tài liệu kỹ thuật Data Generator — Nhóm 4B

## 1. Mục tiêu và phạm vi

Sinh tín hiệu phức I/Q mà máy thu tĩnh quan sát từ vệ tinh LEO 3D, cùng thông tin quỹ đạo (ephemeris) để nhóm khác giải bài toán định vị bằng Doppler. Có hai chương trình: `generate_baseline.m` tạo L0; `generate_challenge.m` tạo **một case L1–L4 kết hợp**. Code MATLAB Online đã được người dùng chạy và hiển thị hoàn tất trên một bộ ví dụ 3,917,600 mẫu trong ~489.70 s; chưa có số liệu nghiệm thu độc lập tất cả tác động.

## 2. Các giả thiết cơ sở

- WGS-84: bán trục lớn `a=6,378,137 m`, flattening `1/298.257223563`; chuyển kinh/vĩ/độ cao sang ECEF.
- Quỹ đạo tròn ở 550 km, mô hình hai-vật-thể, vectơ cơ sở mặt phẳng quỹ đạo 3D, phép quay ECI→ECEF với tốc độ quay Trái Đất `7.2921159e-5 rad/s`.
- Carrier 137.5 MHz; lấy mẫu phức 8 kHz, I/Q xen kẽ float32 LE; mask góc ngẩng 10°; `C/N0` tại điểm gần nhất ≈49.03 dB-Hz.
- Giải trễ ánh sáng qua lặp `tau = ||r_sat(t_rx-tau)-r_rx|| / c`.

## 3. Tạo tín hiệu và công thức

Khoảng cách có tính light-time `rho(t)`; pha cơ sở `phi_D(t)= -2π (f_c/c)[rho(t)-rho(t_0)]`. Doppler vật lý có quy ước approaching-positive: `f_D(t)=-(f_c/c) v_sat(t_tx)·(r_sat(t_tx)-r_rx)/rho(t)` (mô hình tốc độ bậc một). Nhiễu phức Gaussian: `w=σ(N_I+jN_Q)`, `σ=sqrt[1/(2·10^((C/N0-10log10(fs))/10))]`.

Tổng hợp nâng cao: `x(t)=A(t)exp{j[phi_D(t)+phi_clock(t)+phi_iono(t)]}+w(t)`.

| Mức | Mô hình và cách tác động | Dữ liệu bị tác động |
|---|---|---|
| L1 | `A(t)=rho_min/rho(t)`, truyền sóng suy giảm biên độ, công suất nhiễu giữ cố định | IQ |
| L2 | `phi_clock=2π(Δf_0 t + 0.5·f_dot_clock·t²)` | IQ |
| L3 | Thêm sai số vị trí trong hệ RIC: `Δr=e_R·b_R+e_I·b_I+e_C·b_C`; vận tốc được cộng đạo hàm bias | Ephemeris **công bố** |
| L4 | Lớp mỏng điện ly ở 350 km: `STEC=VTEC/sqrt(1-[R cos(E)/(R+h_shell)]²)`; carrier phase advance gần đúng `phi_iono=2π (40.3·STEC)/(c·f_c)` | IQ |

L3 phải được thực hiện bằng **tín hiệu dựa trên quỹ đạo thật** nhưng `input/ephemeris.csv` cung cấp quỹ đạo lệch. `truth/true_ephemeris.csv` chứa quỹ đạo thật, không gửi cho bên giải. Mô hình L4 là xấp xỉ một lớp mỏng, chưa xét thời tiết không gian theo thời gian, từ trường hay nhiễu đa đường.

## 4. Interface file

```text
challenge_4B_L1_L4/
  input/iq.bin             # float32 little-endian I0,Q0,I1,Q1...
  input/ephemeris.csv      # t_s,x_m,y_m,z_m,vx_mps,vy_mps,vz_mps
  input/meta.json          # fc_hz, fs_hz, num_samples, prior, rx_height_m, ...
  truth/ground_truth.json  # bí mật: vị trí, tham số mô phỏng/seed
  truth/truth_doppler.csv  # t_s,f_D_hz,f_inst_hz
  truth/true_ephemeris.csv # quỹ đạo chưa làm sai
```

`f_D_hz` là Doppler hình học; `f_inst_hz` cộng offset/drift và thay đổi tức thời từ điện ly. Tuy nhiên, vì pha Doppler được nội suy từ cự ly và Doppler vật lý là biểu thức vận tốc bậc một, có thể xuất hiện sai khác số học rất nhỏ. Muốn nghiệm thu chính xác cao cần so pha đạo hàm mô phỏng với truth độc lập.

**Không đưa** `truth/`, `private_challenge_config.json` hoặc seed thật vào thư mục công khai trao đổi. Repo công khai chứa mã nguồn Generator và **cấu hình minh họa**; một challenge blind thực sự cần cấu hình riêng/seed khác, không lộ vị trí thật trong nguồn.

## 5. Cách chạy

Mở MATLAB Online và tải `src/data_generator/baseline/generate_challenge.m` lên MATLAB Drive, hoặc chạy từ thư mục chứa file. Chạy: `generate_challenge`. Thư mục đầu ra được tạo tại working directory, tên `challenge_4B_L1_L4`. Muốn có challenge bí mật, tạo bản sao `configs/private_challenge_config.EXAMPLE.json` thành `private_challenge_config.json` trong working directory, thay seed/tọa độ/tham số; **không commit file này**.

Kiểm tra: `dir('challenge_4B_L1_L4/input')`, `dir('challenge_4B_L1_L4/truth')`; byte của `iq.bin` phải là `8 * num_samples`. Các giá trị bí mật không nên lộ trong `meta.json` hoặc thông báo công khai.

## 6. Đánh giá chất lượng Generator

Kiểm tra tính tái lập với seed, kích thước file, tên cột, monotonic `t_s`, sai số ephemeris thật–công bố, clock phase/tần số, biên độ L1; xác nhận tên miền tham số đáp ứng thỏa thuận cuối. Chạy thuật toán 4B trên case thử để kiểm tra giao diện và đánh giá, **không chỉnh thuật toán theo Ground Truth của challenge nộp chính thức sau code freeze**.

## 7. Giới hạn và tính trung thực

Generator chứa bốn cơ chế nhiễu có thể bật đồng thời. Chưa có bằng chứng rằng thuật toán giải tốt mọi kết hợp; L3 có thể gây sai lệch khó nhận diện từ một pass, L4 là mô hình xấp xỉ, và mức nhiễu là tham số DEMO nếu chưa được thầy/nhóm 4A xác nhận. Công thức chi tiết nằm trong source MATLAB. Không gọi script này là chương trình tạo dữ liệu từ vệ tinh thật.
