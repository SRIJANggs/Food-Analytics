import os
import re
from pathlib import Path
from datetime import date, datetime, time, timedelta
from decimal import Decimal
from flask import Flask, jsonify, request
from flask_cors import CORS
import mysql.connector
from mysql.connector import Error
from dotenv import load_dotenv

load_dotenv()
app = Flask(__name__)
CORS(app, resources={r"/api/*": {"origins": ["http://localhost:5173", "http://127.0.0.1:5173"]}})

ORDER_STATUSES = {"Pending", "Confirmed", "Preparing", "Out for Delivery", "Delivered", "Cancelled"}


# Original SQL query catalog. Read-only query text is loaded from the supplied SQL files.
SQL_DIR = Path(__file__).resolve().parent.parent / "original_sql"
QUERY_FILES = {"basic": "04_basic_queries.sql", "advanced": "05_advanced_queries.sql"}
_QUERY_CACHE = {}

def load_original_query_file(file_key):
    if file_key not in QUERY_FILES:
        raise ValueError("Unknown SQL query file")
    if file_key not in _QUERY_CACHE:
        source = (SQL_DIR / QUERY_FILES[file_key]).read_text(encoding="utf-8")
        pattern = re.compile(r"(?im)^\s*--\s*(?:QUERY|Query)\s*(\d+)\s*:\s*([^\r\n]*)\s*\r?\n(.*?)(?=^\s*--\s*(?:QUERY|Query)\s*\d+\s*:|\Z)", re.S | re.M)
        parsed = {}
        for match in pattern.finditer(source):
            number, title, body = match.groups()
            body = re.sub(r"(?im)^\s*USE\s+[^;]+;\s*", "", body)
            body = re.sub(r"(?m)^\s*--.*$", "", body).strip()
            statements = [part.strip() for part in body.split(";") if part.strip()]
            if statements and re.match(r"(?is)^(SELECT|WITH)\b", statements[0]):
                parsed[int(number)] = {"title": title.strip(), "sql": statements[0]}
        _QUERY_CACHE[file_key] = parsed
    return _QUERY_CACHE[file_key]


def get_connection():
    return mysql.connector.connect(
        host=os.getenv("MYSQL_HOST", "127.0.0.1"),
        port=int(os.getenv("MYSQL_PORT", "3306")),
        user=os.getenv("MYSQL_USER", "root"),
        password=os.getenv("MYSQL_PASSWORD", ""),
        database=os.getenv("MYSQL_DATABASE", "food_delivery"),
    )


def safe(value):
    if isinstance(value, Decimal):
        return float(value)
    if isinstance(value, datetime):
        return value.isoformat(sep=" ")
    if isinstance(value, (date, time)):
        return value.isoformat()
    if isinstance(value, timedelta):
        return str(value)
    return value


def fetch_all(sql, params=()):
    conn = get_connection()
    cursor = conn.cursor(dictionary=True)
    try:
        cursor.execute(sql, params)
        return [{key: safe(value) for key, value in row.items()} for row in cursor.fetchall()]
    finally:
        cursor.close()
        conn.close()


def execute(sql, params=()):
    conn = get_connection()
    cursor = conn.cursor()
    try:
        cursor.execute(sql, params)
        conn.commit()
        return cursor.rowcount
    finally:
        cursor.close()
        conn.close()


def db_error(exc, hint=None):
    body = {"error": str(exc)}
    if hint:
        body["hint"] = hint
    return jsonify(body), 500


@app.get("/api/health")
def health():
    try:
        fetch_all("SELECT 1 AS ok")
        return jsonify({"status": "ok", "database": "connected"})
    except Error as exc:
        return db_error(exc)


