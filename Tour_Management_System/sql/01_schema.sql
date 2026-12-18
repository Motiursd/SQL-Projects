DROP DATABASE IF EXISTS TourManagement;
CREATE DATABASE TourManagement
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;
USE TourManagement;

-- 1. Users (password_hash, NOT NULL, strict roles)
CREATE TABLE Users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(20) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    address TEXT,
    role ENUM('Admin', 'Agent', 'Customer') NOT NULL DEFAULT 'Customer',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);

-- 2. Destinations
CREATE TABLE Destinations (
    destination_id INT PRIMARY KEY AUTO_INCREMENT,
    destination_name VARCHAR(100) NOT NULL,
    country VARCHAR(100) NOT NULL DEFAULT 'Bangladesh',
    description TEXT,
    UNIQUE KEY uq_destination_country (destination_name, country)
);

-- 3. TourPackages (removed redundant destination text column)
CREATE TABLE TourPackages (
    package_id INT PRIMARY KEY AUTO_INCREMENT,
    package_name VARCHAR(150) NOT NULL,
    duration_days INT NOT NULL CHECK (duration_days > 0),
    price DECIMAL(10,2) NOT NULL CHECK (price >= 0),
    max_people INT NOT NULL CHECK (max_people > 0),
    description TEXT,
    image_url VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (created_by) REFERENCES Users(user_id) ON DELETE RESTRICT
);

-- 4. PackageDestination (composite unique prevents duplicates)
CREATE TABLE PackageDestination (
    pd_id INT PRIMARY KEY AUTO_INCREMENT,
    package_id INT NOT NULL,
    destination_id INT NOT NULL,
    UNIQUE KEY uq_pkg_dest (package_id, destination_id),
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE CASCADE,
    FOREIGN KEY (destination_id) REFERENCES Destinations(destination_id) ON DELETE RESTRICT
);

