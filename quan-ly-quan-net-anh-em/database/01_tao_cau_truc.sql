/* =====================================================================
   HỆ THỐNG QUẢN LÝ QUÁN NET ANH EM - PHÂN HỆ ĐẶT ĐỒ ĂN, NƯỚC UỐNG
   File 1/3: Tạo cơ sở dữ liệu và cấu trúc bảng (SQL Server 2017+)
   Thứ tự chạy: 01_tao_cau_truc.sql -> 02_du_lieu_mau.sql -> 03_view_ham_thutuc_trigger.sql
   ===================================================================== */

SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
USE master;
GO
IF DB_ID(N'QuanNetAnhEm') IS NOT NULL
BEGIN
    ALTER DATABASE QuanNetAnhEm SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE QuanNetAnhEm;
END
GO
CREATE DATABASE QuanNetAnhEm COLLATE Vietnamese_CI_AS;
GO
USE QuanNetAnhEm;
GO

/* ---------------------------- 1. KHU VỰC, MÁY TRẠM ---------------------------- */
CREATE TABLE KhuVuc (
    MaKhu       VARCHAR(10)   NOT NULL,
    TenKhu      NVARCHAR(50)  NOT NULL,
    DonGiaGio   DECIMAL(12,0) NOT NULL,
    CONSTRAINT PK_KhuVuc PRIMARY KEY (MaKhu),
    CONSTRAINT CK_KhuVuc_DonGia CHECK (DonGiaGio >= 0)
);
GO

CREATE TABLE MayTram (
    MaMay       VARCHAR(10)   NOT NULL,
    TenMay      NVARCHAR(50)  NOT NULL,
    MaKhu       VARCHAR(10)   NOT NULL,
    CauHinh     NVARCHAR(200) NULL,
    TrangThai   NVARCHAR(20)  NOT NULL CONSTRAINT DF_MayTram_TrangThai DEFAULT N'Trống',
    CONSTRAINT PK_MayTram PRIMARY KEY (MaMay),
    CONSTRAINT FK_MayTram_KhuVuc FOREIGN KEY (MaKhu) REFERENCES KhuVuc(MaKhu),
    CONSTRAINT CK_MayTram_TrangThai CHECK (TrangThai IN (N'Trống', N'Đang sử dụng', N'Bảo trì', N'Ngừng sử dụng'))
);
GO

/* ---------------------------- 2. NHÂN VIÊN, TÀI KHOẢN, CA ---------------------------- */
CREATE TABLE NhanVien (
    MaNV        VARCHAR(10)   NOT NULL,
    HoTen       NVARCHAR(100) NOT NULL,
    ChucVu      NVARCHAR(30)  NOT NULL,
    SoDienThoai VARCHAR(15)   NULL,
    TrangThai   NVARCHAR(20)  NOT NULL CONSTRAINT DF_NhanVien_TrangThai DEFAULT N'Đang làm',
    CONSTRAINT PK_NhanVien PRIMARY KEY (MaNV),
    CONSTRAINT CK_NhanVien_ChucVu CHECK (ChucVu IN (N'Quản lý', N'Thu ngân', N'Bếp/Pha chế', N'Kỹ thuật', N'Quản trị')),
    CONSTRAINT CK_NhanVien_TrangThai CHECK (TrangThai IN (N'Đang làm', N'Đã nghỉ'))
);
GO

CREATE TABLE TaiKhoan (
    TenDangNhap VARCHAR(30)   NOT NULL,
    MatKhauHash VARBINARY(64) NOT NULL,                 -- mật khẩu đã mã hóa (SHA2_256)
    VaiTro      NVARCHAR(30)  NOT NULL,
    TrangThai   NVARCHAR(20)  NOT NULL CONSTRAINT DF_TaiKhoan_TrangThai DEFAULT N'Hoạt động',
    MaNV        VARCHAR(10)   NOT NULL,
    CONSTRAINT PK_TaiKhoan PRIMARY KEY (TenDangNhap),
    CONSTRAINT UQ_TaiKhoan_MaNV UNIQUE (MaNV),
    CONSTRAINT FK_TaiKhoan_NhanVien FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV),
    CONSTRAINT CK_TaiKhoan_VaiTro CHECK (VaiTro IN (N'Quản lý', N'Thu ngân', N'Bếp/Pha chế', N'Kỹ thuật', N'Quản trị')),
    CONSTRAINT CK_TaiKhoan_TrangThai CHECK (TrangThai IN (N'Hoạt động', N'Khóa'))
);
GO

