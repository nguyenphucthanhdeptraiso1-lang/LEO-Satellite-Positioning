# Checklist nộp FINAL — 18/12/2026

- [ ] Kiểm tra nội dung và xác nhận baseline được giảng viên/4A duyệt.
- [x] Có `docs/BASELINE_AGREEMENT.md`, `docs/DATA_GENERATOR.md`, `docs/ALGORITHM.md`.
- [x] Có `index.html` tại **root**, hoạt động offline (static site).
- [x] Có Generator `generate_baseline.m`, `generate_challenge.m`, hai pha Algorithm, Evaluator.
- [ ] Chạy end-to-end test trên máy người nộp; ghi rõ terminal và kết quả thật.
- [ ] Xác nhận nội dung `private_challenge_config.json`, `truth/` bí mật không nằm trong commit, đặc biệt không leak seed/địa điểm thử thách cuối.
- [ ] `git status`, rà soát file lớn và file secret trước `git add`.
- [ ] Commit và push, kiểm tra SHA trên trang GitHub và được thầy xác nhận phiên bản.
- [ ] Thử GitHub Pages (nếu được yêu cầu) và mở `index.html` trên trình duyệt.
- [ ] Trao đổi challenge blind và báo cáo pass/fail sau Code Freeze.
- [ ] Poster A3 và commit trước 23/12/2026 (không cần trong final commit 18/12).

**Cảnh báo:** Repo ZIP có thể chứa các bộ `data/**/truth/` mẫu L0 đã công khai. Không dùng các bộ truth mẫu để tạo challenge blind chính thức. Repo Generator công khai chứa thông số DEMO; cấu hình riêng `private_challenge_config.json` phải nằm ngoài Git.
