"""
Business Logic Tier — LeaveFlow (Farah).

Every rule of the system lives here, so the web routes stay thin and the unit
tests can call these functions directly with a database connection.
The rules follow Yousef's LEAVEFLOW_PKG (Stage 3 Oracle package):
  FR-1 submit / edit / cancel a request   FR-2 approve or reject
  FR-3 deduct the balance once, on approval FR-4 admin updates balances
  FR-5 reports
Each function raises LeaveError with a message the page can show.
"""
from datetime import date

STATUSES = ("Pending", "Approved", "Rejected")


class LeaveError(Exception):
    """A business rule was broken. The message is safe to show to the user."""


# ---------------------------------------------------------------- helpers
def _parse_date(value, label):
    try:
        return date.fromisoformat(str(value))
    except (TypeError, ValueError):
        raise LeaveError(f"Please choose a valid {label} date.")


def count_days(start, end):
    """Leave days from start to end, both days included."""
    return (end - start).days + 1


def get_employee(conn, employee_id):
    row = conn.execute(
        """SELECT e.*, m.full_name AS manager_name
             FROM employees e LEFT JOIN employees m ON m.employee_id = e.manager_id
            WHERE e.employee_id = ?""", (employee_id,)).fetchone()
    if row is None:
        raise LeaveError("Employee not found.")
    return dict(row)


def get_employee_balance(conn, employee_id):
    return float(get_employee(conn, employee_id)["leave_balance"])


def get_request(conn, request_id):
    row = conn.execute("SELECT * FROM leave_requests WHERE request_id = ?", (request_id,)).fetchone()
    if row is None:
        raise LeaveError("Request not found.")
    return dict(row)


def list_leave_types(conn):
    return [dict(r) for r in conn.execute(
        "SELECT leave_type_id, type_name FROM leave_types ORDER BY leave_type_id")]


def _validate(conn, employee_id, leave_type_id, start_date, end_date, reason, ignore_request=None):
    """Shared checks for a new or edited request. Returns (start, end, days, reason)."""
    start = _parse_date(start_date, "start")
    end = _parse_date(end_date, "end")
    if end < start:
        raise LeaveError('"To" date can\'t be before "From" date.')
    days = count_days(start, end)

    reason = (reason or "").strip()
    if not reason:
        raise LeaveError("Please write a reason.")
    if len(reason) > 255:
        raise LeaveError("The reason can be at most 255 characters.")

    try:
        leave_type_id = int(leave_type_id)
    except (TypeError, ValueError):
        raise LeaveError("Leave type not found.")
    if conn.execute("SELECT 1 FROM leave_types WHERE leave_type_id = ?", (leave_type_id,)).fetchone() is None:
        raise LeaveError("Leave type not found.")

    balance = get_employee_balance(conn, employee_id)
    if days > balance:
        raise LeaveError(f"Not enough balance: you asked for {days} days but have {balance:g} left.")

    overlap = conn.execute(
        """SELECT 1 FROM leave_requests
            WHERE employee_id = ? AND status IN ('Pending', 'Approved')
              AND start_date <= ? AND end_date >= ? AND request_id <> ?""",
        (employee_id, end.isoformat(), start.isoformat(), ignore_request or -1)).fetchone()
    if overlap:
        raise LeaveError("These dates overlap another of your requests.")
    return leave_type_id, start, end, days, reason


def _own_pending(conn, request_id, employee_id):
    req = get_request(conn, request_id)
    if req["employee_id"] != employee_id:
        raise LeaveError("You can only change your own requests.")
    if req["status"] != "Pending":
        raise LeaveError("Only pending requests can be changed.")
    return req


# ---------------------------------------------------------------- FR-1
def submit_leave_request(conn, employee_id, leave_type_id, start_date, end_date, reason):
    """Save a new request as Pending and return its id."""
    leave_type_id, start, end, days, reason = _validate(
        conn, employee_id, leave_type_id, start_date, end_date, reason)
    with conn:
        cur = conn.execute(
            """INSERT INTO leave_requests (employee_id, leave_type_id, start_date, end_date, total_days, reason)
               VALUES (?, ?, ?, ?, ?, ?)""",
            (employee_id, leave_type_id, start.isoformat(), end.isoformat(), days, reason))
    return cur.lastrowid


