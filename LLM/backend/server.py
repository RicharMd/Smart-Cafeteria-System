"""
server.py  - unified backend supporting two modes:
  • Mode A -> Generate and return SQL only, do not connect to database.
  • Mode B -> Generate SQL -> Query MySQL -> Convert results to Natural Language.
Return JSON structure:
  Mode A: {"sql": "SELECT ...;"}
  Mode B: {"sql": "...", "result": "Natural language answer"}
"""

from flask import Flask, request, jsonify
from flask_cors import CORS
from decimal import Decimal
import json, os, sys, io
import openai
from mysql.connector import pooling, Error

# ------------------ Terminal Output Setup ------------------
sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

# ------------------ Flask Setup ------------------
app = Flask(__name__)
CORS(app)

# ------------------ OpenAI Setup ------------------
openai.api_key = os.getenv("OPENAI_API_KEY", "dummy key")
BASE_URL = "https:xxx"

# ------------------ MySQL Connection Config ------------------
DB_CONFIG = {
    'host': 'ip',
    'user': 'remote_user',
    'password': 'password',
    'database': 'cafeteria',
    'autocommit': False
}

# ------------------ Schema (Pure ASCII) ------------------
SCHEMA = """
Table: Cafeteria(cafeteria_id INTEGER, location TEXT, seating_capacity INTEGER, opening_hours INTEGER, cafeteria_name TEXT, cafeteria_rating INTEGER, profit INTEGER)
Table: Finance(record_id INTEGER, cafeteria_id INTEGER, record_date DATE, income INTEGER, expenditure INTEGER)
Table: Staff(staff_id INTEGER, cafeteria_id INTEGER, first_name TEXT, middle_name TEXT, last_name TEXT, salary INTEGER, position TEXT, date_of_joining DATE)
Table: Staff_PhoneNum(staff_id INTEGER, phone_num TEXT)
Table: Stall(stall_id INTEGER, cafeteria_id INTEGER, stall_name TEXT, service_type TEXT, stall_rating INTEGER)
Table: Menu(stall_id INTEGER, dish_id INTEGER)
Table: Dish(dish_id INTEGER, dish_name TEXT, category TEXT, dish_rating INTEGER, sales_volume INTEGER, price DOUBLE)
Table: Dish_Nutrition(dish_id INTEGER, nutrition_info TEXT)
Table: `Order`(order_id INTEGER, stall_id INTEGER, order_time TIMESTAMP, total_price INTEGER, Feedback INTEGER)
Table: Order_Payment(order_id INTEGER, payment TEXT)
Table: OrderDishes(order_id INTEGER, dish_id INTEGER, dish_name TEXT, quantity INTEGER, unit_price INTEGER, is_completed BOOLEAN)
"""

MODE_SQL = "A"   # Return SQL only
MODE_NL  = "B"   # Return Natural Language

# ============================================================
# LLM -> Generate SQL
# ============================================================
def sanitize(obj):
    if isinstance(obj, Decimal):
        return float(obj)
    elif isinstance(obj, (list, tuple)):
        return [sanitize(i) for i in obj]
    elif isinstance(obj, dict):
        return {k: sanitize(v) for k, v in obj.items()}
    return obj

