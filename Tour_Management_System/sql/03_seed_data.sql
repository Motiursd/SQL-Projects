USE TourManagement;

INSERT INTO Users (full_name, email, phone, password_hash, address, role) VALUES
('Admin User', 'admin@tourpulse.bd', '01800000000', '$2b$10$examplehashadmin000000000000000000000000000000', 'Dhaka', 'Admin'),
('Motiur Rahman', 'motiur@tourpulse.bd', '01711111111', '$2b$10$examplehashuser000000000000000000000000000000', 'Chattogram', 'Customer'),
('Nadia Islam', 'nadia@tourpulse.bd', '01922222222', '$2b$10$examplehashagent00000000000000000000000000000', 'Dhaka', 'Agent');

INSERT INTO Destinations (destination_name, country, description) VALUES
('Coxs Bazar', 'Bangladesh', 'World longest natural sea beach'),
('Sajek Valley', 'Bangladesh', 'Hilltop valley in Rangamati'),
('Sylhet', 'Bangladesh', 'Tea gardens and ratargul swamp');

INSERT INTO TourPackages (package_name, duration_days, price, max_people, description, image_url, created_by) VALUES
('Coxs Bazar 5D/4N', 5, 15000.00, 20, 'Beach and marine drive tour', 'coxs.jpg', 1),
('Sajek Valley 3D/2N', 3, 10000.00, 15, 'Cloud hills and jeep safari', 'sajek.jpg', 1);

INSERT INTO PackageDestination (package_id, destination_id) VALUES
(1, 1),
(2, 2);

INSERT INTO Coupons (coupon_code, discount_percent, min_order_amount, expiry_date, usage_limit) VALUES
('TOUR10', 10.00, 10000.00, '2027-12-31', 50);

INSERT INTO Hotels (hotel_name, location, rating, available_rooms, price_per_night) VALUES
('Sea View Resort', 'Coxs Bazar', 4.5, 10, 5000.00),
('Hill Crown Hotel', 'Sajek', 4.2, 8, 3500.00);

INSERT INTO Transport (transport_type, company_name, seat_capacity, departure_datetime) VALUES
('Bus', 'Green Line', 40, '2027-01-15 08:00:00'),
('Jeep', 'Sajek Express', 12, '2027-02-10 07:30:00');

INSERT INTO TourGuides (guide_name, language_spoken, experience_years, phone) VALUES
('Rahim Guide', 'Bangla, English', 5, '01899999999'),
('Karim Guide', 'Bangla, English', 7, '01788888888');

INSERT INTO PackageGuide (package_id, guide_id) VALUES
(1, 1),
(2, 2);

INSERT INTO Activities (activity_name, activity_cost, description) VALUES
('Parasailing', 2500.00, 'Beach parasailing session'),
('Bonfire Night', 1200.00, 'Hilltop acoustic bonfire');

INSERT INTO PackageActivities (package_id, activity_id) VALUES
(1, 1),
(2, 2);