def edit_leave_request(conn, request_id, employee_id, leave_type_id, start_date, end_date, reason):
    """Change an own Pending request."""
    _own_pending(conn, request_id, employee_id)
    leave_type_id, start, end, days, reason = _validate(
        conn, employee_id, leave_type_id, start_date, end_date, reason, ignore_request=request_id)
    with conn:
        conn.execute(
            """UPDATE leave_requests
                  SET leave_type_id = ?, start_date = ?, end_date = ?, total_days = ?, reason = ?
                WHERE request_id = ? AND status = 'Pending'""",
            (leave_type_id, start.isoformat(), end.isoformat(), days, reason, request_id))


def cancel_leave_request(conn, request_id, employee_id):
    """Delete an own Pending request. Nothing was deducted, so nothing is given back."""
    _own_pending(conn, request_id, employee_id)
    with conn:
        conn.execute("DELETE FROM leave_requests WHERE request_id = ? AND status = 'Pending'", (request_id,))


# ---------------------------------------------------------------- FR-2 + FR-3
def _decide(conn, request_id, manager_id, status, reject_reason=None):
    req = get_request(conn, request_id)
    if req["status"] != "Pending":
        raise LeaveError("This request was already decided.")
    emp = get_employee(conn, req["employee_id"])
    if manager_id is None or emp["manager_id"] != manager_id:
        raise LeaveError("Only the employee's direct manager can decide this request.")
    role = conn.execute(
        "SELECT u.role FROM users u JOIN employees m ON m.user_id = u.user_id WHERE m.employee_id = ?",
        (manager_id,)).fetchone()
    if role is None or role["role"] != "Manager":
        raise LeaveError("Manager role required.")

    with conn:  # one transaction: the decision and the deduction succeed or fail together
        if status == "Approved":
            cur = conn.execute(
                """UPDATE employees SET leave_balance = leave_balance - ?
                    WHERE employee_id = ? AND leave_balance >= ?""",
                (req["total_days"], req["employee_id"], req["total_days"]))
            if cur.rowcount == 0:
                raise LeaveError(f"{emp['full_name']} no longer has enough balance.")
        cur = conn.execute(
            """UPDATE leave_requests
                  SET status = ?, reviewed_by = ?, decision_date = ?, reject_reason = ?
                WHERE request_id = ? AND status = 'Pending'""",
            (status, manager_id, date.today().isoformat(), reject_reason, request_id))
        if cur.rowcount != 1:
            raise LeaveError("This request was already decided.")
    return emp


def approve_leave_request(conn, request_id, manager_id):
    """FR-2 + FR-3: approve and deduct total_days from the balance once."""
    return _decide(conn, request_id, manager_id, "Approved")


def reject_leave_request(conn, request_id, manager_id, reject_reason):
    """FR-2: reject with a reason. No deduction."""
    reject_reason = (reject_reason or "").strip()
    if not reject_reason:
        raise LeaveError("Please write a reason for the rejection.")
    if len(reject_reason) > 255:
        raise LeaveError("The reason can be at most 255 characters.")
    return _decide(conn, request_id, manager_id, "Rejected", reject_reason)


# ---------------------------------------------------------------- FR-4
def update_leave_balance(conn, admin_user_id, employee_id, new_balance):
    """Admin sets an employee's balance (0 to 9999.9, in tenths)."""
    role = conn.execute("SELECT role FROM users WHERE user_id = ?", (admin_user_id,)).fetchone()
    if role is None or role["role"] != "Admin":
        raise LeaveError("Admin role required.")
    try:
        value = float(new_balance)
    except (TypeError, ValueError):
        raise LeaveError("Balance must be a number.")
    if value < 0 or value > 9999.9 or round(value, 1) != value:
        raise LeaveError("Balance must be from 0 to 9999.9 days.")
    with conn:
        cur = conn.execute("UPDATE employees SET leave_balance = ? WHERE employee_id = ?", (value, employee_id))
        if cur.rowcount == 0:
            raise LeaveError("Employee not found.")
    return value


