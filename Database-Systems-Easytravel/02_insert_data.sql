-- ======================================================
-- 02_populate_tables.sql (Updated for Enhanced Schema)
-- ======================================================

-- 1. CLEANUP (Updated to include new tables)
TRUNCATE TABLE 
    feedback, payments, transfers, booking_addons, booking_flights, interactions, 
    campaigns, brands, add_on_services, accommodations, flights, bookings, 
    customers, users, roles, destinations 
RESTART IDENTITY CASCADE;

-- 2. CORE DATA
INSERT INTO roles (role_name) VALUES ('Admin'), ('TravelAgent'), ('Customer');

-- Admin & Travel Agent
INSERT INTO users (username, password_hash, role_id) VALUES 
('laura_admin', 'secure_admin_2026', 1),
('mark_agent', 'agent_access_99', 2);

-- 30 Customers (Users 3-32)
INSERT INTO users (username, password_hash, role_id)
SELECT 'user_' || i, 'hashed_pw_' || i, 3 FROM generate_series(3, 32) i;

INSERT INTO destinations (city, country, region) VALUES
('Paris','France','Europe'), ('Tokyo','Japan','Asia'), ('New York','USA','North America'),
('Sydney','Australia','Oceania'), ('Rome','Italy','Europe'), ('London','UK','Europe'),
('Dubai','UAE','Middle East'), ('Bangkok','Thailand','Asia'), ('Barcelona','Spain','Europe'), ('Singapore','Singapore','Asia');

INSERT INTO customers (user_id, first_name, last_name, email, loyalty_points) VALUES
(3, 'James', 'Smith', 'j.smith@gmail.com', 450), (4, 'Maria', 'Garcia', 'm.garcia@outlook.com', 120),
(5, 'Robert', 'Chen', 'r.chen@yahoo.com', 890), (6, 'Anita', 'Patel', 'anita.p@icloud.com', 30),
(7, 'Sarah', 'Murphy', 's.murphy@company.com', 210), (8, 'Linda', 'Thompson', 'linda.t@gmail.com', 55),
(9, 'Klaus', 'Mueller', 'k.mueller@web.de', 340), (10, 'Haruto', 'Tanaka', 'h.tanaka@jp.com', 10),
(11, 'Barbara', 'Brown', 'b.brown@gmail.com', 600), (12, 'Vincenzo', 'Rossi', 'v.rossi@italia.it', 25),
(13, 'Emilie', 'Dubois', 'e.dubois@fr.com', 180), (14, 'Charles', 'Wilson', 'c.wilson@me.com', 95),
(15, 'David', 'Lee', 'd.lee@korea.com', 500), (16, 'Jane', 'Doe', 'j.doe@protonmail.com', 45),
(17, 'Felipe', 'Silva', 'f.silva@br.com', 220), (18, 'Gloria', 'Hernandez', 'g.hernandez@mx.com', 75),
(19, 'Olivia', 'Kim', 'o.kim@gmail.com', 310), (20, 'Phuc', 'Nguyen', 'p.nguyen@vn.com', 15),
(21, 'Quinn', 'Wright', 'q.wright@uk.co', 400), (22, 'Ricardo', 'Lopez', 'r.lopez@es.com', 60),
(23, 'Thomas', 'Stewart', 't.stewart@gmail.com', 150), (24, 'Ursula', 'Sanchez', 'u.sanchez@cl.com', 85),
(25, 'William', 'Morris', 'w.morris@gmail.com', 270), (26, 'Xavier', 'Clark', 'x.clark@us.com', 40),
(27, 'Yvonne', 'Lewis', 'y.lewis@ca.com', 520), (28, 'Zane', 'Young', 'z.young@gmail.com', 110),
(29, 'Alice', 'King', 'a.king@gmail.com', 330), (30, 'Steven', 'Baker', 's.baker@me.com', 90),
(31, 'Julia', 'Hill', 'j.hill@yahoo.com', 480), (32, 'Michael', 'Scott', 'm.scott@dundermifflin.com', 0);

-- 3. CATALOG DATA
-- Services (NEW TABLE)
INSERT INTO add_on_services (service_name, service_type, price) VALUES
('Extra Baggage (23kg)', 'Flight', 50.00),
('Vegetarian Meal', 'Flight', 15.00),
('Airport Transfer', 'General', 45.00),
('City Guided Tour', 'General', 80.00),
('Breakfast Buffet', 'Accommodation', 25.00),
('Spa Access', 'Accommodation', 100.00);

