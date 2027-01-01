-- Admin dashboard: filtering, grouping, aggregation and sorting all happen here.
-- Every parameter is optional. Cancelled orders are left out of all totals,
-- but still appear as rows in the ungrouped view.
-- group by: none, product, category, member, gender, age_group, month
-- sort by : order_date, total_amount, quantity, order_count, customer_name, status, group_label

CREATE OR REPLACE FUNCTION public.get_sale_order_summary(
    p_start_date   DATE    DEFAULT NULL,
    p_end_date     DATE    DEFAULT NULL,
    p_product_type TEXT    DEFAULT NULL,
    p_gender       TEXT    DEFAULT NULL,
    p_status       TEXT    DEFAULT NULL,
    p_age_group    TEXT    DEFAULT NULL,
    p_group_by     TEXT    DEFAULT 'none',
    p_sort_by      TEXT    DEFAULT 'order_date',
    p_limit        INTEGER DEFAULT NULL
)
RETURNS TABLE (
    group_label       TEXT,
    order_id          INTEGER,
    order_datetime    TIMESTAMP,
    customer_name     TEXT,
    gender            TEXT,
    age_group         TEXT,
    product_name      TEXT,
    product_type      TEXT,
    unit_price        NUMERIC,
    status            TEXT,
    quantity          NUMERIC,
    total_amount      NUMERIC,
    order_count       BIGINT,
    customer_count    BIGINT,
    avg_order_value   NUMERIC,
    summary_orders    BIGINT,
    summary_customers BIGINT,
    summary_revenue   NUMERIC,
    summary_avg_order NUMERIC
)
LANGUAGE plpgsql STABLE AS $$
#variable_conflict use_column
DECLARE
    v_group TEXT := COALESCE(NULLIF(p_group_by, ''), 'none');
    v_sort  TEXT := COALESCE(NULLIF(p_sort_by, ''), 'order_date');
