-- Q1
SELECT c.company_name, AVG(i.price * 1.0) AS average_price
FROM companies c
JOIN items i ON c.company_id = i.company_id
GROUP BY c.company_id, c.company_name;

-- Q2
SELECT c.company_name, AVG(i.price * 1.0) AS average_price
FROM companies c
JOIN items i ON c.company_id = i.company_id
GROUP BY c.company_id, c.company_name
HAVING AVG(i.price * 1.0) > (SELECT AVG(price * 1.0) FROM items);

-- Q3
SELECT item_id, item_name, price, company_id
FROM items
WHERE price > (SELECT AVG(price * 1.0) FROM items);

-- Q4
SELECT emp_id, emp_fname, emp_lname, dept_code
FROM employees_new
WHERE dept_code IN
(
    SELECT dept_code
    FROM departments_new
    WHERE dept_budget > (SELECT AVG(dept_budget * 1.0) FROM departments_new)
);

-- Q5
SELECT d.dept_code, d.dept_name
FROM departments_new d
LEFT JOIN employees_new e ON d.dept_code = e.dept_code
GROUP BY d.dept_code, d.dept_name
HAVING COUNT(e.emp_id) >
(
    SELECT AVG(employee_count * 1.0)
    FROM
    (
        SELECT COUNT(e.emp_id) AS employee_count
        FROM departments_new d
        LEFT JOIN employees_new e ON d.dept_code = e.dept_code
        GROUP BY d.dept_code
    ) a
);

-- Q6
SELECT i.item_id, i.item_name, i.price, i.company_id
FROM items i
WHERE i.price <
(
    SELECT AVG(price * 1.0)
    FROM items
    WHERE company_id = i.company_id
);

-- Q7
SELECT d.dept_code, d.dept_name, COUNT(e.emp_id) AS employee_count
FROM departments_new d
JOIN employees_new e ON d.dept_code = e.dept_code
GROUP BY d.dept_code, d.dept_name
HAVING COUNT(e.emp_id) = 1;

-- Q8
SELECT c.company_name, AVG(i.price * 1.0) AS average_price
FROM companies c
JOIN items i ON c.company_id = i.company_id
GROUP BY c.company_id, c.company_name
HAVING AVG(i.price * 1.0) =
(
    SELECT MIN(average_price)
    FROM
    (
        SELECT AVG(price * 1.0) AS average_price
        FROM items
        GROUP BY company_id
    ) a
);

-- Q9
SELECT emp_id, emp_fname, emp_lname, dept_code
FROM employees_new
WHERE dept_code IN
(
    SELECT dept_code
    FROM departments_new
    WHERE dept_budget < (SELECT AVG(dept_budget * 1.0) FROM departments_new)
);

-- CTE Q1
WITH avg_price AS
(
    SELECT AVG(price * 1.0) AS average_price
    FROM items
)
SELECT item_id, item_name, price, company_id
FROM items
WHERE price > (SELECT average_price FROM avg_price);

-- CTE Q2
WITH item_counts AS
(
    SELECT company_id, COUNT(*) AS item_count
    FROM items
    GROUP BY company_id
)
SELECT c.company_name, COALESCE(i.item_count, 0) AS item_count
FROM companies c
LEFT JOIN item_counts i ON c.company_id = i.company_id;

-- CTE Q3
WITH company_avg AS
(
    SELECT company_id, AVG(price * 1.0) AS average_price
    FROM items
    GROUP BY company_id
)
SELECT c.company_name, a.average_price
FROM companies c
JOIN company_avg a ON c.company_id = a.company_id
WHERE a.average_price > 2000;

-- CTE Q4
WITH employee_details AS
(
    SELECT e.emp_fname + ' ' + e.emp_lname AS employee_name, d.dept_name
    FROM employees_new e
    JOIN departments_new d ON e.dept_code = d.dept_code
)
SELECT employee_name, dept_name
FROM employee_details;

-- CTE Q5
WITH avg_budget AS
(
    SELECT AVG(dept_budget * 1.0) AS average_budget
    FROM departments_new
)
SELECT dept_code, dept_name, dept_budget
FROM departments_new
WHERE dept_budget > (SELECT average_budget FROM avg_budget);

-- CTE Q6
WITH employee_counts AS
(
    SELECT dept_code, COUNT(*) AS employee_count
    FROM employees_new
    GROUP BY dept_code
)
SELECT d.dept_code, d.dept_name, e.employee_count
FROM departments_new d
JOIN employee_counts e ON d.dept_code = e.dept_code
WHERE e.employee_count > 1;

-- CTE Q7
WITH overall_avg AS
(
    SELECT AVG(price * 1.0) AS average_price
    FROM items
),
company_avg AS
(
    SELECT company_id, AVG(price * 1.0) AS average_price
    FROM items
    GROUP BY company_id
)
SELECT c.company_name, a.average_price
FROM companies c
JOIN company_avg a ON c.company_id = a.company_id
WHERE a.average_price < (SELECT average_price FROM overall_avg);
