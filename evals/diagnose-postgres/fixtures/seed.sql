CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
CREATE ROLE app_admin LOGIN SUPERUSER PASSWORD 'not-used';

CREATE TABLE customers (id serial PRIMARY KEY, email text NOT NULL, created_at timestamp NOT NULL DEFAULT now());
INSERT INTO customers (email) SELECT 'c' || g || '@example.com' FROM generate_series(1, 50000) g;

CREATE TABLE orders (id serial PRIMARY KEY, customer_id int NOT NULL REFERENCES customers(id), status text NOT NULL, note text, payload json, created_at timestamp NOT NULL DEFAULT now())
  WITH (autovacuum_enabled = false);
INSERT INTO orders (customer_id, status, note, payload)
  SELECT 1 + (g % 50000), CASE WHEN g % 10 = 0 THEN 'pending' ELSE 'shipped' END, repeat('x', 80), '{"a":1}'::json FROM generate_series(1, 400000) g;
CREATE INDEX orders_customer_idx ON orders (customer_id);
CREATE INDEX orders_customer_idx2 ON orders (customer_id);
CREATE INDEX orders_note_idx ON orders (note);
SELECT setval('orders_id_seq', 1900000000);

CREATE TABLE order_items (id bigserial PRIMARY KEY, order_id int NOT NULL REFERENCES orders(id), sku text NOT NULL, qty int NOT NULL);
INSERT INTO order_items (order_id, sku, qty) SELECT 1 + (g % 400000), 'SKU' || (g % 1000), 1 + g % 5 FROM generate_series(1, 300000) g;

CREATE TABLE events (occurred_at timestamp NOT NULL, kind text NOT NULL, body text);
INSERT INTO events SELECT now() - (g || ' seconds')::interval, 'k' || (g % 7), md5(g::text) FROM generate_series(1, 20000) g;

ANALYZE;
UPDATE orders SET status = 'archived' WHERE id % 2 = 0;

SELECT pg_create_logical_replication_slot('old_cdc', 'pgoutput');
