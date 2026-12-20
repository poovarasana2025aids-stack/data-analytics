import re, sqlite3, pandas as pd
con = sqlite3.connect("sales.db")
df = pd.read_csv("sales_clean.csv", parse_dates=["order_date"])
df["order_date"] = df["order_date"].dt.strftime("%Y-%m-%d")
df.to_sql("sales", con, if_exists="replace", index=False)
for t in ("customers", "products", "orders"):
    con.execute(f"DROP TABLE IF EXISTS {t}")
script = open("sql_queries.sql").read()
body = re.sub(r"--.*", "", script)                      # strip comments
stmts = [s.strip() for s in body.split(";") if s.strip()]
labels = re.findall(r"-- (Q\d+\..*)", script)
q = 0
pd.set_option("display.width", 200)
for s in stmts:
    if s.upper().startswith("CREATE"):
        con.execute(s); continue
    print(f"\n{labels[q]}"); q += 1
    out = pd.read_sql_query(s, con)
    print(out.to_string(index=False) if len(out) else "(no rows)")
con.commit()
