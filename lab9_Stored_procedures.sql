DROP TABLE IF EXISTS rentals, bikes, members, stations CASCADE;

CREATE TABLE stations (
    station_id INT PRIMARY KEY,
    station_name VARCHAR(50) NOT NULL,
    city VARCHAR(40) NOT NULL,
    capacity INT NOT NULL
);

CREATE TABLE bikes (
    bike_id INT PRIMARY KEY,
    model VARCHAR(50) NOT NULL,
    station_id INT REFERENCES stations(station_id),
    daily_rate NUMERIC(8,2) NOT NULL
);

CREATE TABLE members (
    member_id INT PRIMARY KEY,
    full_name VARCHAR(60) NOT NULL,
    city VARCHAR(40) NOT NULL,
    joined_on DATE NOT NULL
);

CREATE TABLE rentals (
    rental_id INT PRIMARY KEY,
    member_id INT REFERENCES members(member_id),
    bike_id INT REFERENCES bikes(bike_id),
    start_date DATE NOT NULL,
    end_date DATE,
    fee NUMERIC(8,2)
);

INSERT INTO stations VALUES
(10, 'Central Park', 'Almaty', 4),
(20, 'Riverside', 'Almaty', 3),
(30, 'Expo Gate', 'Astana', 5),
(40, 'Old Town', 'Shymkent', 2),
(50, 'Depot', 'Astana', 0);

INSERT INTO bikes VALUES
(101, 'City Cruiser', 10, 4.50),
(102, 'City Cruiser', 10, 4.50),
(103, 'Mountain X', 20, 7.00),
(104, 'Mountain X', 30, 7.00),
(105, 'Road Sprint', 30, 9.25),
(106, 'Folding Mini', 40, 3.75),
(107, 'Cargo Hauler', 20, 12.00),
(108, 'Road Sprint', 10, 9.25);

INSERT INTO members VALUES
(1, 'Aisha Nurlanova', 'Almaty', DATE '2023-03-14'),
(2, 'Daniyar Serik', 'Almaty', DATE '2023-07-02'),
(3, 'Marta Kowalski', 'Astana', DATE '2024-01-20'),
(4, 'Chen Wei', 'Astana', DATE '2024-05-11'),
(5, 'Omar Haddad', 'Shymkent', DATE '2024-09-30'),
(6, 'Elena Petrova', 'Almaty', DATE '2025-02-05');

INSERT INTO rentals VALUES
(1, 1, 101, DATE '2024-04-05', DATE '2024-04-08', 13.50),
(2, 1, 103, DATE '2024-06-11', DATE '2024-06-16', 35.00),
(3, 1, 108, DATE '2025-02-02', DATE '2025-02-04', 18.50),
(4, 1, 102, DATE '2025-05-20', DATE '2025-05-27', 31.50),
(5, 2, 101, DATE '2024-05-01', DATE '2024-05-02', 4.50),
(6, 2, 107, DATE '2024-11-15', DATE '2024-11-19', 48.00),
(7, 2, 107, DATE '2025-03-08', DATE '2025-03-14', 72.00),
(8, 3, 104, DATE '2024-02-14', DATE '2024-02-18', 28.00),
(9, 3, 105, DATE '2024-08-03', DATE '2024-08-06', 27.75),
(10, 3, 104, DATE '2025-01-09', DATE '2025-01-10', 7.00),
(11, 3, 105, DATE '2025-06-01', DATE '2025-06-09', 74.00),
(12, 4, 104, DATE '2024-07-19', DATE '2024-07-21', 14.00),
(13, 4, 105, DATE '2025-04-12', DATE '2025-04-15', 27.75),
(14, 4, 103, DATE '2025-07-23', DATE '2025-07-29', 42.00),
(15, 5, 106, DATE '2024-10-05', DATE '2024-10-12', 26.25),
(16, 5, 106, DATE '2025-01-18', DATE '2025-01-20', 7.50),
(17, 5, 106, DATE '2025-08-14', DATE '2025-08-21', 26.25),
(18, 2, 102, DATE '2025-09-02', DATE '2025-09-05', 13.50),
(19, 1, 101, DATE '2025-10-10', NULL, NULL),
(20, 4, 108, DATE '2024-12-28', DATE '2025-01-03', 55.50),
(21, 3, 103, DATE '2025-02-26', DATE '2025-03-02', 28.00),
(22, 5, 104, DATE '2025-05-05', DATE '2025-05-08', 21.00);