@app.get("/api/dashboard")
def dashboard():
    try:
        row = fetch_all("""
            SELECT COUNT(*) AS total_orders,
                   COALESCE(SUM(CASE WHEN status = 'Delivered' THEN total_amount ELSE 0 END), 0) AS delivered_revenue,
                   COALESCE(AVG(CASE WHEN status = 'Delivered' THEN total_amount END), 0) AS average_delivered_order,
                   COALESCE(SUM(status = 'Delivered'), 0) AS delivered_orders,
                   COALESCE(SUM(status = 'Cancelled'), 0) AS cancelled_orders,
                   COALESCE(SUM(status IN ('Pending','Confirmed','Preparing','Out for Delivery')), 0) AS active_orders
            FROM Orders
        """)[0]
        row["total_customers"] = fetch_all("SELECT COUNT(*) AS n FROM Customer")[0]["n"]
        row["total_restaurants"] = fetch_all("SELECT COUNT(*) AS n FROM Restaurant")[0]["n"]
        return jsonify(row)
    except Error as exc:
        return db_error(exc)


@app.get("/api/orders")
def orders():
    q = request.args.get("q", "").strip()
    status = request.args.get("status", "").strip()
    if status and status not in ORDER_STATUSES:
        return jsonify({"error": "Invalid order status filter"}), 400
    like = f"%{q}%"
    try:
        return jsonify(fetch_all("""
            SELECT o.order_id, o.customer_id, c.name AS customer_name,
                   o.restaurant_id, r.name AS restaurant_name, o.partner_id,
                   o.order_date, o.order_time, o.delivery_time, o.status, o.total_amount
            FROM Orders o
            JOIN Customer c ON c.customer_id = o.customer_id
            JOIN Restaurant r ON r.restaurant_id = o.restaurant_id
            WHERE (%s = '' OR c.name LIKE %s OR r.name LIKE %s OR CAST(o.order_id AS CHAR) LIKE %s)
              AND (%s = '' OR o.status = %s)
            ORDER BY o.order_date DESC, o.order_time DESC
            LIMIT 500
        """, (q, like, like, like, status, status)))
    except Error as exc:
        return db_error(exc)


@app.patch("/api/orders/<int:order_id>/status")
def update_order(order_id):
    data = request.get_json(silent=True) or {}
    status = data.get("status")
    if status not in ORDER_STATUSES:
        return jsonify({"error": "Invalid order status"}), 400
    try:
        changed = execute("UPDATE Orders SET status = %s WHERE order_id = %s", (status, order_id))
        if changed == 0 and not fetch_all("SELECT order_id FROM Orders WHERE order_id = %s", (order_id,)):
            return jsonify({"error": "Order not found"}), 404
        return jsonify({"message": "Order status updated", "order_id": order_id, "status": status})
    except Error as exc:
        return db_error(exc)


