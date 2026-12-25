/* =====================================================================
   HỆ THỐNG QUẢN LÝ QUÁN NET ANH EM - PHÂN HỆ ĐẶT ĐỒ ĂN, NƯỚC UỐNG
   File 3/3: View, hàm, thủ tục lưu trữ, trigger (SQL Server 2017+)
   Chạy sau 01_tao_cau_truc.sql và 02_du_lieu_mau.sql
   ===================================================================== */

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE QuanNetAnhEm;
GO

/* =====================================================================
   PHẦN A. HÀM (FUNCTION)
   ===================================================================== */

-- A1. Tiền giờ chơi = (số phút ÷ 60) × đơn giá giờ của khu vực. Phiên đang chơi tính đến hiện tại.
CREATE OR ALTER FUNCTION dbo.fn_TinhTienGio (@MaPhien INT)
RETURNS DECIMAL(12,0)
AS
BEGIN
    DECLARE @TienGio DECIMAL(12,0);
    SELECT @TienGio = ROUND(
               DATEDIFF(MINUTE, p.GioBatDau, ISNULL(p.GioKetThuc, SYSDATETIME())) / 60.0 * kv.DonGiaGio, 0)
    FROM PhienChoi p
    JOIN MayTram m ON m.MaMay = p.MaMay
    JOIN KhuVuc kv ON kv.MaKhu = m.MaKhu
    WHERE p.MaPhien = @MaPhien;
    RETURN ISNULL(@TienGio, 0);
END
GO

-- A2. Tiền đồ ăn của phiên = tổng thành tiền các đơn đã giao (hoặc đã thanh toán)
CREATE OR ALTER FUNCTION dbo.fn_TinhTienDoAn (@MaPhien INT)
RETURNS DECIMAL(12,0)
AS
BEGIN
    DECLARE @Tien DECIMAL(12,0);
    SELECT @Tien = SUM(ct.ThanhTien)
    FROM DonGoiMon d
    JOIN ChiTietDon ct ON ct.MaDon = d.MaDon
    WHERE d.MaPhien = @MaPhien AND d.TrangThai IN (N'Đã giao', N'Đã thanh toán');
    RETURN ISNULL(@Tien, 0);
END
GO

-- A3. Tổng phải thu = Tiền giờ + Tiền đồ ăn - Giảm trừ
CREATE OR ALTER FUNCTION dbo.fn_TongPhaiThu (@MaPhien INT, @GiamTru DECIMAL(12,0))
RETURNS DECIMAL(12,0)
AS
BEGIN
    RETURN dbo.fn_TinhTienGio(@MaPhien) + dbo.fn_TinhTienDoAn(@MaPhien) - ISNULL(@GiamTru, 0);
END
GO

-- A4. Doanh thu theo từng ngày trong khoảng [@Tu, @Den]
CREATE OR ALTER FUNCTION dbo.fn_DoanhThuTheoNgay (@Tu DATE, @Den DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT CAST(h.NgayLap AS DATE) AS Ngay,
           COUNT(*)                AS SoHoaDon,
           SUM(h.TienGio)          AS TienGio,
           SUM(h.TienDoAn)         AS TienDoAn,
           SUM(h.GiamTru)          AS GiamTru,
           SUM(h.TongTien)         AS DoanhThu
    FROM HoaDon h
    WHERE CAST(h.NgayLap AS DATE) BETWEEN @Tu AND @Den
    GROUP BY CAST(h.NgayLap AS DATE)
);
GO

-- A5. Top món bán chạy theo doanh thu trong khoảng [@Tu, @Den]
CREATE OR ALTER FUNCTION dbo.fn_TopMon (@Tu DATE, @Den DATE, @Top INT)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@Top)
           m.MaMon, m.TenMon,
           SUM(ct.SoLuong)  AS SoLuongBan,
           SUM(ct.ThanhTien) AS DoanhThu
    FROM ChiTietDon ct
    JOIN DonGoiMon d ON d.MaDon = ct.MaDon
    JOIN Mon m       ON m.MaMon = ct.MaMon
    WHERE d.TrangThai IN (N'Đã giao', N'Đã thanh toán')
      AND CAST(d.ThoiDiemDat AS DATE) BETWEEN @Tu AND @Den
    GROUP BY m.MaMon, m.TenMon
    ORDER BY SUM(ct.ThanhTien) DESC, SUM(ct.SoLuong) DESC
);
GO

/* =====================================================================
   PHẦN B. VIEW
   ===================================================================== */

-- B1. Tình trạng từng máy: ai đang chơi, đã chơi bao lâu
CREATE OR ALTER VIEW dbo.vw_TinhTrangMay
AS
SELECT m.MaMay, m.TenMay, kv.TenKhu, m.TrangThai,
       p.MaPhien, kh.HoTen AS KhachDangChoi, p.GioBatDau,
       CASE WHEN p.MaPhien IS NULL THEN NULL
            ELSE DATEDIFF(MINUTE, p.GioBatDau, SYSDATETIME()) END AS SoPhutDaChoi
