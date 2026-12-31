# Data

This folder holds the full SQL dump that powers every query in this repository.

## Files

- `new_wheels_project_dumpfile.sql` — Full warehouse dump (four tables: `customer_t`, `order_t`, `product_t`, `shipper_t`). Load this once into MySQL 8.x to fill the `new_wheels` database used by the queries in `../sql/`. The dump does not create the database itself.

## How to load (MySQL)

```bash
mysql -u root -p -e "CREATE DATABASE new_wheels"
mysql -u root -p new_wheels < new_wheels_project_dumpfile.sql
```

After loading, point at the `new_wheels` database and run `../sql/New_Wheels_Solution_Queries.sql`.

## SQLite

The dump is in MySQL format and does not load directly into SQLite. Where the four tables already exist (as in the SQL Playground), the ten solution queries run on SQLite: remove the `USE` line and use the commented `julianday()` form for Q10.

## Schema

See [`../docs/schema.md`](../docs/schema.md) and `../docs/new_wheels_sales_data_dictionary.txt` for the relational schema and the column-level definitions.