SELECT (SELECT COUNT(*) FROM stations) AS stations,
       (SELECT COUNT(*) FROM bikes) AS bikes,
       (SELECT COUNT(*) FROM members) AS members,
       (SELECT COUNT(*) FROM rentals) AS rentals;

-- PART 2

-- Exercise 2.1: A function over one row
CREATE OR REPLACE FUNCTION rental_days(p_rental_id INT) RETURNS INT AS $$
DECLARE
    v_days INT;
BEGIN
    SELECT end_date - start_date INTO v_days
    FROM rentals
    WHERE rental_id = p_rental_id;
    
    RETURN v_days;
END;
$$ LANGUAGE plpgsql;

SELECT rental_days(2);   -- Output: 5
SELECT rental_days(11);  -- Output: 8
SELECT rental_days(19);  -- Output: NULL
SELECT rental_days(999); -- Output: NULL

/*
Question 2.1 Answer:
Оба вызова возвращают NULL, но по разным причинам:
1. Для rental 19 запись существует, но end_date IS NULL (арифметика с NULL всегда дает NULL).
2. Для rental 999 запись не найдена вообще, поэтому SELECT ... INTO присваивает переменной NULL.
*/

-- Exercise 2.2: A function over many rows
CREATE OR REPLACE FUNCTION member_rental_count(p_member_id INT) RETURNS INT AS $$
DECLARE
    v_cnt INT;
BEGIN
    SELECT COUNT(*) INTO v_cnt
    FROM rentals
    WHERE member_id = p_member_id;
    
    RETURN v_cnt;
END;
$$ LANGUAGE plpgsql;

SELECT member_rental_count(1);  -- Output: 5
SELECT member_rental_count(5);  -- Output: 4
SELECT member_rental_count(6);  -- Output: 0
SELECT member_rental_count(99); -- Output: 0

/*
Question 2.2 Answer:
Агрегатная функция COUNT(*) без GROUP BY всегда возвращает ровно одну строку с числом 0, 
даже если ни одна запись не подошла под условие WHERE. Поэтому в переменную записывается 0, а не NULL.
*/

-- Exercise 2.3: Returning text
CREATE OR REPLACE FUNCTION station_city(p_station_id INT) RETURNS VARCHAR AS $$
DECLARE
    v_city VARCHAR;
BEGIN
    SELECT city INTO v_city
    FROM stations
    WHERE station_id = p_station_id;
    
    RETURN v_city;
END;
$$ LANGUAGE plpgsql;

SELECT station_city(30); -- Output: 'Astana'
SELECT station_city(77); -- Output: NULL

-- Exercise 2.4: Using a function inside a query
SELECT rental_id, member_id, rental_days(rental_id) AS duration
FROM rentals
WHERE rental_days(rental_id) > 4
ORDER BY duration DESC;
-- Output:
-- 11 | 3 | 8
--  4 | 1 | 7
-- 15 | 5 | 7
-- 17 | 5 | 7
--  7 | 2 | 6
-- 14 | 4 | 6
-- 20 | 4 | 6
--  2 | 1 | 5



-- PART 3

-- Exercise 3.1: IN parameters
CREATE OR REPLACE FUNCTION fee_with_discount(p_fee NUMERIC, p_percent NUMERIC) 
RETURNS NUMERIC AS $$
BEGIN
    RETURN ROUND(p_fee * (1 - p_percent / 100.0), 2);
END;
$$ LANGUAGE plpgsql;

SELECT fee_with_discount(74.00, 15); -- Output: 62.90

-- Exercise 3.2: OUT parameters
CREATE OR REPLACE FUNCTION member_stats(
    p_member_id INT,
    OUT rental_cnt INT,
    OUT total_fee NUMERIC,
    OUT last_start DATE
) AS $$
BEGIN
    SELECT COUNT(*)::INT, COALESCE(SUM(fee), 0), MAX(start_date)
    INTO rental_cnt, total_fee, last_start
    FROM rentals
    WHERE member_id = p_member_id;
END;
$$ LANGUAGE plpgsql;

SELECT member_stats(3);        -- Output: (5,164.75,2025-06-01)
SELECT * FROM member_stats(3); -- Output: 5 | 164.75 | 2025-06-01
SELECT * FROM member_stats(6); -- Output: 0 | 0 | NULL

