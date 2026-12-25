# Hệ thống quản lý quán net Anh Em

Phân hệ quản lý đặt đồ ăn, nước uống trong hệ thống quản lý chung của quán net Anh Em.
Nhân viên nhận đơn gắn với máy và thời điểm, kiểm tra tồn kho tự động, theo dõi trạng thái đơn,
tự tổng hợp hóa đơn và báo cáo doanh thu, hàng tồn cho chủ quán.

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `docs/` | Phát biểu bài toán (Word) |
| `diagrams/` | Sơ đồ: use case, trình tự (PlantUML, UTF-8), ERD (`erd.png`, `erd.puml`) |
| `database/` | SQL Server 2017+: `01_tao_cau_truc.sql`, `02_du_lieu_mau.sql`, `03_view_ham_thutuc_trigger.sql` (chạy theo thứ tự 01 → 02 → 03) |
| `src/` | Mã nguồn (chưa có) |

## Quy ước làm việc nhóm

- Nhánh chính: `main`. Mỗi chức năng làm trên nhánh riêng `feature/<tên>`, gộp vào `main` bằng pull request.
- Commit viết rõ ràng, ví dụ: `docs: cập nhật use case`, `feat: thêm màn hình đặt món`.

## Thành viên

(điền tên các thành viên trong nhóm)
