USE TourManagement;

DELIMITER //

-- 1. Record payment and auto-confirm booking
DROP PROCEDURE IF EXISTS sp_record_payment//
CREATE PROCEDURE sp_record_payment(
    IN p_booking_id INT,
    IN p_payment_method ENUM('Bkash', 'Nagad', 'Card', 'Bank', 'Cash'),
    IN p_transaction_ref VARCHAR(100),
    IN p_amount DECIMAL(10,2)
)
BEGIN
    DECLARE v_total_cost DECIMAL(10,2);
    DECLARE v_paid_so_far DECIMAL(10,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT total_cost INTO v_total_cost
      FROM Bookings
     WHERE booking_id = p_booking_id
     FOR UPDATE;

    IF v_total_cost IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking not found';
    END IF;

    INSERT INTO Payments (booking_id, payment_method, transaction_ref, amount, payment_status)
    VALUES (p_booking_id, p_payment_method, p_transaction_ref, p_amount, 'Paid');

    SELECT COALESCE(SUM(amount), 0) INTO v_paid_so_far
      FROM Payments
     WHERE booking_id = p_booking_id AND payment_status = 'Paid';

    IF v_paid_so_far >= v_total_cost THEN
        UPDATE Bookings
           SET booking_status = 'Confirmed'
         WHERE booking_id = p_booking_id;
    END IF;

    COMMIT;
END//

-- 2. Cancel booking and create pending refund if already paid
DROP PROCEDURE IF EXISTS sp_cancel_and_refund//
CREATE PROCEDURE sp_cancel_and_refund(
    IN p_booking_id INT
)
BEGIN
    DECLARE v_paid_amount DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_status VARCHAR(20);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT booking_status INTO v_status
      FROM Bookings
     WHERE booking_id = p_booking_id
     FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Booking not found';
    END IF;

    UPDATE Bookings
       SET booking_status = 'Cancelled'
     WHERE booking_id = p_booking_id;

    SELECT COALESCE(SUM(amount), 0) INTO v_paid_amount
      FROM Payments
     WHERE booking_id = p_booking_id AND payment_status = 'Paid';

    IF v_paid_amount > 0 THEN
        INSERT INTO Refunds (booking_id, refund_amount, refund_status)
        VALUES (p_booking_id, v_paid_amount, 'Pending');
    END IF;

    COMMIT;
END//

DELIMITER ;
