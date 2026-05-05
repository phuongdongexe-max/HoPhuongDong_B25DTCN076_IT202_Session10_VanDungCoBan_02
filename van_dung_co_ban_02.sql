CREATE DATABASE hospital_performance_db;
USE hospital_performance_db;

DROP TABLE IF EXISTS Patients;

CREATE TABLE Patients (
    Patient_ID INT PRIMARY KEY AUTO_INCREMENT,
    Full_Name VARCHAR(100),
    Phone VARCHAR(15),
    Age INT,
    Address VARCHAR(255)
);

DROP PROCEDURE IF EXISTS SeedPatients;

DELIMITER //
CREATE PROCEDURE SeedPatients()
BEGIN
    DECLARE i INT DEFAULT 1;
    WHILE i <= 500000 DO
        INSERT INTO Patients (Full_Name, Phone, Age, Address)
        VALUES (
            CONCAT('Patient ', i),
            CONCAT('090', i),
            FLOOR(RAND() * 100),
            'Ho Chi Minh City'
        );
        SET i = i + 1;
    END WHILE;
END //
DELIMITER ;

-- Gọi procedure để nạp dữ liệu (chạy một lần, mất vài phút)
CALL SeedPatients();

-- Kiểm tra số dòng đã chèn
SELECT COUNT(*) AS Total_Rows FROM Patients;

-- Xác nhận chưa có Index trên cột Phone
SHOW INDEX FROM Patients;

-- Truy vấn tìm theo số điện thoại (chưa có Index)
SELECT * FROM Patients WHERE Phone = '090123456';

-- Phân tích cách MySQL xử lý truy vấn (chưa Index)
EXPLAIN SELECT * FROM Patients WHERE Phone = '090123456';

CREATE INDEX idx_phone ON Patients (Phone);

-- Xác nhận Index đã được tạo
SHOW INDEX FROM Patients;

-- Truy vấn tìm theo số điện thoại (đã có Index)
SELECT * FROM Patients WHERE Phone = '090123456';

-- Phân tích lại với EXPLAIN
EXPLAIN SELECT * FROM Patients WHERE Phone = '090123456';

-- Tắt profiling
SET profiling = 0;

DROP PROCEDURE IF EXISTS BenchmarkInsert;

DELIMITER //
CREATE PROCEDURE BenchmarkInsert(IN start_id INT)
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE start_time DATETIME(6);
    DECLARE end_time DATETIME(6);

    SET start_time = NOW(6);

    WHILE i < 1000 DO
        INSERT INTO Patients (Full_Name, Phone, Age, Address)
        VALUES (
            CONCAT('Benchmark ', start_id + i),
            CONCAT('099', start_id + i),
            FLOOR(RAND() * 80 + 18),
            'Ha Noi'
        );
        SET i = i + 1;
    END WHILE;

    SET end_time = NOW(6);

    SELECT
        'WITH INDEX' AS Scenario,
        TIMESTAMPDIFF(MICROSECOND, start_time, end_time) / 1000 AS Duration_ms,
        1000 AS Rows_Inserted;
END //
DELIMITER ;

-- Chạy benchmark khi có Index
CALL BenchmarkInsert(600000);


-- Xóa Index rồi INSERT 1.000 dòng KHI KHÔNG CÓ INDEX
DROP INDEX idx_phone ON Patients;

-- Xác nhận Index đã bị xóa
SHOW INDEX FROM Patients;

DROP PROCEDURE IF EXISTS BenchmarkInsertNoIndex;

DELIMITER //
CREATE PROCEDURE BenchmarkInsertNoIndex(IN start_id INT)
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE start_time DATETIME(6);
    DECLARE end_time DATETIME(6);

    SET start_time = NOW(6);

    WHILE i < 1000 DO
        INSERT INTO Patients (Full_Name, Phone, Age, Address)
        VALUES (
            CONCAT('Benchmark ', start_id + i),
            CONCAT('088', start_id + i),
            FLOOR(RAND() * 80 + 18),
            'Da Nang'
        );
        SET i = i + 1;
    END WHILE;

    SET end_time = NOW(6);

    SELECT
        'WITHOUT INDEX' AS Scenario,
        TIMESTAMPDIFF(MICROSECOND, start_time, end_time) / 1000 AS Duration_ms,
        1000 AS Rows_Inserted;
END //
DELIMITER ;

-- Chạy benchmark khi không có Index
CALL BenchmarkInsertNoIndex(700000);

-- Tạo lại Index sau khi hoàn thành benchmark
CREATE INDEX idx_phone ON Patients (Phone);

-- Lợi ích của Index:
-- MySQL chuyển từ đọc mọi bản ghi sang chỉ đọc đúng dòng cần thiết thay vì quét toàn bộ bảng.
-- Tốc độ do đó tăng lên khi bảng có nhiều dòng (500.000+).


-- Kết luận:
-- Nên đánh Index trên cột Phone vì hệ thống tra cứu (READ)
-- xảy ra thường xuyên hơn nhiều so với tiếp nhận mới (WRITE).

-- Mức tăng nhẹ của INSERT (~20–40%) là chấp nhận được so với
-- mức tăng tốc SELECT lên tới hàng trăm lần.

-- Không nên đánh Index trên mọi cột — chỉ áp dụng cho cột
-- được dùng trong mệnh đề WHERE thường xuyên.