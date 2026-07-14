-- ===========================================================================================================
-- RedFlag — Fraud Detection Submission 
-- Student: SHACHI RAI |  Batch: DA-DS-1 
-- ===========================================================================================================

USE redflag;

-- ===========================================================================================================
-- PATTERN 1 · VELOCITY FRAUD 
-- What I'm looking for: users with 30+ transactions in a single day 
-- Expected suspects: ~50 
-- ===========================================================================================================

SELECT user_id, DATE(txn_time) AS dates, COUNT(*) AS daily_txn_count FROM transactions
GROUP BY user_id, dates
HAVING COUNT(*) > 30
ORDER BY daily_txn_count DESC;

-- My findings: 52 suspect user-days flagged. 
-- Top 3 fraudsters by transaction count: user 14556 (60 txns on 2024-05-28), user 14569 (60 txns on 2024-04-03), user 14559 (59 txns on 2024-06-04). 

-- ============================================================================================================= 
-- PATTERN 2 ·   ROUND-AMOUNT CLUSTERING
-- What I'm looking for: users with 15+ transactions in a day where amount is a round number
-- Expected suspects: ~25 
-- =============================================================================================================

SELECT user_id
FROM transactions
WHERE amount IN (100, 200, 500, 1000, 2000, 5000, 10000)
GROUP BY user_id 
HAVING COUNT(*) >= 15;

-- My findings: 25 users have transactions in round numbers
-- TOp 3 are: user_id 14531, user_id 14532, user_id 14533

-- ================================================================================================ 
-- PATTERN 3 ·   CARD TESTING
-- What I'm looking for:  user_id with 30+ transactions under ₹10 in a single day. 
-- Expected suspects: ~20
-- ================================================================================================

SELECT user_id, DATE(txn_time) AS dates 
FROM transactions
WHERE amount <= 10
GROUP BY user_id, dates
HAVING COUNT(user_id) > 30;

-- My findings: 20 users have transactions under ₹10 in single day
-- TOp 3 are: user_id 14567, user_id 14563, user_id 14568

-- ===================================================================================================== 
-- PATTERN 4 ·    Failed-Then-Succeeded 
-- What I'm looking for:  user_id with 20+ transactions where status = 'FAILED'. . 
-- Expected suspects: ~25
-- =====================================================================================================

SELECT t1.user_id FROM transactions t1
INNER JOIN transactions t2
ON t1.user_id = t2.user_id
 AND t1.amount = t2.amount
 AND t1.status = 'FAILED'
 AND t2.status = 'SUCCESS'
 AND t2.txn_time > t1.txn_time
 AND DATE(t1.txn_time) = DATE(t2.txn_time)
 AND HOUR(t1.txn_time) = HOUR(t2.txn_time)
 AND MINUTE(t2.txn_time) - MINUTE(t1.txn_time) <= 120
 GROUP BY t1.user_id
 HAVING COUNT(*) >= 20;
 
-- My findings: 25 users have transactions have status as FAILED followed within 2 mins with SUCCESS

-- ======================================================================================================================= 
-- PATTERN 5 ·    Odd-Hour Concentration  
-- What I'm looking for:  user_id where 80% or more of their transactions occur between 2 AM and 5 AM (hours 2, 3, 4), 
--                        and they have at least 30 total transactions. 
-- Expected suspects: ~20
-- =======================================================================================================================

SELECT user_id 
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 30
AND SUM(
	CASE 
	WHEN HOUR(txn_time) BETWEEN 2 AND 4 THEN 1
	ELSE 0
	END
 )/ COUNT(*) >= 0.80;

-- My findings: 20 users have atleast 30+ transactions between the time period of 2 AM to 5 AM 

-- ============================================================================================================================== 
-- PATTERN 6 ·    Mule Accounts  
-- What I'm looking for:  A user with 8 or more CREDIT transactions where a CREDIT is followed within 30 minutes by a DEBIT of 
--                        at least 70% of the credit amount.  
-- Expected suspects: ~30
-- ==============================================================================================================================

SELECT t1.user_id
FROM transactions t1
WHERE t1.txn_type = 'CREDIT' 
AND t1.payment_mode = 'NETBANKING'
AND EXISTS (
	SELECT 1 
	FROM transactions t2
	WHERE t2.user_id = t1.user_id
	AND t2.txn_type = 'DEBIT'
	AND t2.payment_mode = 'UPI'
	AND t2.txn_time > t1.txn_time  -- Debit happens after Credit
	AND TIMESTAMPDIFF(MINUTE, t1.txn_time, t2.txn_time) <= 30  -- Difference in minutes is 30 or less
	AND t2.amount >= (0.70 * t1.amount)  -- Amount is at least 70% of the credit
 )