FROM MayTram m
JOIN KhuVuc kv ON kv.MaKhu = m.MaKhu
LEFT JOIN PhienChoi p ON p.MaMay = m.MaMay AND p.TrangThai = N'Đang chơi'
LEFT JOIN KhachHang kh ON kh.MaKH = p.MaKH;
GO

-- B2. Thực đơn đang bán còn hàng (dùng cho màn hình đặt món trên máy khách)
CREATE OR ALTER VIEW dbo.vw_ThucDonConHang
AS
SELECT dm.TenDM, m.MaMon, m.TenMon, m.DonViTinh, m.DonGia, m.HinhAnh, k.SoLuongTon
FROM Mon m
JOIN DanhMucMon dm ON dm.MaDM = m.MaDM
JOIN KhoHang k ON k.MaMon = m.MaMon
WHERE m.DangBan = 1 AND k.SoLuongTon > 0;
GO

-- B3. Đơn cần xử lý cho quầy/bếp: máy nào, món gì, số lượng, đơn giá, thời điểm
CREATE OR ALTER VIEW dbo.vw_DonCanXuLy
AS
SELECT d.MaDon, m.MaMay, m.TenMay, d.ThoiDiemDat, d.TrangThai,
       DATEDIFF(MINUTE, d.ThoiDiemDat, SYSDATETIME()) AS SoPhutCho,
       (SELECT STRING_AGG(CONCAT(ct.SoLuong, N' x ', mon.TenMon, N' (', FORMAT(ct.DonGia, 'N0'), N')'), N'; ')
        FROM ChiTietDon ct JOIN Mon mon ON mon.MaMon = ct.MaMon
        WHERE ct.MaDon = d.MaDon) AS DanhSachMon,
       d.TongTien, d.GhiChu
FROM DonGoiMon d
JOIN PhienChoi p ON p.MaPhien = d.MaPhien
JOIN MayTram m   ON m.MaMay = p.MaMay
WHERE d.TrangThai IN (N'Chờ xác nhận', N'Đang chuẩn bị');
GO

-- B4. Chi tiết đầy đủ từng dòng đơn (lịch sử gọi món theo máy và phiên)
CREATE OR ALTER VIEW dbo.vw_LichSuGoiMon
AS
SELECT d.MaDon, p.MaPhien, m.MaMay, m.TenMay, kh.HoTen AS KhachHang,
       d.ThoiDiemDat, d.TrangThai, mon.TenMon, ct.SoLuong, ct.DonGia, ct.ThanhTien, d.GhiChu
FROM DonGoiMon d
JOIN PhienChoi p ON p.MaPhien = d.MaPhien
JOIN MayTram m   ON m.MaMay = p.MaMay
LEFT JOIN KhachHang kh ON kh.MaKH = p.MaKH
JOIN ChiTietDon ct ON ct.MaDon = d.MaDon
JOIN Mon mon ON mon.MaMon = ct.MaMon;
GO

-- B5. Hành trình trạng thái của từng đơn (ai xử lý, lúc nào, lý do)
CREATE OR ALTER VIEW dbo.vw_HanhTrinhDon
AS
SELECT ls.MaDon, m.MaMay, ls.TrangThai, ls.ThoiDiem, nv.HoTen AS NhanVienXuLy, ls.LyDo
FROM LichSuTrangThaiDon ls
JOIN DonGoiMon d ON d.MaDon = ls.MaDon
JOIN PhienChoi p ON p.MaPhien = d.MaPhien
JOIN MayTram m   ON m.MaMay = p.MaMay
LEFT JOIN NhanVien nv ON nv.MaNV = ls.MaNV;
GO

-- B6. Tồn kho và cảnh báo sắp hết hàng
CREATE OR ALTER VIEW dbo.vw_TonKhoCanhBao
AS
SELECT m.MaMon, m.TenMon, dm.TenDM, k.SoLuongTon, k.MucCanhBao,
       CASE WHEN k.SoLuongTon = 0 THEN N'Hết hàng'
            WHEN k.SoLuongTon <= k.MucCanhBao THEN N'Sắp hết'
            ELSE N'Đủ hàng' END AS TinhTrang
FROM KhoHang k
JOIN Mon m ON m.MaMon = k.MaMon
JOIN DanhMucMon dm ON dm.MaDM = m.MaDM;
GO

-- B7. Doanh thu theo ngày và theo ca (báo cho chủ quán)
CREATE OR ALTER VIEW dbo.vw_DoanhThuTheoNgay
AS
SELECT CAST(h.NgayLap AS DATE) AS Ngay,
       COUNT(*)        AS SoHoaDon,
       SUM(h.TienGio)  AS TienGio,
       SUM(h.TienDoAn) AS TienDoAn,
       SUM(h.GiamTru)  AS GiamTru,
       SUM(h.TongTien) AS DoanhThu
