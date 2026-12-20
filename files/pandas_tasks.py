import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


pd.read_excel("SQL_Sales_Dataset_200_Rows.xlsx").to_csv("sales.csv", index=False)
df = pd.read_csv("sales.csv", parse_dates=["order_date"])

print("=== TASK 1: BASIC INFO ===")
print("Shape (rows, columns):", df.shape)
print("\nFirst 5 rows:")
print(df.head())
print("\nInfo:")
df.info()
print("\nSummary statistics:")
print(df.describe())


print("\n=== TASK 2: MISSING VALUES AND DUPLICATES ===")
print("Missing values per column:")
print(df.isna().sum())
print("Duplicate rows:", df.duplicated().sum())
print("Duplicate order_id values:", df["order_id"].duplicated().sum())

before = len(df)
df = df.drop_duplicates()                       # remove exact duplicate rows
df = df.drop_duplicates(subset="order_id")      # order_id must be unique
# Missing values: numeric -> median, text -> mode, key columns -> drop row
num_cols = df.select_dtypes("number").columns
cat_cols = df.select_dtypes(exclude="number").columns.drop("order_date")
df[num_cols] = df[num_cols].fillna(df[num_cols].median())
for c in cat_cols:
    if df[c].isna().any():
        df[c] = df[c].fillna(df[c].mode()[0])
df = df.dropna(subset=["order_id", "order_date"])
print(f"Rows before: {before}, after cleaning: {len(df)}")
print("Missing values after cleaning:", int(df.isna().sum().sum()))

# Consistency check: total_price should equal quantity x unit_price
mismatch = (df["total_price"] != df["quantity"] * df["unit_price"]).sum()
print("Rows where total_price != quantity x unit_price:", int(mismatch))


print("\n=== TASK 3: REVENUE BY CATEGORY ===")
cat_rev = (df.groupby("category")
             .agg(total_revenue=("total_price", "sum"),
                  orders=("order_id", "count"),
                  avg_order_value=("total_price", "mean"))
             .sort_values("total_revenue", ascending=False)
             .round(2))
cat_rev["share_%"] = (cat_rev["total_revenue"] / cat_rev["total_revenue"].sum() * 100).round(1)
print(cat_rev)
print("Grand total revenue:", df["total_price"].sum())

print("\n=== TASK 4: SORT BY MULTIPLE COLUMNS ===")
print("Category A-Z, then total_price high to low (top 10):")
print(df.sort_values(["category", "total_price"], ascending=[True, False])
        .head(10)[["order_id", "customer_name", "category", "region", "total_price"]]
        .to_string(index=False))
print("\nRegion A-Z, then category A-Z, then quantity high to low (top 10):")
print(df.sort_values(["region", "category", "quantity"], ascending=[True, True, False])
        .head(10)[["order_id", "region", "category", "quantity", "total_price"]]
        .to_string(index=False))



print("\n=== TASK 5: CORRELATION MATRIX ===")
corr = df[["quantity", "unit_price", "total_price"]].corr().round(3)
print(corr)

fig, ax = plt.subplots(figsize=(5.5, 4.5))
im = ax.imshow(corr, cmap="coolwarm", vmin=-1, vmax=1)
ax.set_xticks(range(len(corr))); ax.set_xticklabels(corr.columns, rotation=30, ha="right")
ax.set_yticks(range(len(corr))); ax.set_yticklabels(corr.columns)
for i in range(len(corr)):
    for j in range(len(corr)):
        ax.text(j, i, corr.iloc[i, j], ha="center", va="center")
fig.colorbar(im); ax.set_title("Correlation Matrix")
fig.tight_layout(); fig.savefig("correlation_matrix.png", dpi=150)

df.to_csv("sales_clean.csv", index=False)
print("\nSaved: sales.csv, sales_clean.csv, correlation_matrix.png")
