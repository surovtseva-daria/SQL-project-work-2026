DROP SCHEMA IF EXISTS fitness CASCADE;
CREATE SCHEMA fitness;
SET search_path TO fitness;

CREATE TABLE clubs (
    club_id     SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    city        VARCHAR(50)  NOT NULL,
    address     VARCHAR(200),
    phone       VARCHAR(20)
);

CREATE TABLE membership_types (
    type_id                 SERIAL PRIMARY KEY,
    name                    VARCHAR(50)  NOT NULL UNIQUE,  -- Basic/Standard/Premium/VIP
    price                   NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    duration_days           INT NOT NULL CHECK (duration_days > 0),
    guest_passes_per_month  INT NOT NULL DEFAULT 0 CHECK (guest_passes_per_month >= 0),
    -- -1 будем считать "безлимит" (VIP)
    description             TEXT
);

CREATE TABLE clients (
    client_id           SERIAL PRIMARY KEY,
    full_name           VARCHAR(150) NOT NULL,
    email               VARCHAR(150) NOT NULL UNIQUE,
    phone               VARCHAR(20),
    birth_date          DATE,
    registration_date   DATE NOT NULL DEFAULT CURRENT_DATE,
    referred_by         INT REFERENCES clients(client_id)
);

CREATE TABLE trainers (
    trainer_id      SERIAL PRIMARY KEY,
    full_name       VARCHAR(150) NOT NULL,
    specialization  VARCHAR(100),
    club_id         INT NOT NULL REFERENCES clubs(club_id),
    hire_date       DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE memberships (
    membership_id   SERIAL PRIMARY KEY,
    client_id       INT NOT NULL REFERENCES clients(client_id),
    type_id         INT NOT NULL REFERENCES membership_types(type_id),
    club_id         INT NOT NULL REFERENCES clubs(club_id),
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'active'
                        CHECK (status IN ('active','frozen','expired','cancelled')),
    price_paid      NUMERIC(10,2) NOT NULL CHECK (price_paid >= 0),
    CHECK (end_date > start_date)
);

CREATE TABLE payments (
    payment_id      SERIAL PRIMARY KEY,
    membership_id   INT NOT NULL REFERENCES memberships(membership_id),
    amount          NUMERIC(10,2) NOT NULL CHECK (amount > 0),
    payment_date    TIMESTAMP NOT NULL DEFAULT now(),
    payment_method  VARCHAR(20) NOT NULL CHECK (payment_method IN ('card','cash','online'))
);

CREATE TABLE guest_pass_usage (
    usage_id        SERIAL PRIMARY KEY,
    membership_id   INT NOT NULL REFERENCES memberships(membership_id),
    guest_name      VARCHAR(150) NOT NULL,
    visit_date      DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE group_classes (
    class_id    SERIAL PRIMARY KEY,
    name        VARCHAR(100) NOT NULL,
    trainer_id  INT REFERENCES trainers(trainer_id),
    club_id     INT NOT NULL REFERENCES clubs(club_id),
    class_type  VARCHAR(50),          -- йога, кроссфит, бассейн...
    capacity    INT NOT NULL CHECK (capacity > 0)
);

CREATE TABLE class_sessions (
    session_id      SERIAL PRIMARY KEY,
    class_id        INT NOT NULL REFERENCES group_classes(class_id),
    session_date    DATE NOT NULL,
    start_time      TIME NOT NULL,
    end_time        TIME NOT NULL,
    CHECK (end_time > start_time)
);

CREATE TABLE bookings (
    booking_id      SERIAL PRIMARY KEY,
    session_id      INT NOT NULL REFERENCES class_sessions(session_id),
    client_id       INT REFERENCES clients(client_id),   -- NULL, если это гость
    is_guest        BOOLEAN NOT NULL DEFAULT FALSE,
    guest_name      VARCHAR(150),
    booking_date    TIMESTAMP NOT NULL DEFAULT now(),
    status          VARCHAR(20) NOT NULL DEFAULT 'confirmed'
                        CHECK (status IN ('confirmed','cancelled','attended','no_show')),
    CHECK ( (is_guest = FALSE AND client_id IS NOT NULL)
         OR (is_guest = TRUE  AND guest_name IS NOT NULL) )
);

CREATE TABLE visits (
    visit_id        SERIAL PRIMARY KEY,
    client_id       INT NOT NULL REFERENCES clients(client_id),
    club_id         INT NOT NULL REFERENCES clubs(club_id),
    visit_datetime  TIMESTAMP NOT NULL DEFAULT now(),
    visit_type      VARCHAR(20) NOT NULL DEFAULT 'regular'
                        CHECK (visit_type IN ('regular','guest_invited'))
);

CREATE INDEX idx_memberships_client   ON memberships(client_id);
CREATE INDEX idx_memberships_type     ON memberships(type_id);
CREATE INDEX idx_payments_membership  ON payments(membership_id);
CREATE INDEX idx_bookings_session     ON bookings(session_id);
CREATE INDEX idx_visits_client        ON visits(client_id);



INSERT INTO clubs (name, city, address, phone) VALUES
('FitZone Центр',   'Москва',      'ул. Тверская, 10', '+7-495-100-0001'),
('FitZone Юг',      'Москва',      'Варшавское ш., 55', '+7-495-100-0002'),
('FitZone Север',   'Санкт-Петербург', 'пр. Невский, 20', '+7-812-100-0003');

INSERT INTO membership_types (name, price, duration_days, guest_passes_per_month, description) VALUES
('Basic',    2000.00, 30,   0, 'Доступ только в тренажёрный зал'),
('Standard', 3500.00, 30,   1, 'Зал + групповые занятия, 1 гость в месяц'),
('Premium',  5500.00, 30,   3, 'Зал + групповые занятия + бассейн, 3 гостя в месяц'),
('VIP',      9900.00, 30,  -1, 'Всё включено + перс. тренер, безлимит гостей'),
('Basic Годовой', 20000.00, 365, 0, 'Годовой Basic со скидкой');

INSERT INTO clients (full_name, email, phone, birth_date, registration_date, referred_by) VALUES
('Иванов Иван',      'ivanov@mail.ru',    '+7-900-000-01', '1990-05-14', '2024-01-10', NULL),
('Петрова Анна',      'petrova@mail.ru',   '+7-900-000-02', '1995-07-21', '2024-01-15', 1),
('Сидоров Пётр',      'sidorov@mail.ru',   '+7-900-000-03', '1988-03-02', '2024-02-01', 1),
('Кузнецова Мария',   'kuznecova@mail.ru', '+7-900-000-04', '1992-11-09', '2024-02-20', 2),
('Смирнов Алексей',   'smirnov@mail.ru',   '+7-900-000-05', '1985-01-30', '2024-03-05', NULL),
('Волкова Ольга',     'volkova@mail.ru',   '+7-900-000-06', '1998-09-17', '2024-03-12', 5),
('Новиков Дмитрий',   'novikov@mail.ru',   '+7-900-000-07', '1993-06-25', '2024-04-01', 3),
('Морозова Елена',    'morozova@mail.ru',  '+7-900-000-08', '1991-12-04', '2024-04-18', NULL),
('Лебедев Сергей',    'lebedev@mail.ru',   '+7-900-000-09', '1997-02-14', '2024-05-02', 6),
('Козлова Наталья',   'kozlova@mail.ru',   '+7-900-000-10', '1989-08-08', '2024-05-20', NULL);

INSERT INTO trainers (full_name, specialization, club_id, hire_date) VALUES
('Тренер Соколов А.В.',  'Йога',       1, '2022-01-15'),
('Тренер Орлова М.С.',   'Кроссфит',   1, '2022-03-01'),
('Тренер Зайцев Д.П.',   'Бассейн',    2, '2023-02-10'),
('Тренер Белова И.К.',   'Персональный тренинг', 3, '2023-06-01');

INSERT INTO memberships (client_id, type_id, club_id, start_date, end_date, status, price_paid) VALUES
(1, 3, 1, '2026-05-01', '2026-05-31', 'active',  5500.00),
(2, 2, 1, '2026-06-01', '2026-06-30', 'active',  3500.00),
(3, 4, 2, '2026-04-01', '2026-04-30', 'expired', 9900.00),
(4, 1, 1, '2026-06-15', '2026-07-15', 'active',  2000.00),
(5, 3, 3, '2026-06-01', '2026-06-30', 'active',  5500.00),
(6, 2, 1, '2026-05-20', '2026-06-19', 'expired', 3500.00),
(7, 4, 2, '2026-06-01', '2026-06-30', 'active',  9900.00),
(8, 1, 3, '2026-06-25', '2026-07-25', 'active',  2000.00),
(9, 3, 1, '2026-06-10', '2026-07-10', 'active',  5500.00),
(10,5, 2, '2026-01-01', '2026-12-31', 'active', 20000.00);

INSERT INTO payments (membership_id, amount, payment_date, payment_method) VALUES
(1, 5500.00, '2026-05-01 10:00', 'card'),
(2, 3500.00, '2026-06-01 09:30', 'online'),
(3, 9900.00, '2026-04-01 12:15', 'cash'),
(4, 2000.00, '2026-06-15 18:20', 'card'),
(5, 5500.00, '2026-06-01 08:45', 'card'),
(6, 3500.00, '2026-05-20 11:00', 'online'),
(7, 9900.00, '2026-06-01 14:10', 'card'),
(8, 2000.00, '2026-06-25 19:05', 'cash'),
(9, 5500.00, '2026-06-10 10:40', 'card'),
(10,20000.00,'2026-01-01 09:00', 'online');

INSERT INTO guest_pass_usage (membership_id, guest_name, visit_date) VALUES
(1, 'Гость Ивановой',  '2026-06-05'),
(2, 'Друг Петровой',   '2026-06-10'),
(7, 'Гость Новикова 1','2026-06-05'),
(7, 'Гость Новикова 2','2026-06-12');

INSERT INTO group_classes (name, trainer_id, club_id, class_type, capacity) VALUES
('Утренняя йога',      1, 1, 'йога',      12),
('Кроссфит-микс',      2, 1, 'кроссфит',   8),
('Аквааэробика',       3, 2, 'бассейн',   10),
('Персональный слот',  4, 3, 'персональный', 1);

INSERT INTO class_sessions (class_id, session_date, start_time, end_time) VALUES
(1, '2026-07-05', '08:00', '09:00'),
(2, '2026-07-05', '18:00', '19:00'),
(3, '2026-07-06', '10:00', '11:00'),
(1, '2026-07-07', '08:00', '09:00');

INSERT INTO bookings (session_id, client_id, is_guest, guest_name, status) VALUES
(1, 1, FALSE, NULL, 'confirmed'),
(1, 2, FALSE, NULL, 'confirmed'),
(2, 2, FALSE, NULL, 'confirmed'),
(2, NULL, TRUE, 'Гость Петровой', 'confirmed'),
(3, 5, FALSE, NULL, 'attended');

INSERT INTO visits (client_id, club_id, visit_datetime, visit_type) VALUES
(1, 1, '2026-06-20 08:10', 'regular'),
(1, 1, '2026-06-22 08:05', 'regular'),
(2, 1, '2026-06-21 18:00', 'regular'),
(5, 3, '2026-06-19 07:40', 'regular'),
(7, 2, '2026-06-15 17:00', 'guest_invited'),
(9, 1, '2026-06-18 09:00', 'regular');

SELECT
    m.membership_id,
    c.full_name,
    mt.name        AS membership_level,
    cl.name         AS club,
    m.start_date,
    m.end_date,
    m.price_paid
FROM memberships m
JOIN clients c            ON c.client_id = m.client_id
JOIN membership_types mt  ON mt.type_id  = m.type_id
JOIN clubs cl              ON cl.club_id  = m.club_id
WHERE m.status = 'active'
ORDER BY m.end_date;

SELECT c.full_name, c.email, m.end_date
FROM memberships m
JOIN clients c ON c.client_id = m.client_id
WHERE m.status = 'active'
  AND m.end_date BETWEEN CURRENT_DATE AND CURRENT_DATE + INTERVAL '7 days';

SELECT c.client_id, c.full_name, c.email
FROM clients c
LEFT JOIN memberships m ON m.client_id = c.client_id
WHERE m.membership_id IS NULL;

SELECT name, price
FROM membership_types
ORDER BY price DESC
LIMIT 3;

SELECT gc.name, t.full_name AS trainer, gc.class_type, gc.capacity
FROM group_classes gc
JOIN trainers t ON t.trainer_id = gc.trainer_id
WHERE gc.club_id = (SELECT club_id FROM clubs WHERE name = 'FitZone Центр');

SELECT p.payment_date, p.amount, p.payment_method, mt.name AS membership_level
FROM payments p
JOIN memberships m       ON m.membership_id = p.membership_id
JOIN membership_types mt ON mt.type_id = m.type_id
JOIN clients c            ON c.client_id = m.client_id
WHERE c.email = 'ivanov@mail.ru'
ORDER BY p.payment_date DESC;

CREATE OR REPLACE VIEW v_active_memberships AS
SELECT
    m.membership_id,
    c.client_id,
    c.full_name,
    mt.name        AS membership_level,
    mt.guest_passes_per_month,
    cl.name         AS club,
    m.start_date,
    m.end_date,
    m.price_paid
FROM memberships m
JOIN clients c            ON c.client_id = m.client_id
JOIN membership_types mt  ON mt.type_id  = m.type_id
JOIN clubs cl              ON cl.club_id  = m.club_id
WHERE m.status = 'active';

SELECT * FROM v_active_memberships WHERE club = 'FitZone Центр';

CREATE OR REPLACE VIEW v_guest_pass_balance AS
WITH used_this_month AS (
    SELECT membership_id, COUNT(*) AS used_count
    FROM guest_pass_usage
    WHERE date_trunc('month', visit_date) = date_trunc('month', CURRENT_DATE)
    GROUP BY membership_id
)
SELECT
    m.membership_id,
    c.full_name,
    mt.name AS membership_level,
    mt.guest_passes_per_month AS allowed_per_month,
    COALESCE(u.used_count, 0) AS used_this_month,
    CASE
        WHEN mt.guest_passes_per_month = -1 THEN NULL  -- безлимит
        ELSE mt.guest_passes_per_month - COALESCE(u.used_count, 0)
    END AS remaining_passes
FROM memberships m
JOIN clients c            ON c.client_id = m.client_id
JOIN membership_types mt  ON mt.type_id  = m.type_id
LEFT JOIN used_this_month u ON u.membership_id = m.membership_id
WHERE m.status = 'active';

SELECT * FROM v_guest_pass_balance;

WITH RECURSIVE referral_tree AS (
    SELECT client_id, full_name, referred_by, 1 AS level
    FROM clients
    WHERE client_id = 1

    UNION ALL

    SELECT c.client_id, c.full_name, c.referred_by, rt.level + 1
    FROM clients c
    JOIN referral_tree rt ON c.referred_by = rt.client_id
)
SELECT * FROM referral_tree ORDER BY level, client_id;


WITH monthly_sales AS (
    SELECT date_trunc('month', start_date) AS sale_month,
           COUNT(*) AS memberships_sold,
           SUM(price_paid) AS revenue
    FROM memberships
    GROUP BY date_trunc('month', start_date)
)
SELECT sale_month, memberships_sold, revenue
FROM monthly_sales
ORDER BY sale_month;


CREATE TEMP TABLE temp_expiring_memberships AS
SELECT m.membership_id, c.full_name, c.email, m.end_date, mt.name AS level
FROM memberships m
JOIN clients c ON c.client_id = m.client_id
JOIN membership_types mt ON mt.type_id = m.type_id
WHERE m.status = 'active'
  AND m.end_date <= CURRENT_DATE + INTERVAL '14 days';

SELECT * FROM temp_expiring_memberships ORDER BY end_date;
SELECT level, COUNT(*) FROM temp_expiring_memberships GROUP BY level;

CREATE MATERIALIZED VIEW mv_monthly_revenue AS
SELECT
    cl.club_id,
    cl.name              AS club_name,
    mt.type_id,
    mt.name              AS membership_level,
    date_trunc('month', p.payment_date)::date AS revenue_month,
    COUNT(*)              AS payments_count,
    SUM(p.amount)          AS total_revenue,
    AVG(p.amount)          AS avg_payment
FROM payments p
JOIN memberships m       ON m.membership_id = p.membership_id
JOIN membership_types mt ON mt.type_id = m.type_id
JOIN clubs cl              ON cl.club_id = m.club_id
GROUP BY cl.club_id, cl.name, mt.type_id, mt.name, date_trunc('month', p.payment_date)
WITH DATA;

CREATE UNIQUE INDEX idx_mv_revenue_unique
    ON mv_monthly_revenue (club_id, type_id, revenue_month);

CREATE INDEX idx_mv_revenue_month ON mv_monthly_revenue (revenue_month);

REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_revenue;

SELECT club_name, membership_level, revenue_month, total_revenue
FROM mv_monthly_revenue
ORDER BY revenue_month, club_name;

CREATE UNIQUE INDEX idx_clients_email ON clients(email);

CREATE INDEX idx_memberships_status_enddate
    ON memberships(status, end_date);

CREATE INDEX idx_visits_client_date
    ON visits(client_id, visit_datetime DESC);

CREATE INDEX idx_memberships_active_only
    ON memberships(end_date)
    WHERE status = 'active';

EXPLAIN ANALYZE
SELECT * FROM memberships
WHERE status = 'active' AND end_date < CURRENT_DATE + 7;


SELECT cl.name AS club, COUNT(*) AS active_memberships
FROM memberships m
JOIN clubs cl ON cl.club_id = m.club_id
WHERE m.status = 'active'
GROUP BY cl.name
ORDER BY active_memberships DESC;

SELECT mt.name, AVG(m.price_paid) AS avg_price, COUNT(*) AS sold
FROM memberships m
JOIN membership_types mt ON mt.type_id = m.type_id
GROUP BY mt.name
HAVING AVG(m.price_paid) > 3000
ORDER BY avg_price DESC;

SELECT
    c.full_name,
    SUM(p.amount) AS total_spent,
    RANK() OVER (ORDER BY SUM(p.amount) DESC) AS spending_rank
FROM payments p
JOIN memberships m ON m.membership_id = p.membership_id
JOIN clients c       ON c.client_id = m.client_id
GROUP BY c.full_name
ORDER BY spending_rank;

SELECT
    cl.name AS club,
    date_trunc('month', p.payment_date)::date AS month,
    SUM(p.amount) AS revenue
FROM payments p
JOIN memberships m ON m.membership_id = p.membership_id
JOIN clubs cl        ON cl.club_id = m.club_id
GROUP BY ROLLUP (cl.name, date_trunc('month', p.payment_date))
ORDER BY club NULLS LAST, month NULLS LAST;

SELECT
    cl.name AS club,
    COUNT(*) FILTER (WHERE v.visit_type = 'regular')       AS regular_visits,
    COUNT(*) FILTER (WHERE v.visit_type = 'guest_invited') AS guest_visits
FROM visits v
JOIN clubs cl ON cl.club_id = v.club_id
GROUP BY cl.name;


CREATE OR REPLACE FUNCTION fn_check_class_capacity()
RETURNS TRIGGER AS $$
DECLARE
    v_capacity   INT;
    v_booked_cnt INT;
BEGIN
    SELECT gc.capacity INTO v_capacity
    FROM class_sessions cs
    JOIN group_classes gc ON gc.class_id = cs.class_id
    WHERE cs.session_id = NEW.session_id;

    SELECT COUNT(*) INTO v_booked_cnt
    FROM bookings
    WHERE session_id = NEW.session_id
      AND status = 'confirmed';

    IF v_booked_cnt >= v_capacity THEN
        RAISE EXCEPTION 'Занятие session_id=% заполнено (вместимость %)',
            NEW.session_id, v_capacity;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_class_capacity
BEFORE INSERT ON bookings
FOR EACH ROW
WHEN (NEW.status = 'confirmed')
EXECUTE FUNCTION fn_check_class_capacity();


CREATE OR REPLACE FUNCTION fn_check_guest_pass_limit()
RETURNS TRIGGER AS $$
DECLARE
    v_allowed INT;
    v_used    INT;
BEGIN
    SELECT mt.guest_passes_per_month INTO v_allowed
    FROM memberships m
    JOIN membership_types mt ON mt.type_id = m.type_id
    WHERE m.membership_id = NEW.membership_id;

    IF v_allowed = -1 THEN
        RETURN NEW;  -- безлимитный уровень (VIP)
    END IF;

    SELECT COUNT(*) INTO v_used
    FROM guest_pass_usage
    WHERE membership_id = NEW.membership_id
      AND date_trunc('month', visit_date) = date_trunc('month', NEW.visit_date);

    IF v_used >= v_allowed THEN
        RAISE EXCEPTION 'Превышен лимит гостевых визитов (%) для абонемента %',
            v_allowed, NEW.membership_id;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_guest_pass_limit
BEFORE INSERT ON guest_pass_usage
FOR EACH ROW
EXECUTE FUNCTION fn_check_guest_pass_limit();


CREATE OR REPLACE FUNCTION fn_expire_memberships()
RETURNS INT AS $$
DECLARE
    v_rows INT;
BEGIN
    UPDATE memberships
    SET status = 'expired'
    WHERE status = 'active'
      AND end_date < CURRENT_DATE;

    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN v_rows;
END;
$$ LANGUAGE plpgsql;

SELECT fn_expire_memberships();


CREATE OR REPLACE PROCEDURE sp_purchase_membership(
    p_client_id  INT,
    p_type_id    INT,
    p_club_id    INT,
    p_method     VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_price     NUMERIC(10,2);
    v_duration  INT;
    v_new_id    INT;
BEGIN
    SELECT price, duration_days INTO v_price, v_duration
    FROM membership_types WHERE type_id = p_type_id;

    IF v_price IS NULL THEN
        RAISE EXCEPTION 'Неизвестный тип абонемента: %', p_type_id;
    END IF;

    BEGIN
        INSERT INTO memberships (client_id, type_id, club_id, start_date, end_date, status, price_paid)
        VALUES (p_client_id, p_type_id, p_club_id, CURRENT_DATE,
                CURRENT_DATE + v_duration, 'active', v_price)
        RETURNING membership_id INTO v_new_id;

        INSERT INTO payments (membership_id, amount, payment_method)
        VALUES (v_new_id, v_price, p_method);

        RAISE NOTICE 'Абонемент % успешно оформлен для клиента %', v_new_id, p_client_id;

    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Ошибка оформления абонемента: %. Транзакция отменена.', SQLERRM;
        RAISE;
    END;
END;
$$;

CALL sp_purchase_membership(4, 3, 1, 'card');
BEGIN;
INSERT INTO memberships (client_id, type_id, club_id, start_date, end_date, status, price_paid)
VALUES (8, 2, 2, CURRENT_DATE, CURRENT_DATE + 30, 'active', 3500.00)
RETURNING membership_id;
COMMIT;