CREATE TABLE CaLamViec (
    MaCa           INT IDENTITY(1,1) NOT NULL,
    MaNV           VARCHAR(10)   NOT NULL,
    NgayLam        DATE          NOT NULL,
    TenCa          NVARCHAR(20)  NOT NULL,
    TienDauCa      DECIMAL(12,0) NOT NULL CONSTRAINT DF_Ca_TienDau DEFAULT 0,
    TienThuTrongCa DECIMAL(12,0) NOT NULL CONSTRAINT DF_Ca_TienThu DEFAULT 0,
    TienCuoiCa     DECIMAL(12,0) NULL,
    ChenhLech      AS (TienCuoiCa - (TienDauCa + TienThuTrongCa)),   -- QT: đối chiếu khi giao ca
    CONSTRAINT PK_CaLamViec PRIMARY KEY (MaCa),
    CONSTRAINT FK_CaLamViec_NhanVien FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV),
    CONSTRAINT CK_CaLamViec_TenCa CHECK (TenCa IN (N'Sáng', N'Chiều', N'Tối'))
);
GO

/* ---------------------------- 3. KHÁCH HÀNG, PHIÊN CHƠI ---------------------------- */
CREATE TABLE KhachHang (
    MaKH         VARCHAR(10)   NOT NULL,
    HoTen        NVARCHAR(100) NOT NULL,
    SoDienThoai  VARCHAR(15)   NULL,
    NgaySinh     DATE          NULL,
    SoDu         DECIMAL(12,0) NOT NULL CONSTRAINT DF_KhachHang_SoDu DEFAULT 0,
    HangHoiVien  NVARCHAR(20)  NOT NULL CONSTRAINT DF_KhachHang_Hang DEFAULT N'Thường',
    CONSTRAINT PK_KhachHang PRIMARY KEY (MaKH),
    CONSTRAINT CK_KhachHang_SoDu CHECK (SoDu >= 0),
    CONSTRAINT CK_KhachHang_Hang CHECK (HangHoiVien IN (N'Thường', N'Bạc', N'Vàng'))
);
GO
CREATE UNIQUE INDEX UX_KhachHang_SDT ON KhachHang(SoDienThoai) WHERE SoDienThoai IS NOT NULL;
GO

CREATE TABLE PhienChoi (
    MaPhien     INT IDENTITY(1,1) NOT NULL,
    MaKH        VARCHAR(10)   NULL,                      -- NULL = khách vãng lai
    MaMay       VARCHAR(10)   NOT NULL,
    GioBatDau   DATETIME2(0)  NOT NULL CONSTRAINT DF_PhienChoi_BatDau DEFAULT SYSDATETIME(),
    GioKetThuc  DATETIME2(0)  NULL,
    TienGio     DECIMAL(12,0) NULL,
    TrangThai   NVARCHAR(20)  NOT NULL CONSTRAINT DF_PhienChoi_TrangThai DEFAULT N'Đang chơi',
    CONSTRAINT PK_PhienChoi PRIMARY KEY (MaPhien),
    CONSTRAINT FK_PhienChoi_KhachHang FOREIGN KEY (MaKH) REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_PhienChoi_MayTram FOREIGN KEY (MaMay) REFERENCES MayTram(MaMay),
    CONSTRAINT CK_PhienChoi_TrangThai CHECK (TrangThai IN (N'Đang chơi', N'Kết thúc')),
    CONSTRAINT CK_PhienChoi_Gio CHECK (GioKetThuc IS NULL OR GioKetThuc >= GioBatDau)   -- QT07
);
GO
-- QT03: một máy chỉ có tối đa một phiên đang hoạt động
CREATE UNIQUE INDEX UX_PhienChoi_MayDangChoi ON PhienChoi(MaMay) WHERE TrangThai = N'Đang chơi';
GO