-- Accommodations
INSERT INTO accommodations (name, type, destination_id, price_per_night, amenities)
SELECT 'Grand ' || city || ' Hotel', 'Hotel', destination_id, 200.00, 'WiFi, Pool' FROM destinations;

INSERT INTO accommodations (name, type, destination_id, price_per_night, amenities)
SELECT 'Stay-Plus ' || i, 'Vacation Home', (i % 10) + 1, 120.00, 'WiFi' FROM generate_series(11, 30) i;

-- Flights
INSERT INTO flights (airline, seat_class, price, available_seats, origin_destination_id, destination_destination_id) VALUES
('Air France', 'Economy', 550.00, 100, 1, 2), ('Air France', 'Business', 1300.00, 20, 1, 2),
('Japan Airlines', 'Economy', 700.00, 200, 2, 6), ('British Airways', 'Business', 950.00, 30, 6, 3),
('Emirates', 'First Class', 4500.00, 10, 7, 1), ('Qantas', 'Economy', 1100.00, 150, 4, 10),
('Delta', 'Economy', 400.00, 180, 3, 9), ('Singapore Air', 'First Class', 5000.00, 5, 10, 7),
('Ryanair', 'Economy', 45.00, 250, 9, 5), ('Lufthansa', 'Business', 850.00, 50, 5, 1);

-- 4. TRANSACTIONS
-- Bookings (Updated with agent_id and status)
-- Logic: Even IDs are booked by Agent (User 2), Odd IDs are direct.
-- Logic: IDs divisible by 10 are 'Cancelled'
INSERT INTO bookings (customer_id, agent_id, acc_id, status, total_amount)
SELECT 
    i, 
    CASE WHEN i % 2 = 0 THEN 2 ELSE NULL END, -- Agent ID (2) or NULL
    i, 
    CASE WHEN i % 10 = 0 THEN 'Cancelled' ELSE 'Confirmed' END, -- Status
    (RANDOM()*2000 + 500)::DECIMAL(10,2) 
FROM generate_series(1, 30) i;

INSERT INTO booking_flights (booking_id, flight_id)
SELECT i, (i % 10) + 1 FROM generate_series(1, 30) i;

-- Booking Addons (NEW TABLE)
-- Randomly assign services to bookings
INSERT INTO booking_addons (booking_id, service_id, quantity, subtotal)
SELECT 
    i, 
    (i % 6) + 1, -- Cycles through service IDs 1-6
    1, 
    (SELECT price FROM add_on_services WHERE service_id = (i % 6) + 1)
FROM generate_series(1, 20) i; -- Only add to first 20 bookings

-- Payments (Updated with is_refunded)
INSERT INTO payments (booking_id, payment_method, amount, is_refunded)
SELECT 
    i, 
    (CASE WHEN i%3=0 THEN 'Credit Card' WHEN i%3=1 THEN 'Bank Transfer' ELSE 'Loyalty Points' END), 
    (SELECT total_amount FROM bookings WHERE booking_id = i),
    (CASE WHEN i % 10 = 0 THEN TRUE ELSE FALSE END) -- Refunded if Cancelled
FROM generate_series(1, 30) i;

-- Feedback (Updated to be granular)
-- 1. General Destination Feedback
INSERT INTO feedback (customer_id, destination_id, rating, comments)
SELECT 
    b.customer_id, 
    f.destination_destination_id, 
    5, 
    'Beautiful city!'
FROM bookings b 
JOIN booking_flights bf ON b.booking_id = bf.booking_id 
JOIN flights f ON bf.flight_id = f.flight_id
WHERE b.booking_id <= 10;

-- 2. Specific Flight Feedback
INSERT INTO feedback (customer_id, flight_id, rating, comments)
SELECT 
    b.customer_id, 
    bf.flight_id, 
    2, 
    'Flight was delayed.'
FROM bookings b 
JOIN booking_flights bf ON b.booking_id = bf.booking_id
WHERE b.booking_id > 10 AND b.booking_id <= 20;

-- 3. Specific Hotel Feedback
INSERT INTO feedback (customer_id, acc_id, rating, comments)
SELECT 
    b.customer_id, 
    b.acc_id, 
    4, 
    'Clean room and nice view.'
FROM bookings b 
WHERE b.booking_id > 20;