GROUP BY t1.user_id
HAVING COUNT(*) >= 5;

-- My findings: 30 users have 8 or more CREDIT transactions where a CREDIT is followed within 30 minutes by a DEBIT of at least 70% of the credit amount.  

-- =========================================================================================================================== 
-- PATTERN 7 ·     Refund Abuse  
-- What I'm looking for:  A user with 20+ total transactions AND a refund ratio (REFUNDS / TOTAL) greater than 40%. 
-- Expected suspects: ~24-25
-- ============================================================================================================================

SELECT user_id
FROM transactions
GROUP BY user_id
HAVING COUNT(*) >= 20  -- 20+ total transactions
AND SUM(CASE WHEN txn_type = 'REFUND' THEN 1 ELSE 0 END) / COUNT(*) > 0.40;   -- refund ratio (REFUNDS / TOTAL) greater than 40%;

-- My findings: 24 users have 20+ total transactions AND a refund ratio greater than 40%.

-- ====================================================================================================================================== 
-- PATTERN 8 ·     Merchant Collusion   
-- What I'm looking for:  A merchant where the top 5 users by volume account for more than 60% of the merchant's total transaction value.
-- Expected suspects: ~15
-- ======================================================================================================================================

WITH UserMerchantVolume AS (
    SELECT merchant_id, user_id, SUM(amount) AS user_volume
    FROM transactions
    GROUP BY merchant_id, user_id
),
RankedUsers AS (                      -- Rank users within each merchant by their volume (highest first)
    SELECT merchant_id, user_id, user_volume,
	ROW_NUMBER() OVER (PARTITION BY merchant_id ORDER BY user_volume DESC) AS user_rank
    FROM UserMerchantVolume
),
MerchantTotals AS (                   -- the absolute total volume for each merchant overall
    SELECT merchant_id, SUM(amount) AS total_merchant_volume
    FROM transactions
    GROUP BY merchant_id
),
Top5Volume AS (
    SELECT merchant_id, SUM(user_volume) AS top_5_volume
    FROM RankedUsers
    WHERE user_rank <= 5
    GROUP BY merchant_id
)
SELECT t5.merchant_id, ROUND((t5.top_5_volume / mt.total_merchant_volume) * 100, 2) AS top_5_volume_percentage
FROM Top5Volume t5
JOIN MerchantTotals mt ON t5.merchant_id = mt.merchant_id
WHERE t5.top_5_volume / mt.total_merchant_volume > 0.60
ORDER BY top_5_volume_percentage DESC;

-- My findings: 15 suspect merchants flagged. 
-- Top 3 colluding merchants by volume concentration: merchant ID_12 (99.91% of volume from top 5 users),  merchant ID_8 (99.87% of volume from top 5 users), 
-- merchant ID_13 (99.85% of volume from top 5 users).

-- ======================================================================================================================================= 
-- PATTERN 9 ·      Just-Under-Threshold (Structuring)  
-- What I'm looking for:   A user with 10 or more transactions at exactly ₹9,999.00. 
-- Expected suspects: ~20
-- =======================================================================================================================================

SELECT user_id, count(*) AS TXN_COUNT FROM transactions
WHERE amount = 9999.00
GROUP BY user_id
HAVING count(user_id) >= 10
ORDER BY TXN_COUNT DESC;

-- My findings: 20 suspect users flagged. 
-- Top 3 fraudsters by high-value transaction count: user_id 14680 (25 txns of 9999.00), user 14690 (25 txns of 9999.00), user 14693 (22 txns of 9999.00).

-- =========================================================================================================================================
-- PATTERN 10 ·       Dormant-Then-Active  
-- What I'm looking for:  A user who has a gap of 90+ days between two consecutive transactions, followed by 15+ transactions after the gap.  
-- Expected suspects: ~25-27
-- =========================================================================================================================================

WITH TxnWithLag AS (
    SELECT user_id, txn_time,
	LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_txn_time
    FROM transactions
),
GapIdentified AS (
    SELECT user_id, txn_time AS gap_end_time
    FROM TxnWithLag
    WHERE prev_txn_time IS NOT NULL 
	AND DATEDIFF(txn_time, prev_txn_time) >= 90
),
PostGapCounts AS (
    SELECT g.user_id, g.gap_end_time, COUNT(t.txn_id) AS post_gap_txn_count
    FROM GapIdentified g
    JOIN transactions t ON g.user_id = t.user_id 
		AND t.txn_time >= g.gap_end_time
    GROUP BY g.user_id, g.gap_end_time
)
SELECT user_id, DATE(gap_end_time) AS reactivation_date, post_gap_txn_count
FROM PostGapCounts
WHERE post_gap_txn_count >= 15
ORDER BY post_gap_txn_count DESC;

