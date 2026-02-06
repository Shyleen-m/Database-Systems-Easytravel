-- ======================================================
-- 01_create_tables.sql (Enhanced for EasyTravel Scenario)
-- ======================================================

-- 1. DROP TABLES (Ordered to avoid Foreign Key conflicts)
DROP TABLE IF EXISTS feedback CASCADE;
DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS transfers CASCADE;
DROP TABLE IF EXISTS booking_addons CASCADE; -- New Table
DROP TABLE IF EXISTS booking_flights CASCADE;
DROP TABLE IF EXISTS interactions CASCADE;
DROP TABLE IF EXISTS campaigns CASCADE;
DROP TABLE IF EXISTS add_on_services CASCADE; -- New Table
DROP TABLE IF EXISTS brands CASCADE;
DROP TABLE IF EXISTS bookings CASCADE;
DROP TABLE IF EXISTS accommodations CASCADE;
DROP TABLE IF EXISTS flights CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS roles CASCADE;
DROP TABLE IF EXISTS destinations CASCADE;

-- 2. CREATE CORE INFRASTRUCTURE
CREATE TABLE roles (
    role_id SERIAL PRIMARY KEY,
    role_name VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role_id INT REFERENCES roles(role_id)
);

CREATE TABLE destinations (
    destination_id SERIAL PRIMARY KEY,
    city VARCHAR(50) NOT NULL,
    country VARCHAR(50) NOT NULL,
    region VARCHAR(50)
);

CREATE TABLE brands (
    brand_id SERIAL PRIMARY KEY,
    brand_name VARCHAR(100) NOT NULL,
    industry_type VARCHAR(50),
    website VARCHAR(100)
);

-- 3. CREATE CUSTOMERS & BUSINESS ENTITIES
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    user_id INT UNIQUE REFERENCES users(user_id) ON DELETE SET NULL,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    loyalty_points INT DEFAULT 0
);

CREATE TABLE flights (
    flight_id SERIAL PRIMARY KEY,
    airline VARCHAR(50) NOT NULL,
    seat_class VARCHAR(20) CHECK (seat_class IN ('Economy', 'Business', 'First Class')),
    price DECIMAL(10,2) NOT NULL,
    available_seats INT DEFAULT 0,
    origin_destination_id INT REFERENCES destinations(destination_id),
    destination_destination_id INT REFERENCES destinations(destination_id)
);

CREATE TABLE accommodations (
    acc_id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(50), 
    destination_id INT REFERENCES destinations(destination_id),
    price_per_night DECIMAL(10,2),
    amenities TEXT -- General description
);

-- SCENARIO REQUIREMENT: "Optional services... extra baggage, meals, breakfast, guided tours"
CREATE TABLE add_on_services (
    service_id SERIAL PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL, 
    service_type VARCHAR(50) CHECK (service_type IN ('Flight', 'Accommodation', 'General')),
    price DECIMAL(10,2) NOT NULL
);

-- 4. TRANSACTIONS
CREATE TABLE bookings (
    booking_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id) ON DELETE CASCADE,
    
    -- SCENARIO REQUIREMENT: "Travel agents who book trips on behalf of their clients"
    agent_id INT REFERENCES users(user_id), 
    
    acc_id INT REFERENCES accommodations(acc_id),
    booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    
    -- SCENARIO REQUIREMENT: "Refunds for canceled bookings"
    status VARCHAR(20) DEFAULT 'Confirmed' CHECK (status IN ('Pending', 'Confirmed', 'Cancelled', 'Completed')),
    
    total_amount DECIMAL(10,2) NOT NULL
);

CREATE TABLE booking_flights (
    booking_id INT REFERENCES bookings(booking_id) ON DELETE CASCADE,
    flight_id INT REFERENCES flights(flight_id) ON DELETE RESTRICT,
    PRIMARY KEY (booking_id, flight_id)
);

-- Linking the optional services to the specific booking
CREATE TABLE booking_addons (
    booking_addon_id SERIAL PRIMARY KEY,
    booking_id INT REFERENCES bookings(booking_id) ON DELETE CASCADE,
    service_id INT REFERENCES add_on_services(service_id),
    quantity INT DEFAULT 1,
    subtotal DECIMAL(10,2)
);

CREATE TABLE transfers (
    transfer_id SERIAL PRIMARY KEY,
    booking_id INT REFERENCES bookings(booking_id) ON DELETE CASCADE,
    transfer_type VARCHAR(50), 
    special_requests TEXT,
    price DECIMAL(10,2)
);

CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,
    booking_id INT REFERENCES bookings(booking_id),
    payment_method VARCHAR(50), 
    amount DECIMAL(10,2),
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- SCENARIO REQUIREMENT: Handling refunds
    is_refunded BOOLEAN DEFAULT FALSE
);

-- 5. MARKETING & LOGS
CREATE TABLE campaigns (
    campaign_id SERIAL PRIMARY KEY,
    campaign_name VARCHAR(100) NOT NULL,
    brand_id INT REFERENCES brands(brand_id) ON DELETE CASCADE,
    start_date DATE,
    end_date DATE,
    budget DECIMAL(12,2)
);

CREATE TABLE interactions (
    interaction_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id) ON DELETE CASCADE,
    campaign_id INT REFERENCES campaigns(campaign_id) ON DELETE CASCADE,
    interaction_type VARCHAR(50),
    interaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- SCENARIO REQUIREMENT: "Feedback on destinations, flights, accommodations"
CREATE TABLE feedback (
    feedback_id SERIAL PRIMARY KEY,
    customer_id INT REFERENCES customers(customer_id),
    
    -- Nullable FKs allow feedback to be specific
    destination_id INT REFERENCES destinations(destination_id),
    flight_id INT REFERENCES flights(flight_id),
    acc_id INT REFERENCES accommodations(acc_id),
    
    rating INT CHECK (rating BETWEEN 1 AND 5),
    comments TEXT,
    feedback_date DATE DEFAULT CURRENT_DATE,
    
    -- Constraint: Feedback must be about AT LEAST one thing
    CHECK (destination_id IS NOT NULL OR flight_id IS NOT NULL OR acc_id IS NOT NULL)
);

-- 6. DCL SECURITY (Access Levels based on Assignment Matrix)
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db_admin') THEN CREATE ROLE db_admin; END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db_travel_agent') THEN CREATE ROLE db_travel_agent; END IF;
    IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'db_customer') THEN CREATE ROLE db_customer; END IF;
END $$;

-- Reset Permissions
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;

-- 1. ADMIN (Full Access)
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO db_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO db_admin;

-- 2. TRAVEL AGENT 
-- Can READ Catalog Data
GRANT SELECT ON flights, accommodations, destinations, add_on_services, brands TO db_travel_agent;
-- Can MANAGE Bookings, Customers, Payments
GRANT INSERT, UPDATE, SELECT ON bookings, customers, transfers, booking_flights, booking_addons, payments TO db_travel_agent;
-- Grant usage on sequences allows agents to create new rows with auto-increment IDs
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO db_travel_agent;

-- 3. CUSTOMER 
-- Can READ Catalog Data
GRANT SELECT ON flights, accommodations, destinations, add_on_services TO db_customer;
-- Can Provide Feedback
GRANT INSERT, SELECT ON feedback TO db_customer;
GRANT USAGE, SELECT ON SEQUENCE feedback_feedback_id_seq TO db_customer;
-- Can View own bookings (in a real app, RLS would limit this, for now we grant SELECT)
GRANT SELECT ON bookings, booking_flights, booking_addons TO db_customer;