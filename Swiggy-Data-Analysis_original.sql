/*
===============================================================================
Swiggy Restaurant Data Analysis Project
Author: Krish Bansal
Description: End-to-end analysis of restaurant data to identify market gaps,
             optimize pricing strategies, and recommend expansion locations.
Database: PostgreSQL / MySQL Compatible
===============================================================================
*/


-- ============================================================================
-- 1. DATA CLEANING & Validation
-- ============================================================================
-- Issue: Can we trust the primary key,since Swiggy claims that every restaurant has a unique id.
-- Fix: Check for the duplicate ids.
USE swiggy;
SELECT id,COUNT(*) FROM restaurants
GROUP BY id 
HAVING COUNT(*)>1;

-- Issue: Before analyzing city-wise restaurant distribution, we need to know is any restaurant missing its city?
-- Solution: Check how many rows have city null
SELECT COUNT(*)
FROM restaurants
WHERE city IS NULL;

-- Issue: Some restaurants may have rating = 0 & New.
-- Solution: Replace rating with Null.
UPDATE restaurants
SET rating = NULL
WHERE rating ='0';

-- Issue: Rating exists but rating_count = 0.
-- Solution: Set rating to Null where rating_count = 0.
UPDATE restaurants
SET rating = NULL
WHERE rating IS NOT NULL
AND rating_count = 0;




-- ============================================================================
-- 2. EXPLORATORY DATA ANALYSIS (EDA)
-- ============================================================================


-- Q1: Overview of the Market.
-- Goal: How many total restaurants and cities (Understanding the data)
SELECT 
COUNT(id) AS total_restaurants,
COUNT( DISTINCT city) AS total_cities
FROM restaurants;

-- Q2: Market Saturation
-- Goal: Identify the top 10 cities with the highest number of restaurants.
SELECT 
COUNT(name) AS restaurant_count,city 
FROM restaurants-- 6580
GROUP BY city
ORDER BY restaurant_count DESC
LIMIT 10;

-- Q3: Market Saturation
-- Goal: Finding the market share of per city.
SELECT COUNT(name) AS restaurant_count,city,
((COUNT(name)/(SELECT COUNT(id) AS total_restaurants FROM restaurants))*100) AS market_share
FROM restaurants
GROUP BY city
ORDER BY market_share DESC
LIMIT 10;


-- Q4: Market Distribution
-- Goal: Finding the total market share of the top 5 cities with most restaurants.
WITH city_count AS (
SELECT city,
     COUNT(*) AS restaurant_count
    FROM restaurants
    GROUP BY city
    ORDER BY restaurant_count DESC
    LIMIT 5
)
SELECT 
    ROUND(
        (SUM(restaurant_count) / (SELECT COUNT(*) FROM restaurants)) * 100,2) AS top_5_market_share
FROM city_count;



-- Q5: Market Behaviour
-- Goal: Finding cities having more than 100 restaurants and high avg_customer rating.
WITH avrg_rating AS(
SELECT city,
        COUNT(*) AS restaurant_count,
        ROUND(AVG(rating), 2) AS avg_rating
        FROM restaurants 
GROUP BY city)
SELECT  city,restaurant_count,avg_rating FROM avrg_rating
WHERE restaurant_count >100
GROUP BY city
ORDER BY avg_rating DESC;



-- ============================================================================
-- 3. DEEP DIVE: CUISINE & POPULARITY
-- ============================================================================


-- Q6: Most Popular Cuisines 
-- Goal: Determine which cuisines have the highest demand based on total rating counts.
SELECT 
    cuisine,
    SUM(rating_count) AS total_votes
FROM restaurants
GROUP BY cuisine
ORDER BY total_votes DESC
LIMIT 5;

-- Q7: Quality VS Quantity Matrix
-- Goal: Identify cuisines that has High Avg Rating but Lower Vote Count.
SELECT 
    cuisine,
    COUNT(id) AS restaurant_count,
    ROUND(AVG(rating), 2) AS avg_rating,
    SUM(rating_count) AS total_votes
FROM restaurants
GROUP BY cuisine
HAVING SUM(rating_count) > 1000
ORDER BY avg_rating DESC
LIMIT 5;

-- Q8: Premium Cuisines.
-- Goal: Identify cuisines that attracts High paying customers.
SELECT cuisine,
       AVG(cost) AS avg_cost