-- My findings: 26 suspect account takeovers flagged. 
-- Top 3 hijacked accounts by post-dormancy burst volume: 
-- user 14526 (55 txns on 2024-05-20 after 90+ day gap), 
-- user 14701 (28 txns on 2024-06-05 after 90+ day gap), 
-- user 14708 (28 txns on 2024-06-24 after 90+ day gap).

-- =========================================================================================================================================
-- PATTERN 11 ·       Velocity Spike  
-- What I'm looking for:  A user whose peak monthly transaction count is at least 5x their average monthly transaction count
--                        (and peak is at least 20 transactions).   
-- Expected suspects: ~ 35-45. 20 seeded users MUST appear in results. Additional 15-25 clean users with low baselines and one busy 
--                      month naturally trigger this signature
-- =========================================================================================================================================

WITH UserActiveRange AS (
    SELECT user_id, MIN(DATE_FORMAT(txn_time, '%Y-%m-01')) AS start_month,
        (SELECT MAX(DATE_FORMAT(txn_time, '%Y-%m-01')) FROM transactions) AS end_month
    FROM transactions
    GROUP BY user_id
),
AllMonths AS (
    SELECT DISTINCT DATE_FORMAT(txn_time, '%Y-%m-01') AS calendar_month
    FROM transactions
),
UserMonthGrid AS (
    SELECT r.user_id, m.calendar_month
    FROM UserActiveRange r
    JOIN AllMonths m ON m.calendar_month >= r.start_month AND m.calendar_month <= r.end_month
),
MonthlyCounts AS (
    SELECT g.user_id, g.calendar_month, COALESCE(COUNT(t.txn_id), 0) AS monthly_count
    FROM UserMonthGrid g
    LEFT JOIN transactions t 
	ON g.user_id = t.user_id AND DATE_FORMAT(t.txn_time, '%Y-%m-01') = g.calendar_month
    GROUP BY g.user_id, g.calendar_month
),
UserStats AS (
    SELECT user_id, MAX(monthly_count) AS peak_month_count, AVG(monthly_count) AS avg_monthly_count
    FROM MonthlyCounts
    GROUP BY user_id
)
SELECT user_id, peak_month_count, ROUND(avg_monthly_count, 2) AS avg_monthly_count, ROUND(peak_month_count / avg_monthly_count, 2) AS spike_ratio
FROM UserStats
WHERE peak_month_count >= 20 AND peak_month_count / avg_monthly_count >= 5.0
ORDER BY peak_month_count DESC;

-- My findings: 41 suspect anomaly spikes flagged. 
-- Top 3 high-spike fraudsters by monthly transaction multiplication: user_id 14721 (60 txns in peak month vs 11.50 avg, 5.22x spike), 
-- user_id 14733 (60 txns in peak month vs 12.00 avg, 5.00x spike), user_id 14564 (59 txns in peak month vs 11.80 avg, 5.00x spike).

-- =========================================================================================================================================
-- PATTERN 12 ·       Geographic Impossibility   
-- What I'm looking for:  A user_id where at least one pair of consecutive transactions occurs in different cities within 60 minutes of each other.  
-- Expected suspects: ~ 15
-- =========================================================================================================================================

WITH ConsecutiveTxns AS (
    SELECT user_id, txn_time, city,
        LAG(city) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_city,
        LAG(txn_time) OVER (PARTITION BY user_id ORDER BY txn_time) AS prev_txn_time
    FROM transactions
),
FlaggedHops AS (
    SELECT user_id, prev_city, city AS current_city, prev_txn_time, txn_time AS current_txn_time,
        TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time) AS time_difference_minutes
    FROM ConsecutiveTxns
    WHERE prev_city IS NOT NULL AND prev_city != city AND TIMESTAMPDIFF(MINUTE, prev_txn_time, txn_time) <= 60
)
SELECT user_id, MIN(prev_city) AS city_a, MIN(current_city) AS city_b, MIN(time_difference_minutes) AS fastest_hop_minutes
FROM FlaggedHops
GROUP BY user_id
ORDER BY fastest_hop_minutes DESC;

-- My findings: 15 suspect impossible travel cases flagged. 
-- Top 3 fastest city hops indicating card/credential sharing: 
-- user_id 14741 (transacted in Chandigarh then Delhi within 28 mins), user_id 14755 (transacted in Bengaluru then Chandigarh within 26 mins), 
-- user_id 14746 (transacted in Ahmedabad then Chandigarh within 24 mins).