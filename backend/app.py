"""Ghosted API: stores job applications and works out which ones were ghosted."""
import os
from datetime import date

import psycopg
from flask import Flask, jsonify, request
from psycopg.rows import dict_row

app = Flask(__name__)

# Settings come from environment variables, so the same image runs anywhere.
GHOST_AFTER_DAYS = int(os.environ.get("GHOST_AFTER_DAYS", "21"))
STATUSES = ("Applied", "Interview", "Offer", "Rejected")

# The one rule that makes this app "Ghosted": no reply after N days.
IS_GHOSTED = "(status = 'Applied' AND CURRENT_DATE - applied_on >= %(days)s)"


def connect():
    """Open a database connection. Used with "with", it saves and closes itself."""
    return psycopg.connect(
        host=os.environ.get("DB_HOST", "db"),
        dbname=os.environ["POSTGRES_DB"],
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        connect_timeout=5,
        row_factory=dict_row,
    )


def read_form():
    """Check the data sent by the browser. Returns (data, error message)."""
    body = request.get_json(silent=True)
    if not isinstance(body, dict):
        return None, "Send the data as JSON."

    data = {
        "company": str(body.get("company") or "").strip(),
        "role": str(body.get("role") or "").strip(),
        "status": body.get("status"),
        "replied_on": None,
    }
    if not data["company"] or not data["role"]:
        return None, "Company and role are required."
    if len(data["company"]) > 100 or len(data["role"]) > 100:
        return None, "Company and role can be at most 100 characters."
    if data["status"] not in STATUSES:
        return None, "Status must be one of: " + ", ".join(STATUSES) + "."

    try:
        data["applied_on"] = date.fromisoformat(str(body.get("applied_on")))
        if data["status"] != "Applied":
            data["replied_on"] = date.fromisoformat(str(body.get("replied_on")))
    except ValueError:
        return None, "Enter valid dates. A reply date is needed once a company has replied."

    if data["replied_on"] and data["replied_on"] < data["applied_on"]:
        return None, "The reply date cannot be before the date you applied."
    return data, None


@app.get("/api/applications")
def list_applications():
    with connect() as db:
        rows = db.execute(
            f"""SELECT id, company, role, status,
                       applied_on::text, replied_on::text,
                       {IS_GHOSTED} AS ghosted
                FROM applications
                ORDER BY applications.applied_on DESC, id DESC""",
            {"days": GHOST_AFTER_DAYS},
        ).fetchall()
    return jsonify(rows)


@app.post("/api/applications")
def create_application():
    data, error = read_form()
    if error:
        return jsonify(error=error), 400
    with connect() as db:
        row = db.execute(
            """INSERT INTO applications (company, role, applied_on, status, replied_on)
               VALUES (%(company)s, %(role)s, %(applied_on)s, %(status)s, %(replied_on)s)
               RETURNING id""",
            data,
        ).fetchone()
    return jsonify(row), 201


@app.put("/api/applications/<int:app_id>")
def update_application(app_id):
    data, error = read_form()
    if error:
        return jsonify(error=error), 400
    with connect() as db:
        result = db.execute(
            """UPDATE applications
               SET company = %(company)s, role = %(role)s, applied_on = %(applied_on)s,
                   status = %(status)s, replied_on = %(replied_on)s
               WHERE id = %(id)s""",
            {**data, "id": app_id},
        )
    if result.rowcount == 0:
        return jsonify(error="Application not found."), 404
    return jsonify(id=app_id)


@app.delete("/api/applications/<int:app_id>")
def delete_application(app_id):
    with connect() as db:
        result = db.execute("DELETE FROM applications WHERE id = %s", (app_id,))
    if result.rowcount == 0:
        return jsonify(error="Application not found."), 404
    return "", 204


@app.get("/api/stats")
def stats():
    with connect() as db:
        row = db.execute(
            f"""SELECT count(*) AS total,
                       count(replied_on) AS replied,
                       count(*) FILTER (WHERE {IS_GHOSTED}) AS ghosted,
                       round(avg(replied_on - applied_on), 1)::float AS avg_reply_days
                FROM applications""",
            {"days": GHOST_AFTER_DAYS},
        ).fetchone()
    row["reply_rate"] = round(100 * row["replied"] / row["total"]) if row["total"] else None
    row["ghost_after_days"] = GHOST_AFTER_DAYS
    return jsonify(row)


@app.get("/api/health")
def health():
    """Is this container alive? Does not touch the database on purpose."""
    return jsonify(status="ok")


@app.get("/api/ready")
def ready():
    """Can this container do real work? Only if the database answers."""
    with connect() as db:
        db.execute("SELECT 1")
    return jsonify(status="ready")


@app.errorhandler(psycopg.OperationalError)
def database_down(error):
    app.logger.error("Database problem: %s", error)
    return jsonify(error="The database is not available. Try again in a moment."), 503
