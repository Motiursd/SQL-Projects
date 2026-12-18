USE TourManagement;

DELIMITER //

-- 1. Status-aware booking notification trigger
DROP TRIGGER IF EXISTS trg_bookings_after_insert//
CREATE TRIGGER trg_bookings_after_insert
AFTER INSERT ON Bookings
FOR EACH ROW
BEGIN
    DECLARE msg TEXT;

    IF NEW.booking_status = 'Confirmed' THEN
        SET msg = CONCAT('Booking ', NEW.booking_code, ' is confirmed.');
    ELSEIF NEW.booking_status = 'Cancelled' THEN
        SET msg = CONCAT('Booking ', NEW.booking_code, ' was cancelled.');
    ELSE
        SET msg = CONCAT('Booking ', NEW.booking_code, ' is pending payment/confirmation.');
    END IF;

    INSERT INTO Notifications (user_id, message, status)
    VALUES (NEW.user_id, msg, 'Unread');

    INSERT INTO AuditLogs (table_name, record_id, action, old_values, new_values)
    VALUES (
        'Bookings',
        NEW.booking_id,
        'INSERT',
        NULL,
        JSON_OBJECT(
            'booking_code', NEW.booking_code,
            'package_id', NEW.package_id,
            'total_people', NEW.total_people,
            'total_cost', NEW.total_cost,
            'booking_status', NEW.booking_status
        )
    );
END//

-- 2. Audit log on booking status update
DROP TRIGGER IF EXISTS trg_bookings_after_update//
CREATE TRIGGER trg_bookings_after_update
AFTER UPDATE ON Bookings
FOR EACH ROW
BEGIN
    IF OLD.booking_status <> NEW.booking_status OR OLD.total_cost <> NEW.total_cost THEN
        INSERT INTO AuditLogs (table_name, record_id, action, old_values, new_values)
        VALUES (
            'Bookings',
            NEW.booking_id,
            'UPDATE',
            JSON_OBJECT('status', OLD.booking_status, 'total_cost', OLD.total_cost),
            JSON_OBJECT('status', NEW.booking_status, 'total_cost', NEW.total_cost)
        );
    END IF;
END//

-- 3. Safe transactional booking procedure (prevents overbooking)
DROP PROCEDURE IF EXISTS sp_create_booking//
CREATE PROCEDURE sp_create_booking(
    IN p_booking_code VARCHAR(30),
    IN p_user_id INT,
    IN p_package_id INT,
    IN p_travel_date DATE,
    IN p_total_people INT,
    IN p_coupon_code VARCHAR(50)
)
BEGIN
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_max_people INT;
    DECLARE v_booked_people INT DEFAULT 0;
    DECLARE v_subtotal DECIMAL(10,2);
    DECLARE v_discount_pct DECIMAL(5,2) DEFAULT 0.00;
    DECLARE v_min_order DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_coupon_id INT DEFAULT NULL;
    DECLARE v_discount_amt DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_total DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT price, max_people
      INTO v_price, v_max_people
      FROM TourPackages
     WHERE package_id = p_package_id AND is_active = TRUE
     FOR UPDATE;

    IF v_price IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Tour package not found or inactive';
    END IF;

    SELECT COALESCE(SUM(total_people), 0)
      INTO v_booked_people
      FROM Bookings
     WHERE package_id = p_package_id
       AND travel_date = p_travel_date
       AND booking_status IN ('Pending', 'Confirmed', 'Completed')
     FOR UPDATE;

    IF (v_booked_people + p_total_people) > v_max_people THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough seats available for this travel date';
    END IF;

    SET v_subtotal = v_price * p_total_people;

    IF p_coupon_code IS NOT NULL AND p_coupon_code <> '' THEN
        SELECT coupon_id, discount_percent, min_order_amount
          INTO v_coupon_id, v_discount_pct, v_min_order
          FROM Coupons
         WHERE coupon_code = p_coupon_code
           AND is_active = TRUE
           AND expiry_date >= CURDATE()
           AND used_count < usage_limit
         FOR UPDATE;

        IF v_coupon_id IS NOT NULL AND v_subtotal >= v_min_order THEN
            SET v_discount_amt = ROUND((v_subtotal * v_discount_pct) / 100, 2);
            UPDATE Coupons SET used_count = used_count + 1 WHERE coupon_id = v_coupon_id;
        ELSE
            SET v_coupon_id = NULL;
        END IF;
    END IF;

    SET v_total = v_subtotal - v_discount_amt;

    INSERT INTO Bookings (
        booking_code, user_id, package_id, coupon_id,
        travel_date, total_people, subtotal_amount, discount_amount, total_cost, booking_status
    ) VALUES (
        p_booking_code, p_user_id, p_package_id, v_coupon_id,
        p_travel_date, p_total_people, v_subtotal, v_discount_amt, v_total, 'Pending'
    );

    COMMIT;
END//

DELIMITER ;
