-- One-time setup: create the sales table and load week 1 (30 Nov – 6 Dec 2026)

drop table if exists sales;

create table sales
(
bill_no varchar(10),
bill_date date,
order_type varchar(20),
item_name varchar(50),
qty int,
net_total numeric(10,2),
payment_mode varchar(20),
transaction_status varchar(20)
);

-- Change this path to where you saved the CSV files
copy sales (bill_no,bill_date,order_type,item_name,qty,net_total,payment_mode,transaction_status) 
from 'D:\LAZARUS\Portfolio Projects\Dragon and Spice AI Automation\data\weekly_sales_2026-12-06.csv'
csv header;
