-- LeaveFlow sample data for running and testing the MVP.
-- Every account's password is 1234 (stored only as a hash).

INSERT INTO users (user_id, username, password_hash, role) VALUES
 (1, 'sara.khaled', 'pbkdf2:sha256:1000000$sebtsbXBsl9RP45G$5390d76f502a695e68f129d07cc1d003fd8769c2990b65e19a488e65ee202ee6', 'Manager'),
 (2, 'ahmad.ali',   'pbkdf2:sha256:1000000$sebtsbXBsl9RP45G$5390d76f502a695e68f129d07cc1d003fd8769c2990b65e19a488e65ee202ee6', 'Employee'),
 (3, 'lina.haddad', 'pbkdf2:sha256:1000000$sebtsbXBsl9RP45G$5390d76f502a695e68f129d07cc1d003fd8769c2990b65e19a488e65ee202ee6', 'Employee'),
 (4, 'omar.saleh',  'pbkdf2:sha256:1000000$sebtsbXBsl9RP45G$5390d76f502a695e68f129d07cc1d003fd8769c2990b65e19a488e65ee202ee6', 'Employee'),
 (5, 'admin',       'pbkdf2:sha256:1000000$sebtsbXBsl9RP45G$5390d76f502a695e68f129d07cc1d003fd8769c2990b65e19a488e65ee202ee6', 'Admin');

INSERT INTO leave_types (leave_type_id, type_name, annual_allowance, description) VALUES
 (1, 'Annual',     14, 'Paid yearly leave'),
 (2, 'Sick',       14, 'Leave for illness'),
 (3, 'Permission',  2, 'Short leave during the working day');

INSERT INTO employees (employee_id, user_id, full_name, department, job_title, manager_id, leave_balance) VALUES
 (1, 1, 'Sara Khaled', 'Management', 'Team Manager',   NULL, 14),
 (2, 2, 'Ahmad Ali',   'Sales',      'Sales Officer',  1,    11),
 (3, 3, 'Lina Haddad', 'HR',         'HR Officer',     1,     9),
 (4, 4, 'Omar Saleh',  'IT',         'Developer',      1,    12),
 (5, 5, 'Rana Yousef', 'Finance',    'Finance Admin',  NULL, 13);

INSERT INTO leave_requests (employee_id, leave_type_id, start_date, end_date, total_days, reason, status, reviewed_by, decision_date, reject_reason) VALUES
 (2, 1, '2026-12-20', '2026-12-22', 3, 'Family trip',  'Pending',  NULL, NULL, NULL),
 (2, 2, '2026-11-03', '2026-11-04', 2, 'Flu',          'Approved', 1, '2026-11-02', NULL),
 (2, 1, '2026-10-20', '2026-10-22', 3, 'Personal',     'Rejected', 1, '2026-10-15', 'End-of-year deadline that week'),
 (3, 2, '2026-12-23', '2026-12-23', 1, 'Doctor visit', 'Pending',  NULL, NULL, NULL),
 (3, 1, '2026-11-16', '2026-11-20', 5, 'Holiday',      'Approved', 1, '2026-11-10', NULL),
 (4, 1, '2026-11-10', '2026-11-11', 2, 'Moving house', 'Approved', 1, '2026-11-05', NULL);