/* ---------------------------- 4. THỰC ĐƠN, KHO ---------------------------- */
CREATE TABLE DanhMucMon (
    MaDM    VARCHAR(10)  NOT NULL,
    TenDM   NVARCHAR(50) NOT NULL,
    CONSTRAINT PK_DanhMucMon PRIMARY KEY (MaDM),
    CONSTRAINT UQ_DanhMucMon_Ten UNIQUE (TenDM)
);
GO

CREATE TABLE Mon (
    MaMon      VARCHAR(10)   NOT NULL,
    TenMon     NVARCHAR(100) NOT NULL,
    MaDM       VARCHAR(10)   NOT NULL,
    DonViTinh  NVARCHAR(20)  NOT NULL,
    DonGia     DECIMAL(12,0) NOT NULL,
    HinhAnh    NVARCHAR(255) NULL,
    DangBan    BIT           NOT NULL CONSTRAINT DF_Mon_DangBan DEFAULT 1,
    CONSTRAINT PK_Mon PRIMARY KEY (MaMon),
    CONSTRAINT FK_Mon_DanhMuc FOREIGN KEY (MaDM) REFERENCES DanhMucMon(MaDM),
    CONSTRAINT CK_Mon_DonGia CHECK (DonGia >= 0)
);
GO

CREATE TABLE KhoHang (
    MaMon        VARCHAR(10) NOT NULL,
    SoLuongTon   INT         NOT NULL CONSTRAINT DF_Kho_Ton DEFAULT 0,
    MucCanhBao   INT         NOT NULL CONSTRAINT DF_Kho_CanhBao DEFAULT 5,
    CONSTRAINT PK_KhoHang PRIMARY KEY (MaMon),
    CONSTRAINT FK_KhoHang_Mon FOREIGN KEY (MaMon) REFERENCES Mon(MaMon),
    CONSTRAINT CK_KhoHang_Ton CHECK (SoLuongTon >= 0),
    CONSTRAINT CK_KhoHang_CanhBao CHECK (MucCanhBao >= 0)
);
GO

CREATE TABLE NhaCungCap (
    MaNCC       VARCHAR(10)   NOT NULL,
    TenNCC      NVARCHAR(100) NOT NULL,
    SoDienThoai VARCHAR(15)   NULL,
    DiaChi      NVARCHAR(200) NULL,
    CONSTRAINT PK_NhaCungCap PRIMARY KEY (MaNCC)
);
GO

CREATE TABLE PhieuNhap (
    MaPN      INT IDENTITY(1,1) NOT NULL,
    NgayNhap  DATETIME2(0)  NOT NULL CONSTRAINT DF_PhieuNhap_Ngay DEFAULT SYSDATETIME(),
    MaNCC     VARCHAR(10)   NOT NULL,
    MaNV      VARCHAR(10)   NOT NULL,
    TongTien  DECIMAL(14,0) NOT NULL CONSTRAINT DF_PhieuNhap_Tong DEFAULT 0,
    CONSTRAINT PK_PhieuNhap PRIMARY KEY (MaPN),
    CONSTRAINT FK_PhieuNhap_NCC FOREIGN KEY (MaNCC) REFERENCES NhaCungCap(MaNCC),
    CONSTRAINT FK_PhieuNhap_NhanVien FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV)
);
GO

CREATE TABLE ChiTietPhieuNhap (
    MaPN      INT           NOT NULL,
    MaMon     VARCHAR(10)   NOT NULL,
    SoLuong   INT           NOT NULL,
    GiaNhap   DECIMAL(12,0) NOT NULL,
    ThanhTien AS (SoLuong * GiaNhap) PERSISTED,
    CONSTRAINT PK_ChiTietPhieuNhap PRIMARY KEY (MaPN, MaMon),
    CONSTRAINT FK_CTPN_PhieuNhap FOREIGN KEY (MaPN) REFERENCES PhieuNhap(MaPN),
    CONSTRAINT FK_CTPN_Mon FOREIGN KEY (MaMon) REFERENCES Mon(MaMon),
    CONSTRAINT CK_CTPN_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_CTPN_GiaNhap CHECK (GiaNhap >= 0)
);
GO

