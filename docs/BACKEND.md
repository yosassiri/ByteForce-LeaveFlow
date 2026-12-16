# LeaveFlow — Backend (Business Logic Tier)

Owner: **Farah** (Backend CRUD & Business Logic)

| File | What it holds |
|---|---|
| `src/services.py` | Every business rule (FR-1 to FR-5). No web code, so the unit tests call it directly. |
| `src/app.py` | The Flask routes that connect the pages to `services.py`. |
| `src/db.py` | Opens the SQLite database and builds it from `database/schema.sql` + `database/seed.sql`. |

## Run it

```
pip install flask
python src/app.py --init-db   # first time: creates leaveflow.db with sample data
python src/app.py             # then open http://127.0.0.1:5000
```
Sample accounts (password `1234`): `ahmad.ali` (Employee), `sara.khaled` (Manager), `admin` (Admin).

## Requirements → code

| Requirement | Function in `services.py` | Route |
|---|---|---|
| FR-1 Submit request | `submit_leave_request` · `edit_leave_request` · `cancel_leave_request` | `/requests/new` · `/requests/<id>/edit` · `/requests/<id>/cancel` |
| FR-2 Manager decision | `approve_leave_request` · `reject_leave_request` | `/requests/<id>/approve` · `/requests/<id>/reject` |
| FR-3 Deduct balance | inside `approve_leave_request` (one transaction) | — |
| FR-4 Manage balances | `update_leave_balance` | `/admin/balances/<id>` |
| FR-5 Reports | `leave_report` | `/admin/reports` |
| Dashboard / lists | `employee_dashboard_data` · `pending_for_manager` · `list_employees` | `/employee/dashboard` · `/manager/requests` · `/admin/balances` |

## Rules checked (same as Yousef's `LEAVEFLOW_PKG`)

- New requests are saved as **Pending**; `total_days` = end − start + 1.
- End date not before start date; a reason is required (max 255 characters).
- Days must not be more than the balance, and must not overlap another Pending/Approved request.
- Only the owner can edit or cancel, and only while Pending.
- Only the employee's **direct manager** (role Manager) can approve or reject.
- Approval deducts the days **once**, in the same transaction as the status change. Rejection deducts nothing and saves the reason.
- Only an **Admin** can change a balance (0 to 9999.9 days).
- Every broken rule raises `LeaveError` with a message the page shows.

## Database choice

The course template is Python and the MVP only needs 4 tables, so the app runs on
**SQLite** (`database/schema.sql`): no server to install for the team or the instructor.
It is a direct copy of Yousef's Oracle tables (same columns, keys and checks), plus one
column `leave_requests.reject_reason`. Yousef's Oracle scripts and `LEAVEFLOW_PKG` can be
kept in `database/oracle/` as the production version.
