-- ============================================================================
-- Hotel Reservation & Management System
-- Student Name: Sujal Thakur | Roll No.: 2510993062 | Section: G-14
-- Database: MySQL 8.0
-- Combined SQL Script (Phase 3 DDL, Sample Queries & Phase 4 Stored Programs)
-- ============================================================================

-- ============================================================================
-- SECTION 1: SQL DDL (Core Tables) - Phase 3
-- ============================================================================

CREATE TABLE Hotel (
    Hotel_ID INT PRIMARY KEY,
    Hotel_Name VARCHAR(120) NOT NULL,
    Street VARCHAR(120),
    City VARCHAR(60),
    State VARCHAR(60),
    PIN VARCHAR(12),
    Email VARCHAR(120),
    Contact_No VARCHAR(20),
    Rating DECIMAL(2,1)
);

CREATE TABLE Room_Type (
    Room_Type_ID INT PRIMARY KEY,
    Type_Name VARCHAR(80) NOT NULL,
    Description VARCHAR(255),
    Capacity INT NOT NULL CHECK (Capacity > 0),
    Base_Rate DECIMAL(10,2) NOT NULL CHECK (Base_Rate > 0)
);

CREATE TABLE Room (
    Room_ID INT PRIMARY KEY,
    Hotel_ID INT NOT NULL,
    Room_Type_ID INT NOT NULL,
    Room_Number VARCHAR(20) NOT NULL,
    Floor_No INT,
    Room_Status VARCHAR(20) NOT NULL,
    FOREIGN KEY (Hotel_ID) REFERENCES Hotel (Hotel_ID),
    FOREIGN KEY (Room_Type_ID) REFERENCES Room_Type (Room_Type_ID),
    UNIQUE (Hotel_ID, Room_Number),
    CHECK (Room_Status IN ('Available', 'Reserved', 'Occupied', 'Maintenance'))
);

CREATE TABLE Guest (
    Guest_ID INT PRIMARY KEY,
    First_Name VARCHAR(60) NOT NULL,
    Last_Name VARCHAR(60),
    Email VARCHAR(120),
    Phone VARCHAR(20),
    Street VARCHAR(120),
    City VARCHAR(60),
    State VARCHAR(60),
    PIN VARCHAR(12),
    Date_of_Birth DATE
);

CREATE TABLE Reservation (
    Reservation_ID INT PRIMARY KEY,
    Guest_ID INT NOT NULL,
    Booking_Date DATE NOT NULL,
    Check_In_Date DATE NOT NULL,
    Check_Out_Date DATE NOT NULL,
    Number_of_Guests INT NOT NULL CHECK (Number_of_Guests > 0),
    Booking_Status VARCHAR(20) NOT NULL,
    Special_Request VARCHAR(255),
    FOREIGN KEY (Guest_ID) REFERENCES Guest (Guest_ID),
    CHECK (Check_Out_Date > Check_In_Date),
    CHECK (Booking_Status IN ('Pending', 'Confirmed', 'Checked-In', 'Completed', 'Cancelled'))
);

CREATE TABLE Reservation_Room (
    Allocation_ID INT PRIMARY KEY,
    Reservation_ID INT NOT NULL,
    Room_ID INT NOT NULL,
    Allocation_Start DATE NOT NULL,
    Allocation_End DATE NOT NULL,
    Allocation_Status VARCHAR(20) NOT NULL,
    FOREIGN KEY (Reservation_ID) REFERENCES Reservation (Reservation_ID),
    FOREIGN KEY (Room_ID) REFERENCES Room (Room_ID),
    CHECK (Allocation_End > Allocation_Start)
);

-- ============================================================================
-- SECTION 2: SQL DDL (Payments, Services, Staff and Reviews) - Phase 3
-- ============================================================================

