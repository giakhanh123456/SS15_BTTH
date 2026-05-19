-- 1. TẠO DATABASE
CREATE DATABASE IF NOT EXISTS StudentManagement;
USE StudentManagement;

-- 2. XÓA BẢNG CŨ (ĐÚNG THỨ TỰ KHÓA NGOẠI)
DROP TABLE IF EXISTS grade_log;
DROP TABLE IF EXISTS grades;
DROP TABLE IF EXISTS subjects;
DROP TABLE IF EXISTS students;

-- 3. TẠO BẢNG students
CREATE TABLE students (
    student_id VARCHAR(5) PRIMARY KEY,
    full_name VARCHAR(50) NOT NULL,
    total_debt DECIMAL(10, 2) DEFAULT 0.00
);

-- 4. TẠO BẢNG subjects
CREATE TABLE subjects (
    subject_id VARCHAR(5) PRIMARY KEY,
    subject_name VARCHAR(50) NOT NULL,
    credits INT,
    
    CONSTRAINT chk_credits
    CHECK (credits > 0)
);

-- 5. TẠO BẢNG grades
CREATE TABLE grades (
    student_id VARCHAR(5),
    subject_id VARCHAR(5),
    score DECIMAL(4, 2),
    PRIMARY KEY (student_id, subject_id),
    FOREIGN KEY (student_id)
        REFERENCES students(student_id),
    FOREIGN KEY (subject_id)
        REFERENCES subjects(subject_id),
    CONSTRAINT chk_score
    CHECK (score BETWEEN 0 AND 10)
);

-- 6. TẠO BẢNG grade_log
CREATE TABLE grade_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    student_id VARCHAR(5),
    old_score DECIMAL(4,2),
    new_score DECIMAL(4,2),
    change_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (student_id)
        REFERENCES students(student_id)
);

-- 7. CHÈN DỮ LIỆU MẪU CHO students
INSERT INTO students (student_id, full_name, total_debt)
VALUES
('SV01', 'Le Hoang Nam', 3500000.00),
('SV03', 'Tran Quoc Anh', 0.00),
('SV04', 'Vu Phuong Thao', 1500000.00);

-- 8. CHÈN DỮ LIỆU MẪU CHO subjects
INSERT INTO subjects (subject_id, subject_name, credits)
VALUES
('SUB01', 'Database Systems', 3),
('SUB02', 'Java Programming', 4),
('SUB03', 'Web Development', 3);

-- 9. CHÈN DỮ LIỆU MẪU CHO grades
INSERT INTO grades (student_id, subject_id, score)
VALUES
('SV01', 'SUB01', 3.50),
('SV01', 'SUB02', 7.50),
('SV04', 'SUB01', 5.00);

-- 10. KIỂM TRA DỮ LIỆU
-- Xem danh sách sinh viên
SELECT * FROM students;

-- Xem danh sách môn học
SELECT * FROM subjects;

-- Xem bảng điểm
SELECT * FROM grades;

-- Xem lịch sử sửa điểm
SELECT * FROM grade_log;

-- 11. THỐNG KÊ SỐ DÒNG MỖI BẢNG
SELECT 'students' AS table_name, COUNT(*) AS total_rows
FROM students

UNION ALL

SELECT 'subjects', COUNT(*)
FROM subjects

UNION ALL

SELECT 'grades', COUNT(*)
FROM grades

UNION ALL

SELECT 'grade_log', COUNT(*)
FROM grade_log;

-- CÂU 1: TRIGGER KIỂM TRA ĐIỂM SỐ
DELIMITER //

CREATE TRIGGER tg_check_score
BEFORE INSERT ON grades
FOR EACH ROW
	BEGIN
		IF NEW.score < 0 THEN
			SET NEW.score = 0;
		END IF;

		IF NEW.score > 10 THEN
			SET NEW.score = 10;
		END IF;
	END //
    
DELIMITER ;

-- TEST TRIGGER
INSERT INTO grades(student_id, subject_id, score)
VALUES ('SV03', 'SUB01', -5);

INSERT INTO grades(student_id, subject_id, score)
VALUES ('SV03', 'SUB02', 15);

SELECT * FROM grades;

-- CÂU 2: TRANSACTION THÊM SINH VIÊN MỚI
START TRANSACTION;
INSERT INTO students(student_id, full_name)
VALUES ('SV02', 'Ha Bich Ngoc');

UPDATE students
SET total_debt = 5000000
WHERE student_id = 'SV02';
COMMIT;

-- KIỂM TRA KẾT QUẢ
SELECT * 
FROM students
WHERE student_id = 'SV02';

-- CÂU 3: TRIGGER GHI LỊCH SỬ SỬA ĐIỂM
DELIMITER //

CREATE TRIGGER tg_log_grade_update
AFTER UPDATE ON grades
FOR EACH ROW
	BEGIN
		IF OLD.score <> NEW.score THEN
			INSERT INTO grade_log(
				student_id,
				old_score,
				new_score,
				change_date
			)
			VALUES(
				OLD.student_id,
				OLD.score,
				NEW.score,
				NOW()
			);
		END IF;
	END //

DELIMITER ;

-- TEST TRIGGER
UPDATE grades
SET score = 5.50
WHERE student_id = 'SV04'
AND subject_id = 'SUB01';

SELECT * FROM grade_log;

-- CÂU 4: STORED PROCEDURE ĐÓNG HỌC PHÍ
DELIMITER //

CREATE PROCEDURE sp_pay_tuition()
	BEGIN
		DECLARE current_debt DECIMAL(10,2);
		START TRANSACTION;
		UPDATE students
		SET total_debt = total_debt - 2000000
		WHERE student_id = 'SV01';

		SELECT total_debt
		INTO current_debt
		FROM students
		WHERE student_id = 'SV01';

		IF current_debt < 0 THEN
			ROLLBACK;
		ELSE
			COMMIT;
		END IF;
	END //

DELIMITER ;

CALL sp_pay_tuition();

-- KIỂM TRA KẾT QUẢ
SELECT *
FROM students
WHERE student_id = 'SV01';

-- CÂU 5: TRIGGER CHẶN SỬA ĐIỂM KHI ĐÃ QUA MÔN
DELIMITER //

CREATE TRIGGER tg_prevent_pass_update
BEFORE UPDATE ON grades
FOR EACH ROW
	BEGIN
		IF OLD.score >= 4.0 THEN
			SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Sinh viên đã qua môn không được sửa!';
		END IF;
	END //

DELIMITER ;

-- TH1: Sửa được
UPDATE grades
SET score = 5.50
WHERE student_id = 'SV01'
AND subject_id = 'SUB01';

-- TH2: Không sửa được
UPDATE grades
SET score = 8.50
WHERE student_id = 'SV01'
AND subject_id = 'SUB02';

-- KIỂM TRA KẾT QUẢ
SELECT * FROM grades;