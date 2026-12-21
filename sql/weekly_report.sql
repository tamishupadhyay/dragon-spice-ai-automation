--query 1 (money related)
select
    min(bill_date) as week_start_date,
    max(bill_date) as week_end_date,
    sum(net_total) filter (where transaction_status = 'Completed') as total_sales,
    count(distinct bill_no) filter (where transaction_status = 'Completed') as completed_bills,
    sum(net_total) filter (where payment_mode = 'Cash' and transaction_status = 'Completed') as cash,
    sum(net_total) filter (where payment_mode = 'Card' and transaction_status = 'Completed') as card,
    sum(net_total) filter (where payment_mode = 'UPI' and transaction_status = 'Completed') as upi,
    sum(net_total) filter (where payment_mode = 'Online App' and transaction_status = 'Completed') as online_app,
    sum(net_total) filter (where payment_mode = 'Banking' and transaction_status = 'Completed') as banking,
    count(distinct bill_no) filter (where transaction_status = 'Cancelled') as cancelled_bills,
    sum(net_total) filter (where transaction_status = 'Cancelled') as cancelled_value,
    count(distinct bill_no) filter (where transaction_status = 'Cancelled' and payment_mode = 'Cash') as cancelled_cash_bills
from sales;

-- query 2 (food trend related)
select

    (select to_char(bill_date, 'FMDay')
     from sales
     where transaction_status = 'Completed'
     group by to_char(bill_date, 'FMDay')
     order by sum(net_total) desc
     limit 1) as busiest_day,

    (select to_char(bill_date, 'FMDay')
     from sales
     where transaction_status = 'Completed'
     group by to_char(bill_date, 'FMDay')
     order by sum(net_total) asc
     limit 1) as quietest_day,

    (select item_name
     from sales
     where transaction_status = 'Completed'
     group by item_name
     order by sum(qty) desc, item_name
     limit 1) as top_dish,

    (select item_name
     from sales
     where transaction_status = 'Completed'
     group by item_name
     order by sum(qty) asc, item_name
     limit 1) as least_sold_dish;