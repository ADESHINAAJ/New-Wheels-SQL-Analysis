# Database schema

The `new_wheels` database has four tables. The columns and types below are taken from `data/new_wheels_project_dumpfile.sql`. The dump defines primary keys but no foreign key constraints, so the relationships shown are the joins used in the queries, plus `shipper_id`.

```mermaid
erDiagram
    customer_t ||--o{ order_t : places
    product_t  ||--o{ order_t : "is ordered in"
    shipper_t  ||--o{ order_t : ships

    customer_t {
        varchar customer_id PK
        varchar customer_name
        varchar gender
        varchar job_title
        varchar phone_number
        varchar email_address
        varchar city
        varchar country
        varchar state
        varchar customer_address
        int     postal_code
        varchar credit_card_type
        bigint  credit_card_number
    }
    order_t {
        varchar order_id PK
        varchar customer_id
        int     shipper_id
        int     product_id
        int     quantity
        decimal vehicle_price
        date    order_date
        date    ship_date
        decimal discount
        varchar ship_mode
        varchar shipping
        varchar customer_feedback
        int     quarter_number
    }
    product_t {
        int     product_id PK
        varchar vehicle_maker
        varchar vehicle_model
        varchar vehicle_color
        int     vehicle_model_year
        decimal vehicle_price
    }
    shipper_t {
        int     shipper_id PK
        varchar shipper_name
        varchar shipper_contact_details
    }
```
