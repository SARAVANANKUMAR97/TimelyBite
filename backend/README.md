# Timely Bite API (FastAPI)

```bash
cd backend
python -m venv .venv && source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Open http://localhost:8000/docs to try every endpoint. The database (SQLite) and sample
restaurants are created automatically on first start.

* **PostgreSQL:** `pip install psycopg2-binary`, then set
  `DATABASE_URL=postgresql+psycopg2://user:pass@localhost:5432/timely_bite`.
* **Secret:** set `JWT_SECRET` to a long random string before deploying.
* **Order speed:** each delivery stage lasts `ORDER_STAGE_SECONDS` (default 20) so you can watch
  tracking in a minute. Set it to `300` for slower, realistic stages.
* **Tests:** `pytest -q`

Demo rules: new users get ₹200 wallet + 100 points. Coupons: `WELCOME50`, `TIMELY20`.
100 points = ₹10 off. Free delivery above ₹499.
