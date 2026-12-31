select
    id as payment_id,
    orderid as order_id,
    amount / 100.0 as amount_usd,
    created as created_date,
    paymentmethod as payment_method,
    status as payment_status

from {{ source("stripe", "payment") }}
