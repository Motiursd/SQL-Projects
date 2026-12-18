USE TourManagement;

-- Test safe transactional booking with coupon
CALL sp_create_booking('TR-2026-0001', 2, 1, '2027-01-15', 2, 'TOUR10');

-- Check booking, notification & audit log
SELECT * FROM vw_customer_bookings;
SELECT * FROM Notifications ORDER BY notification_id DESC;
SELECT * FROM AuditLogs ORDER BY log_id DESC;
SELECT * FROM vw_financial_summary;