/* ---------------------------- 5. ĐƠN GỌI MÓN ---------------------------- */
CREATE TABLE DonGoiMon (
    MaDon        INT IDENTITY(1,1) NOT NULL,
    MaPhien      INT           NOT NULL,                 -- đơn gắn với phiên chơi => gắn với máy (QT01)
    ThoiDiemDat  DATETIME2(0)  NOT NULL CONSTRAINT DF_Don_ThoiDiem DEFAULT SYSDATETIME(),
    TrangThai    NVARCHAR(20)  NOT NULL CONSTRAINT DF_Don_TrangThai DEFAULT N'Chờ xác nhận',
    GhiChu       NVARCHAR(200) NULL,
    TongTien     DECIMAL(12,0) NOT NULL CONSTRAINT DF_Don_Tong DEFAULT 0,
    CONSTRAINT PK_DonGoiMon PRIMARY KEY (MaDon),
    CONSTRAINT FK_DonGoiMon_Phien FOREIGN KEY (MaPhien) REFERENCES PhienChoi(MaPhien),
    CONSTRAINT CK_DonGoiMon_TrangThai CHECK (TrangThai IN
        (N'Chờ xác nhận', N'Đang chuẩn bị', N'Đã giao', N'Đã thanh toán', N'Từ chối', N'Hủy'))
);
GO
CREATE INDEX IX_DonGoiMon_Phien ON DonGoiMon(MaPhien);
CREATE INDEX IX_DonGoiMon_TrangThai ON DonGoiMon(TrangThai, ThoiDiemDat);
GO

CREATE TABLE ChiTietDon (
    MaDon      INT           NOT NULL,
    MaMon      VARCHAR(10)   NOT NULL,
    SoLuong    INT           NOT NULL,
    DonGia     DECIMAL(12,0) NOT NULL,                    -- QT02: chốt đơn giá tại thời điểm đặt
    ThanhTien  AS (SoLuong * DonGia) PERSISTED,
    CONSTRAINT PK_ChiTietDon PRIMARY KEY (MaDon, MaMon),
    CONSTRAINT FK_ChiTietDon_Don FOREIGN KEY (MaDon) REFERENCES DonGoiMon(MaDon),
    CONSTRAINT FK_ChiTietDon_Mon FOREIGN KEY (MaMon) REFERENCES Mon(MaMon),
    CONSTRAINT CK_ChiTietDon_SoLuong CHECK (SoLuong > 0),
    CONSTRAINT CK_ChiTietDon_DonGia CHECK (DonGia >= 0)
);
GO

CREATE TABLE LichSuTrangThaiDon (
    MaLS      INT IDENTITY(1,1) NOT NULL,
    MaDon     INT           NOT NULL,
    TrangThai NVARCHAR(20)  NOT NULL,
    ThoiDiem  DATETIME2(0)  NOT NULL CONSTRAINT DF_LS_ThoiDiem DEFAULT SYSDATETIME(),
    MaNV      VARCHAR(10)   NULL,                         -- nhân viên xử lý (NULL nếu do hệ thống/máy khách)
    LyDo      NVARCHAR(200) NULL,
    CONSTRAINT PK_LichSuTrangThaiDon PRIMARY KEY (MaLS),
    CONSTRAINT FK_LS_Don FOREIGN KEY (MaDon) REFERENCES DonGoiMon(MaDon),
    CONSTRAINT FK_LS_NhanVien FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV)
);
GO
CREATE INDEX IX_LS_Don ON LichSuTrangThaiDon(MaDon, ThoiDiem);
GO

