
# 1. Revenue category by product type
select max(amount)as maxx,min(amount)as minn
from sales;
with cte1 as (
select s.pid,p.product,p.category,
		case when amount between 0 and 10000 then 'within_10_k'
         when amount between 10001 and 20000 then 'within_20_k'
			else 'above_20_k'
        end as category_wise_amount
        
from sales s join products p on p.pid=s.pid)


select category_wise_amount,count(*),
		count(*)/(select count(*) from cte1) * 100 as percent_count
from cte1 
group by category_wise_amount;



# 2. Day wise yearly sales


select year(saledate),dayname(saledate) as Day,sum(amount) as Day_wise_sales
from sales
group by year(saledate),dayname(saledate)
order by year(saledate),dayname(saledate);

# 3. Date wise yearly sales

select year(saledate),day(saledate) ,sum(amount)
from sales
group by year(saledate),day(saledate)
order by year(saledate),day(saledate);


# 4. Pivot day name wise yearly sales 

select  dayname(saledate) as Day_name,
		sum(case when year(saledate) = 2021 then amount else null end) as '2021',
		sum(case when year(saledate) = 2022 then amount else null end) as '2022'
from sales
group by dayname(saledate);



# 5. yearly sales gap ::
with cte1 as (
select 
		# sum(amount) as total_sales_by_year
	sum(case when year(saledate)=2021 then amount else null end) as PY_sales,
	sum(case when year(saledate)=2022 then amount else null end) as CY_sales
from sales)

select py_sales,cy_sales,(cy_sales - py_sales)/1 *100 as sales_gap_percent 
from cte1;




# 6. highest sales month

select monthname(saledate) as month, sum(amount) as total_sales
from sales
group by monthname(saledate) 
order by sum(amount) desc
limit 1 ;



# 7. geography wise sales
with cte1 as(
select g.geo ,sum(s.amount) as total_sales
from geo g join sales s on s.geoid =g.geoid
group by 1 order by 2 desc)

# 8. geography wise greater than average sales
select *
from cte1 
where total_sales > (select avg(total_sales) from cte1);




# 9. Product wise top 10 customers


select p.product, avg(s.amount/s.customers)  as avg_sales_per_customer
from sales s
join products p on p.pid = s.pid
group by p.product order by avg_sales_per_customer desc
limit 10;


with cte1 as 
(select p.product,sum(amount),sum(customers), avg(amount/customers) as avg_sales_Customer,
		DENSE_RANK() Over(order by avg(amount/customers) desc) as rnk

from sales s
join products p on p.pid = s.pid
group by p.product)

select * from cte1
where rnk <=10;

# 10. select * from geo;

# 11. category and geography wise total sales
select p.Category,g.geo,sum(s.amount)as total_sales from sales s
join products p on p.pid = s.pid
join geo g on g.GeoId= s.GeoID
group by 1,2
order by 3 desc;



# 12. RUnning total in a year 

select monthname(saledate) as month,
		sum(amount) as month_wise_sales,
		sum(sum(amount)) over (ORDER BY  monthname(saledate)) as running_total
from sales
group by monthname(saledate);



# 13. RUnning total in a month 

select saledate as day,
		sum(amount) as within_month_sales,
		sum(sum(amount)) over (ORDER BY  day(saledate)) as running_total
from sales
where month(saledate)=1
group by saledate;

with cte1 as (
select saledate,sum(amount)as total_sales_by_day,
sum(sum(amount)) over (order by saledate ) as running_total
from sales 
where month(saledate) = 1
group by 1)


# 14. precent change in running total
select  day(saledate) as day,((running_total-total_sales_by_day) / total_sales_by_day)*100 as percent_Change
from cte1
order by percent_Change desc;




# 15. Total sales by day with running total, previous day sales and current day sales

with cte1 as (
select saledate,sum(amount)as total_sales_by_day,
sum(sum(amount)) over (order by saledate ) as running_total
from sales 
where month(saledate) = 1
group by 1)
SELECT *,
		lag(running_total) over (order by saledate) as Previous_day_sales,
        (running_total-lag(running_total) over (order by saledate)) as current_day_sales
from cte1;


# 16. product wise profit per box 
# p.product , p.cost_per_box sum(s.amount/s.boxes)
with cte1 as(
select p.product,
		sum(s.amount) as revenue,
        sum(p.Cost_per_box*s.boxes) as total_cost,
        count(s.boxes) as total_boxes_product_wise
from sales s join products p on p.pid = s.pid
group by p.product)

select *,
		(revenue - total_cost) as total_profit,
        round((revenue - total_cost) / total_boxes_product_wise,2) as product_wise_profit_perBOX
from cte1;


# with cte1 as (
# select p.product,
# s.amount/s.Boxes as rev_per_box,
# p.Cost_per_box  as cost_per_boxxx
# from sales s 
# join products p on p.pid = s.pid)


# select  product,
# 		rev_per_box,
# 		cost_per_boxxx,
# 		round((rev_per_box-cost_per_boxxx),2) as profit_per_box
# from cte1;

with cte1 as (
select p.product,
s.amount/s.Boxes as rev_per_box,
p.Cost_per_box  as cost_per_boxxx
from sales s 
join products p on p.pid = s.pid)


select product,	
		sum(rev_per_box),
        round(sum(cost_per_boxxx),2),
        round(sum(rev_per_box)-round(sum(cost_per_boxxx),2),2) as profit_per_box
from cte1
group by product;















# 17. highest selling prod, prod category wise
# p.category,p.pid,p.product
with cte1 as ( 
select p.category ,p.product,
		DENSE_RANK() over(partition by p.category order by sum(s.boxes) desc) as rank_num ,
        sum(s.boxes) AS TOTAL_boxes_sold
from sales s
join products p on p.pid = s.pid
group by p.product ,p.category )

select *
from cte1 
where rank_num = 1;


# 18. lowset selling prod, prod category wise
# p.category,p.pid,p.product
with cte1 as
(select p.category ,p.product,
        sum(s.boxes) AS TOTAL_boxes_sold,
        LAST_VALUE(sum(s.boxes))over(partition by category order by sum(s.boxes)asc) as lowest_selling,
        DENSE_RANK() over(partition by p.category order by sum(s.boxes) asc) as rank_num
from sales s
join products p on p.pid = s.pid
group by p.product ,p.category )
select *
from cte1 
where rank_num = 1;

