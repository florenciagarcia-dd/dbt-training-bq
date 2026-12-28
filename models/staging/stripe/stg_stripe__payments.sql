select
 ID as payment_id,
 ORDERID as order_id,
 AMOUNT / 100 as amount,
 CREATED,
 PAYMENTMETHOD as payment_method,
 STATUS as payment_status

 FROM {{ source('stripe', 'payment') }}