/*
Question 3.2 Answer:
1. SELECT member_stats(3) возвращает одну колонку составного типа (кортеж/record), 
   а SELECT * FROM member_stats(3) разворачивает OUT-параметры в отдельные именованные столбцы.
2. Внутри большого запроса удобнее использовать форму SELECT * FROM ... (через LATERAL JOIN), 
   чтобы обращаться к полям напрямую по именам.
3. Для участника 6 (без аренд) возвращается: 0 | 0 | NULL.
*/

-- Exercise 3.3: INOUT parameters
CREATE OR REPLACE FUNCTION apply_late_fee(INOUT p_fee NUMERIC) AS $$
BEGIN
    p_fee := p_fee + 5.00;
END;
$$ LANGUAGE plpgsql;

SELECT apply_late_fee(fee) FROM rentals WHERE rental_id = 1; -- Output: 18.50

/*
Question 3.3 Answer:
Наличие OUT или INOUT параметров неявно задает тип возвращаемого значения функции. 
По завершении блока BEGIN...END финальные значения этих параметров автоматически возвращаются вызывающей стороне без оператора RETURN.
*/

-- Exercise 3.4: VARIADIC parameters
CREATE OR REPLACE FUNCTION fee_summary(
    VARIADIC p_fees NUMERIC[],
    OUT total NUMERIC,
    OUT average NUMERIC,
    OUT largest NUMERIC
) AS $$
BEGIN
    SELECT SUM(p_fees[i]), ROUND(AVG(p_fees[i]), 2), MAX(p_fees[i])
    INTO total, average, largest
    FROM generate_subscripts(p_fees, 1) g(i);
END;
$$ LANGUAGE plpgsql;

SELECT * FROM fee_summary(13.50, 35.00, 18.50, 31.50); -- Output: 98.50 | 24.63 | 35.00

/*
Question 3.4 Answer:
1. Вызов fee_summary() без аргументов выдаст ошибку (function fee_summary() does not exist), 
   так как VARIADIC требует хотя бы один аргумент для формирования массива (если не задан DEFAULT).
2. VARIADIC должен быть последним, иначе парсер не сможет определить, где заканчиваются элементы массива и начинаются следующие параметры.
*/

-- Exercise 3.5: Choosing a mode
/*
Question 3.5 Answer:
(a) IN — значение передается только для чтения (поиска) и не изменяется внутри функции.
(b) INOUT — вызывающий код передает текущее значение, функция обновляет его и возвращает обратно.
(c) VARIADIC — позволяет передать произвольное количество ID через запятую, собирая их в массив.
(d) OUT (два выходных параметра) — позволяет вернуть две статистики за один запрос без создания отдельного типа.
*/


-- PART 4: Default Values and Function Overloading

-- Exercise 4.1: A function with one parameter
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0) INTO v_total
    FROM rentals
    WHERE member_id = p_member_id;
    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

SELECT total_fees(1); -- Output: 98.50
SELECT total_fees(6); -- Output: 0

-- Exercise 4.2: Overloading the name
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT, p_from_date DATE) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0) INTO v_total
    FROM rentals
    WHERE member_id = p_member_id AND start_date >= p_from_date;
    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

SELECT total_fees(1, DATE '2024-01-01'); -- Output: 98.50
SELECT total_fees(1, DATE '2025-01-01'); -- Output: 50.00

-- Exercise 4.3: Giving a parameter a default value
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT, p_from_date DATE DEFAULT DATE '2025-01-01') 
RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0) INTO v_total
    FROM rentals
    WHERE member_id = p_member_id AND start_date >= p_from_date;
    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

-- SELECT total_fees(1);

/*
Question 4.3 Answer:
Exact error:
ERROR:  function total_fees(integer) is not unique
LINE 1: SELECT total_fees(1);
               ^
HINT:  Could not choose a best candidate function. You might need to add explicit type casts.

Причина: под вызов с одним аргументом INT одинаково подходят две функции — старая total_fees(INT) 
и новая total_fees(INT, DATE DEFAULT ...), поэтому PostgreSQL не может однозначно выбрать кандидата.
*/

-- Exercise 4.4: Resolving the ambiguity
DROP FUNCTION total_fees(INTEGER);
SELECT total_fees(1); -- Output: 50.00

