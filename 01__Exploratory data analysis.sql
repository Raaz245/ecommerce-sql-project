--Rows per table

select 'customer' as table_name, count (*) as total_rows  from customers
union all
select 'geolocation', count(*) from geolocation
union all
select 'order_item', count(*) from order_items
union all 
select 'order', count(*) from orders
union all 
select 'payment', count(*) from payments
union all
select 'product_category_name_translation', count(*) from product_category_name_translation
union all
select 'product', count(*) from products
union all
select 'review', count(*) from reviews
union all 
select 'seller', count(*) from sellers;

--Date range of data

select min(order_purchase_timestamp) as first_order_date,
       max(order_purchase_timestamp) as last_order_date
from orders;

--Table structure and column

SELECT
    table_name,
    column_name,
    data_type,
    is_nullable
from information_schema.columns
where table_schema = 'public'
order by table_name, ordinal_position;


--order status distribution

select orders.order_status, count(*) total_order,
round(count(*) * 100.0 /sum(count(*))over(),2) as percentage
from orders
group by
orders.order_status 
order by total_order desc;

--payment type distribution

select payment_type, count(*) as total_transaction,
round(count(*)*100.0/sum(count(*)) over (),2) as percentage
from payments
group by payment_type
order by total_transaction desc;


--review score distribution 

select review_score, count(*) as total_reviews, 
round(count(*) * 100.0/sum(count(*))over (), 2) as percentage
from reviews group by review_score
order by review_score desc;

-- product category distribution
select product_category_name,
count(*) AS total_products,
ROUND(count(*) * 100.0 / SUM(COUNT(*)) OVER(),2) AS percentage
from products
group BY product_category_name
order BY total_products DESC;

--customer state distribution 

select customer_state, 
count(*) as total_customers,
round( count(*) * 100.0 / sum(count(*))over(),2) as percentage
from customers
group by customer_state
order by total_customers desc;

--customer city distribution

select customer_city, customer_state,
count(*) total_customers, 
round( count(*) * 100.0/ sum(count(*))over(), 2 ) as percentage
from customers
group by customer_city, customer_state
order by total_customers desc;


--product price exploration

select count(*) as total_records,
round(min(price):: numeric, 2) as minimum_price,
round(max(price)::numeric, 2) as maximum_price,
round(avg(price)::numeric, 2 ) as average_price, 
round( percentile_cont(0.5) within group (order by price)::numeric, 2) as median_price,
round(stddev(price)::numeric, 2) as standard_deeviation
from order_items;



--freight value exploration 

select count(*) as total_records,
round(min(freight_value):: numeric, 2) as minimum_freight,
round(max(freight_value)::numeric, 2) as maximum_freight,
round(avg(freight_value)::numeric, 2) as average_freight,
round (percentile_cont(0.5) within  group (order by freight_value):: numeric, 2) as median_freight,
round(stddev(freight_value):: numeric, 2) as standard_deviation from order_items;


-- payment value exploration
select count(*) as total_records,
round(min(payment_value)::numeric, 2) as minimum_payment,
round(max(payment_value):: numeric, 2) as maximum_payment,
round(avg(payment_value):: numeric, 2) as average_payment,
round( percentile_cont(0.5) within group (order by payment_value):: numeric, 2) as median_payment,
round(stddev(payment_value)::numeric, 2) as standard_deviation
from payments;

-- product weight exploration

select count(*) as total_records, 
count(product_weight_g) as non_null_records,
count(*) - count(product_weight_g) as null_records,
round(min(product_weight_g):: numeric, 2) as minimum_weight_g,
round(max(product_weight_g):: numeric, 2)as maximum_weight_g,
ROUND(AVG(product_weight_g)::NUMERIC, 2) AS average_weight_g,
ROUND(PERCENTILE_CONT(0.5)WITHIN GROUP (ORDER BY product_weight_g)::NUMERIC, 2) AS median_weight_g,
ROUND(STDDEV(product_weight_g)::NUMERIC, 2) AS standard_deviation_g
FROM products;

-- orders by year

SELECT
EXTRACT(YEAR FROM order_purchase_timestamp) AS order_year,
COUNT(*) AS total_orders
FROM orders
GROUP BY order_year
ORDER BY order_year;

--monthly order trend

SELECT
DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;

--Orders by Day of Week

SELECT
TO_CHAR(order_purchase_timestamp, 'Day') AS day_name,
EXTRACT(DOW FROM order_purchase_timestamp) AS day_number,
COUNT(*) AS total_orders
FROM orders
GROUP BY day_name, day_number
ORDER BY day_number;
