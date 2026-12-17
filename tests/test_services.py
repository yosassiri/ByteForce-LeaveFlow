import os
import sqlite3
import sys
import unittest
from datetime import date

# Add src directory to path so we can import services
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "src")))

import services


def _create_test_db():
    """Create a fresh in-memory SQLite database matching LeaveFlow's schema and seed data."""
    conn = sqlite3.connect(":memory:")
    conn.row_factory = sqlite3.Row
    conn.executescript(
        """
        CREATE TABLE users (
            user_id INTEGER PRIMARY KEY,
            username TEXT UNIQUE NOT NULL,
            password_hash TEXT NOT NULL,
            role TEXT NOT NULL
        );

        CREATE TABLE leave_types (
            leave_type_id INTEGER PRIMARY KEY,
            type_name TEXT UNIQUE NOT NULL,
            annual_allowance REAL NOT NULL,
            description TEXT
        );

        CREATE TABLE employees (
            employee_id INTEGER PRIMARY KEY,
            user_id INTEGER NOT NULL,
            full_name TEXT NOT NULL,
            department TEXT,
            job_title TEXT,
            manager_id INTEGER,
            leave_balance REAL NOT NULL
        );

        CREATE TABLE leave_requests (
            request_id INTEGER PRIMARY KEY AUTOINCREMENT,
            employee_id INTEGER NOT NULL,
            leave_type_id INTEGER NOT NULL,
            start_date TEXT NOT NULL,
            end_date TEXT NOT NULL,
            total_days REAL NOT NULL,
            reason TEXT,
            status TEXT NOT NULL DEFAULT 'Pending',
            reviewed_by INTEGER,
            decision_date TEXT,
            reject_reason TEXT
        );

        -- Seed users
        INSERT INTO users (user_id, username, password_hash, role) VALUES
            (1, 'sara.khaled', 'hash', 'Manager'),
            (2, 'ahmad.ali', 'hash', 'Employee'),
            (3, 'lina.haddad', 'hash', 'Employee'),
            (4, 'admin', 'hash', 'Admin');

        -- Seed leave types
        INSERT INTO leave_types (leave_type_id, type_name, annual_allowance, description) VALUES
            (1, 'Annual', 14, 'Paid yearly leave'),
            (2, 'Sick', 14, 'Leave for illness'),
            (3, 'Permission', 2, 'Short leave');

        -- Seed employees
        INSERT INTO employees (employee_id, user_id, full_name, department, job_title, manager_id, leave_balance) VALUES
            (1, 1, 'Sara Khaled', 'Management', 'Team Manager', NULL, 14),
            (2, 2, 'Ahmad Ali', 'Sales', 'Sales Officer', 1, 11),
            (3, 3, 'Lina Haddad', 'HR', 'HR Officer', 1, 9),
            (4, 4, 'Rana Yousef', 'Finance', 'Finance Admin', NULL, 13);
        """
    )
    return conn