FROM HoaDon h
GROUP BY CAST(h.NgayLap AS DATE);
GO

-- B8. Xếp hạng món theo doanh thu (món bán chạy / top doanh thu)
CREATE OR ALTER VIEW dbo.vw_XepHangMon
AS
SELECT RANK() OVER (ORDER BY SUM(ct.ThanhTien) DESC) AS Hang,
       m.MaMon, m.TenMon,
       SUM(ct.SoLuong)   AS SoLuongBan,
       SUM(ct.ThanhTien) AS DoanhThu
FROM ChiTietDon ct
JOIN DonGoiMon d ON d.MaDon = ct.MaDon
JOIN Mon m ON m.MaMon = ct.MaMon
WHERE d.TrangThai IN (N'Đã giao', N'Đã thanh toán')
GROUP BY m.MaMon, m.TenMon;
GO

-- B9. Gợi ý nhập hàng = số bán 7 ngày gần nhất + mức cảnh báo - tồn hiện tại (chỉ hiện món cần nhập)
CREATE OR ALTER VIEW dbo.vw_GoiYNhapHang
AS
SELECT t.MaMon, t.TenMon, t.SoLuongTon, t.MucCanhBao, t.SoBan7Ngay,
       t.SoBan7Ngay + t.MucCanhBao - t.SoLuongTon AS SoLuongDeNghi
FROM (
    SELECT m.MaMon, m.TenMon, k.SoLuongTon, k.MucCanhBao,
           ISNULL((SELECT SUM(ct.SoLuong)
                   FROM ChiTietDon ct JOIN DonGoiMon d ON d.MaDon = ct.MaDon
                   WHERE ct.MaMon = m.MaMon
                     AND d.TrangThai IN (N'Đã giao', N'Đã thanh toán')
                     AND d.ThoiDiemDat >= DATEADD(DAY, -7, SYSDATETIME())), 0) AS SoBan7Ngay
    FROM Mon m JOIN KhoHang k ON k.MaMon = m.MaMon
) t
WHERE t.SoLuongTon <= t.MucCanhBao;
GO

/* =====================================================================
   PHẦN C. TRIGGER
   ===================================================================== */

-- C1. Mở phiên: máy phải Trống (QT04); mở xong chuyển máy sang "Đang sử dụng" (QT05)
CREATE OR ALTER TRIGGER dbo.trg_PhienChoi_Insert ON PhienChoi
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN MayTram m ON m.MaMay = i.MaMay
               WHERE i.TrangThai = N'Đang chơi' AND m.TrangThai <> N'Trống')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50010, N'Máy không ở trạng thái Trống nên không thể mở phiên mới.', 1;
    END
    UPDATE m SET TrangThai = N'Đang sử dụng'
    FROM MayTram m JOIN inserted i ON i.MaMay = m.MaMay
    WHERE i.TrangThai = N'Đang chơi';
END
GO

-- C2. Kết thúc phiên: máy trở về Trống (trừ khi đang Bảo trì / Ngừng sử dụng)
CREATE OR ALTER TRIGGER dbo.trg_PhienChoi_Update ON PhienChoi
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    UPDATE m SET TrangThai = N'Trống'
    FROM MayTram m
    JOIN inserted i ON i.MaMay = m.MaMay
    JOIN deleted  d ON d.MaPhien = i.MaPhien
    WHERE d.TrangThai = N'Đang chơi' AND i.TrangThai = N'Kết thúc'
      AND m.TrangThai = N'Đang sử dụng';
END
GO

-- C3. Tạo mới món -> tự tạo dòng kho (tồn 0)
CREATE OR ALTER TRIGGER dbo.trg_Mon_Insert ON Mon
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO KhoHang (MaMon)
    SELECT i.MaMon FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM KhoHang k WHERE k.MaMon = i.MaMon);
END
GO

-- C4. Đổi đơn giá món -> ghi nhật ký (đơn cũ không bị đổi vì đã chốt giá trong ChiTietDon - QT03)
CREATE OR ALTER TRIGGER dbo.trg_Mon_DoiGia ON Mon
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(DonGia) RETURN;
    INSERT INTO NhatKy (HanhDong, DoiTuong, NoiDung)
    SELECT N'Đổi giá món', CONCAT(N'Mon ', i.MaMon),
           CONCAT(N'Từ ', d.DonGia, N' thành ', i.DonGia)
    FROM inserted i JOIN deleted d ON d.MaMon = i.MaMon
    WHERE i.DonGia <> d.DonGia;
END
GO

