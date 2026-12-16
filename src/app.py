"""
LeaveFlow web app (Flask) — the routes that join the pages to the business logic.

Run:   pip install flask
       python src/app.py --init-db     # first time only: creates leaveflow.db with sample data
       python src/app.py
Open:  http://127.0.0.1:5000   (accounts: ahmad.ali / sara.khaled / admin, password 1234)

Routes and template variables follow docs/FRONTEND_CONTRACT.md.
Backend routes: Farah. Login and role checks (marked AUTH): Reem.
"""
import os
import sys
from functools import wraps

from flask import Flask, flash, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import db  # noqa: E402
import services as svc  # noqa: E402
from services import LeaveError  # noqa: E402

HOME_BY_ROLE = {"Employee": "employee_dashboard", "Manager": "manager_requests", "Admin": "admin_balances"}


def create_app(database=None):
    app = Flask(__name__, template_folder="web/templates", static_folder="web/static")
    app.config["DATABASE"] = database or os.path.join(db.ROOT, "leaveflow.db")
    app.secret_key = os.environ.get("LEAVEFLOW_SECRET", "change-me-in-production")
    app.teardown_appcontext(db.close_db)

    # ------------------------------------------------------------ AUTH (Reem)
    @app.context_processor
    def inject_user():
        return {"current_user": {"full_name": session.get("full_name", ""), "role": session.get("role")}}

    def role_required(role):
        def deco(view):
            @wraps(view)
            def wrapper(*args, **kwargs):
                if "user_id" not in session:
                    return redirect(url_for("login"))
                if session.get("role") != role:  # NFR-3: each role sees only its own screens
                    flash("You do not have access to that page.", "error")
                    return redirect(url_for("home"))
                return view(*args, **kwargs)
            return wrapper
        return deco

    @app.route("/")
    def home():
        if "user_id" not in session:
            return redirect(url_for("login"))
        return redirect(url_for(HOME_BY_ROLE[session["role"]]))

    @app.route("/login", methods=["GET", "POST"])
    def login():
        if request.method == "POST":
            username = request.form.get("username", "").strip()
            row = db.get_db().execute(
                """SELECT u.user_id, u.password_hash, u.role, e.employee_id, e.full_name
                     FROM users u LEFT JOIN employees e ON e.user_id = u.user_id
                    WHERE u.username = ?""", (username,)).fetchone()
            if row is None or not check_password_hash(row["password_hash"], request.form.get("password", "")):
                return render_template("login.html", error="Wrong username or password.", username=username), 401
            session.clear()
            session.update(user_id=row["user_id"], role=row["role"],
                           employee_id=row["employee_id"], full_name=row["full_name"] or username)
            return redirect(url_for("home"))
        return render_template("login.html")

    @app.route("/logout")
    def logout():
        session.clear()
        return redirect(url_for("login"))

    # ------------------------------------------------------------ Employee: FR-1, FR-3
    @app.route("/employee/dashboard")
    @role_required("Employee")
    def employee_dashboard():
        data = svc.employee_dashboard_data(db.get_db(), session["employee_id"])
        return render_template("employee_dashboard.html", active="dashboard", **data)

    def render_form(form, leave_request=None, error=None, code=200):
        conn = db.get_db()
        return render_template(
            "request_form.html", active="new_request", leave_types=svc.list_leave_types(conn),
            employee=svc.get_employee(conn, session["employee_id"]),
            form=form, leave_request=leave_request, error=error), code

    @app.route("/requests/new", methods=["GET", "POST"])
    @role_required("Employee")
    def new_request():
        if request.method == "POST":
            f = request.form
            try:
                svc.submit_leave_request(db.get_db(), session["employee_id"], f.get("leave_type_id"),
                                         f.get("start_date"), f.get("end_date"), f.get("reason"))
            except LeaveError as e:
                return render_form(f, error=str(e), code=400)
            flash("Your request was sent to your manager.", "success")
            return redirect(url_for("employee_dashboard"))
        return render_form({})

    @app.route("/requests/<int:request_id>/edit", methods=["GET", "POST"])
    @role_required("Employee")
    def edit_request(request_id):
        conn = db.get_db()
        try:
            req = svc._own_pending(conn, request_id, session["employee_id"])
        except LeaveError as e:
            flash(str(e), "error")
            return redirect(url_for("employee_dashboard"))
        if request.method == "POST":
            f = request.form
            try:
                svc.edit_leave_request(conn, request_id, session["employee_id"], f.get("leave_type_id"),
                                       f.get("start_date"), f.get("end_date"), f.get("reason"))
            except LeaveError as e:
                return render_form(f, leave_request=req, error=str(e), code=400)
            flash("Your request was updated.", "success")
            return redirect(url_for("employee_dashboard"))
        return render_form(req, leave_request=req)

    @app.route("/requests/<int:request_id>/cancel", methods=["POST"])
    @role_required("Employee")
    def cancel_request(request_id):
        try:
            svc.cancel_leave_request(db.get_db(), request_id, session["employee_id"])
            flash("Your request was cancelled.", "success")
        except LeaveError as e:
            flash(str(e), "error")
        return redirect(url_for("employee_dashboard"))

    # ------------------------------------------------------------ Manager: FR-2, FR-3
    @app.route("/manager/requests")
    @role_required("Manager")
    def manager_requests():
        pending = svc.pending_for_manager(db.get_db(), session["employee_id"])
        reject_id = request.args.get("reject", type=int)
        reject = next((r for r in pending if r["request_id"] == reject_id), None)
        return render_template("manager_requests.html", active="pending", pending=pending, reject_request=reject)

    @app.route("/requests/<int:request_id>/approve", methods=["POST"])
    @role_required("Manager")
    def approve_request(request_id):
        conn = db.get_db()
        try:
            days = svc.get_request(conn, request_id)["total_days"]
            emp = svc.approve_leave_request(conn, request_id, session["employee_id"])
            flash(f"Approved. {float(days):g} days deducted from {emp['full_name']}.", "success")
        except LeaveError as e:
            flash(str(e), "error")
        return redirect(url_for("manager_requests"))

    @app.route("/requests/<int:request_id>/reject", methods=["POST"])
    @role_required("Manager")
    def reject_request(request_id):
        try:
            svc.reject_leave_request(db.get_db(), request_id, session["employee_id"], request.form.get("reject_reason"))
            flash("Request rejected. No days were deducted.", "success")
        except LeaveError as e:
            flash(str(e), "error")
            return redirect(url_for("manager_requests", reject=request_id) + "#reject")
        return redirect(url_for("manager_requests"))

    # ------------------------------------------------------------ Admin: FR-4, FR-5
    @app.route("/admin/balances")
    @role_required("Admin")
    def admin_balances():
        q = request.args.get("q", "").strip()
        employees = svc.list_employees(db.get_db(), q)
        edit_id = request.args.get("edit", type=int)
        edit = next((e for e in employees if e["employee_id"] == edit_id), None)
        return render_template("admin_balances.html", active="balances", employees=employees, edit_employee=edit, q=q)

    @app.route("/admin/balances/<int:employee_id>", methods=["POST"])
    @role_required("Admin")
    def update_balance(employee_id):
        try:
            value = svc.update_leave_balance(db.get_db(), session["user_id"], employee_id, request.form.get("leave_balance"))
            name = svc.get_employee(db.get_db(), employee_id)["full_name"]
            flash(f"Balance of {name} set to {value:g} days.", "success")
        except LeaveError as e:
            flash(str(e), "error")
            return redirect(url_for("admin_balances", edit=employee_id) + "#edit")
        return redirect(url_for("admin_balances"))

    @app.route("/admin/reports")
    @role_required("Admin")
    def admin_reports():
        month = request.args.get("month", "")
        emp_id = request.args.get("employee_id", type=int)
        conn = db.get_db()
        summary, rows = svc.leave_report(conn, month, emp_id)
        options = [{"employee_id": e["employee_id"], "full_name": e["full_name"]} for e in svc.list_employees(conn)]
        return render_template("admin_reports.html", active="reports", summary=summary, rows=rows,
                               filters={"month": month, "employee_id": emp_id or ""}, employee_options=options)

    return app


if __name__ == "__main__":
    app = create_app()
    if "--init-db" in sys.argv or not os.path.exists(app.config["DATABASE"]):
        db.init_db(app.config["DATABASE"])
        print("Database created with sample data:", app.config["DATABASE"])
    if "--init-db" not in sys.argv:
        app.run(debug=True)
