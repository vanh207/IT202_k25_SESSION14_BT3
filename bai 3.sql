CREATE DATABASE IF NOT EXISTS QuanLyPhongKham;
USE QuanLyPhongKham;

CREATE TABLE BenhNhan (
    ma_benh_nhan INT PRIMARY KEY AUTO_INCREMENT,
    ho_ten VARCHAR(100) NOT NULL,
    ngay_sinh DATE,
    tong_cong_no DECIMAL(15,2) DEFAULT 0.00,
    trang_thai ENUM('DangDieuTri', 'DaXuatVien') DEFAULT 'DangDieuTri'
);

CREATE TABLE Beds (
    bed_id INT PRIMARY KEY AUTO_INCREMENT,
    ten_giuong VARCHAR(50) NOT NULL,
    phong VARCHAR(20),
    patient_id INT NULL,
    trang_thai ENUM('Trong', 'DangSuDung') GENERATED ALWAYS AS (IF(patient_id IS NULL, 'Trong', 'DangSuDung')) STORED,
    FOREIGN KEY (patient_id) REFERENCES BenhNhan(ma_benh_nhan)
);

CREATE TABLE Thuoc (
    ma_thuoc INT PRIMARY KEY AUTO_INCREMENT,
    ten_thuoc VARCHAR(100) NOT NULL,
    ton_kho INT NOT NULL DEFAULT 0,
    don_gia DECIMAL(15,2) NOT NULL,
    don_vi VARCHAR(20) DEFAULT 'viên'
);

CREATE TABLE LichSuCapThuoc (
    id INT PRIMARY KEY AUTO_INCREMENT,
    ma_benh_nhan INT,
    ma_thuoc INT,
    so_luong INT,
    thanh_tien DECIMAL(15,2),
    ngay_cap DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (ma_benh_nhan) REFERENCES BenhNhan(ma_benh_nhan),
    FOREIGN KEY (ma_thuoc) REFERENCES Thuoc(ma_thuoc)
);

INSERT INTO BenhNhan (ho_ten, ngay_sinh, tong_cong_no) VALUES
('Nguyễn Văn An', '1990-05-15', 1250000),
('Trần Thị Bích', '1985-12-20', 850000),
('Lê Hoàng Cường', '1995-08-10', 0),
('Phạm Minh Đức', '1978-03-25', 2450000);

INSERT INTO Beds (ten_giuong, phong, patient_id) VALUES
('G101', 'Phòng 1', 1),
('G102', 'Phòng 1', 2),
('G103', 'Phòng 1', NULL),
('G201', 'Phòng 2', 3),
('G202', 'Phòng 2', NULL),
('G203', 'Phòng 2', NULL);

INSERT INTO Thuoc (ten_thuoc, ton_kho, don_gia, don_vi) VALUES
('Paracetamol 500mg', 150, 4500, 'viên'),
('Amoxicillin 500mg', 80, 12000, 'viên'),
('Vitamin C', 300, 3000, 'viên'),
('Omeprazole 20mg', 60, 8500, 'viên'),
('Cetirizine 10mg', 120, 6500, 'viên');

DROP PROCEDURE IF EXISTS TransferBed;
DELIMITER //
CREATE PROCEDURE TransferBed(IN p_patient_id INT, IN p_new_bed_id INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    UPDATE Beds SET patient_id = NULL WHERE patient_id = p_patient_id;
    UPDATE Beds SET patient_id = p_patient_id WHERE bed_id = p_new_bed_id;
    COMMIT;
END //
DELIMITER ;

DROP PROCEDURE IF EXISTS CapPhatThuoc;
DELIMITER //
CREATE PROCEDURE CapPhatThuoc(
    IN p_ma_benh_nhan INT,
    IN p_ma_thuoc INT,
    IN p_so_luong INT,
    OUT p_message VARCHAR(200)
)
BEGIN
    DECLARE v_ton_kho INT;
    DECLARE v_don_gia DECIMAL(15,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
        SET p_message = 'Lỗi hệ thống: Giao dịch đã được hoàn tác.';
    END;

    START TRANSACTION;

    SELECT ton_kho, don_gia INTO v_ton_kho, v_don_gia
    FROM Thuoc WHERE ma_thuoc = p_ma_thuoc FOR UPDATE;

    IF v_ton_kho < p_so_luong THEN
        ROLLBACK;
        SET p_message = 'Lỗi: Số lượng tồn kho không đủ';
    ELSE
        UPDATE Thuoc SET ton_kho = ton_kho - p_so_luong WHERE ma_thuoc = p_ma_thuoc;
        UPDATE BenhNhan SET tong_cong_no = tong_cong_no + (p_so_luong * v_don_gia) 
        WHERE ma_benh_nhan = p_ma_benh_nhan;
        COMMIT;
        SET p_message = 'Đã cấp phát thành công';
    END IF;
END //
DELIMITER ;

SET @msg = '';
CALL CapPhatThuoc(1001, 5001, 3, @msg);
SELECT @msg AS Thong_bao;

SET @msg = '';
CALL CapPhatThuoc(1001, 5001, 100, @msg);   -- Giả sử tồn kho chỉ có 10
SELECT @msg AS Thong_bao;