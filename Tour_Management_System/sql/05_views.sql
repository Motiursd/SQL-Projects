USE TourManagement;

-- 1. Customer Booking Overview
CREATE OR REPLACE VIEW vw_customer_bookings AS
SELECT
    b.booking_id,
    b.booking_code,
    u.full_name,
    u.email,
    tp.package_name,
    b.booking_date,
    b.travel_date,
    b.total_people,
    b.subtotal_amount,
    b.discount_amount,
    b.total_cost,
    b.booking_status
FROM Bookings b
JOIN Users u ON b.user_id = u.user_id
JOIN TourPackages tp ON b.package_id = tp.package_id;

-- 2. Package Ratings & Review Summary
CREATE OR REPLACE VIEW vw_package_ratings AS
SELECT
    tp.package_id,
    tp.package_name,
    COUNT(r.review_id) AS total_reviews,
    ROUND(COALESCE(AVG(r.rating), 0), 2) AS avg_rating
FROM TourPackages tp
LEFT JOIN Reviews r ON tp.package_id = r.package_id
GROUP BY tp.package_id, tp.package_name;

-- 3. Revenue & Profit Snapshot
CREATE OR REPLACE VIEW vw_financial_summary AS
SELECT
    (SELECT COALESCE(SUM(amount), 0) FROM Payments WHERE payment_status = 'Paid') AS gross_paid_revenue,
    (SELECT COALESCE(SUM(refund_amount), 0) FROM Refunds WHERE refund_status = 'Completed') AS total_refunds,
    (SELECT COALESCE(SUM(amount), 0) FROM Expenses) AS total_expenses,
    (
        (SELECT COALESCE(SUM(amount), 0) FROM Payments WHERE payment_status = 'Paid')
        - (SELECT COALESCE(SUM(refund_amount), 0) FROM Refunds WHERE refund_status = 'Completed')
        - (SELECT COALESCE(SUM(amount), 0) FROM Expenses)
    ) AS net_balance;
