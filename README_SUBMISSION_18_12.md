# Hướng dẫn nộp phiên bản Final ngày 18/12/2026

**Repo root:** `index.html` (trang web tĩnh), `README.md`, `requirements.txt`, thư mục `src/` và `docs/`.

Tài liệu đúng yêu cầu: `docs/BASELINE_AGREEMENT.md`, `docs/DATA_GENERATOR.md`, `docs/ALGORITHM.md`. Poster A3 nộp sau, trước 23/12/2026.

## Nộp trên repo đang làm việc của bạn (không tạo lịch sử Git mới)

1. Giải nén gói này ra thư mục tạm.
2. Copy các **file nguồn/document/site đã cập nhật** vào repo GitHub đang mở bằng VS Code. Không copy đè `.git/`, không copy output/truth riêng hoặc private config.
3. Chạy `python -m pip install -r requirements.txt` và kiểm thử baseline bằng ba lệnh Python cho Doppler, Position, Evaluator.
4. Chạy `git status --short --branch`, `git diff --stat`, `git diff --check` để kiểm tra trước commit.
5. `git add index.html README.md README_SUBMISSION_18_12.md requirements.txt .gitignore src/algorithm/estimate_position.py src/data_generator/baseline/generate_challenge.m docs/BASELINE_AGREEMENT.md docs/DATA_GENERATOR.md docs/ALGORITHM.md docs/RELEASE_CHECKLIST.md configs/private_challenge_config.EXAMPLE.json AI_USAGE.md`
6. `git diff --cached --name-only` để xác nhận danh sách. Chỉ sau khi kiểm tra secret: `git commit -m "Final 18-12-2026: LEO 4B generator algorithm docs and static web"`
7. `git push origin HEAD` (xác nhận nhánh hiện tại và quyền push). `git rev-parse HEAD` ghi commit hash và gửi thầy.

**Quan trọng:** Các bước git trên chỉ là hướng dẫn. Bản ZIP này không kết nối với GitHub và không có lịch sử Git của repo trên máy bạn; không thể xác nhận đã push/commit thay bạn. Nếu repo là private, cần cấp quyền cho thầy. Không commit poster trong đợt 18/12 nếu chưa xong.
