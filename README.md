
# RedFlag: Payment Network Fraud Detection Engine

## Project Overview
RedFlag is an SQL-based anomaly detection engine designed to identify systemic fraud, card testing, money laundering, and account takeover (ATO) patterns across 200,000 payment transaction records. By leveraging advanced analytical SQL techniques—including multi-step Common Table Expressions (CTEs), window functions (`LAG`, `ROW_NUMBER`), and conditional aggregations—this engine establishes behavioral and geographical velocity baselines for individual users and merchants without relying on heavy machine learning pipelines. The project successfully isolates 12 highly realistic payment network attack vectors, including "impossible travel" geographic velocity violations, merchant-user structuring schemes, and sudden activity spikes on dormant accounts, translating raw relational data into clean, actionable risk-intelligence feeds.
Below is the breakdown of the 12 distinct payment anomalies successfully detected by this engine:
Pattern 1: Daily Velocity Spike
The Signature: Accounts executing an extreme volume of activity (30+ transactions in a single day).SQL Skills: GROUP BY (user, date), HAVING, COUNT(*).
Pattern 2: Round-Amount Clustering
The Signature: Card testing or laundering behavior characterized by 15+ transactions in a day using exact round values (e.g., 100, 500, 1000).SQL Skills: WHERE IN filtering, GROUP BY, HAVING COUNT(*).
Pattern 3: Micro-Transaction Card Testing
The Signature: Fraud syndicates testing stolen card validity with 30+ tiny transactions under ₹10 in a single day.SQL Skills: Conditional filtering, temporal grouping, daily threshold checking.
Pattern 4: Failed-Then-Succeeded Rapid Retry
The Signature: High-velocity guessing of security details (CVV/expiry) where a FAILED transaction is followed by a SUCCESS of the same amount within 2 minutes (repeated 20+ times).
SQL Skills: INNER JOIN (self-join), complex ON conditions, TIMESTAMPDIFF(), time logic calculations.
Pattern 5: Odd-Hour Activity Concentration
The Signature: Automated botnets or midnight fraudsters conducting 80% or more of their activity between 2 AM and 5 AM (minimum 30 total transactions).SQL Skills: SUM(CASE WHEN...) conditional aggregation, hour extraction (HOUR()), ratio calculations.
Pattern 6: High-Velocity Mule Accounts (Fast Cash-Outs)
The Signature: Accounts acting as "mules" by receiving a CREDIT via Netbanking, followed within 30 minutes by a DEBIT via UPI draining at least 70% of the funds (triggered 8+ times).SQL Skills: Correlated subqueries (EXISTS), timestamp comparisons, mathematical percentage thresholds.
Pattern 7: Refund Loop Abuse
The Signature: Users with a high transaction volume (20+ transactions) where a highly suspicious share (>40%) are refunds.SQL Skills: Aggregate math, SUM(CASE WHEN txn_type = 'REFUND'...) ratios within a HAVING clause.
Pattern 8: Merchant-User Collusion (Money Laundering)
The Signature: Shell merchants on the platform where a tiny circle of top 5 customers generate over 60% of their entire total transaction volume.SQL Skills: Multi-step Common Table Expressions (CTEs), Window Functions (ROW_NUMBER() OVER (PARTITION BY... )), relational joins.
Pattern 9: Just-Under-Threshold Structuring
The Signature: Smurfing or structuring schemes where a user makes 10+ transactions at exactly ₹9,999.00 to dodge automatic AML/KYC triggers at ₹10,000.00.SQL Skills: WHERE clause strict checking, grouping, descending threshold sorting.
Pattern 10: Dormant Account Takeovers (ATO)
The Signature: Accounts completely silent for 90+ consecutive days that suddenly "wake up" to burst with 15+ rapid transactions.SQL Skills: LAG(txn_time) OVER (PARTITION BY...) window function, DATEDIFF() gap verification, multi-table CTE joining.
Pattern 11: Statistical Velocity Spikes (Anomaly Detection)
The Signature: Accounts whose peak monthly transaction count explodes to at least 5x their historical monthly average (with a peak of at least 20 txns).SQL Skills: Cross joins, calendar month generation, COALESCE() handling for zero-transaction months, active lifespan calculations.
Pattern 12: Geographic Impossibility (Velocity Checks)
The Signature: Single account credentials being shared or cloned, flagged by transactions in two different cities within a 60-minute window.SQL Skills: Simultaneous multi-column window tracking (LAG(city) and LAG(txn_time)), TIMESTAMPDIFF(), custom aggregation deduplication.
<img width="1009" height="820" alt="Screenshot 2026-07-14 121001" src="https://github.com/user-attachments/assets/7262d322-78ad-4b1b-aa53-26eae33f272f" />
<img width="1198" height="859" alt="Screenshot 2026-07-14 121140" src="https://github.com/user-attachments/assets/763be5a8-be5e-4d5b-892c-abb2973f1cd1" />
<img width="547" height="491" alt="Screenshot 2026-07-14 121713" src="https://github.com/user-attachments/assets/5846de97-19f4-43d9-8288-365f4dfa2ca7" />
<img width="388" height="488" alt="Screenshot 2026-07-14 122252" src="https://github.com/user-attachments/assets/6b6b1213-679b-4cb9-a664-90b53aaed363" />
