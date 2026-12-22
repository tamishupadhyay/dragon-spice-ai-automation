# Dragon and Spice: Automated Weekly Sales Report (n8n + PostgreSQL + AI + Telegram)

An automated workflow that sends a restaurant owner a short weekly sales report on Telegram every Monday morning. **SQL calculates every number, and an AI model turns those numbers into a readable summary with three practical suggestions.**

![Telegram weekly report](images/telegram_report_week3.png)

---

## Business problem

**Dragon and Spice** is a 6-month-old Indian-Chinese restaurant. The owner wants a quick weekly view of the business without logging into the billing software or building spreadsheets.

Every Sunday night, the restaurant's billing system exports the week's sales as a CSV file. Every Monday at 8:15 am, this workflow:

1. calculates the key figures in **PostgreSQL**,
2. asks an **AI model (Google Gemini)** to write a short report with three suggestions, and
3. sends it to the owner on **Telegram**.

It also **flags cancelled cash bills for review**, because cancellations after payment are a common cash-handling risk.

---

## Sample output

Week of 14–20 December 2026 (the week with unusual cash cancellations):

```
Dragon and Spice weekly report, 2026-12-14 to 2026-12-20

💰 Total sales: ₹41,630
🧾 Completed bills: 83
💵 Cash: ₹5,540
📱 Online App: ₹18,200
❌ Cancelled bills: 5 worth ₹2,640 (5 were cash)
📅 Busiest day Saturday and quietest day Tuesday

Suggestions:
1. Check the 5 cancelled cash bills with the manager for accuracy.
2. Stock more ingredients for Chilli Paneer before the Saturday rush.
3. Promote Dragon Special Soup with a discount to increase sales.
```

---

## How it works

![n8n workflow](images/n8n_workflow.png)

| Step | n8n node | What it does |
|---|---|---|
| 1 | **Schedule Trigger** | Runs every Monday at 8:15 am (Asia/Kolkata time) |
| 2 | **Money** (PostgreSQL) | Total sales, completed bills, sales by payment mode, cancelled bills |
| 3 | **Trends** (PostgreSQL) | Busiest and quietest weekday, best- and least-sold dish |
| 4 | **AI Report** (Google Gemini) | Writes the report and 3 suggestions, using only the numbers it is given |
| 5 | **Send to Telegram** | Sends the report to the owner through a Telegram bot |

---

## Tools used

- **PostgreSQL** (pgAdmin 4): data storage and all calculations
- **n8n** (self-hosted, Community Edition): workflow automation and scheduling
- **Google Gemini API** (Flash model, free tier): writes the summary and suggestions
- **Telegram Bot API**: delivers the report to the owner's phone

---

## Key design decisions

- **SQL does the maths; the AI only writes.** AI models can make arithmetic mistakes, so every number is calculated in PostgreSQL. The prompt tells the model to use only the numbers provided and not to calculate or invent any.
- **Bills, not rows.** Each row in the data is one item on a bill, so a 3-item bill has 3 rows. Bill counts use `COUNT(DISTINCT bill_no)`.
- **Only completed sales count as money received.** Cancelled bills are excluded from totals and reported separately, including how many were paid in cash.
- **Each query returns exactly one row.** This keeps the hand-off to the AI step simple: one set of numbers per query.
- **The prompt fixes the report format.** It names the exact lines to include, so key figures like Cash and Cancelled bills appear every week. Without this, the AI chose different lines each run.
- **Conditional suggestion.** If any cancelled bills were paid in cash, the first suggestion must be to review them.

### Example: Query 1 (Money)

```sql
select
    min(bill_date) as week_start_date,
    max(bill_date) as week_end_date,
    sum(net_total) filter (where transaction_status = 'Completed') as total_sales,
    count(distinct bill_no) filter (where transaction_status = 'Completed') as completed_bills,
    sum(net_total) filter (where payment_mode = 'Cash' and transaction_status = 'Completed') as cash,
    -- ... card, upi, online_app, banking ...
    count(distinct bill_no) filter (where transaction_status = 'Cancelled') as cancelled_bills,
    sum(net_total) filter (where transaction_status = 'Cancelled') as cancelled_value,
    count(distinct bill_no) filter (where transaction_status = 'Cancelled' and payment_mode = 'Cash') as cancelled_cash_bills
from sales;
```

