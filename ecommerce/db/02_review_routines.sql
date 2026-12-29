
-- Review procedures and function.
-- Error codes: RV400 invalid input, RV403 not allowed, RV404 not found, RV409 duplicate.
 
CREATE OR REPLACE PROCEDURE public.create_review(
    p_member_id   INTEGER,
    p_product_id  INTEGER,
    p_rating      INTEGER,
    p_review_text TEXT
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.' USING ERRCODE = 'RV404';
    END IF;
    IF p_product_id IS NULL THEN
        RAISE EXCEPTION 'Product ID is required.' USING ERRCODE = 'RV400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM product WHERE id = p_product_id) THEN
        RAISE EXCEPTION 'Product % does not exist.', p_product_id USING ERRCODE = 'RV404';
    END IF;
    IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number from 1 to 5.' USING ERRCODE = 'RV400';
    END IF;
    IF p_review_text IS NULL OR BTRIM(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text is required.' USING ERRCODE = 'RV400';
    END IF;
    IF LENGTH(BTRIM(p_review_text)) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot exceed 1000 characters.' USING ERRCODE = 'RV400';
    END IF;
    IF NOT EXISTS (
        SELECT 1
        FROM sale_order so
        JOIN sale_order_item soi ON soi.sale_order_id = so.id
        WHERE so.member_id = p_member_id
          AND soi.product_id = p_product_id
          AND so.status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'You can only review a product from a completed order.'
            USING ERRCODE = 'RV403';
    END IF;
 
    INSERT INTO review (member_id, product_id, rating, review_text)
    VALUES (p_member_id, p_product_id, p_rating, BTRIM(p_review_text));
EXCEPTION
    WHEN unique_violation THEN
        RAISE EXCEPTION 'You have already reviewed this product.' USING ERRCODE = 'RV409';
END;
$$;
 
CREATE OR REPLACE PROCEDURE public.update_review(
    p_member_id   INTEGER,
    p_review_id   INTEGER,
    p_rating      INTEGER,
    p_review_text TEXT
)
LANGUAGE plpgsql AS $$
DECLARE
    v_owner INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.' USING ERRCODE = 'RV400';
    END IF;
 
    SELECT member_id INTO v_owner FROM review WHERE id = p_review_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only update your own review.' USING ERRCODE = 'RV403';
    END IF;
    IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
        RAISE EXCEPTION 'Rating must be a whole number from 1 to 5.' USING ERRCODE = 'RV400';
    END IF;
    IF p_review_text IS NULL OR BTRIM(p_review_text) = '' THEN
        RAISE EXCEPTION 'Review text is required.' USING ERRCODE = 'RV400';
    END IF;
    IF LENGTH(BTRIM(p_review_text)) > 1000 THEN
        RAISE EXCEPTION 'Review text cannot exceed 1000 characters.' USING ERRCODE = 'RV400';
    END IF;
 
    UPDATE review
    SET rating = p_rating,
        review_text = BTRIM(p_review_text),
        updated_at = LOCALTIMESTAMP
    WHERE id = p_review_id;
END;
$$;
 
CREATE OR REPLACE PROCEDURE public.delete_review(
    p_member_id INTEGER,
    p_review_id INTEGER
)
LANGUAGE plpgsql AS $$
DECLARE
    v_owner INTEGER;
BEGIN
    IF p_review_id IS NULL THEN
        RAISE EXCEPTION 'Review ID is required.' USING ERRCODE = 'RV400';
    END IF;
 
    SELECT member_id INTO v_owner FROM review WHERE id = p_review_id FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review % does not exist.', p_review_id USING ERRCODE = 'RV404';
    END IF;
    IF v_owner IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only delete your own review.' USING ERRCODE = 'RV403';
    END IF;
 
    -- All comments on the review are removed by ON DELETE CASCADE
    DELETE FROM review WHERE id = p_review_id;
END;
$$;
 
CREATE OR REPLACE FUNCTION public.get_reviews(p_member_id INTEGER)
RETURNS TABLE (
    id           INTEGER,
    product_id   INTEGER,
    product_name VARCHAR,
    rating       SMALLINT,
    review_text  VARCHAR,
    created_at   TIMESTAMP,
    updated_at   TIMESTAMP
)
LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM member m WHERE m.id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.' USING ERRCODE = 'RV404';
    END IF;
 
    RETURN QUERY
    SELECT r.id, r.product_id, p.name, r.rating, r.review_text, r.created_at, r.updated_at
    FROM review r
    JOIN product p ON p.id = r.product_id
    WHERE r.member_id = p_member_id
    ORDER BY r.id DESC;
END;
$$;
 