class TestLeaveFlowServices(unittest.TestCase):
    def setUp(self):
        self.conn = _create_test_db()

    def tearDown(self):
        self.conn.close()

    # ---------------------------------------------------------------- Helpers
    def test_count_days_inclusive(self):
        self.assertEqual(services.count_days(date(2026, 12, 20), date(2026, 12, 22)), 3)

    def test_parse_date_invalid(self):
        with self.assertRaises(services.LeaveError) as ctx:
            services._parse_date("not-a-date", "start")
        self.assertIn("valid start date", str(ctx.exception))

    # ---------------------------------------------------------------- FR-1
    def test_fr1_submit_valid_request(self):
        req_id = services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-22", reason="Family trip"
        )
        req = services.get_request(self.conn, req_id)
        self.assertEqual(req["status"], "Pending")
        self.assertEqual(req["total_days"], 3)

    def test_fr1_submit_insufficient_balance_fails(self):
        with self.assertRaises(services.LeaveError) as ctx:
            services.submit_leave_request(
                self.conn, employee_id=2, leave_type_id=1,
                start_date="2027-01-01", end_date="2027-01-15", reason="Long holiday"
            )
        self.assertIn("Not enough balance", str(ctx.exception))

    def test_fr1_submit_end_before_start_fails(self):
        with self.assertRaises(services.LeaveError) as ctx:
            services.submit_leave_request(
                self.conn, employee_id=2, leave_type_id=1,
                start_date="2026-12-25", end_date="2026-12-20", reason="Wrong dates"
            )
        self.assertIn('before "From" date', str(ctx.exception))

    def test_fr1_submit_overlap_fails(self):
        services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-22", reason="First trip"
        )
        with self.assertRaises(services.LeaveError) as ctx:
            services.submit_leave_request(
                self.conn, employee_id=2, leave_type_id=2,
                start_date="2026-12-21", end_date="2026-12-23", reason="Overlap"
            )
        self.assertIn("overlap", str(ctx.exception))

    def test_fr1_edit_and_cancel_pending_request(self):
        req_id = services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-22", reason="Initial"
        )
        services.edit_leave_request(
            self.conn, req_id, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-21", reason="Updated"
        )
        updated = services.get_request(self.conn, req_id)
        self.assertEqual(updated["total_days"], 2)
        self.assertEqual(updated["reason"], "Updated")

        services.cancel_leave_request(self.conn, req_id, employee_id=2)
        with self.assertRaises(services.LeaveError):
            services.get_request(self.conn, req_id)

    # ---------------------------------------------------------------- FR-2 + FR-3
    def test_fr2_fr3_approve_deducts_balance_once(self):
        req_id = services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-22", reason="Family trip"
        )
        services.approve_leave_request(self.conn, req_id, manager_id=1)

        req = services.get_request(self.conn, req_id)
        self.assertEqual(req["status"], "Approved")
        self.assertEqual(services.get_employee_balance(self.conn, 2), 8.0)

        # Approving a second time must fail and not deduct again
        with self.assertRaises(services.LeaveError):
            services.approve_leave_request(self.conn, req_id, manager_id=1)
        self.assertEqual(services.get_employee_balance(self.conn, 2), 8.0)

    def test_fr2_reject_requires_reason_and_no_deduction(self):
        req_id = services.submit_leave_request(
            self.conn, employee_id=3, leave_type_id=2,
            start_date="2026-12-23", end_date="2026-12-23", reason="Doctor visit"
        )
        with self.assertRaises(services.LeaveError):
            services.reject_leave_request(self.conn, req_id, manager_id=1, reject_reason="   ")

        services.reject_leave_request(self.conn, req_id, manager_id=1, reject_reason="Team deadline")
        req = services.get_request(self.conn, req_id)
        self.assertEqual(req["status"], "Rejected")
        self.assertEqual(req["reject_reason"], "Team deadline")
        self.assertEqual(services.get_employee_balance(self.conn, 3), 9.0)

    def test_fr2_non_manager_cannot_approve(self):
        req_id = services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-21", reason="Trip"
        )
        with self.assertRaises(services.LeaveError):
            services.approve_leave_request(self.conn, req_id, manager_id=3)

    # ---------------------------------------------------------------- FR-4
    def test_fr4_admin_update_balance_valid_and_invalid(self):
        new_val = services.update_leave_balance(self.conn, admin_user_id=4, employee_id=2, new_balance=14.5)
        self.assertEqual(new_val, 14.5)
        self.assertEqual(services.get_employee_balance(self.conn, 2), 14.5)

        # Non-admin must fail
        with self.assertRaises(services.LeaveError):
            services.update_leave_balance(self.conn, admin_user_id=2, employee_id=2, new_balance=20)

        # Negative balance must fail
        with self.assertRaises(services.LeaveError):
            services.update_leave_balance(self.conn, admin_user_id=4, employee_id=2, new_balance=-5)

    # ---------------------------------------------------------------- FR-5
    def test_fr5_leave_report_summary_and_rows(self):
        req1 = services.submit_leave_request(
            self.conn, employee_id=2, leave_type_id=1,
            start_date="2026-12-20", end_date="2026-12-22", reason="Trip"
        )
        services.approve_leave_request(self.conn, req1, manager_id=1)

        req2 = services.submit_leave_request(
            self.conn, employee_id=3, leave_type_id=2,
            start_date="2026-12-23", end_date="2026-12-23", reason="Flu"
        )
        services.reject_leave_request(self.conn, req2, manager_id=1, reject_reason="Busy day")

        summary, rows = services.leave_report(self.conn, month="2026-12")
        self.assertEqual(summary["total"], 2)
        self.assertEqual(summary["approved"], 1)
        self.assertEqual(summary["rejected"], 1)
        self.assertEqual(summary["days_taken"], 3.0)
        self.assertTrue(len(rows) == 4)


if __name__ == "__main__":
    unittest.main(verbosity=2)
