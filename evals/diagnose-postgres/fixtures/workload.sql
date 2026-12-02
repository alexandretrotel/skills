SELECT count(*) FROM orders WHERE status = 'pending';
SELECT count(*) FROM order_items WHERE sku = 'SKU42';
SELECT * FROM orders WHERE customer_id = 42;
SELECT c.email, count(*) FROM customers c JOIN orders o ON o.customer_id = c.id GROUP BY 1 ORDER BY 2 DESC LIMIT 10;