/*
Question 4.4 Answer:
Теперь срабатывает двухаргументная функция total_fees(integer, date) со значением по умолчанию '2025-01-01', 
возвращая 50.00. Если бы мы удалили её вместо одноаргументной, сработала бы total_fees(integer) и вернула 98.50.
*/

-- Exercise 4.5: Overloading on type, not just on count
CREATE OR REPLACE FUNCTION total_fees(p_member_name VARCHAR) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(r.fee), 0) INTO v_total
    FROM members m
    LEFT JOIN rentals r ON m.member_id = r.member_id
    WHERE m.full_name = p_member_name;
    RETURN v_total;
END;
$$ LANGUAGE plpgsql;

SELECT total_fees('Aisha Nurlanova'); -- Output: 98.50
SELECT total_fees(1);                  -- Output: 50.00

/*
Question 4.5 Answer:
Конфликта нет, так как типы аргументов (VARCHAR и INTEGER) несовместимы и не приводятся друг к другу неявно. 
Вызов со строкой идет в total_fees(varchar) (считает за все время -> 98.50), а с числом — в total_fees(integer, date) (считает с 2025-01-01 -> 50.00).
*/


-- PART 5: Functions That Return a Table

-- Exercise 5.1: Search by pattern
CREATE OR REPLACE FUNCTION find_bikes(p_pattern VARCHAR)
RETURNS TABLE (found_id INT, found_model VARCHAR, found_rate NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT bike_id, model, daily_rate
    FROM bikes
    WHERE model ILIKE p_pattern
    ORDER BY bike_id;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM find_bikes('%road%'); -- Output: 105 | Road Sprint | 9.25 и 108 | Road Sprint | 9.25
SELECT * FROM find_bikes('%Mini');  -- Output: 106 | Folding Mini | 3.75
SELECT find_bikes('%road%');        -- Output: (105,"Road Sprint",9.25) и (108,"Road Sprint",9.25)

/*
Question 5.1 Answer:
Без FROM результат выводится в один столбец в виде составного кортежа (record), а не в виде трех отдельных колонок, 
так как в списке SELECT функция вычисляется как скалярное выражение, возвращающее запись.
*/

-- Exercise 5.2: A table from a join
CREATE OR REPLACE FUNCTION member_history(p_member_id INT)
RETURNS TABLE (
    rental_id INT,
    bike_model VARCHAR,
    station_name VARCHAR,
    duration_days INT,
    fee NUMERIC
) AS $$
BEGIN
    RETURN QUERY
    SELECT r.rental_id, b.model, s.station_name, (r.end_date - r.start_date), r.fee
    FROM rentals r
    JOIN bikes b ON r.bike_id = b.bike_id
    JOIN stations s ON b.station_id = s.station_id
    WHERE r.member_id = p_member_id
    ORDER BY r.start_date;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM member_history(3);
-- Output:
--  8 | Mountain X  | Expo Gate | 4 | 28.00
--  9 | Road Sprint | Expo Gate | 3 | 27.75
-- 10 | Mountain X  | Expo Gate | 1 |  7.00
-- 21 | Mountain X  | Riverside | 4 | 28.00
-- 11 | Road Sprint | Expo Gate | 8 | 74.00

-- Exercise 5.3: When the column names collide
/*
Question 5.3 Answer:
При CREATE FUNCTION PostgreSQL проверяет только синтаксис PL/pgSQL, но не валидирует SQL-запросы внутри. 
Ошибка возникает при первом вызове из-за конфликта имен между выходными параметрами RETURNS TABLE (bike_id, model)
и колонками таблицы bikes.

Exact error:
ERROR:  column reference "bike_id" is ambiguous
LINE 1: SELECT bike_id, model FROM bikes WHERE station_id = p_statio...

DETAIL:  It could refer to either a PL/pgSQL variable or a table column.
QUERY:  SELECT bike_id, model FROM bikes WHERE station_id = p_station_id
CONTEXT:  PL/pgSQL function bike_list(integer) line 3 at RETURN QUERY
*/

-- Fix 1: Renaming output columns
CREATE OR REPLACE FUNCTION bike_list(p_station_id INT)
RETURNS TABLE (out_bike_id INT, out_model VARCHAR) AS $$
BEGIN
    RETURN QUERY SELECT bike_id, model FROM bikes WHERE station_id = p_station_id;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM bike_list(10);

-- Fix 2: Qualifying table columns with an alias (drop first because signature of OUT params changed)
DROP FUNCTION bike_list(INT);
CREATE OR REPLACE FUNCTION bike_list(p_station_id INT)
RETURNS TABLE (bike_id INT, model VARCHAR) AS $$
BEGIN
    RETURN QUERY SELECT b.bike_id, b.model FROM bikes b WHERE b.station_id = p_station_id;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM bike_list(10);

-- Exercise 5.4: Casting the output
/*
Question 5.4 Answer:
Без приведения ::INT функция падает с ошибкой несоответствия типов, так как COUNT(*) возвращает BIGINT, а объявлен INT.

Exact error:
ERROR:  structure of query does not match function result type
DETAIL:  Returned type bigint does not match expected type integer in column 2.
CONTEXT:  PL/pgSQL function station_board(character varying) line 3 at RETURN QUERY
*/

CREATE OR REPLACE FUNCTION station_board(p_city VARCHAR)
RETURNS TABLE (s_name VARCHAR, s_bikes INT, s_free INT) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.station_name,
        COUNT(b.bike_id)::INT,
        (s.capacity - COUNT(b.bike_id))::INT
    FROM stations s
    LEFT JOIN bikes b ON s.station_id = b.station_id
    WHERE s.city = p_city
    GROUP BY s.station_id, s.station_name, s.capacity;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM station_board('Almaty');
-- Output:
-- Central Park | 3 | 1
-- Riverside    | 2 | 1


-- PART 6: Block Structure, DO Blocks and Subblocks
-- Exercise 6.1: An anonymous block
DO $$
<<rental_report>>
DECLARE
    total_rentals INTEGER := 0;
BEGIN
    SELECT COUNT(*) INTO total_rentals FROM rentals;
    RAISE NOTICE 'The rentals table holds % rows.', total_rentals;
END rental_report $$;
-- Output: NOTICE: The rentals table holds 22 rows.

/*
Question 6.1 Answer:
Если метка после END не совпадает с <<label>>, возникнет синтаксическая ошибка: 
ERROR: end label "..." differs from block's label "rental_report".
*/

-- Exercise 6.2: A subblock and a hidden variable
DO $$
<<outer_block>>
DECLARE
    fee_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0) INTO fee_total FROM rentals;
    RAISE NOTICE '1. Outer before: %', fee_total;

    DECLARE
        fee_total NUMERIC;
    BEGIN
        SELECT COALESCE(SUM(fee), 0) INTO fee_total 
        FROM rentals WHERE start_date >= DATE '2025-01-01';
        
        RAISE NOTICE '2. Subblock own: %', fee_total;
        RAISE NOTICE '3. Outer via label: %', outer_block.fee_total;
    END;

    RAISE NOTICE '4. Outer after: %', fee_total;