-- C5. Tạo đơn: phiên phải đang chơi (QT01); ghi dòng lịch sử đầu tiên "Chờ xác nhận"
CREATE OR ALTER TRIGGER dbo.trg_DonGoiMon_Insert ON DonGoiMon
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN PhienChoi p ON p.MaPhien = i.MaPhien
               WHERE p.TrangThai <> N'Đang chơi')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50011, N'Chỉ được đặt món khi máy đang có phiên chơi.', 1;
    END
    INSERT INTO LichSuTrangThaiDon (MaDon, TrangThai, MaNV)
    SELECT MaDon, TrangThai, NULL FROM inserted;
END
GO

-- C6. Đổi trạng thái đơn: kiểm tra thứ tự (QT08), trừ/hoàn tồn kho (QT07), ghi lịch sử (QT11)
CREATE OR ALTER TRIGGER dbo.trg_DonGoiMon_Update ON DonGoiMon
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    -- 1) Chỉ cho phép các bước chuyển hợp lệ
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN deleted d ON d.MaDon = i.MaDon
        WHERE i.TrangThai <> d.TrangThai AND NOT (
               (d.TrangThai = N'Chờ xác nhận' AND i.TrangThai IN (N'Đang chuẩn bị', N'Từ chối', N'Hủy'))
            OR (d.TrangThai = N'Đang chuẩn bị' AND i.TrangThai IN (N'Đã giao', N'Hủy'))
            OR (d.TrangThai = N'Đã giao'       AND i.TrangThai = N'Đã thanh toán')))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50012, N'Chuyển trạng thái đơn không hợp lệ (phải đi theo thứ tự Chờ xác nhận -> Đang chuẩn bị -> Đã giao -> Đã thanh toán).', 1;
    END

    -- 2) Xác nhận đơn: kiểm tra đủ tồn rồi trừ kho
    IF EXISTS (
        SELECT 1
        FROM (SELECT ct.MaMon, SUM(ct.SoLuong) AS SL
              FROM ChiTietDon ct
              JOIN inserted i ON i.MaDon = ct.MaDon
              JOIN deleted  d ON d.MaDon = i.MaDon
              WHERE d.TrangThai = N'Chờ xác nhận' AND i.TrangThai = N'Đang chuẩn bị'
              GROUP BY ct.MaMon) x
        JOIN KhoHang k ON k.MaMon = x.MaMon
        WHERE k.SoLuongTon < x.SL)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50013, N'Không đủ tồn kho để xác nhận đơn này.', 1;
    END

    UPDATE k SET SoLuongTon = k.SoLuongTon - x.SL
    FROM KhoHang k
    JOIN (SELECT ct.MaMon, SUM(ct.SoLuong) AS SL
          FROM ChiTietDon ct
          JOIN inserted i ON i.MaDon = ct.MaDon
          JOIN deleted  d ON d.MaDon = i.MaDon
          WHERE d.TrangThai = N'Chờ xác nhận' AND i.TrangThai = N'Đang chuẩn bị'
          GROUP BY ct.MaMon) x ON x.MaMon = k.MaMon;

    -- 3) Hủy đơn đã xác nhận: hoàn lại tồn kho
    UPDATE k SET SoLuongTon = k.SoLuongTon + x.SL
    FROM KhoHang k
    JOIN (SELECT ct.MaMon, SUM(ct.SoLuong) AS SL
          FROM ChiTietDon ct
          JOIN inserted i ON i.MaDon = ct.MaDon
          JOIN deleted  d ON d.MaDon = i.MaDon
          WHERE d.TrangThai = N'Đang chuẩn bị' AND i.TrangThai = N'Hủy'
          GROUP BY ct.MaMon) x ON x.MaMon = k.MaMon;

    -- 4) Ghi lịch sử (người xử lý và lý do lấy từ session context do thủ tục truyền vào)
    INSERT INTO LichSuTrangThaiDon (MaDon, TrangThai, MaNV, LyDo)
    SELECT i.MaDon, i.TrangThai,
           CONVERT(VARCHAR(10),   SESSION_CONTEXT(N'MaNV')),
           CONVERT(NVARCHAR(200), SESSION_CONTEXT(N'LyDo'))
    FROM inserted i JOIN deleted d ON d.MaDon = i.MaDon
    WHERE i.TrangThai <> d.TrangThai;
END
GO

