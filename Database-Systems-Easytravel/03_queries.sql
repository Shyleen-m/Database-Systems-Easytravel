-- ======================================================
-- 03_queries.sql (Fixed & Bulletproof)
-- ======================================================

-- ------------------------------------------------------
-- 1. THE "MASTER VIEW" (INNER JOINs)
-- Combines Customer, Booking, Flight, and Destination
-- ------------------------------------------------------
SELECT 
    c.first_name || ' ' || c.last_name AS customer_name,
    b.booking_id,
    b.status,
    f.airline,
    d.city AS destination_city,
    d.country AS destination_country,
    b.total_amount
FROM customers c
INNER JOIN bookings b ON c.customer_id = b.customer_id
INNER JOIN booking_flights bf ON b.booking_id = bf.booking_id
INNER JOIN flights f ON bf.flight_id = f.flight_id
INNER JOIN destinations d ON f.destination_destination_id = d.destination_id
WHERE b.status = 'Confirmed';

-- ------------------------------------------------------
-- 2. LEFT JOIN: Customer Engagement
-- Shows ALL customers, even those without feedback
-- ------------------------------------------------------
SELECT 
    c.first_name, 
    c.email, 
    COALESCE(f.rating::TEXT, 'No Review Given') AS rating_left,
    f.comments
FROM customers c
LEFT JOIN feedback f ON c.customer_id = f.customer_id;

-- ------------------------------------------------------
-- 3. RIGHT JOIN: Marketing Campaign Analysis
-- ------------------------------------------------------
SELECT 
    cam.campaign_name, 
    c.first_name AS customer_reached,
    i.interaction_type
FROM interactions i
RIGHT JOIN campaigns cam ON i.campaign_id = cam.campaign_id
LEFT JOIN customers c ON i.customer_id = c.customer_id;

-- ------------------------------------------------------
-- 4. AGGREGATES & GROUP BY: Business Revenue Report
-- ------------------------------------------------------
SELECT 
    d.country,
    COUNT(b.booking_id) AS total_bookings,
    SUM(p.amount) AS total_revenue,
    AVG(p.amount)::DECIMAL(10,2) AS average_ticket_value,
    MAX(p.amount) AS most_expensive_booking
FROM destinations d
JOIN accommodations a ON d.destination_id = a.destination_id
JOIN bookings b ON a.acc_id = b.acc_id
JOIN payments p ON b.booking_id = p.booking_id
WHERE p.is_refunded = FALSE
GROUP BY d.country
ORDER BY total_revenue DESC;

-- ------------------------------------------------------
-- 5. CASE STATEMENT: Loyalty Tiers & Agent Performance
-- ------------------------------------------------------
SELECT 
    b.booking_id,
    c.last_name,
    b.total_amount,
    CASE 
        WHEN c.loyalty_points >= 500 THEN 'Platinum'
        WHEN c.loyalty_points >= 250 THEN 'Gold'
        ELSE 'Standard'
    END AS member_status,
    CASE 
        WHEN b.agent_id IS NOT NULL THEN 'Agent Booking'
        ELSE 'Direct Website'
    END AS booking_source
FROM bookings b
JOIN customers c ON b.customer_id = c.customer_id;

-- ------------------------------------------------------
-- 6. COMPLEX JOIN: Ancillary Revenue (Add-ons)
-- ------------------------------------------------------
SELECT 
    aos.service_type,
    aos.service_name,
    COUNT(ba.booking_addon_id) AS times_purchased,
    SUM(ba.subtotal) AS total_earned
FROM add_on_services aos
JOIN booking_addons ba ON aos.service_id = ba.service_id
GROUP BY aos.service_type, aos.service_name
ORDER BY total_earned DESC;

-- ------------------------------------------------------
-- 7. TCL TRANSACTION: Safe Booking Process (ACID)
-- FIXED: Uses a subquery to find a valid customer ID automatically.
-- This prevents the "Key not present" error.
-- ------------------------------------------------------
BEGIN;
    -- Step 1: Check Seat Availability 
    UPDATE flights SET available_seats = available_seats - 1 
    WHERE flight_id = 5 AND available_seats > 0;
    
    -- Step 2: Create Booking 
    -- We select the first available Customer ID dynamically to avoid errors
    INSERT INTO bookings (customer_id, agent_id, acc_id, status, total_amount) 
    VALUES (
        (SELECT customer_id FROM customers ORDER BY customer_id LIMIT 1), 
        NULL, 
        7, 
        'Confirmed', 
        1500.00
    );
    
    -- Step 3: Log Payment
    INSERT INTO payments (booking_id, payment_method, amount, is_refunded) 
    VALUES (currval('bookings_booking_id_seq'), 'Credit Card', 1500.00, FALSE);
COMMIT;

-- ------------------------------------------------------
-- 8. VIEW: The Executive Dashboard
-- ------------------------------------------------------
CREATE OR REPLACE VIEW executive_dashboard AS
SELECT 
    d.city, 
    COUNT(b.booking_id) AS booking_count, 
    SUM(p.amount) AS net_revenue
FROM destinations d
JOIN accommodations a ON d.destination_id = a.destination_id
JOIN bookings b ON a.acc_id = b.acc_id
JOIN payments p ON b.booking_id = p.booking_id
WHERE p.is_refunded = FALSE
GROUP BY d.city;

SELECT * FROM executive_dashboard;

-- ------------------------------------------------------
-- 9. SECURITY & ROLES DEMONSTRATION
-- ------------------------------------------------------
SELECT rolname FROM pg_roles WHERE rolname LIKE 'db_%';

-- DEMO: Switch to Customer Role to test permissions
SET ROLE db_customer;
SELECT * FROM flights LIMIT 2; -- This should work
SELECT * FROM payments; -- This should FAIL (Permission denied)

-- Reset to Admin
RESET ROLE;
--This shows your "Business Logic" in action
SELECT booking_id, status, agent_id 
FROM bookings 
WHERE status = 'Cancelled' OR agent_id IS NOT NULL;