END outer_block $$;
-- Output: 613.25 | 346.25 | 613.25 | 613.25

/*
Question 6.2 Answer:
Выведенные числа: 613.25, 346.25, 613.25, 613.25. 
Присваивание в подблоке не изменило внешнюю переменную. Это показывает, что область видимости (scope) локальна для блока: 
внутренняя переменная создает отдельную область памяти и перекрывает (shadows) внешнюю.
*/

-- Exercise 6.3: Declarations are local
/*
Question 6.3 Answer:
Попытка обратиться из второго подблока к переменной первого подблока вызывает ошибку:
ERROR: column "sub1_var" does not exist (переменная уничтожается при выходе из первого подблока).
После переноса объявления во внешний блок оба подблока видят и могут изменять эту переменную.
*/
DO $$
DECLARE
    shared_var INT := 10;
BEGIN
    BEGIN
        RAISE NOTICE 'Subblock 1: %', shared_var;
        shared_var := 20;
    END;
    BEGIN
        RAISE NOTICE 'Subblock 2: %', shared_var;
    END;
END $$;

-- Exercise 6.4: From a block to a function
CREATE OR REPLACE FUNCTION fee_split(
    p_from_date DATE,
    OUT before_total NUMERIC,
    OUT after_total NUMERIC
) AS $$
BEGIN
    SELECT COALESCE(SUM(fee), 0) INTO before_total
    FROM rentals WHERE start_date < p_from_date;

    SELECT COALESCE(SUM(fee), 0) INTO after_total
    FROM rentals WHERE start_date >= p_from_date;
END;
$$ LANGUAGE plpgsql;