-- C7. Chi tiết đơn: chỉ sửa khi đơn còn "Chờ xác nhận", món phải đang bán và đủ tồn; tự cập nhật tổng tiền đơn
CREATE OR ALTER TRIGGER dbo.trg_ChiTietDon_Change ON ChiTietDon
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM (SELECT MaDon FROM inserted UNION SELECT MaDon FROM deleted) x
               JOIN DonGoiMon d ON d.MaDon = x.MaDon WHERE d.TrangThai <> N'Chờ xác nhận')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50014, N'Chỉ được thay đổi chi tiết khi đơn còn ở trạng thái Chờ xác nhận.', 1;
    END

    IF EXISTS (SELECT 1 FROM inserted i JOIN Mon m ON m.MaMon = i.MaMon WHERE m.DangBan = 0)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50015, N'Có món đã ngừng bán.', 1;
    END

    IF EXISTS (SELECT 1 FROM inserted i JOIN KhoHang k ON k.MaMon = i.MaMon WHERE i.SoLuong > k.SoLuongTon)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50016, N'Số lượng đặt vượt quá tồn kho (món đã hết hoặc không đủ).', 1;
    END

    UPDATE d SET TongTien = ISNULL((SELECT SUM(ct.ThanhTien) FROM ChiTietDon ct WHERE ct.MaDon = d.MaDon), 0)
    FROM DonGoiMon d
    WHERE d.MaDon IN (SELECT MaDon FROM inserted UNION SELECT MaDon FROM deleted);
END
GO

-- C8. Nhập kho: cộng tồn, cập nhật tổng tiền phiếu nhập
CREATE OR ALTER TRIGGER dbo.trg_ChiTietPhieuNhap_Insert ON ChiTietPhieuNhap
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE k SET SoLuongTon = k.SoLuongTon + x.SL
    FROM KhoHang k
    JOIN (SELECT MaMon, SUM(SoLuong) AS SL FROM inserted GROUP BY MaMon) x ON x.MaMon = k.MaMon;

    UPDATE pn SET TongTien = (SELECT SUM(ct.ThanhTien) FROM ChiTietPhieuNhap ct WHERE ct.MaPN = pn.MaPN)
    FROM PhieuNhap pn
    WHERE pn.MaPN IN (SELECT MaPN FROM inserted);
END
GO

-- C9. Không sửa / xóa chi tiết phiếu nhập đã lập (để tồn kho luôn khớp)
CREATE OR ALTER TRIGGER dbo.trg_ChiTietPhieuNhap_KhoaSua ON ChiTietPhieuNhap
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    ROLLBACK TRANSACTION;
    THROW 50017, N'Không được sửa hoặc xóa chi tiết phiếu nhập đã lập.', 1;
END
GO

-- C10. Lập hóa đơn: phải xử lý xong mọi đơn của phiên (QT12); ghi nhật ký người thao tác (QT13)
CREATE OR ALTER TRIGGER dbo.trg_HoaDon_Insert ON HoaDon
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN DonGoiMon d ON d.MaPhien = i.MaPhien
               WHERE d.TrangThai IN (N'Chờ xác nhận', N'Đang chuẩn bị'))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50018, N'Còn đơn chưa xử lý xong (chờ xác nhận / đang chuẩn bị), chưa thể lập hóa đơn.', 1;
    END
    INSERT INTO NhatKy (NguoiThaoTac, HanhDong, DoiTuong, NoiDung)
    SELECT i.MaNV, N'Lập hóa đơn', CONCAT(N'HoaDon ', i.MaHD),
           CONCAT(N'Phiên ', i.MaPhien, N', tổng phải thu ', i.TongTien, N', thanh toán: ', i.PhuongThuc)
    FROM inserted i;
END
GO

-- C11. Không cho xóa hóa đơn (dữ liệu tiền phải truy vết được)
CREATE OR ALTER TRIGGER dbo.trg_HoaDon_KhongXoa ON HoaDon
INSTEAD OF DELETE
AS
BEGIN
    THROW 50019, N'Không được xóa hóa đơn. Hãy dùng nghiệp vụ hoàn tiền/điều chỉnh.', 1;
END
GO

/* =====================================================================
   PHẦN D. THỦ TỤC LƯU TRỮ (STORED PROCEDURE)
   ===================================================================== */

