USE TourManagement;

CREATE INDEX idx_users_role_active
    ON Users (role, is_active);

CREATE INDEX idx_packages_active_price
    ON TourPackages (is_active, price);

CREATE INDEX idx_bookings_user_status
    ON Bookings (user_id, booking_status);

CREATE INDEX idx_bookings_package_travel
    ON Bookings (package_id, travel_date);

CREATE INDEX idx_payments_booking_status
    ON Payments (booking_id, payment_status);

CREATE INDEX idx_hotel_booking_dates
    ON HotelBooking (hotel_id, check_in, check_out);

CREATE INDEX idx_reviews_package_rating
    ON Reviews (package_id, rating);

CREATE INDEX idx_notifications_user_status
    ON Notifications (user_id, status, created_at);

CREATE INDEX idx_audit_table_record
    ON AuditLogs (table_name, record_id, changed_at);