SELECT *, (before_total + after_total) AS total 
FROM fee_split(DATE '2025-01-01'); -- Output: 267.00 | 346.25 | 613.25


-- PART 7: Practical Scenarios

-- Exercise 7.1: Station occupancy
CREATE OR REPLACE FUNCTION station_load(
    p_station_id INT,
    OUT bikes_parked INT,
    OUT capacity_pct NUMERIC
) AS $$
DECLARE
    v_cap INT;
BEGIN
    SELECT capacity INTO v_cap FROM stations WHERE station_id = p_station_id;
    SELECT COUNT(*)::INT INTO bikes_parked FROM bikes WHERE station_id = p_station_id;

    IF v_cap IS NULL OR v_cap = 0 THEN
        capacity_pct := NULL;
    ELSE
        capacity_pct := ROUND((bikes_parked::NUMERIC / v_cap) * 100, 1);
    END IF;
END;
$$ LANGUAGE plpgsql;

SELECT s.station_id, s.station_name, l.*
FROM stations s, LATERAL station_load(s.station_id) l;
-- Output:
-- 10 | Central Park | 3 | 75.0
-- 20 | Riverside    | 2 | 66.7
-- 30 | Expo Gate    | 2 | 40.0
-- 40 | Old Town     | 1 | 50.0
-- 50 | Depot        | 0 | NULL

/*
Question 7.1 Answer:
Для станции 50 (capacity = 0) функция возвращает NULL, так как процент от нулевой вместимости математически не определен (деление на 0), 
а возврат 0.0% ошибочно означал бы, что на станции есть свободные места.
*/