-- 5. Coupons (unique code, usage limits, active flag)
CREATE TABLE Coupons (
    coupon_id INT PRIMARY KEY AUTO_INCREMENT,
    coupon_code VARCHAR(50) NOT NULL UNIQUE,
    discount_percent DECIMAL(5,2) NOT NULL CHECK (discount_percent > 0 AND discount_percent <= 100),
    min_order_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    expiry_date DATE NOT NULL,
    usage_limit INT NOT NULL DEFAULT 100 CHECK (usage_limit > 0),
    used_count INT NOT NULL DEFAULT 0 CHECK (used_count >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 6. Bookings (booking_code, coupon link, strict checks)
CREATE TABLE Bookings (
    booking_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_code VARCHAR(30) NOT NULL UNIQUE,
    user_id INT NOT NULL,
    package_id INT NOT NULL,
    coupon_id INT NULL,
    booking_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    travel_date DATE NOT NULL,
    total_people INT NOT NULL CHECK (total_people > 0),
    subtotal_amount DECIMAL(10,2) NOT NULL CHECK (subtotal_amount >= 0),
    discount_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (discount_amount >= 0),
    total_cost DECIMAL(10,2) NOT NULL CHECK (total_cost >= 0),
    booking_status ENUM('Pending', 'Confirmed', 'Cancelled', 'Completed', 'Refunded') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE RESTRICT,
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE RESTRICT,
    FOREIGN KEY (coupon_id) REFERENCES Coupons(coupon_id) ON DELETE SET NULL
);

-- 7. Payments (transaction_ref unique for idempotency)
CREATE TABLE Payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT NOT NULL,
    payment_method ENUM('Bkash', 'Nagad', 'Card', 'Bank', 'Cash') NOT NULL,
    transaction_ref VARCHAR(100) UNIQUE,
    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    payment_status ENUM('Pending', 'Paid', 'Failed', 'Refunded') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE RESTRICT
);

-- 8. Hotels & HotelBooking (date validation added)
CREATE TABLE Hotels (
    hotel_id INT PRIMARY KEY AUTO_INCREMENT,
    hotel_name VARCHAR(120) NOT NULL,
    location VARCHAR(100) NOT NULL,
    rating DECIMAL(2,1) CHECK (rating BETWEEN 1.0 AND 5.0),
    available_rooms INT NOT NULL CHECK (available_rooms >= 0),
    price_per_night DECIMAL(10,2) NOT NULL CHECK (price_per_night >= 0)
);

CREATE TABLE HotelBooking (
    hotel_booking_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT NOT NULL,
    hotel_id INT NOT NULL,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    rooms_booked INT NOT NULL DEFAULT 1 CHECK (rooms_booked > 0),
    CHECK (check_out > check_in),
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE,
    FOREIGN KEY (hotel_id) REFERENCES Hotels(hotel_id) ON DELETE RESTRICT
);

-- 9. Transport & TransportBooking
CREATE TABLE Transport (
    transport_id INT PRIMARY KEY AUTO_INCREMENT,
    transport_type ENUM('Bus', 'Flight', 'Train', 'Jeep', 'Ship') NOT NULL,
    company_name VARCHAR(100) NOT NULL,
    seat_capacity INT NOT NULL CHECK (seat_capacity > 0),
    departure_datetime DATETIME NOT NULL
);

CREATE TABLE TransportBooking (
    transport_booking_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT NOT NULL,
    transport_id INT NOT NULL,
    seats_reserved INT NOT NULL DEFAULT 1 CHECK (seats_reserved > 0),
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE,
    FOREIGN KEY (transport_id) REFERENCES Transport(transport_id) ON DELETE RESTRICT
);

-- 10. Reviews (one review per user per package)
CREATE TABLE Reviews (
    review_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    package_id INT NOT NULL,
    rating TINYINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    comment TEXT,
    review_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_user_package_review (user_id, package_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE CASCADE
);

-- 11. Wishlist (no duplicate saves)
CREATE TABLE Wishlist (
    wishlist_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    package_id INT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uq_wishlist (user_id, package_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE CASCADE
);

-- 12. Notifications
CREATE TABLE Notifications (
    notification_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    message TEXT NOT NULL,
    status ENUM('Unread', 'Read') NOT NULL DEFAULT 'Unread',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- 13. TourGuides & PackageGuide
CREATE TABLE TourGuides (
    guide_id INT PRIMARY KEY AUTO_INCREMENT,
    guide_name VARCHAR(100) NOT NULL,
    language_spoken VARCHAR(100) NOT NULL,
    experience_years INT NOT NULL DEFAULT 0 CHECK (experience_years >= 0),
    phone VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE PackageGuide (
    pg_id INT PRIMARY KEY AUTO_INCREMENT,
    package_id INT NOT NULL,
    guide_id INT NOT NULL,
    UNIQUE KEY uq_pkg_guide (package_id, guide_id),
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE CASCADE,
    FOREIGN KEY (guide_id) REFERENCES TourGuides(guide_id) ON DELETE RESTRICT
);

-- 14. Activities & PackageActivities
CREATE TABLE Activities (
    activity_id INT PRIMARY KEY AUTO_INCREMENT,
    activity_name VARCHAR(100) NOT NULL,
    activity_cost DECIMAL(10,2) NOT NULL DEFAULT 0.00 CHECK (activity_cost >= 0),
    description TEXT
);

CREATE TABLE PackageActivities (
    pa_id INT PRIMARY KEY AUTO_INCREMENT,
    package_id INT NOT NULL,
    activity_id INT NOT NULL,
    UNIQUE KEY uq_pkg_activity (package_id, activity_id),
    FOREIGN KEY (package_id) REFERENCES TourPackages(package_id) ON DELETE CASCADE,
    FOREIGN KEY (activity_id) REFERENCES Activities(activity_id) ON DELETE RESTRICT
);

-- 15. EmergencyContacts, Insurance, Refunds, SupportTickets, Employees, Expenses
CREATE TABLE EmergencyContacts (
    emergency_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    contact_name VARCHAR(100) NOT NULL,
    relation_person VARCHAR(50) NOT NULL,
    phone VARCHAR(20) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

CREATE TABLE Insurance (
    insurance_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT NOT NULL UNIQUE,
    provider_name VARCHAR(100) NOT NULL,
    policy_number VARCHAR(100) NOT NULL UNIQUE,
    insurance_amount DECIMAL(10,2) NOT NULL CHECK (insurance_amount >= 0),
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE CASCADE
);

CREATE TABLE Refunds (
    refund_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT NOT NULL,
    refund_amount DECIMAL(10,2) NOT NULL CHECK (refund_amount > 0),
    refund_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    refund_status ENUM('Pending', 'Completed', 'Rejected') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (booking_id) REFERENCES Bookings(booking_id) ON DELETE RESTRICT
);

CREATE TABLE SupportTickets (
    ticket_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT NOT NULL,
    subject VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    ticket_status ENUM('Open', 'Pending', 'Closed') NOT NULL DEFAULT 'Open',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

CREATE TABLE Employees (
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_name VARCHAR(100) NOT NULL,
    designation VARCHAR(100) NOT NULL,
    salary DECIMAL(10,2) NOT NULL CHECK (salary >= 0),
    contact_number VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE Expenses (
    expense_id INT PRIMARY KEY AUTO_INCREMENT,
    expense_type VARCHAR(100) NOT NULL,
    amount DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    expense_date DATE NOT NULL,
    description TEXT
);

-- 16. AuditLogs (New professional table)
CREATE TABLE AuditLogs (
    log_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    table_name VARCHAR(64) NOT NULL,
    record_id INT NOT NULL,
    action ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    old_values JSON NULL,
    new_values JSON NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);
