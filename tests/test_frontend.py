"""
Frontend tests — LeaveFlow (Maha, Presentation Tier).

Checks that each of the 6 screens (UI-1 to UI-4b) opens for the right role,
shows its main parts, shows the validation messages, and that each role
cannot open the other roles' screens (NFR-3).

Run from the project folder:
    pip install flask pytest
    python -m pytest tests/test_frontend.py -v
"""
import os
import sys

import pytest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "src"))

import db  # noqa: E402
from app import create_app  # noqa: E402


@pytest.fixture
def client(tmp_path):
    path = str(tmp_path / "test.db")
    db.init_db(path)  # fresh database with the sample data for every test
    app = create_app(path)
    app.testing = True
    return app.test_client()


def login(client, username):
    return client.post("/login", data={"username": username, "password": "1234"})


def page(response):
    return response.get_data(as_text=True)


# ---------------------------------------------------------------- UI-1 Login View
def test_ui1_login_page_shows_form(client):
    r = client.get("/login")
    assert r.status_code == 200
    html = page(r)
    assert "Sign in" in html
    assert 'name="username"' in html
    assert 'name="password"' in html


def test_ui1_wrong_password_shows_error(client):
    r = client.post("/login", data={"username": "ahmad.ali", "password": "wrong"})
    assert r.status_code == 401
    assert "Wrong username or password." in page(r)


@pytest.mark.parametrize("username, home", [
    ("ahmad.ali", "/employee/dashboard"),
    ("sara.khaled", "/manager/requests"),
    ("admin", "/admin/balances"),
])
def test_ui1_each_role_goes_to_its_own_screen(client, username, home):
    r = login(client, username)
    assert r.status_code == 302
    assert client.get("/").headers["Location"].endswith(home)


# ---------------------------------------------------------------- UI-2a Employee Dashboard
def test_ui2a_dashboard_shows_balance_cards_and_requests(client):
    login(client, "ahmad.ali")
    html = page(client.get("/employee/dashboard"))
    assert "Hello, Ahmad" in html
    assert "Leave balance" in html and "/ 14 days left" in html
    assert "Days taken this year" in html
    assert "Pending requests" in html
    # status pills in three colours
    assert "pill-pending" in html and "pill-approved" in html and "pill-rejected" in html
    # the rejected request shows its reason
    assert "End-of-year deadline that week" in html


def test_ui2a_menu_shows_only_employee_links(client):
    login(client, "ahmad.ali")
    html = page(client.get("/employee/dashboard"))
    assert "New request" in html
    assert "Pending requests</a>" not in html
    assert "Leave balances" not in html


# ---------------------------------------------------------------- UI-2b Leave Form
def test_ui2b_form_shows_fields(client):
    login(client, "ahmad.ali")
    html = page(client.get("/requests/new"))
    for field in ('name="leave_type_id"', 'name="start_date"', 'name="end_date"', 'name="reason"'):
        assert field in html
    assert "Days requested" in html and "Balance after approval" in html
    assert "leave_form.js" in html


@pytest.mark.parametrize("form, message", [
    ({"start_date": "2027-01-10", "end_date": "2027-01-05", "reason": "x"}, "can&#39;t be before"),
    ({"start_date": "2027-01-01", "end_date": "2027-01-30", "reason": "x"}, "Not enough balance"),
    ({"start_date": "2027-01-05", "end_date": "2027-01-06", "reason": ""}, "Please write a reason."),
])
def test_ui2b_form_shows_error_messages(client, form, message):
    login(client, "ahmad.ali")
    r = client.post("/requests/new", data={"leave_type_id": 1, **form})
    assert r.status_code == 400
    assert message in page(r)


def test_ui2b_valid_request_shows_success_message(client):
    login(client, "ahmad.ali")
    r = client.post("/requests/new", data={"leave_type_id": 1, "start_date": "2027-02-01",
                                           "end_date": "2027-02-02", "reason": "Trip"},
                    follow_redirects=True)
    assert "Your request was sent to your manager." in page(r)


# ---------------------------------------------------------------- UI-3 Approval Screen
def test_ui3_manager_sees_pending_requests_with_buttons(client):
    login(client, "sara.khaled")
    html = page(client.get("/manager/requests"))
    assert "Pending requests" in html
    assert "Ahmad Ali" in html and "Lina Haddad" in html
    assert "Approve" in html and "Reject" in html


def test_ui3_reject_box_opens(client):
    login(client, "sara.khaled")
    html = page(client.get("/manager/requests?reject=4"))
    assert "Reject request — Lina Haddad" in html
    assert 'name="reject_reason"' in html


def test_ui3_approve_shows_deduction_message(client):
    login(client, "sara.khaled")
    r = client.post("/requests/1/approve", follow_redirects=True)
    assert "Approved. 3 days deducted from Ahmad Ali." in page(r)


# ---------------------------------------------------------------- UI-4a Admin – Leave Balances
def test_ui4a_balances_table_and_edit_box(client):
    login(client, "admin")
    html = page(client.get("/admin/balances?edit=2"))
    assert "Leave balances" in html
    assert "Balance (days)" in html
    assert "Edit balance — Ahmad Ali" in html
    assert 'name="leave_balance"' in html


def test_ui4a_search_filters_employees(client):
    login(client, "admin")
    html = page(client.get("/admin/balances?q=IT"))
    assert "Omar Saleh" in html
    assert "Lina Haddad" not in html


# ---------------------------------------------------------------- UI-4b Admin – Leave Reports
def test_ui4b_report_shows_summary_and_table(client):
    login(client, "admin")
    html = page(client.get("/admin/reports"))
    assert "Leave report" in html
    assert "Total requests" in html and "Approved / Rejected" in html and "Days taken" in html
    assert "Balance left (days)" in html
    assert "Print" in html


# ---------------------------------------------------------------- NFR-3 each role only sees its own screens
@pytest.mark.parametrize("username, blocked_url", [
    ("ahmad.ali", "/manager/requests"),
    ("ahmad.ali", "/admin/balances"),
    ("sara.khaled", "/employee/dashboard"),
    ("sara.khaled", "/admin/reports"),
    ("admin", "/requests/new"),
])
def test_role_cannot_open_other_screens(client, username, blocked_url):
    login(client, username)
    r = client.get(blocked_url, follow_redirects=True)
    assert "You do not have access to that page." in page(r)


def test_pages_need_login(client):
    r = client.get("/employee/dashboard")
    assert r.status_code == 302
    assert r.headers["Location"].endswith("/login")