CREATE TABLE Payment (
    Payment_ID INT PRIMARY KEY,
    Reservation_ID INT NOT NULL,
    Payment_Date DATE NOT NULL,
    Amount DECIMAL(10,2) NOT NULL CHECK (Amount > 0),
    Payment_Method VARCHAR(40),
    Payment_Status VARCHAR(20) NOT NULL,
    Transaction_Reference VARCHAR(120),
    FOREIGN KEY (Reservation_ID) REFERENCES Reservation (Reservation_ID),
    CHECK (Payment_Status IN ('Pending', 'Paid', 'Failed', 'Refunded'))
);

CREATE TABLE Service (
    Service_ID INT PRIMARY KEY,
    Service_Name VARCHAR(120) NOT NULL,
    Description VARCHAR(255),
    Unit_Price DECIMAL(10,2) NOT NULL CHECK (Unit_Price >= 0),
    Service_Status VARCHAR(20) NOT NULL CHECK (Service_Status IN ('Active', 'Inactive'))
);

CREATE TABLE Service_Booking (
    Service_Booking_ID INT PRIMARY KEY,
    Reservation_ID INT NOT NULL,
    Service_ID INT NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    Requested_DateTime TIMESTAMP NOT NULL,
    Charge DECIMAL(10,2) NOT NULL CHECK (Charge >= 0),
    Service_Booking_Status VARCHAR(30) NOT NULL,
    FOREIGN KEY (Reservation_ID) REFERENCES Reservation (Reservation_ID),
    FOREIGN KEY (Service_ID) REFERENCES Service (Service_ID)
);

CREATE TABLE Staff (
    Staff_ID INT PRIMARY KEY,
    Hotel_ID INT NOT NULL,
    First_Name VARCHAR(60) NOT NULL,
    Last_Name VARCHAR(60),
    Role VARCHAR(60) NOT NULL,
    Phone VARCHAR(20),
    Email VARCHAR(120),
    Hire_Date DATE,
    Staff_Status VARCHAR(20) NOT NULL,
    FOREIGN KEY (Hotel_ID) REFERENCES Hotel (Hotel_ID),
    CHECK (Staff_Status IN ('Active', 'On Leave', 'Inactive'))
);

CREATE TABLE Review (
    Review_ID INT PRIMARY KEY,
    Reservation_ID INT NOT NULL UNIQUE,
    Guest_ID INT NOT NULL,
    Rating INT NOT NULL CHECK (Rating BETWEEN 1 AND 5),
    Review_Text VARCHAR(1000),
    Review_Date DATE NOT NULL,
    FOREIGN KEY (Reservation_ID) REFERENCES Reservation (Reservation_ID),
    FOREIGN KEY (Guest_ID) REFERENCES Guest (Guest_ID)
);

-- ============================================================================
-- SECTION 3: Sample SQL Queries - Phase 3
-- ============================================================================

-- A. List reservations with guest names
SELECT r.Reservation_ID, g.First_Name, g.Last_Name,
       r.Check_In_Date, r.Check_Out_Date, r.Booking_Status
FROM Reservation r
JOIN Guest g ON g.Guest_ID = r.Guest_ID;

-- B. Show room allocations for reservations
SELECT r.Reservation_ID, rm.Room_Number, rr.Allocation_Start,
       rr.Allocation_End, rr.Allocation_Status
FROM Reservation_Room rr
JOIN Reservation r ON r.Reservation_ID = rr.Reservation_ID
JOIN Room rm ON rm.Room_ID = rr.Room_ID;

-- C. Calculate total service charges per reservation
SELECT Reservation_ID, SUM(Charge) AS Total_Service_Charges
FROM Service_Booking
GROUP BY Reservation_ID;

