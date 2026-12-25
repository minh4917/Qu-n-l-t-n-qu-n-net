/* =====================================================================
   HỆ THỐNG QUẢN LÝ QUÁN NET ANH EM - PHÂN HỆ ĐẶT ĐỒ ĂN, NƯỚC UỐNG
   File 2/3: Dữ liệu mẫu (chạy sau 01_tao_cau_truc.sql, trước file 3)
   Lưu ý: file này chạy TRƯỚC các trigger nên dữ liệu được nhập trực tiếp,
          tồn kho/tổng tiền đã được tính sẵn cho khớp nhau.
   ===================================================================== */

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanNetAnhEm;
GO

/* ---------------- Khu vực, máy trạm ---------------- */
INSERT INTO KhuVuc (MaKhu, TenKhu, DonGiaGio) VALUES
('KV01', N'Khu thường', 12000),
('KV02', N'Khu VIP',    15000);

INSERT INTO MayTram (MaMay, TenMay, MaKhu, CauHinh, TrangThai) VALUES
('M01', N'Máy 01', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Trống'),
('M02', N'Máy 02', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Trống'),
('M03', N'Máy 03', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Đang sử dụng'),
('M04', N'Máy 04', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Trống'),
('M05', N'Máy 05', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Trống'),
('M06', N'Máy 06', 'KV01', N'i5-12400F / RTX 3050 / 16GB / 144Hz', N'Trống'),
('M07', N'Máy 07', 'KV02', N'i7-13700F / RTX 4060 / 32GB / 240Hz', N'Đang sử dụng'),
('M08', N'Máy 08', 'KV02', N'i7-13700F / RTX 4060 / 32GB / 240Hz', N'Trống'),
('M09', N'Máy 09', 'KV02', N'i7-13700F / RTX 4060 / 32GB / 240Hz', N'Trống'),
('M10', N'Máy 10', 'KV02', N'i7-13700F / RTX 4060 / 32GB / 240Hz', N'Bảo trì');

/* ---------------- Nhân viên, tài khoản (mật khẩu mẫu: 123456, lưu dạng băm) ---------------- */
INSERT INTO NhanVien (MaNV, HoTen, ChucVu, SoDienThoai, TrangThai) VALUES
('NV01', N'Trần Văn Hùng',  N'Quản lý',     '0988111222', N'Đang làm'),
('NV02', N'Nguyễn Thị Lan', N'Thu ngân',    '0988333444', N'Đang làm'),
('NV03', N'Lê Văn Minh',    N'Thu ngân',    '0988555666', N'Đang làm'),
('NV04', N'Phạm Thị Hoa',   N'Bếp/Pha chế', '0988777888', N'Đang làm'),
('NV05', N'Đỗ Quang Huy',   N'Kỹ thuật',    '0988999000', N'Đang làm'),
('NV06', N'Vũ Hải Nam',     N'Quản trị',    '0977123456', N'Đang làm');

INSERT INTO TaiKhoan (TenDangNhap, MatKhauHash, VaiTro, TrangThai, MaNV) VALUES
('chuquan', HASHBYTES('SHA2_256', N'123456'), N'Quản lý',     N'Hoạt động', 'NV01'),
('lan.tn',  HASHBYTES('SHA2_256', N'123456'), N'Thu ngân',    N'Hoạt động', 'NV02'),
('minh.lv', HASHBYTES('SHA2_256', N'123456'), N'Thu ngân',    N'Hoạt động', 'NV03'),
('hoa.pt',  HASHBYTES('SHA2_256', N'123456'), N'Bếp/Pha chế', N'Hoạt động', 'NV04'),
('huy.dq',  HASHBYTES('SHA2_256', N'123456'), N'Kỹ thuật',    N'Hoạt động', 'NV05'),
('admin',   HASHBYTES('SHA2_256', N'123456'), N'Quản trị',    N'Hoạt động', 'NV06');

/* ---------------- Ca làm việc ---------------- */
SET IDENTITY_INSERT CaLamViec ON;
INSERT INTO CaLamViec (MaCa, MaNV, NgayLam, TenCa, TienDauCa, TienThuTrongCa, TienCuoiCa) VALUES
(1, 'NV02', '2026-12-15', N'Chiều', 500000, 420000, 920000),   -- đã giao ca, chênh lệch 0
(2, 'NV03', '2026-12-15', N'Tối',   500000,  24000, NULL);     -- ca đang mở, mới thu 24.000 tiền mặt
SET IDENTITY_INSERT CaLamViec OFF;

/* ---------------- Khách hàng ---------------- */
INSERT INTO KhachHang (MaKH, HoTen, SoDienThoai, NgaySinh, SoDu, HangHoiVien) VALUES
('KH001', N'Nguyễn Văn B',   '0901234567', '1998-05-12', 150000, N'Bạc'),
('KH002', N'Trần Minh Khoa', '0912345678', '2001-09-03', 200000, N'Vàng'),
('KH003', N'Lê Thị Mai',     '0923456789', '2000-01-20',  50000, N'Thường'),
('KH004', N'Phạm Quốc Bảo',  '0934567890', '1999-07-07',      0, N'Thường'),
('KH005', N'Hoàng Gia Huy',  '0945678901', '2002-11-30',  80000, N'Thường');

/* ---------------- Danh mục, thực đơn, kho ---------------- */
INSERT INTO DanhMucMon (MaDM, TenDM) VALUES
('DM01', N'Đồ ăn'),
('DM02', N'Nước uống'),
('DM03', N'Ăn vặt');

INSERT INTO Mon (MaMon, TenMon, MaDM, DonViTinh, DonGia, HinhAnh, DangBan) VALUES
('MN01', N'Mì tôm trứng',      'DM01', N'tô',   15000, N'img/mi-tom-trung.jpg', 1),
('MN02', N'Cơm gà',            'DM01', N'phần', 35000, N'img/com-ga.jpg', 1),
('MN03', N'Khoai tây chiên',   'DM03', N'phần', 25000, N'img/khoai-tay-chien.jpg', 1),
('MN04', N'Xúc xích nướng',    'DM03', N'cái',  12000, N'img/xuc-xich.jpg', 1),
('MN05', N'Bánh mì ốp la',     'DM01', N'cái',  20000, N'img/banh-mi-op-la.jpg', 1),
('MN06', N'Nước suối',         'DM02', N'chai',  8000, N'img/nuoc-suoi.jpg', 1),
('MN07', N'Coca-Cola',         'DM02', N'lon',  12000, N'img/coca.jpg', 1),
('MN08', N'Bò húc',            'DM02', N'lon',  18000, N'img/bo-huc.jpg', 1),
('MN09', N'Trà đá',            'DM02', N'ly',    5000, N'img/tra-da.jpg', 1),
('MN10', N'Cà phê sữa',        'DM02', N'ly',   15000, N'img/ca-phe-sua.jpg', 1),
('MN11', N'Trà đào',           'DM02', N'ly',   20000, N'img/tra-dao.jpg', 1),
('MN12', N'Snack khoai tây',   'DM03', N'gói',  10000, N'img/snack.jpg', 1);

INSERT INTO KhoHang (MaMon, SoLuongTon, MucCanhBao) VALUES
('MN01', 38, 10),
('MN02', 20,  5),
('MN03', 14,  5),
('MN04', 30, 10),
('MN05', 25,  5),
('MN06', 57, 20),
('MN07', 47, 20),
('MN08',  4, 10),      -- dưới mức cảnh báo
('MN09', 99, 30),
('MN10', 50, 10),
('MN11', 30, 10),
('MN12',  4, 10);      -- dưới mức cảnh báo

/* ---------------- Nhà cung cấp, phiếu nhập ---------------- */
INSERT INTO NhaCungCap (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES
('NCC01', N'Đại lý nước giải khát Hưng Phát', '0281234567', N'12 Lê Lợi, Quận 1'),
('NCC02', N'Cửa hàng thực phẩm Minh Anh',     '0287654321', N'45 Nguyễn Trãi, Quận 5');

SET IDENTITY_INSERT PhieuNhap ON;
INSERT INTO PhieuNhap (MaPN, NgayNhap, MaNCC, MaNV, TongTien) VALUES
(1, '2026-12-10T09:00:00', 'NCC01', 'NV01', 1068000),
(2, '2026-12-12T09:30:00', 'NCC02', 'NV01',  610000);
SET IDENTITY_INSERT PhieuNhap OFF;

INSERT INTO ChiTietPhieuNhap (MaPN, MaMon, SoLuong, GiaNhap) VALUES
(1, 'MN06', 60,  5000),
(1, 'MN07', 48,  9000),
(1, 'MN08', 24, 14000),
(2, 'MN01', 40, 10000),
(2, 'MN04', 30,  7000);

/* ---------------- Phiên chơi ---------------- */
SET IDENTITY_INSERT PhienChoi ON;
INSERT INTO PhienChoi (MaPhien, MaKH, MaMay, GioBatDau, GioKetThuc, TienGio, TrangThai) VALUES
(1, 'KH001', 'M01', '2026-12-15T18:00:00', '2026-12-15T20:30:00', 30000, N'Kết thúc'),   -- 150 phút x 12.000/giờ
(2, NULL,    'M02', '2026-12-15T18:30:00', '2026-12-15T19:30:00', 12000, N'Kết thúc'),   -- 60 phút, khách vãng lai
(3, 'KH002', 'M07', '2026-12-15T19:00:00', NULL,                  NULL,  N'Đang chơi'),
(4, NULL,    'M03', '2026-12-15T20:00:00', NULL,                  NULL,  N'Đang chơi');
SET IDENTITY_INSERT PhienChoi OFF;

/* ---------------- Đơn gọi món và chi tiết ---------------- */
SET IDENTITY_INSERT DonGoiMon ON;
INSERT INTO DonGoiMon (MaDon, MaPhien, ThoiDiemDat, TrangThai, GhiChu, TongTien) VALUES
(1, 1, '2026-12-15T18:40:00', N'Đã thanh toán', NULL,                31000),
(2, 2, '2026-12-15T19:05:00', N'Đã thanh toán', N'Lấy đá riêng',    12000),
(3, 3, '2026-12-15T20:50:00', N'Chờ xác nhận',  NULL,                40000),
(4, 3, '2026-12-15T20:40:00', N'Đang chuẩn bị', NULL,                36000),
(5, 3, '2026-12-15T20:20:00', N'Đã giao',       N'Nhiều tương ớt',   25000),
(6, 4, '2026-12-15T20:45:00', N'Từ chối',       NULL,                30000);
SET IDENTITY_INSERT DonGoiMon OFF;

INSERT INTO ChiTietDon (MaDon, MaMon, SoLuong, DonGia) VALUES
(1, 'MN01', 1, 15000),
(1, 'MN06', 2,  8000),
(2, 'MN07', 1, 12000),
(3, 'MN02', 1, 35000),
(3, 'MN09', 1,  5000),
(4, 'MN08', 2, 18000),
(5, 'MN03', 1, 25000),
(6, 'MN01', 2, 15000);

/* ---------------- Lịch sử trạng thái đơn ---------------- */
INSERT INTO LichSuTrangThaiDon (MaDon, TrangThai, ThoiDiem, MaNV, LyDo) VALUES
(1, N'Chờ xác nhận', '2026-12-15T18:40:00', NULL,   NULL),
(1, N'Đang chuẩn bị','2026-12-15T18:41:00', 'NV03', NULL),
(1, N'Đã giao',      '2026-12-15T18:52:00', 'NV03', NULL),
(1, N'Đã thanh toán','2026-12-15T20:35:00', 'NV03', NULL),
(2, N'Chờ xác nhận', '2026-12-15T19:05:00', NULL,   NULL),
(2, N'Đang chuẩn bị','2026-12-15T19:06:00', 'NV03', NULL),
(2, N'Đã giao',      '2026-12-15T19:12:00', 'NV03', NULL),
(2, N'Đã thanh toán','2026-12-15T19:35:00', 'NV03', NULL),
(3, N'Chờ xác nhận', '2026-12-15T20:50:00', NULL,   NULL),
(4, N'Chờ xác nhận', '2026-12-15T20:40:00', NULL,   NULL),
(4, N'Đang chuẩn bị','2026-12-15T20:41:00', 'NV03', NULL),
(5, N'Chờ xác nhận', '2026-12-15T20:20:00', NULL,   NULL),
(5, N'Đang chuẩn bị','2026-12-15T20:21:00', 'NV03', NULL),
(5, N'Đã giao',      '2026-12-15T20:33:00', 'NV03', NULL),
(6, N'Chờ xác nhận', '2026-12-15T20:45:00', NULL,   NULL),
(6, N'Từ chối',      '2026-12-15T20:46:00', 'NV03', N'Tạm hết nguyên liệu, mời khách chọn món khác');

/* ---------------- Hóa đơn và chi tiết hóa đơn ---------------- */
SET IDENTITY_INSERT HoaDon ON;
INSERT INTO HoaDon (MaHD, MaPhien, MaKH, MaNV, MaCa, NgayLap, TienGio, TienDoAn, GiamTru, PhuongThuc) VALUES
(1, 1, 'KH001', 'NV03', 2, '2026-12-15T20:35:00', 30000, 31000, 0, N'Số dư tài khoản'),
(2, 2, NULL,    'NV03', 2, '2026-12-15T19:35:00', 12000, 12000, 0, N'Tiền mặt');
SET IDENTITY_INSERT HoaDon OFF;

INSERT INTO ChiTietHoaDon (MaHD, STT, NoiDung, SoLuong, DonGia, ThanhTien) VALUES
(1, 1, N'Giờ chơi Khu thường', 2.50, 12000, 30000),
(1, 2, N'Mì tôm trứng',        1.00, 15000, 15000),
(1, 3, N'Nước suối',           2.00,  8000, 16000),
(2, 1, N'Giờ chơi Khu thường', 1.00, 12000, 12000),
(2, 2, N'Coca-Cola',           1.00, 12000, 12000);

/* ---------------- Nhật ký mẫu ---------------- */
INSERT INTO NhatKy (NguoiThaoTac, HanhDong, DoiTuong, NoiDung, ThoiDiem) VALUES
(N'minh.lv', N'Lập hóa đơn', N'HoaDon 1', N'Phiên 1, tổng phải thu 61000, thanh toán bằng số dư', '2026-12-15T20:35:00'),
(N'minh.lv', N'Lập hóa đơn', N'HoaDon 2', N'Phiên 2, tổng phải thu 24000, thanh toán tiền mặt',   '2026-12-15T19:35:00');
GO

PRINT N'Đã nạp xong dữ liệu mẫu.';
GO