BEGIN
    IF p_start_date > p_end_date THEN
        RAISE EXCEPTION 'Start date cannot be after end date.' USING ERRCODE = 'RV400';
    END IF;
    IF v_group NOT IN ('none', 'product', 'category', 'member', 'gender', 'age_group', 'month') THEN
        RAISE EXCEPTION 'Invalid group by option.' USING ERRCODE = 'RV400';
    END IF;
    IF v_sort NOT IN ('order_date', 'total_amount', 'quantity', 'order_count',
                      'customer_name', 'status', 'group_label') THEN
        RAISE EXCEPTION 'Invalid sort option.' USING ERRCODE = 'RV400';
    END IF;
    IF NULLIF(p_gender, '') NOT IN ('M', 'F') THEN
        RAISE EXCEPTION 'Invalid gender.' USING ERRCODE = 'RV400';
    END IF;
    IF NULLIF(p_status, '') NOT IN ('COMPLETED', 'PACKING', 'CANCELLED') THEN
        RAISE EXCEPTION 'Invalid order status.' USING ERRCODE = 'RV400';
    END IF;
    IF NULLIF(p_age_group, '') NOT IN ('Under 25', '25-34', '35-44', '45 and above') THEN
        RAISE EXCEPTION 'Invalid age group.' USING ERRCODE = 'RV400';
    END IF;
    IF p_limit < 1 THEN
        RAISE EXCEPTION 'Limit must be at least 1.' USING ERRCODE = 'RV400';
    END IF;

    RETURN QUERY
    WITH joined AS (
        SELECT soi.id AS item_id, so.id AS order_id, so.order_datetime, so.status::TEXT AS status,
               m.id AS member_id, m.username::TEXT AS username,
               CASE m.gender WHEN 'M' THEN 'Male' WHEN 'F' THEN 'Female' END AS gender,
               m.gender AS gender_code,
               DATE_PART('year', AGE(so.order_datetime::DATE, m.dob)) AS age,
               p.id AS product_id, p.name::TEXT AS product_name, p.product_type::TEXT AS product_type,
               p.unit_price, soi.quantity,
               soi.quantity * p.unit_price AS amount,
               so.status IS DISTINCT FROM 'CANCELLED' AS is_sale
        FROM sale_order so
        JOIN sale_order_item soi ON soi.sale_order_id = so.id
        JOIN product p ON p.id = soi.product_id
        JOIN member m ON m.id = so.member_id
    ),
    aged AS (
        SELECT j.*,
               CASE WHEN j.age < 25 THEN 'Under 25'
                    WHEN j.age < 35 THEN '25-34'
                    WHEN j.age < 45 THEN '35-44'
                    ELSE '45 and above' END AS age_group
        FROM joined j
    ),
    filtered AS (
        SELECT a.*
        FROM aged a
        WHERE (p_start_date IS NULL OR a.order_datetime >= p_start_date)
          AND (p_end_date IS NULL OR a.order_datetime < p_end_date + 1)
          AND (NULLIF(p_product_type, '') IS NULL OR a.product_type = p_product_type)
          AND (NULLIF(p_gender, '') IS NULL OR a.gender_code = p_gender)
          AND (NULLIF(p_status, '') IS NULL OR a.status = p_status)
          AND (NULLIF(p_age_group, '') IS NULL OR a.age_group = p_age_group)
    ),
    keyed AS (
        SELECT f.*,
               CASE v_group
                    WHEN 'none'      THEN f.item_id::TEXT
                    WHEN 'product'   THEN f.product_id::TEXT
                    WHEN 'category'  THEN f.product_type
                    WHEN 'member'    THEN f.member_id::TEXT
                    WHEN 'gender'    THEN f.gender
                    WHEN 'age_group' THEN f.age_group
                    WHEN 'month'     THEN TO_CHAR(f.order_datetime, 'YYYY-MM')
               END AS group_key,
               CASE v_group
                    WHEN 'product'   THEN f.product_name
                    WHEN 'category'  THEN f.product_type
                    WHEN 'member'    THEN f.username
                    WHEN 'gender'    THEN f.gender
                    WHEN 'age_group' THEN f.age_group
                    WHEN 'month'     THEN TO_CHAR(f.order_datetime, 'YYYY-MM')
               END AS label
        FROM filtered f
    ),
    grouped AS (
        SELECT k.label AS group_label,
               -- Detail columns only make sense when each group is one order line
               CASE WHEN v_group = 'none' THEN MAX(k.order_id) END AS order_id,
               CASE WHEN v_group = 'none' THEN MAX(k.order_datetime) END AS order_datetime,
               CASE WHEN v_group = 'none' THEN MAX(k.username) END AS customer_name,
               CASE WHEN v_group = 'none' THEN MAX(k.gender) END AS gender,
               CASE WHEN v_group = 'none' THEN MAX(k.age_group) END AS age_group,
               CASE WHEN v_group = 'none' THEN MAX(k.product_name) END AS product_name,
               CASE WHEN v_group = 'none' THEN MAX(k.product_type) END AS product_type,
               CASE WHEN v_group = 'none' THEN MAX(k.unit_price) END AS unit_price,
               CASE WHEN v_group = 'none' THEN MAX(k.status) END AS status,
               COALESCE(SUM(k.quantity) FILTER (WHERE k.is_sale OR v_group = 'none'), 0) AS quantity,
               COALESCE(SUM(k.amount) FILTER (WHERE k.is_sale OR v_group = 'none'), 0) AS total_amount,
               COUNT(DISTINCT k.order_id) FILTER (WHERE k.is_sale) AS order_count,
               COUNT(DISTINCT k.member_id) FILTER (WHERE k.is_sale) AS customer_count,
               ROUND(SUM(k.amount) FILTER (WHERE k.is_sale)
                     / NULLIF(COUNT(DISTINCT k.order_id) FILTER (WHERE k.is_sale), 0), 2) AS avg_order_value
        FROM keyed k
        GROUP BY k.group_key, k.label
    ),
    totals AS (
        SELECT COUNT(DISTINCT f.order_id) FILTER (WHERE f.is_sale) AS summary_orders,
               COUNT(DISTINCT f.member_id) FILTER (WHERE f.is_sale) AS summary_customers,
               COALESCE(SUM(f.amount) FILTER (WHERE f.is_sale), 0) AS summary_revenue
        FROM filtered f
    )
    SELECT g.group_label, g.order_id, g.order_datetime, g.customer_name, g.gender, g.age_group,
           g.product_name, g.product_type, g.unit_price, g.status, g.quantity, g.total_amount,
           g.order_count, g.customer_count, g.avg_order_value,
           t.summary_orders, t.summary_customers, t.summary_revenue,
           COALESCE(ROUND(t.summary_revenue / NULLIF(t.summary_orders, 0), 2), 0)
    FROM grouped g
    CROSS JOIN totals t
    ORDER BY
        CASE WHEN v_sort = 'order_date'    THEN g.order_datetime END DESC NULLS LAST,
        CASE WHEN v_sort = 'total_amount'  THEN g.total_amount END DESC,
        CASE WHEN v_sort = 'quantity'      THEN g.quantity END DESC,
        CASE WHEN v_sort = 'order_count'   THEN g.order_count END DESC,
        CASE WHEN v_sort = 'customer_name' THEN g.customer_name END,
        CASE WHEN v_sort = 'status'        THEN g.status END,
        CASE WHEN v_sort = 'group_label'   THEN g.group_label END,
        -- Tie-breakers
        g.total_amount DESC, g.group_label, g.order_id DESC
    LIMIT p_limit;
END;
$$;