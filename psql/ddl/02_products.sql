CREATE TABLE products (
    product_id   SERIAL PRIMARY KEY,
    name         VARCHAR(255) NOT NULL,
    category     VARCHAR(100),
    price        NUMERIC(10,2) NOT NULL,
    stock        INTEGER DEFAULT 0,
    updated_at   TIMESTAMP DEFAULT NOW()
);