-- D1. Mở phiên chơi (khách hội viên cần số dư tối thiểu 5.000 - QT06)
CREATE OR ALTER PROCEDURE dbo.sp_MoPhienChoi
    @MaKH   VARCHAR(10) = NULL,        -- NULL = khách vãng lai
    @MaMay  VARCHAR(10),
    @MaPhien INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;
        IF NOT EXISTS (SELECT 1 FROM MayTram WHERE MaMay = @MaMay)
            THROW 50020, N'Không tìm thấy máy.', 1;
        IF @MaKH IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM KhachHang WHERE MaKH = @MaKH)
                THROW 50021, N'Không tìm thấy khách hàng.', 1;
            IF (SELECT SoDu FROM KhachHang WHERE MaKH = @MaKH) < 5000
                THROW 50022, N'Số dư tài khoản dưới mức tối thiểu 5.000đ, vui lòng nạp thêm.', 1;
        END
        INSERT INTO PhienChoi (MaKH, MaMay, GioBatDau, TrangThai)
        VALUES (@MaKH, @MaMay, SYSDATETIME(), N'Đang chơi');
        SET @MaPhien = SCOPE_IDENTITY();
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- D2. Khách đặt món từ máy: kiểm tra phiên, món, tồn kho rồi tạo đơn + chi tiết (chốt đơn giá hiện tại)
CREATE OR ALTER PROCEDURE dbo.sp_TaoDonGoiMon
    @MaPhien  INT,
    @GhiChu   NVARCHAR(200) = NULL,
    @DanhSach dbo.DanhSachMon READONLY,
    @MaDon    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM @DanhSach)
            THROW 50030, N'Đơn không có món nào.', 1;
        IF NOT EXISTS (SELECT 1 FROM PhienChoi WHERE MaPhien = @MaPhien AND TrangThai = N'Đang chơi')
            THROW 50031, N'Phiên chơi không tồn tại hoặc đã kết thúc.', 1;
        IF EXISTS (SELECT 1 FROM @DanhSach d WHERE NOT EXISTS (SELECT 1 FROM Mon m WHERE m.MaMon = d.MaMon))
            THROW 50032, N'Có món không tồn tại trong thực đơn.', 1;
        IF EXISTS (SELECT 1 FROM @DanhSach d
                   JOIN Mon m ON m.MaMon = d.MaMon
                   JOIN KhoHang k ON k.MaMon = d.MaMon
                   WHERE m.DangBan = 0 OR k.SoLuongTon < d.SoLuong)
            THROW 50033, N'Có món đã hết hàng, ngừng bán hoặc không đủ số lượng. Vui lòng chọn món khác.', 1;

        BEGIN TRAN;
        INSERT INTO DonGoiMon (MaPhien, GhiChu) VALUES (@MaPhien, @GhiChu);
        SET @MaDon = SCOPE_IDENTITY();

        INSERT INTO ChiTietDon (MaDon, MaMon, SoLuong, DonGia)
        SELECT @MaDon, d.MaMon, d.SoLuong, m.DonGia
        FROM @DanhSach d JOIN Mon m ON m.MaMon = d.MaMon;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- D3. Nhân viên xác nhận / chuẩn bị / giao / từ chối / hủy đơn (từ chối và hủy bắt buộc có lý do)
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTrangThaiDon
    @MaDon         INT,
    @TrangThaiMoi  NVARCHAR(20),
    @MaNV          VARCHAR(10),
    @LyDo          NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM DonGoiMon WHERE MaDon = @MaDon)
            THROW 50040, N'Không tìm thấy đơn.', 1;
        IF NOT EXISTS (SELECT 1 FROM NhanVien WHERE MaNV = @MaNV AND TrangThai = N'Đang làm')
            THROW 50041, N'Nhân viên không hợp lệ.', 1;
        IF @TrangThaiMoi IN (N'Từ chối', N'Hủy') AND NULLIF(LTRIM(RTRIM(@LyDo)), N'') IS NULL
            THROW 50042, N'Từ chối hoặc hủy đơn phải ghi rõ lý do.', 1;

        EXEC sp_set_session_context @key = N'MaNV', @value = @MaNV;
        EXEC sp_set_session_context @key = N'LyDo', @value = @LyDo;

        BEGIN TRAN;
        UPDATE DonGoiMon SET TrangThai = @TrangThaiMoi WHERE MaDon = @MaDon;   -- trigger kiểm tra, trừ/hoàn kho, ghi lịch sử
        COMMIT;

        EXEC sp_set_session_context @key = N'MaNV', @value = NULL;
        EXEC sp_set_session_context @key = N'LyDo', @value = NULL;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        EXEC sp_set_session_context @key = N'MaNV', @value = NULL;
        EXEC sp_set_session_context @key = N'LyDo', @value = NULL;
        THROW;
    END CATCH
END
GO

-- D4. Kết thúc phiên chơi: ghi giờ kết thúc, tính tiền giờ; máy tự về Trống nhờ trigger
CREATE OR ALTER PROCEDURE dbo.sp_KetThucPhien
    @MaPhien INT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM PhienChoi WHERE MaPhien = @MaPhien AND TrangThai = N'Đang chơi')
            THROW 50050, N'Phiên không tồn tại hoặc đã kết thúc.', 1;
        BEGIN TRAN;
        UPDATE PhienChoi SET GioKetThuc = SYSDATETIME(), TrangThai = N'Kết thúc' WHERE MaPhien = @MaPhien;
        UPDATE PhienChoi SET TienGio = dbo.fn_TinhTienGio(@MaPhien) WHERE MaPhien = @MaPhien;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- D5. Lập hóa đơn và thanh toán: tự gộp tiền giờ + các đơn đã giao, đơn chuyển sang Đã thanh toán