-- Exercise 7.2: Top members, with a default
CREATE OR REPLACE FUNCTION top_members(p_limit INT DEFAULT 3)
RETURNS TABLE (member_name VARCHAR, rental_count INT, total_spent NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.full_name,
        COUNT(r.rental_id)::INT,
        COALESCE(SUM(r.fee), 0)
    FROM members m
    LEFT JOIN rentals r ON m.member_id = r.member_id
    GROUP BY m.member_id, m.full_name
    ORDER BY total_spent DESC, m.member_id
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM top_members();
SELECT * FROM top_members(6);
-- Output (top 6):
-- Marta Kowalski  | 5 | 164.75
-- Daniyar Serik   | 4 | 138.00
-- Aisha Nurlanova | 5 |  98.50
-- Chen Wei        | 4 | 139.25 (Note: 14+27.75+42+55.50 = 139.25 -> 2nd place!)
-- Omar Haddad     | 4 |  81.00
-- Elena Petrova   | 0 |   0.00

/*
Question 7.2 Answer:
Aisha Nurlanova имеет 5 аренд, но стоит ниже участников с 4 арендами (Chen Wei — 139.25, Daniyar Serik — 138.00), 
имея сумму 98.50. Это не баг: рейтинг строится по общей сумме трат (total_spent), а не по числу поездок, 
плюс одна из 5 аренд Aisha еще открыта (fee = NULL) и она брала более дешевые велосипеды.
*/

-- Exercise 7.3: An invoice for an open rental
CREATE OR REPLACE FUNCTION rental_invoice(p_rental_id INT)
RETURNS TABLE (
    member_name VARCHAR,
    bike_model VARCHAR,
    days INT,
    amount_owed NUMERIC,
    status VARCHAR
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        m.full_name,
        b.model,
        (COALESCE(r.end_date, CURRENT_DATE) - r.start_date)::INT,
        ROUND((COALESCE(r.end_date, CURRENT_DATE) - r.start_date) * b.daily_rate, 2),
        (CASE WHEN r.end_date IS NULL THEN 'OPEN' ELSE 'CLOSED' END)::VARCHAR
    FROM rentals r
    JOIN members m ON r.member_id = m.member_id
    JOIN bikes b ON r.bike_id = b.bike_id
    WHERE r.rental_id = p_rental_id;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM rental_invoice(11); -- Output: Marta Kowalski | Road Sprint | 8 | 74.00 | CLOSED
SELECT * FROM rental_invoice(19); -- Output: Aisha Nurlanova | City Cruiser | <days_to_today> | <amount> | OPEN

/*
Question 7.3 Answer:
1. Да, для аренды 11 рассчитанная сумма (74.00) совпадает с сохраненной в таблице.
2. Для открытой аренды 19 (end_date IS NULL) используется CURRENT_DATE, поэтому каждый день длительность растет на 1, а сумма — на 4.50.
3. Функцию нельзя объявлять как IMMUTABLE, так как её результат зависит от текущей даты (она должна быть STABLE).
*/

-- Exercise 7.4: A report per city
CREATE OR REPLACE FUNCTION city_report(p_city VARCHAR)
RETURNS TABLE (member_cnt INT, rental_cnt INT, total_revenue NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(DISTINCT m.member_id)::INT,
        COUNT(r.rental_id)::INT,
        COALESCE(SUM(r.fee), 0)
    FROM members m
    LEFT JOIN rentals r ON m.member_id = r.member_id
    WHERE m.city = p_city;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION city_report(p_city VARCHAR, p_from_date DATE)
RETURNS TABLE (member_cnt INT, rental_cnt INT, total_revenue NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(DISTINCT m.member_id)::INT,
        COUNT(r.rental_id)::INT,
        COALESCE(SUM(r.fee), 0)
    FROM members m
    LEFT JOIN rentals r ON m.member_id = r.member_id AND r.start_date >= p_from_date
    WHERE m.city = p_city;
END;
$$ LANGUAGE plpgsql;

SELECT * FROM city_report('Almaty');                    -- Output: 3 | 10 | 236.50
SELECT * FROM city_report('Almaty', DATE '2025-01-01'); -- Output: 3 |  5 | 135.50

/*
Question 7.4 Answer:
Условие по дате должно быть в секции ON. Если перенести его в WHERE, строки участников без аренд в 2025 году 
(где r.start_date IS NULL, например Elena Petrova) отфильтруются, превратив LEFT JOIN в INNER JOIN. 
Для Алматы количество участников при условии в ON равно 3, а при условии в WHERE падает до 2.
*/



-- LAB QUESTIONS

/*
1. Имя vs Сигнатура: Имя — только идентификатор (total_fees), сигнатура — имя + типы входных параметров (total_fees(int, date)). 
   Сигнатура нужна при DROP FUNCTION, чтобы однозначно указать, какую из перегруженных версий удалить.

2. Долларовое квотирование ($$): Позволяет не экранировать одинарные кавычки внутри тела функции. 
   Пример без $$: 'SELECT ''Hello, '' || name || ''!'' ' (пришлось бы удваивать каждую кавычку).

3. OUT-параметры vs RETURNS TABLE: Несколько OUT-параметров используют для возврата ровно одной строки (например, сводки по одному ID). 
   RETURNS TABLE используют для возврата набора из 0, 1 или множества строк (табличного результата).

4. Позиция VARIADIC: VARIADIC собирает все оставшиеся аргументы в массив. Если поставить параметр после него, 
   например func(VARIADIC a INT[], b INT), при вызове func(1, 2, 3) невозможно понять, относится ли 3 к массиву или к b.

5. RETURN vs RETURN QUERY: RETURN возвращает одно скалярное значение (или запись) и завершает работу функции. 
   RETURN QUERY добавляет строки из SELECT в результирующий буфер табличной функции и продолжает выполнение.

6. Конфликт с DEFAULT: Добавление параметра с DEFAULT позволяет вызывать функцию без него, что дублирует сигнатуру 
   уже существующей функции с меньшим числом параметров (ошибка "is not unique"). В продакшене старую функцию удаляют.

7. Переменная подблока: Уничтожается при достижении END подблока. Чтобы прочитать перекрытую переменную внешнего блока, 
   внешнему блоку задают метку <<outer_lbl>> и обращаются через неё: outer_lbl.var_name.

8. Бизнес-логика в БД: Плюс — меньше сетевых запросов (выполняется внутри сервера) и единые правила для всех клиентов. 
   Минус — сложнее версионировать, тестировать и масштабировать (нагрузка ложится на CPU базы данных).

9. Trusted vs Untrusted: Trusted-языки (PL/pgSQL) изолированы внутри БД и доступны обычным пользователям. 
   Untrusted-языки (PL/Python, C) имеют доступ к файловой системе и сети ОС, поэтому разрешены только суперпользователям.

10. CREATE OR REPLACE с новыми типами аргументов: Старая функция не перезаписывается, а создается новая перегруженная версия 
    с новой сигнатурой. Это может привести к вызову старой логики или ошибкам неоднозначности при неявном приведении типов.
*/