@app.get("/api/restaurants")
def restaurants():
    try:
        return jsonify(fetch_all("""
            SELECT restaurant_id, restaurant_name, cuisine, location, rating,
                   total_orders, total_revenue, average_order_value
            FROM restaurant_performance ORDER BY total_revenue DESC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create the project views.")


@app.get("/api/customers")
def customers():
    try:
        return jsonify(fetch_all("""
            SELECT customer_id, customer_name, total_orders, total_spent, average_order_value
            FROM customer_spending ORDER BY total_spent DESC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create the project views.")


@app.get("/api/analytics/monthly-revenue")
def monthly_revenue():
    try:
        return jsonify(fetch_all("""
            SELECT DATE_FORMAT(order_date, '%Y-%m') AS month,
                   COALESCE(SUM(CASE WHEN status = 'Delivered' THEN total_amount ELSE 0 END), 0) AS revenue,
                   COUNT(*) AS order_count
            FROM Orders GROUP BY DATE_FORMAT(order_date, '%Y-%m') ORDER BY month
        """))
    except Error as exc:
        return db_error(exc)


@app.get("/api/analytics/order-status")
def order_status():
    try:
        return jsonify(fetch_all("""
            SELECT status, COUNT(*) AS total_orders,
                   COALESCE(SUM(total_amount), 0) AS total_amount,
                   COALESCE(AVG(total_amount), 0) AS average_order_value
            FROM Orders GROUP BY status ORDER BY total_orders DESC
        """))
    except Error as exc:
        return db_error(exc)


@app.get("/api/analytics/payments")
def payment_summary():
    try:
        return jsonify(fetch_all("""
            SELECT payment_method, payment_status, total_payments, total_amount, average_payment
            FROM payment_summary ORDER BY total_amount DESC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create the project views.")


# Integration of original_sql/04_basic_queries.sql: Query 36 / top restaurants by revenue.
@app.get("/api/analytics/top-restaurants")
def top_restaurants():
    try:
        limit = request.args.get("limit", default=5, type=int)
        limit = max(1, min(limit or 5, 20))
        return jsonify(fetch_all("""
            SELECT restaurant_id, restaurant_name, total_revenue,
                   RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
            FROM restaurant_revenue
            ORDER BY total_revenue DESC LIMIT %s
        """, (limit,)))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql first; this endpoint uses restaurant_revenue.")


# Integration of original_sql/06_views.sql: View 4.
@app.get("/api/analytics/delivery-partners")
def delivery_partners():
    try:
        return jsonify(fetch_all("""
            SELECT partner_id, partner_name, total_deliveries, average_delivery_minutes
            FROM delivery_partner_performance
            ORDER BY total_deliveries DESC, average_delivery_minutes ASC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create delivery_partner_performance.")


# Integration of original_sql/06_views.sql: View 10.
@app.get("/api/analytics/reviews")
def reviews():
    try:
        return jsonify(fetch_all("""
            SELECT restaurant_id, restaurant_name, restaurant_rating, total_reviews,
                   average_review_rating
            FROM restaurant_review_summary
            ORDER BY average_review_rating DESC, total_reviews DESC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create restaurant_review_summary.")


# Integration of original_sql/05_advanced_queries.sql: Query 12, using LAG().
@app.get("/api/analytics/monthly-comparison")
def monthly_comparison():
    try:
        return jsonify(fetch_all("""
            WITH monthly_revenue AS (
                SELECT DATE_FORMAT(order_date, '%Y-%m') AS month,
                       COALESCE(SUM(CASE WHEN status = 'Delivered' THEN total_amount ELSE 0 END), 0) AS revenue
                FROM Orders GROUP BY DATE_FORMAT(order_date, '%Y-%m')
            )
            SELECT month, revenue,
                   LAG(revenue) OVER (ORDER BY month) AS previous_month_revenue,
                   revenue - LAG(revenue) OVER (ORDER BY month) AS revenue_change,
                   ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month)) /
                         NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 2) AS percentage_change
            FROM monthly_revenue ORDER BY month
        """))
    except Error as exc:
        return db_error(exc, "This query requires MySQL 8.0+ (CTEs and window functions).")


# Integration of original_sql/05_advanced_queries.sql: Query 6, spending rankings.
@app.get("/api/analytics/customer-rankings")
def customer_rankings():
    try:
        return jsonify(fetch_all("""
            SELECT customer_id, customer_name, total_spent,
                   RANK() OVER (ORDER BY total_spent DESC) AS spending_rank
            FROM customer_spending ORDER BY spending_rank, customer_name LIMIT 100
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql first; this query requires MySQL 8.0+.")


# Integration of original_sql/05_advanced_queries.sql: Queries 3-4.
@app.get("/api/analytics/order-value-categories")
def order_value_categories():
    try:
        return jsonify(fetch_all("""
            SELECT order_category, COUNT(*) AS total_orders,
                   COALESCE(SUM(total_amount), 0) AS total_amount
            FROM (
                SELECT total_amount,
                       CASE WHEN total_amount < 300 THEN 'Low Value'
                            WHEN total_amount BETWEEN 300 AND 700 THEN 'Medium Value'
                            ELSE 'High Value' END AS order_category
                FROM Orders
            ) categorized
            GROUP BY order_category
            ORDER BY CASE order_category WHEN 'Low Value' THEN 1 WHEN 'Medium Value' THEN 2 ELSE 3 END
        """))
    except Error as exc:
        return db_error(exc)


# Integration of original_sql/06_views.sql: Views 5 and 9.
@app.get("/api/analytics/order-summaries")
def order_summaries():
    try:
        return jsonify(fetch_all("""
            SELECT customer_id, customer_name, total_orders, delivered_spending
            FROM customer_order_summary ORDER BY delivered_spending DESC
        """))
    except Error as exc:
        return db_error(exc, "Run original_sql/06_views.sql to create customer_order_summary.")


# Integration of original_sql/10_testing.sql: a read-only API for common data-quality checks.
@app.get("/api/testing/database-checks")
def database_checks():
    checks = []
    queries = [
        ("Orders with missing customers", "SELECT COUNT(*) AS n FROM Orders o LEFT JOIN Customer c ON c.customer_id=o.customer_id WHERE c.customer_id IS NULL"),
        ("Orders with missing restaurants", "SELECT COUNT(*) AS n FROM Orders o LEFT JOIN Restaurant r ON r.restaurant_id=o.restaurant_id WHERE r.restaurant_id IS NULL"),
        ("Orders with invalid amounts", "SELECT COUNT(*) AS n FROM Orders WHERE total_amount < 0 OR total_amount IS NULL"),
        ("Reviews outside 1–5 rating", "SELECT COUNT(*) AS n FROM Review WHERE rating < 1 OR rating > 5 OR rating IS NULL"),
        ("Payments with missing orders", "SELECT COUNT(*) AS n FROM Payment p LEFT JOIN Orders o ON o.order_id=p.order_id WHERE o.order_id IS NULL"),
        ("Duplicate customer emails", "SELECT COUNT(*) AS n FROM (SELECT email FROM Customer GROUP BY email HAVING COUNT(*) > 1) d"),
    ]
    try:
        for name, sql in queries:
            count = fetch_all(sql)[0]["n"]
            checks.append({"check": name, "issues_found": count, "result": "PASS" if count == 0 else "REVIEW"})
        views = ["restaurant_performance", "customer_spending", "payment_summary", "delivery_partner_performance", "restaurant_review_summary"]
        for view in views:
            try:
                fetch_all(f"SELECT 1 FROM `{view}` LIMIT 1")
                checks.append({"check": f"View exists: {view}", "issues_found": 0, "result": "PASS"})
            except Error:
                checks.append({"check": f"View exists: {view}", "issues_found": None, "result": "MISSING"})
        return jsonify({"checks": checks, "total_checks": len(checks),
                        "passed": sum(c["result"] == "PASS" for c in checks),
                        "review": sum(c["result"] == "REVIEW" for c in checks),
                        "missing": sum(c["result"] == "MISSING" for c in checks)})
    except Error as exc:
        return db_error(exc)


@app.get("/api/original-sql/queries")
def original_sql_query_catalog():
    try:
        catalog = []
        for key, filename in QUERY_FILES.items():
            for number, item in sorted(load_original_query_file(key).items()):
                catalog.append({"file": filename, "query_number": number, "title": item["title"], "query_key": key})
        return jsonify(catalog)
    except (OSError, ValueError) as exc:
        return jsonify({"error": str(exc)}), 500


@app.get("/api/original-sql/run/<file_key>/<int:query_number>")
def run_original_sql_query(file_key, query_number):
    try:
        item = load_original_query_file(file_key).get(query_number)
        if not item:
            return jsonify({"error": "Query not found or not a read-only SELECT/WITH query"}), 404
        rows = fetch_all(item["sql"])
        return jsonify({"source_file": QUERY_FILES[file_key], "query_number": query_number, "title": item["title"], "rows": rows, "row_count": len(rows)})
    except (OSError, ValueError) as exc:
        return jsonify({"error": str(exc)}), 400
    except Error as exc:
        return db_error(exc, "Check that the database schema and sample data have been set up.")


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=int(os.getenv("PORT", "5000")), debug=True)