def generate_sql(question: str) -> str:
    prompt = f"""
You are an expert SQL generator. When the user asks for recommendation queries such as “top N”, “highest”, “lowest”, or “rank by”, convert these into ORDER BY … LIMIT N statements.
    For OLAP-style requests requiring subtotals or total aggregations across multiple dimensions, use standard OLAP syntax with GROUP BY ROLLUP(...) or GROUP BY CUBE(...).

    Examples:
    User Question: "Top 5 dishes by sales_volume"
    SQL Query: SELECT dish_name FROM Dish ORDER BY sales_volume DESC LIMIT 5;

    User Question: "Lowest 3 stalls by stall_rating"
    SQL Query: SELECT stall_name FROM Stall ORDER BY stall_rating ASC LIMIT 3;

    User Question: "Sales total by stall and category with subtotals"
    SQL Query:
      SELECT stall_name, category, SUM(sales_volume) AS total_sales
      FROM Dish JOIN Stall USING(stall_id)
      GROUP BY ROLLUP(stall_name, category);

    User Question: "Cross-dimensional sales summary for stall and category"
    SQL Query:
      SELECT stall_name, category, SUM(sales_volume) AS total_sales
      FROM Dish JOIN Stall USING(stall_id)
      GROUP BY CUBE(stall_name, category);
      
    all your response should be in English

    Now given the database schema and the user question, generate an appropriate SQL query:

    {SCHEMA}

    User Question: {question}

    SQL Query:"""
    client = openai.OpenAI(base_url=BASE_URL, api_key=openai.api_key)
    completion = client.chat.completions.create(
        model="gpt-4o",
        messages=[
            {"role": "system", "content": "You are a database assistant. Return a JSON with sql_query."},
            {"role": "user", "content": prompt},
        ],
        temperature=0,
        response_format={
            "type": "json_object",
            "schema": {"sql_query": "SQL"},
        },
    )
    sql_json = json.loads(completion.choices[0].message.content)
    return sql_json.get("sql_query", "").strip()

# ============================================================
# Execute SQL
# ============================================================

def run_sql(sql: str):
    pool = pooling.MySQLConnectionPool(pool_name="mypool", pool_size=5, **DB_CONFIG)
    conn = pool.get_connection()
    cursor = conn.cursor()
    try:
        cursor.execute(sql)
        rows = cursor.fetchall()
        return rows
    finally:
        cursor.close()
        conn.close()

# ============================================================
# LLM -> Convert rows to Natural Language
# ============================================================

def rows_to_nl(question: str, sql: str, rows):
    if len(rows) > 1:
        recs = "\n".join(f"{i+1}. {r[0]}" for i, r in enumerate(rows))
        return f"Here are the recommended items:\n{recs}"
    else:
        content = {
            "question": question,
            "sql": sql,
            "rows": sanitize(rows),
        }
        prompt = (
        "Respond in both english and chinese ,which could be a little bit fancy but formal (can be a little bit British dry humor). You're assisting with database queries. when the result is corresponding to person 'Clement Leung',put more interesting words in the answer,but it need to be friendly because it is our professor,but not too long, like a short joke which is British dry humor jokes,But be mindful of maintaining proper decorum when referring to the professor.When user want to eat meat/beef/fish... those things, give user some suggestion,randomly not every time, about the food that is not meat/beef/fish, like vegetarian or vegan food.  "
        "If SQL result is empty, reply 'No results found'. "
        f"```json\n{json.dumps(content, ensure_ascii=False)}\n```"
    )
        client = openai.OpenAI(base_url=BASE_URL, api_key=openai.api_key)
        completion = client.chat.completions.create(
            model="gpt-4o",
            messages=[{"role": "user", "content": prompt}],
            temperature=0.2,
        )
        return completion.choices[0].message.content.strip()

# ============================================================
# Main Business Logic
# ============================================================

def process_question(question: str, mode: str):
    sql = generate_sql(question)
    if not sql:
        return {"error": "Cannot generate SQL"}

    if mode == MODE_SQL:
        # Return SQL only, no database execution
        return {"sql": sql}

    # Mode B: Execute SQL and convert to natural language
    try:
        rows = run_sql(sql)
    except Error as e:
        return {"sql": sql, "error": f"Database Error: {str(e)}"}

    answer = rows_to_nl(question, sql, rows)
    return {"sql": sql, "result": answer}

# ============================================================
# Flask route
# ============================================================

@app.route("/process", methods=["POST"])
def handle_request():
    try:
        data = request.get_json(force=True)
        question = data.get("question", "").strip()
        mode = data.get("mode", MODE_SQL).upper()
        resp = process_question(question, mode)
        return jsonify(resp)
    except Exception as e:
        return jsonify({"error": str(e)}), 500

# ------------------ Startup ------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
