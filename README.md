# LeaveFlow — Employee Leave & Permission Management System (Mini HR)

**Team ByteForce · Software Engineering 901341 · Section S1 · Idea #17 · Al al-Bayt University**

LeaveFlow is a small web system for leave requests. Employees request leave, their manager approves or rejects it, and the approved days are deducted from the employee's balance. An Admin (Finance) manages balances and views leave reports.

## Features (MVP)

| Requirement | Feature |
|---|---|
| FR-1 | Employee submits a leave request (Pending); can edit or cancel it while Pending |
| FR-2 | Direct manager approves or rejects (rejection needs a reason) |
| FR-3 | Approved days are deducted from the balance once, in the same transaction |
| FR-4 | Admin searches employees and sets their leave balance (0 – 9999.9) |
| FR-5 | Admin views approved-leave reports filtered by month and employee |
| NFR-1…5 | Clear messages, fast pages, hashed passwords and role checks, data integrity, runs anywhere with Python 3 |

## Technologies (3-Tier)

- **UI:** HTML, CSS, JavaScript (Jinja2 templates) — `src/web/`
- **Logic:** Python 3, Flask — `src/app.py` (routes, login and role checks) and `src/services.py` (business rules)
- **Database:** SQLite — `database/schema.sql`, `database/seed.sql`; Oracle 21c version in `database/oracle/`

## Project structure

```
database/   schema.sql, seed.sql, oracle/
docs/       BACKEND.md
src/        app.py, services.py, db.py, web/templates, web/static
tests/      test_services.py (unit), test_frontend.py (UI)
```

## How to run

```bash
pip install -r requirements.txt
python src/app.py --init-db     # first time only: creates and fills the database
python src/app.py               # open http://127.0.0.1:5000
```

Demo accounts (password `1234`): `ahmad.ali` (Employee), `sara.khaled` (Manager), `admin` (Admin).

## How to test

```bash
pip install pytest
python -m pytest tests -v
```

Results at release: unit 12/12, UI 24/24, database 8/8, functional 5/5 — all passing.

## Quick user guide

1. **Sign in** with your username and password. Wrong details show *"Wrong username or password."*
2. **Employee:** press *New request*, choose type and dates, write a reason, press *Submit* → *"Your request was sent to your manager."* Edit or cancel a request from the dashboard while it is Pending.
3. **Manager:** on *Pending requests* press *Approve*, or write a reason and press *Reject*.
4. **Admin:** on *Leave balances* search by name or department and save a new balance; on *Reports* filter by month and employee.
5. Opening a page of another role shows *"You do not have access to that page."*

## Team and contribution

| Member | ID | GitHub | Work |
|---|---|---|---|
| Yousef Thaer Al-Assiri (Leader) | 2350901001 | yosassiri | Database design, schema/seed/Oracle, DB tests, repository, Moodle |
| Farah Fathi Abu Asba | 2300908079 | farahaboasba-hub | Backend: routes, business rules, db.py |
| Maha Mohammad Anabeh | 2300908132 | Mahha04 | Frontend screens, CSS/JS, UI tests, user guide |
| Baker Mohammad Hassan | 2350908049 | BakerHassan1 | Unit and functional testing |
| Reem Adel Abdel-Ghani | 2300902124 | rreemadell | Requirements, 3-Tier design, login and role access, README |