/* ---------------------------- 6. HÓA ĐƠN (MASTER - DETAIL) ---------------------------- */
CREATE TABLE HoaDon (
    MaHD       INT IDENTITY(1,1) NOT NULL,
    MaPhien    INT           NOT NULL,                    -- QT: mỗi phiên một hóa đơn
    MaKH       VARCHAR(10)   NULL,
    MaNV       VARCHAR(10)   NOT NULL,
    MaCa       INT           NULL,
    NgayLap    DATETIME2(0)  NOT NULL CONSTRAINT DF_HoaDon_Ngay DEFAULT SYSDATETIME(),
    TienGio    DECIMAL(12,0) NOT NULL,
    TienDoAn   DECIMAL(12,0) NOT NULL,
    GiamTru    DECIMAL(12,0) NOT NULL CONSTRAINT DF_HoaDon_GiamTru DEFAULT 0,
    TongTien   AS (TienGio + TienDoAn - GiamTru) PERSISTED,   -- Tổng phải thu
    PhuongThuc NVARCHAR(30)  NOT NULL,
    CONSTRAINT PK_HoaDon PRIMARY KEY (MaHD),
    CONSTRAINT UQ_HoaDon_Phien UNIQUE (MaPhien),
    CONSTRAINT FK_HoaDon_Phien FOREIGN KEY (MaPhien) REFERENCES PhienChoi(MaPhien),
    CONSTRAINT FK_HoaDon_KhachHang FOREIGN KEY (MaKH) REFERENCES KhachHang(MaKH),
    CONSTRAINT FK_HoaDon_NhanVien FOREIGN KEY (MaNV) REFERENCES NhanVien(MaNV),
    CONSTRAINT FK_HoaDon_Ca FOREIGN KEY (MaCa) REFERENCES CaLamViec(MaCa),
    CONSTRAINT CK_HoaDon_TienGio CHECK (TienGio >= 0),
    CONSTRAINT CK_HoaDon_TienDoAn CHECK (TienDoAn >= 0),
    CONSTRAINT CK_HoaDon_GiamTru CHECK (GiamTru >= 0 AND GiamTru <= TienGio + TienDoAn),
    CONSTRAINT CK_HoaDon_PhuongThuc CHECK (PhuongThuc IN (N'Tiền mặt', N'Chuyển khoản', N'Số dư tài khoản'))
);
GO

CREATE TABLE ChiTietHoaDon (
    MaHD       INT           NOT NULL,
    STT        INT           NOT NULL,
    NoiDung    NVARCHAR(150) NOT NULL,                    -- "Giờ chơi ..." hoặc tên món
    SoLuong    DECIMAL(10,2) NOT NULL,
    DonGia     DECIMAL(12,0) NOT NULL,
    ThanhTien  DECIMAL(12,0) NOT NULL,
    CONSTRAINT PK_ChiTietHoaDon PRIMARY KEY (MaHD, STT),
    CONSTRAINT FK_CTHD_HoaDon FOREIGN KEY (MaHD) REFERENCES HoaDon(MaHD),
    CONSTRAINT CK_CTHD_SoLuong CHECK (SoLuong > 0)
);
GO

/* ---------------------------- 7. NHẬT KÝ HỆ THỐNG ---------------------------- */
CREATE TABLE NhatKy (
    MaNK          INT IDENTITY(1,1) NOT NULL,
    NguoiThaoTac  NVARCHAR(100) NOT NULL CONSTRAINT DF_NhatKy_Nguoi DEFAULT SUSER_SNAME(),
    HanhDong      NVARCHAR(50)  NOT NULL,
    DoiTuong      NVARCHAR(100) NOT NULL,
    NoiDung       NVARCHAR(300) NULL,
    ThoiDiem      DATETIME2(0)  NOT NULL CONSTRAINT DF_NhatKy_ThoiDiem DEFAULT SYSDATETIME(),
    CONSTRAINT PK_NhatKy PRIMARY KEY (MaNK)
);
GO

/* ---------------------------- 8. KIỂU BẢNG DÙNG CHO THỦ TỤC (xem file 3) ---------------------------- */
CREATE TYPE dbo.DanhSachMon AS TABLE (
    MaMon   VARCHAR(10) NOT NULL PRIMARY KEY,
    SoLuong INT         NOT NULL CHECK (SoLuong > 0)
);
GO
CREATE TYPE dbo.DanhSachNhap AS TABLE (
    MaMon   VARCHAR(10)   NOT NULL PRIMARY KEY,
    SoLuong INT           NOT NULL CHECK (SoLuong > 0),
    GiaNhap DECIMAL(12,0) NOT NULL CHECK (GiaNhap >= 0)
);
GO

PRINT N'Đã tạo xong cơ sở dữ liệu QuanNetAnhEm và cấu trúc bảng.';
GO