CREATE OR ALTER PROCEDURE dbo.sp_LapHoaDon
    @MaPhien    INT,
    @MaNV       VARCHAR(10),
    @MaCa       INT           = NULL,
    @GiamTru    DECIMAL(12,0) = 0,
    @PhuongThuc NVARCHAR(30)  = N'Tiền mặt',
    @MaHD       INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM PhienChoi WHERE MaPhien = @MaPhien)
            THROW 50060, N'Không tìm thấy phiên chơi.', 1;
        IF EXISTS (SELECT 1 FROM HoaDon WHERE MaPhien = @MaPhien)
            THROW 50061, N'Phiên này đã được lập hóa đơn.', 1;
        IF EXISTS (SELECT 1 FROM DonGoiMon WHERE MaPhien = @MaPhien AND TrangThai IN (N'Chờ xác nhận', N'Đang chuẩn bị'))
            THROW 50062, N'Còn đơn chưa xử lý xong, hãy giao hoặc hủy trước khi thanh toán.', 1;

        BEGIN TRAN;

        IF EXISTS (SELECT 1 FROM PhienChoi WHERE MaPhien = @MaPhien AND TrangThai = N'Đang chơi')
            EXEC dbo.sp_KetThucPhien @MaPhien = @MaPhien;

        DECLARE @MaKH VARCHAR(10), @TienGio DECIMAL(12,0), @TienDoAn DECIMAL(12,0), @Tong DECIMAL(12,0);
        SELECT @MaKH = MaKH, @TienGio = TienGio FROM PhienChoi WHERE MaPhien = @MaPhien;
        SET @TienDoAn = dbo.fn_TinhTienDoAn(@MaPhien);
        SET @Tong = @TienGio + @TienDoAn - ISNULL(@GiamTru, 0);
        IF @Tong < 0 THROW 50063, N'Giảm trừ lớn hơn tổng tiền.', 1;

        IF @PhuongThuc = N'Số dư tài khoản'
        BEGIN
            IF @MaKH IS NULL THROW 50064, N'Khách vãng lai không có số dư tài khoản.', 1;
            IF (SELECT SoDu FROM KhachHang WHERE MaKH = @MaKH) < @Tong
                THROW 50065, N'Số dư tài khoản không đủ để thanh toán.', 1;
        END

        INSERT INTO HoaDon (MaPhien, MaKH, MaNV, MaCa, TienGio, TienDoAn, GiamTru, PhuongThuc)
        VALUES (@MaPhien, @MaKH, @MaNV, @MaCa, @TienGio, @TienDoAn, ISNULL(@GiamTru, 0), @PhuongThuc);
        SET @MaHD = SCOPE_IDENTITY();

        -- Dòng 1: giờ chơi
        INSERT INTO ChiTietHoaDon (MaHD, STT, NoiDung, SoLuong, DonGia, ThanhTien)
        SELECT @MaHD, 1, CONCAT(N'Giờ chơi ', kv.TenKhu),
               CASE WHEN p.TienGio = 0 THEN 0.01
                    ELSE CAST(DATEDIFF(MINUTE, p.GioBatDau, p.GioKetThuc) / 60.0 AS DECIMAL(10,2)) END,
               kv.DonGiaGio, p.TienGio
        FROM PhienChoi p
        JOIN MayTram m ON m.MaMay = p.MaMay
        JOIN KhuVuc kv ON kv.MaKhu = m.MaKhu
        WHERE p.MaPhien = @MaPhien;

        -- Các dòng tiếp theo: món đã giao, gộp theo món và đơn giá
        INSERT INTO ChiTietHoaDon (MaHD, STT, NoiDung, SoLuong, DonGia, ThanhTien)
        SELECT @MaHD, 1 + ROW_NUMBER() OVER (ORDER BY mon.TenMon),
               mon.TenMon, SUM(ct.SoLuong), ct.DonGia, SUM(ct.ThanhTien)
        FROM DonGoiMon d
        JOIN ChiTietDon ct ON ct.MaDon = d.MaDon
        JOIN Mon mon ON mon.MaMon = ct.MaMon
        WHERE d.MaPhien = @MaPhien AND d.TrangThai = N'Đã giao'
        GROUP BY mon.MaMon, mon.TenMon, ct.DonGia;

        -- Đơn đã giao -> Đã thanh toán (ghi lịch sử kèm nhân viên)
        EXEC sp_set_session_context @key = N'MaNV', @value = @MaNV;
        UPDATE DonGoiMon SET TrangThai = N'Đã thanh toán'
        WHERE MaPhien = @MaPhien AND TrangThai = N'Đã giao';
        EXEC sp_set_session_context @key = N'MaNV', @value = NULL;

        IF @PhuongThuc = N'Số dư tài khoản'
            UPDATE KhachHang SET SoDu = SoDu - @Tong WHERE MaKH = @MaKH;

        IF @MaCa IS NOT NULL AND @PhuongThuc = N'Tiền mặt'
            UPDATE CaLamViec SET TienThuTrongCa = TienThuTrongCa + @Tong WHERE MaCa = @MaCa;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        EXEC sp_set_session_context @key = N'MaNV', @value = NULL;
        THROW;
    END CATCH