# ---------------------------------------------------------------- read models for the pages
def employee_dashboard_data(conn, employee_id, year=None):
    year = str(year or date.today().year)
    emp = get_employee(conn, employee_id)
    allowance = conn.execute("SELECT annual_allowance FROM leave_types WHERE type_name = 'Annual'").fetchone()
    emp["annual_allowance"] = float(allowance["annual_allowance"]) if allowance else 0
    emp["leave_balance"] = float(emp["leave_balance"])
    requests = [dict(r) for r in conn.execute(
        """SELECT r.request_id, t.type_name, r.start_date, r.end_date, r.total_days, r.status, r.reject_reason
             FROM leave_requests r JOIN leave_types t ON t.leave_type_id = r.leave_type_id
            WHERE r.employee_id = ? ORDER BY r.start_date DESC""", (employee_id,))]
    days_taken = sum(float(r["total_days"]) for r in requests
                     if r["status"] == "Approved" and r["start_date"].startswith(year))
    pending = sum(1 for r in requests if r["status"] == "Pending")
    return {"employee": emp, "requests": requests, "days_taken": days_taken, "pending_count": pending}


def pending_for_manager(conn, manager_id):
    return [dict(r) for r in conn.execute(
        """SELECT r.request_id, e.full_name AS employee_name, t.type_name, r.start_date, r.end_date,
                  r.total_days, e.leave_balance AS employee_balance, r.reason
             FROM leave_requests r
             JOIN employees e ON e.employee_id = r.employee_id
             JOIN leave_types t ON t.leave_type_id = r.leave_type_id
            WHERE r.status = 'Pending' AND e.manager_id = ?
            ORDER BY r.start_date""", (manager_id,))]


def list_employees(conn, q=""):
    like = f"%{(q or '').strip().lower()}%"
    return [dict(r) for r in conn.execute(
        """SELECT e.employee_id, e.full_name, e.department, m.full_name AS manager_name, e.leave_balance
             FROM employees e LEFT JOIN employees m ON m.employee_id = e.manager_id
            WHERE lower(e.full_name) LIKE ? OR lower(coalesce(e.department, '')) LIKE ?
            ORDER BY e.full_name""", (like, like))]


# ---------------------------------------------------------------- FR-5
def leave_report(conn, month="", employee_id=None):
    """Summary and per-employee totals. month = 'YYYY-MM' or empty for all."""
    where, args = [], []
    if month:
        where.append("substr(r.start_date, 1, 7) = ?")
        args.append(month)
    if employee_id:
        where.append("r.employee_id = ?")
        args.append(int(employee_id))
    clause = ("WHERE " + " AND ".join(where)) if where else ""
    s = conn.execute(
        f"""SELECT COUNT(*) AS total,
                   COALESCE(SUM(r.status = 'Approved'), 0) AS approved,
                   COALESCE(SUM(r.status = 'Rejected'), 0) AS rejected,
                   COALESCE(SUM(CASE WHEN r.status = 'Approved' THEN r.total_days END), 0) AS days_taken
              FROM leave_requests r {clause}""", args).fetchone()
    summary = {"total": s["total"], "approved": s["approved"], "rejected": s["rejected"],
               "days_taken": float(s["days_taken"])}

    join_filter = " AND substr(r.start_date, 1, 7) = ?" if month else ""
    emp_filter = " WHERE e.employee_id = ?" if employee_id else ""
    params = ([month] if month else []) + ([int(employee_id)] if employee_id else [])
    rows = [dict(r) for r in conn.execute(
        f"""SELECT e.full_name,
                   COALESCE(SUM(CASE WHEN t.type_name = 'Annual' THEN r.total_days END), 0) AS annual_taken,
                   COALESCE(SUM(CASE WHEN t.type_name = 'Sick' THEN r.total_days END), 0) AS sick_taken,
                   COALESCE(SUM(r.total_days), 0) AS total_taken,
                   e.leave_balance AS balance_left
              FROM employees e
              LEFT JOIN leave_requests r ON r.employee_id = e.employee_id AND r.status = 'Approved'{join_filter}
              LEFT JOIN leave_types t ON t.leave_type_id = r.leave_type_id
              {emp_filter}
             GROUP BY e.employee_id ORDER BY e.full_name""", params)]
    for r in rows:
        for k in ("annual_taken", "sick_taken", "total_taken", "balance_left"):
            r[k] = float(r[k])
    return summary, rows