Full queries: [`sql/weekly_report.sql`](sql/weekly_report.sql)

---

## Data

The data is **synthetic**: 3 weeks (30 Nov – 20 Dec 2026), about 140–155 item rows per week, and a 16-dish menu.

| Column | Description |
|---|---|
| bill_no | Bill number (one bill can have several rows) |
| bill_date | Date of the bill (YYYY-MM-DD) |
| order_type | Dine In / Take Away / Swiggy / Zomato |
| item_name | Dish name |
| qty | Plates ordered |
| net_total | Amount for this line, in ₹ |
| payment_mode | Cash / Card / UPI / Online App / Banking |
| transaction_status | Completed / Cancelled |

Patterns were built into the data to test whether the report picks them up:

- Chilli Paneer is the best seller every week, and Dragon Special Soup barely sells.
- Tuesday is the quietest day and Saturday the busiest.
- Week 3 has an unusual number of cancelled **cash** bills.

### Results across weeks

| Week | Total sales | Completed bills | Cancelled bills | Of which cash |
|---|---|---|---|---|
| 30 Nov – 6 Dec | ₹39,610 | 71 | 1 | 0 |
| 14 – 20 Dec | ₹41,630 | 83 | 5 | **5** |

The report flagged the week 3 cash cancellations in its first suggestion.

---

## Repository structure

```
dragon-spice-ai-automation/
├── data/                     # 3 weekly sales CSV files
├── sql/
│   ├── setup.sql             # creates the sales table and loads a week
│   └── weekly_report.sql     # the 2 report queries used by n8n
├── n8n/                      # exported n8n workflow (.json)
├── images/                   # screenshots
└── README.md
```

---

## How to run it

1. **Database:** create a PostgreSQL database, then run `sql/setup.sql` (change the CSV path to your own).
2. **n8n:** install Node.js 24, then run `npm install n8n -g` and `n8n start`, and open `http://localhost:5678`.
3. **Import the workflow:** in n8n, import the `.json` file from the `n8n/` folder.
4. **Add your own credentials** in n8n:
   - PostgreSQL connection
   - Google Gemini API key (from Google AI Studio)
   - Telegram bot token (from @BotFather) and your chat ID
5. **Test:** click **Execute** in n8n. The report arrives in Telegram.
6. **Load a new week:** run `truncate sales;` and then the `copy` command with the next week's file name. Execute again, and the report updates. The SQL does not change.

No credentials are stored in this repository.

---

## Scope and assumptions

- **Self-hosted on a local machine.** n8n runs on a laptop, and the Monday 8:15 am report is sent whenever n8n is running at that time. Any week can also be sent on demand with **Execute**. The same workflow can be imported unchanged to an always-on cloud server.
- **Weekly data is entered manually** with `TRUNCATE` + `COPY`, standing in for an automatic export from the billing system. The report queries stay the same every week.

---

## Future improvements

- Load the weekly file automatically from **Google Drive** with n8n.
- **Keep history** (append each week instead of replacing it) to compare week-over-week.
- Add a **bar chart** of sales by payment mode to the Telegram message.
- Reconcile against **independent sources** (counted cash, bank statement, Swiggy/Zomato payouts).
- Host n8n on a small **always-on server** so reports never depend on the laptop.

---

## Author

**Tamish Upadhyay** [LinkedIn](https://www.linkedin.com/in/tamishupadhyay/) · [tamishupadhyay@gmail.com](mailto:tamishupadhyay@gmail.com)

## See also

- [Olist e-commerce analysis (PostgreSQL + Power BI)](https://github.com/tamishupadhyay/olist-sql-powerbi)
- [Retail sales EDA (Python)](https://github.com/tamishupadhyay/python-retail-sales-eda)
- [Vendor performance analysis (Excel)](https://github.com/tamishupadhyay/vendor-performance-excel)