-- ============================================================================
-- SECTION 4: Phase 4 Stored Programs (MySQL 8.0)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Cursor Program 1: Display reservations of a guest
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_ShowGuestReservations(IN p_guest_id INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_reservation_id INT;
    DECLARE v_check_in DATE;
    DECLARE v_check_out DATE;
    DECLARE v_status VARCHAR(20);

    DECLARE cur_reservations CURSOR FOR
        SELECT Reservation_ID, Check_In_Date, Check_Out_Date, Booking_Status
        FROM Reservation
        WHERE Guest_ID = p_guest_id
        ORDER BY Check_In_Date;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RESIGNAL;
    END;

    OPEN cur_reservations;
    reservation_loop: LOOP
        FETCH cur_reservations
            INTO v_reservation_id, v_check_in, v_check_out, v_status;
        IF v_done = 1 THEN
            LEAVE reservation_loop;
        END IF;
        SELECT
            v_reservation_id AS Reservation_ID,
            p_guest_id AS Guest_ID,
            v_check_in AS Check_In_Date,
            v_check_out AS Check_Out_Date,
            v_status AS Booking_Status;
    END LOOP;
    CLOSE cur_reservations;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 2. Cursor Program 2: Cancel expired pending reservations
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_CancelExpiredPendingReservations()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_reservation_id INT;
    DECLARE v_processed INT DEFAULT 0;

    DECLARE cur_expired CURSOR FOR
        SELECT Reservation_ID
        FROM Reservation
        WHERE Booking_Status = 'Pending'
          AND Check_In_Date < CURDATE();

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
    OPEN cur_expired;
    expired_loop: LOOP
        FETCH cur_expired INTO v_reservation_id;
        IF v_done = 1 THEN
            LEAVE expired_loop;
        END IF;
        UPDATE Reservation
        SET Booking_Status = 'Cancelled'
        WHERE Reservation_ID = v_reservation_id;
        SET v_processed = v_processed + 1;
    END LOOP;
    CLOSE cur_expired;
    COMMIT;

    SELECT v_processed AS Reservations_Cancelled;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 3. Stored Procedure 1: Create a hotel reservation
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_CreateReservation(
    IN p_reservation_id INT,
    IN p_allocation_id INT,
    IN p_guest_id INT,
    IN p_booking_date DATE,
    IN p_check_in DATE,
    IN p_check_out DATE,
    IN p_number_of_guests INT,
    IN p_room_id INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_check_in IS NULL OR p_check_out IS NULL
       OR p_check_out <= p_check_in
       OR p_number_of_guests <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid reservation dates or guest count';
    END IF;

    START TRANSACTION;

    INSERT INTO Reservation
        (Reservation_ID, Guest_ID, Booking_Date, Check_In_Date, Check_Out_Date,
         Number_of_Guests, Booking_Status, Special_Request)
    VALUES
        (p_reservation_id, p_guest_id, p_booking_date, p_check_in, p_check_out,
         p_number_of_guests, 'Confirmed', NULL);

    INSERT INTO Reservation_Room
        (Allocation_ID, Reservation_ID, Room_ID, Allocation_Start, Allocation_End, Allocation_Status)
    VALUES
        (p_allocation_id, p_reservation_id, p_room_id, p_check_in, p_check_out, 'Confirmed');

    COMMIT;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 4. Stored Procedure 2: Record a guest payment
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE PROCEDURE sp_RecordPayment(
    IN p_payment_id INT,
    IN p_reservation_id INT,
    IN p_amount DECIMAL(10,2),
    IN p_payment_method VARCHAR(40)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment amount must be greater than zero';
    END IF;

    START TRANSACTION;

    INSERT INTO Payment
        (Payment_ID, Reservation_ID, Payment_Date, Amount, Payment_Method,
         Payment_Status, Transaction_Reference)
    VALUES
        (p_payment_id, p_reservation_id, CURDATE(), p_amount, p_payment_method,
         'Paid', NULL);

    COMMIT;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 5. Function 1: Calculate reservation stay duration
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE FUNCTION fn_StayDuration(p_reservation_id INT)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_days INT DEFAULT NULL;
    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET v_days = NULL;

    IF p_reservation_id IS NULL OR p_reservation_id <= 0 THEN
        RETURN 0;
    END IF;

    SELECT DATEDIFF(Check_Out_Date, Check_In_Date)
    INTO v_days
    FROM Reservation
    WHERE Reservation_ID = p_reservation_id;

    RETURN IFNULL(v_days, 0);
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 6. Function 2: Calculate total paid amount
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE FUNCTION fn_TotalPaidAmount(p_reservation_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        RETURN 0.00;

    IF p_reservation_id IS NULL OR p_reservation_id <= 0 THEN
        RETURN 0.00;
    END IF;

    SELECT COALESCE(SUM(Amount), 0.00)
    INTO v_total
    FROM Payment
    WHERE Reservation_ID = p_reservation_id
      AND Payment_Status = 'Paid';

    RETURN v_total;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 7. Trigger 1: Validate reservation dates before insert
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE TRIGGER trg_ValidateReservationDates
BEFORE INSERT ON Reservation
FOR EACH ROW
BEGIN
    IF NEW.Check_In_Date IS NULL
       OR NEW.Check_Out_Date IS NULL
       OR NEW.Check_Out_Date <= NEW.Check_In_Date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Check-out date must be later than check-in date';
    END IF;

    IF NEW.Number_of_Guests IS NULL OR NEW.Number_of_Guests <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Number of guests must be greater than zero';
    END IF;
END //
DELIMITER ;

-- ----------------------------------------------------------------------------
-- 8. Trigger 2: Prevent overlapping room allocations
-- ----------------------------------------------------------------------------
DELIMITER //
CREATE TRIGGER trg_PreventRoomAllocationOverlap
BEFORE INSERT ON Reservation_Room
FOR EACH ROW
BEGIN
    DECLARE v_overlap_count INT DEFAULT 0;

    IF NEW.Allocation_End <= NEW.Allocation_Start THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Allocation end must be later than allocation start';
    END IF;

    IF NEW.Allocation_Status <> 'Cancelled' THEN
        SELECT COUNT(*)
        INTO v_overlap_count
        FROM Reservation_Room
        WHERE Room_ID = NEW.Room_ID
          AND Allocation_Status <> 'Cancelled'
          AND NEW.Allocation_Start < Allocation_End
          AND NEW.Allocation_End > Allocation_Start;

        IF v_overlap_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Room is already allocated for an overlapping date range';
        END IF;
    END IF;
END //
DELIMITER ;

-- ============================================================================
-- SECTION 5: Execution & Demonstration Examples - Phase 4
-- (Uncomment and adjust IDs as needed after inserting sample data)
-- ============================================================================

-- CALL sp_ShowGuestReservations(1);
-- CALL sp_CancelExpiredPendingReservations();
-- CALL sp_CreateReservation(1, 1, 1, CURDATE(), '2026-12-20', '2026-12-23', 2, 1);
-- CALL sp_RecordPayment(1, 1, 2500.00, 'UPI');
-- SELECT fn_StayDuration(1) AS Stay_Duration_Days;
-- SELECT fn_TotalPaidAmount(1) AS Total_Paid_Amount;

-- Trigger 1 test (Valid / Invalid):
-- INSERT INTO Reservation (Reservation_ID, Guest_ID, Booking_Date, Check_In_Date, Check_Out_Date, Number_of_Guests, Booking_Status, Special_Request)
-- VALUES (101, 1, CURDATE(), '2026-12-20', '2026-12-23', 2, 'Confirmed', NULL);
-- INSERT INTO Reservation (Reservation_ID, Guest_ID, Booking_Date, Check_In_Date, Check_Out_Date, Number_of_Guests, Booking_Status, Special_Request)
-- VALUES (102, 1, CURDATE(), '2026-12-23', '2026-12-20', 2, 'Confirmed', NULL);

-- Trigger 2 test (Overlap prevention):
-- INSERT INTO Reservation_Room (Allocation_ID, Reservation_ID, Room_ID, Allocation_Start, Allocation_End, Allocation_Status)
-- VALUES (9001, 1, 1, '2026-12-20', '2026-12-23', 'Confirmed');
-- INSERT INTO Reservation_Room (Allocation_ID, Reservation_ID, Room_ID, Allocation_Start, Allocation_End, Allocation_Status)
-- VALUES (9002, 2, 1, '2026-12-22', '2026-12-25', 'Confirmed');