FROM restaurants
GROUP BY cuisine
ORDER BY avg_cost DESC
LIMIT 5;

-- Q9: Popular VS Loved
-- Goal: Identify cuisines that are highly popular but badly rated.
SELECT cuisine,
       SUM(rating_count) AS total_votes,
       COUNT(*) AS restaurant_count,
       AVG(rating) AS avg_rating
FROM restaurants
GROUP BY cuisine
ORDER BY total_votes DESC
LIMIT 10;



-- Q10: Which cuisine generates most revenue.
-- Goal: Finding the cuisine that generates the most revenue.
SELECT cuisine,city,
         SUM(cost*rating_count) AS revenue
FROM restaurants
GROUP BY cuisine,city
ORDER BY SUM(cost*rating_count) DESC
LIMIT 5;

         

-- ============================================================================
-- 4. ADVANCED ANALYTICS (Window Functions & CTEs)
-- ============================================================================


-- Q11: Ranking cities By average rating
-- Goal: Find the highest rated city across all the cities.
WITH ranked_cities AS(
SELECT city,
      ROUND(AVG(rating) ,2 )AS avg_rating,
       SUM(rating_count) AS total_votes
FROM restaurants
GROUP BY city
HAVING total_votes >10000
)
SELECT city,avg_rating,total_votes,RANK()
OVER(ORDER BY avg_rating DESC)  AS ranking
FROM ranked_cities;

-- Q12: Top rated restaurant per city
-- Goal: Find the single highest-rated restaurant in every city.
WITH ranked_restaurants AS(
SELECT *,
        RANK()
OVER(PARTITION BY city ORDER BY rating DESC) AS ranking
FROM restaurants
)
SELECT *
FROM ranked_restaurants
WHERE ranking=1;

-- Q13: Market Segmentation
-- Goal: Categorize restaurants into 'Budget', 'Mid-range', and 'Luxury' segments.
SELECT 
    CASE 
        WHEN cost < 300 THEN 'Budget'
        WHEN cost BETWEEN 300 AND 800 THEN 'Mid-range'
        ELSE 'Luxury' 
    END AS price_segment,
    COUNT(id) AS total_restaurants,
    ROUND(AVG(rating), 2) AS avg_rating
FROM restaurants
GROUP BY 1
ORDER BY total_restaurants DESC;




-- ============================================================================
-- 5. BUSINESS INTELLIGENCE & STRATEGY
-- ============================================================================

-- Q14: Which city is best to launch a new restaurant.
-- Goal: Finding city with less restaurants but higher rating_count.
SELECT city,
        SUM(rating_count) AS demand_volume,
        COUNT(id) AS num_of_restaurants
FROM restaurants
GROUP BY city
HAVING SUM(rating_count) >20000
AND  COUNT(id) <200
ORDER BY demand_volume DESC
LIMIT 5;
-- Business Insight: Tirupati has one of the highest demand volumes despite having significantly 
-- fewer restaurants than all the other cities. This suggests an opportunity for Swiggy to onboard 
-- additional restaurant partners in Hyderabad.


-- Q15:  The "Blue Ocean" Strategy (High Demand, Low Supply)
-- Goal: Find the best City + Cuisine combination to open a new restaurant.
SELECT 
    city,
    cuisine,
    COUNT(id) AS supply_count,
    SUM(rating_count) AS demand_volume
FROM restaurants
GROUP BY city, cuisine
HAVING COUNT(id) < 100          -- Low Competition (Few restaurants)
   AND SUM(rating_count) > 20000 -- High Demand (Lots of diners)
ORDER BY demand_volume DESC
LIMIT 5;

-- Business Insight: This query might reveal that Chennai needs more American Food spots and
-- Lucknnow needs Mughlai Food spots.


/*
===============================================================================
END OF PROJECT
Summary of Insights:
1. Bangalore is the most saturated market with 6580 restaurants and capturing 10.71% market share.
2. North Indian is the most popular, but Biryani has higher customer satisfaction.
3. Malayasian cuisine is the most premium cuisine with an average costing of  Rs.1300/-
4. Sirsa is the highest rated city with an average rating of 4.13.
5. Recommendation: Tirupati will be a good city to launch new restaurants because it has a rating_count of 38480 
with only 171 restaurants.
===============================================================================
*/