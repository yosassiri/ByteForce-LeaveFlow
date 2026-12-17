-- LeaveFlow (ByteForce) — Data Tier
-- SQLite version of the Stage 2 ER design (Yousef). Same 4 tables, columns,
-- keys and checks as the Oracle scripts, plus one column: leave_requests.reject_reason
-- (UI-3 asks for it and UI-2a shows it to the employee).
-- Order matters: USERS -> LEAVE_TYPES -> EMPLOYEES -> LEAVE_REQUESTS.

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS leave_requests;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS leave_types;
DROP TABLE IF EXISTS users;

-- 1 of 4
CREATE TABLE users (
  user_id       INTEGER PRIMARY KEY AUTOINCREMENT,
  username      VARCHAR(50)  NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  role          VARCHAR(20)  NOT NULL CHECK (role IN ('Employee', 'Manager', 'Admin'))
);

-- 2 of 4
CREATE TABLE leave_types (
  leave_type_id    INTEGER PRIMARY KEY AUTOINCREMENT,
  type_name        VARCHAR(50)  NOT NULL UNIQUE,
  annual_allowance NUMERIC(5,1) NOT NULL CHECK (annual_allowance >= 0),
  description      VARCHAR(255)
);

-- 3 of 4
CREATE TABLE employees (
  employee_id   INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id       INTEGER NOT NULL UNIQUE REFERENCES users(user_id),
  full_name     VARCHAR(100) NOT NULL,
  department    VARCHAR(50),
  job_title     VARCHAR(50),
  manager_id    INTEGER REFERENCES employees(employee_id),
  leave_balance NUMERIC(5,1) NOT NULL DEFAULT 0 CHECK (leave_balance >= 0),
  CHECK (manager_id IS NULL OR manager_id <> employee_id)
);
CREATE INDEX ix_emp_manager ON employees(manager_id);

-- 4 of 4
CREATE TABLE leave_requests (
  request_id    INTEGER PRIMARY KEY AUTOINCREMENT,
  employee_id   INTEGER NOT NULL REFERENCES employees(employee_id),
  leave_type_id INTEGER NOT NULL REFERENCES leave_types(leave_type_id),
  start_date    DATE NOT NULL,
  end_date      DATE NOT NULL,
  total_days    NUMERIC(4,1) NOT NULL CHECK (total_days > 0),
  reason        VARCHAR(255) NOT NULL,
  status        VARCHAR(10) NOT NULL DEFAULT 'Pending' CHECK (status IN ('Pending', 'Approved', 'Rejected')),
  reviewed_by   INTEGER REFERENCES employees(employee_id),
  decision_date DATE,
  reject_reason VARCHAR(255),
  CHECK (end_date >= start_date),
  CHECK ((status = 'Pending' AND reviewed_by IS NULL AND decision_date IS NULL)
      OR (status IN ('Approved', 'Rejected') AND reviewed_by IS NOT NULL AND decision_date IS NOT NULL))
);
CREATE INDEX ix_req_emp_date    ON leave_requests(employee_id, start_date);
CREATE INDEX ix_req_type_date   ON leave_requests(leave_type_id, start_date);
CREATE INDEX ix_req_reviewer    ON leave_requests(reviewed_by);
CREATE INDEX ix_req_status_date ON leave_requests(status, start_date);
