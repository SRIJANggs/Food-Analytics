# Food Delivery Analytics — React + Flask + MySQL

This adds a React frontend and Python Flask API to your existing `Food_Delivery_DBMS` SQL project. It uses your original database name (`food_delivery`) and table/view names (`Customer`, `Restaurant`, `Orders`, `Payment`, and the views from `06_views.sql`).

## Requirements
- MySQL Server 8+
- Python 3.10+
- Node.js 18+
- VS Code (recommended)

## Step 1 — Import your existing database
1. Open MySQL Workbench and connect to your local MySQL server.
2. Open and run these scripts in this order from `original_sql/`:
   1. `01_database.sql`
   2. `02_tables.sql`
   3. `03_sample_data.sql`
   4. `06_views.sql`
   5. `07_indexes.sql`
   6. `08_triggers.sql`
   7. `10_testing.sql` (optional verification)
3. Run `SELECT COUNT(*) FROM food_delivery.Orders;` to verify sample orders exist.

**Important:** Your `08_triggers.sql` and `09_transactions.sql` scripts create/delete test rows with fixed IDs (9001/9002). Run them only if you intend to test those features. Do not rerun `02_tables.sql` or `03_sample_data.sql` on a populated database without resetting it, because the tables/IDs already exist.

## Step 2 — Configure the Python backend
Open a terminal in `backend/`:

### Windows PowerShell
```powershell
py -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
Copy-Item .env.example .env
```

Edit `backend/.env` and enter your MySQL credentials:
```env
MYSQL_HOST=127.0.0.1
MYSQL_PORT=3306
MYSQL_USER=root
MYSQL_PASSWORD=your_mysql_password
MYSQL_DATABASE=food_delivery
```

Start Flask:
```powershell
.\.venv\Scripts\python.exe app.py
```
The API should be available at `http://127.0.0.1:5000/api/health`. Visit it in your browser; expected result is `{"database":"connected","status":"ok"}`.

If `py` is unavailable but Python is installed, replace `py` with `python`.

## Step 3 — Start the React frontend
Open a second terminal in `frontend/`:
```powershell
npm install
npm run dev
```
Open the Vite URL printed in the terminal (normally `http://localhost:5173`).

## What the app includes
- Overview cards for orders, delivered revenue, average delivered order value, customers, restaurants
- Monthly revenue chart and order-status chart
- Searchable order list
- Update order status (uses your database triggers, if `08_triggers.sql` has been run)
- Restaurant and customer performance pages using your SQL views
- Payment summary page using `payment_summary`

## API endpoints
- `GET /api/health`
- `GET /api/dashboard`
- `GET /api/orders?q=&status=`
- `PATCH /api/orders/<order_id>/status`
- `GET /api/restaurants` — reads `restaurant_performance`
- `GET /api/customers` — reads `customer_spending`
- `GET /api/analytics/monthly-revenue`
- `GET /api/analytics/order-status`
- `GET /api/analytics/payments` — reads `payment_summary`

## Troubleshooting
- `Access denied`: check `MYSQL_USER` and `MYSQL_PASSWORD` in `.env`.
- `Unknown database 'food_delivery'`: run `01_database.sql`.
- `Table doesn't exist`: run `02_tables.sql` and `03_sample_data.sql`, then `06_views.sql`.
- `View doesn't exist`: run `06_views.sql`.
- Frontend says it cannot connect: start Flask first and confirm `/api/health` works.
- Do not expose `.env` or database credentials publicly.

This is an academic local-development starter. Add authentication and stricter authorization before any public deployment.
