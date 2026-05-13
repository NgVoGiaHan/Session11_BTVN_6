/* 
PHAN A: PHAN TICH & THIET KE
1. Phan tich I/O:
   - Dau vao (IN): p_patient_id, p_medicine_id, p_quantity, p_discount_code.
   - Dau ra (OUT): p_result_msg (Dung loai OUT de tra thong bao ve cho nguoi dung).

2. Thiet ke luong:
   - Dung bien cuc bo (v_stock, v_price, v_total) de luu du lieu tam thoi luc tinh toan.
   - Buoc 1: Lay ton kho va gia thuoc tu bang Medicines.
   - Buoc 2: So sanh ton kho voi so luong ke. Neu thieu thi bao loi va ngung.
   - Buoc 3: Tinh tong tien. Check ma 'NV-RIKKEI' de giam 50%.
   - Buoc 4: Update tru kho va Update cong don tien no vao bang Patient_Invoices.
*/

-- PHAN B: TRIEN KHAI CODE

-- 1. Khoi tao bang mau
CREATE TABLE IF NOT EXISTS Medicines (
    medicine_id INT PRIMARY KEY,
    name VARCHAR(100),
    price DECIMAL(10, 0),
    stock INT
);

CREATE TABLE IF NOT EXISTS Patient_Invoices (
    patient_id INT PRIMARY KEY,
    total_due DECIMAL(15, 0) DEFAULT 0
);

-- Chen du lieu de test
INSERT INTO Medicines (medicine_id, name, price, stock) 
VALUES (1, 'Paracetamol', 5000, 100), (2, 'Antibiotic', 50000, 10)
ON DUPLICATE KEY UPDATE stock = VALUES(stock);

INSERT INTO Patient_Invoices (patient_id, total_due) 
VALUES (101, 0), (102, 0)
ON DUPLICATE KEY UPDATE total_due = VALUES(total_due);

-- 2. Tao Procedure xu ly don thuoc
DROP PROCEDURE IF EXISTS ProcessPrescription;
DELIMITER $$

CREATE PROCEDURE ProcessPrescription(
    IN p_patient_id INT,
    IN p_medicine_id INT,
    IN p_quantity INT,
    IN p_discount_code VARCHAR(50),
    OUT p_result_msg VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(10, 0);
    DECLARE v_total DECIMAL(15, 0);

    -- Lay thong tin thuoc tu kho
    SELECT stock, price INTO v_stock, v_price 
    FROM Medicines 
    WHERE medicine_id = p_medicine_id;

    -- Kiem tra loi het hang (Out of stock)
    IF v_stock < p_quantity THEN
        SET p_result_msg = 'That bai: Kho khong du thuoc';
    ELSE
        -- Tinh tien goc
        SET v_total = p_quantity * v_price;
        
        -- Kiem tra ma giam gia
        IF p_discount_code = 'NV-RIKKEI' THEN
            SET v_total = v_total * 0.5;
        END IF;

        -- Cap nhat du lieu vao he thong
        UPDATE Medicines 
        SET stock = stock - p_quantity 
        WHERE medicine_id = p_medicine_id;

        UPDATE Patient_Invoices 
        SET total_due = total_due + v_total 
        WHERE patient_id = p_patient_id;

        SET p_result_msg = 'Thanh cong: Da xu ly don thuoc';
    END IF;
END $$
DELIMITER ;

-- 3. KIEM THU (TEST CASES)
SET @msg = '';

-- Case 1: Ke don binh thuong (Gia goc)
CALL ProcessPrescription(101, 1, 10, NULL, @msg);
SELECT @msg AS 'Ket qua', stock AS 'Kho con lai' FROM Medicines WHERE medicine_id = 1;

-- Case 2: Ke don co ma NV-RIKKEI (Giam 50%)
CALL ProcessPrescription(101, 1, 2, 'NV-RIKKEI', @msg);
SELECT @msg AS 'Ket qua', total_due AS 'Tong no hien tai' FROM Patient_Invoices WHERE patient_id = 101;

-- Case 3: Ke don qua so luong trong kho (Bao loi)
CALL ProcessPrescription(102, 2, 50, NULL, @msg);
SELECT @msg AS 'Ket qua';