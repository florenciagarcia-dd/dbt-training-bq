-- with statement
with
    orders as (select * from {{ ref("stg_jaffle_shop__orders") }}),

    customers as (select * from {{ ref("stg_jaffle_shop__customers") }}),

    payment as (select * from {{ ref("stg_stripe__payments") }}),

    -- import CTEs
    done_payments as (
        select
            order_id,
            max(created_date) as payment_finalized_date,
            sum(amount_usd) as total_amount_paid
        from payment
        where payment_status <> 'fail'
        group by 1
    ),

    paid_orders as (
        select
            orders.order_id,
            orders.customer_id,
            orders.order_placed_at,
            orders.order_status,

            done_payments.total_amount_paid,
            done_payments.payment_finalized_date,

            customers.first_name as customer_first_name,
            customers.last_name as customer_last_name
        from orders
        left join done_payments on orders.order_id = done_payments.order_id
        left join customers on orders.customer_id = customers.customer_id
        order by customer_id
    ),

    -- final CTE
    final as (
        select
            p.order_id,
            p.customer_id,
            p.order_placed_at,
            p.order_status,
            p.total_amount_paid,
            p.payment_finalized_date,
            p.customer_first_name,
            p.customer_last_name,

            row_number() over (order by p.order_id) as transaction_seq,
            row_number() over (
                partition by p.customer_id order by p.order_id
            ) as customer_sales_seq,

            case
                when
                    (
                        rank() over (
                            partition by p.customer_id
                            order by p.order_placed_at, p.order_id
                        )
                        = 1
                    )
                then 'new'
                else 'return'
            end as nvsr,

            sum(p.total_amount_paid) over (
                partition by p.customer_id
                order by p.order_placed_at
            ) as customer_lifetime_value,

            min(p.order_placed_at) over (partition by p.customer_id) as fdos
        from paid_orders p
        order by customer_id, order_id

    )

-- simple select statement
select *
from final