END
GO

-- D6. Nhập kho từ nhà cung cấp (tồn kho và tổng tiền phiếu cập nhật nhờ trigger)
CREATE OR ALTER PROCEDURE dbo.sp_NhapKho
    @MaNCC    VARCHAR(10),
    @MaNV     VARCHAR(10),
    @DanhSach dbo.DanhSachNhap READONLY,
    @MaPN     INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM @DanhSach)
            THROW 50070, N'Phiếu nhập không có món nào.', 1;
        IF EXISTS (SELECT 1 FROM @DanhSach d WHERE NOT EXISTS (SELECT 1 FROM Mon m WHERE m.MaMon = d.MaMon))
            THROW 50071, N'Có món không tồn tại trong thực đơn.', 1;
        BEGIN TRAN;
        INSERT INTO PhieuNhap (MaNCC, MaNV) VALUES (@MaNCC, @MaNV);
        SET @MaPN = SCOPE_IDENTITY();
        INSERT INTO ChiTietPhieuNhap (MaPN, MaMon, SoLuong, GiaNhap)
        SELECT @MaPN, MaMon, SoLuong, GiaNhap FROM @DanhSach;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO

-- D7. Báo cáo doanh thu theo ngày
CREATE OR ALTER PROCEDURE dbo.sp_BaoCaoDoanhThu
    @Tu DATE, @Den DATE
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.fn_DoanhThuTheoNgay(@Tu, @Den) ORDER BY Ngay;
    SELECT ISNULL(SUM(DoanhThu), 0) AS TongDoanhThu, ISNULL(SUM(SoHoaDon), 0) AS TongHoaDon
    FROM dbo.fn_DoanhThuTheoNgay(@Tu, @Den);
END
GO

-- D8. Top món bán chạy / doanh thu cao
CREATE OR ALTER PROCEDURE dbo.sp_TopMonBanChay
    @Tu DATE, @Den DATE, @Top INT = 10
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.fn_TopMon(@Tu, @Den, @Top);
END
GO

-- D9. Tra cứu lịch sử gọi món của một máy trong một phiên (để giải đáp thắc mắc của khách)
CREATE OR ALTER PROCEDURE dbo.sp_LichSuGoiMonTheoMay
    @MaMay VARCHAR(10), @MaPhien INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.vw_LichSuGoiMon
    WHERE MaMay = @MaMay
      AND (@MaPhien IS NULL OR MaPhien = @MaPhien)
    ORDER BY ThoiDiemDat, MaDon;
END
GO

PRINT N'Đã tạo xong view, hàm, thủ tục và trigger.';
GO

/* =====================================================================
   VÍ DỤ SỬ DỤNG (bỏ chú thích để chạy thử)
   ---------------------------------------------------------------------
   -- 1) Mở phiên cho khách vãng lai ở máy M05
   DECLARE @P INT;  EXEC sp_MoPhienChoi @MaKH = NULL, @MaMay = 'M05', @MaPhien = @P OUTPUT;

   -- 2) Khách đặt 1 mì tôm trứng + 2 nước suối từ máy đó
   DECLARE @DS dbo.DanhSachMon, @D INT;
   INSERT @DS VALUES ('MN01', 1), ('MN06', 2);
   EXEC sp_TaoDonGoiMon @MaPhien = @P, @GhiChu = N'Ít cay', @DanhSach = @DS, @MaDon = @D OUTPUT;

   -- 3) Quầy xác nhận -> giao
   EXEC sp_CapNhatTrangThaiDon @MaDon = @D, @TrangThaiMoi = N'Đang chuẩn bị', @MaNV = 'NV03';
   EXEC sp_CapNhatTrangThaiDon @MaDon = @D, @TrangThaiMoi = N'Đã giao',       @MaNV = 'NV03';

   -- 4) Thanh toán
   DECLARE @HD INT;
   EXEC sp_LapHoaDon @MaPhien = @P, @MaNV = 'NV03', @MaCa = 2, @PhuongThuc = N'Tiền mặt', @MaHD = @HD OUTPUT;
   SELECT * FROM HoaDon WHERE MaHD = @HD;  SELECT * FROM ChiTietHoaDon WHERE MaHD = @HD;

   -- Báo cáo
   EXEC sp_BaoCaoDoanhThu '2026-12-01', '2026-12-31';
   SELECT * FROM vw_TinhTrangMay;  SELECT * FROM vw_DonCanXuLy;  SELECT * FROM vw_GoiYNhapHang;
   ===================================================================== */
