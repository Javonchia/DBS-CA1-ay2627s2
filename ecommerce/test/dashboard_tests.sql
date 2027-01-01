-- Top 5 products by quantity sold
SELECT group_label, quantity, total_amount FROM get_sale_order_summary(p_group_by => 'product', p_sort_by => 'quantity', p_limit => 5);
-- Spending and average order value per age group, female members only
SELECT group_label, order_count, total_amount, avg_order_value FROM get_sale_order_summary(p_gender => 'F', p_group_by => 'age_group', p_sort_by => 'total_amount');
-- Date range + status filter, detail view
SELECT order_id, customer_name, product_name, quantity, total_amount FROM get_sale_order_summary(p_start_date => '2025-01-01', p_end_date => '2025-01-08', p_status => 'COMPLETED');
-- Should raise: Start date cannot be after end date.
SELECT * FROM get_sale_order_summary(p_start_date => '2025-02-01', p_end_date => '2025-01-01');