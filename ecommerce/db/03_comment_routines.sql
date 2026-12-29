-- Comment procedures and function.

CREATE OR REPLACE PROCEDURE public.create_comment(
    p_member_id         INTEGER,
    p_review_id         INTEGER,
    p_comment_text      TEXT,
    p_parent_comment_id INTEGER DEFAULT NULL
)
LANGUAGE plpgsql AS $$
DECLARE
    v_review_author INTEGER;
    v_parent        comment%ROWTYPE;
BEGIN
    IF p_member_id IS NULL OR NOT EXISTS (SELECT 1 FROM member WHERE id = p_member_id) THEN
        RAISE EXCEPTION 'Member not found.' USING ERRCODE = 'RV404';
    END IF;

    -- Lock the review so it cannot be deleted while the comment is added
    SELECT member_id INTO v_review_author FROM review WHERE id = p_review_id FOR SHARE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Review not found.' USING ERRCODE = 'RV404';
    END IF;

    IF p_comment_text IS NULL OR BTRIM(p_comment_text) = '' THEN
        RAISE EXCEPTION 'Comment text is required.' USING ERRCODE = 'RV400';
    END IF;
    IF LENGTH(BTRIM(p_comment_text)) > 500 THEN
        RAISE EXCEPTION 'Comment cannot exceed 500 characters.' USING ERRCODE = 'RV400';
    END IF;

    IF p_parent_comment_id IS NULL THEN
        IF p_member_id = v_review_author THEN
            RAISE EXCEPTION 'You cannot add a top-level comment on your own review.'
                USING ERRCODE = 'RV403';
        END IF;
    ELSE
        SELECT * INTO v_parent FROM comment WHERE id = p_parent_comment_id FOR UPDATE;
        IF NOT FOUND OR v_parent.review_id <> p_review_id THEN
            RAISE EXCEPTION 'The comment you are replying to is not on this review.'
                USING ERRCODE = 'RV404';
        END IF;
        IF v_parent.deleted_at IS NOT NULL THEN
            RAISE EXCEPTION 'You cannot reply to a deleted comment.' USING ERRCODE = 'RV400';
        END IF;
        IF p_member_id = v_review_author AND v_parent.member_id = p_member_id THEN
            RAISE EXCEPTION 'As the review author you can only reply to other members'' comments.'
                USING ERRCODE = 'RV403';
        END IF;
    END IF;

    INSERT INTO comment (review_id, member_id, parent_comment_id, comment_text)
    VALUES (p_review_id, p_member_id, p_parent_comment_id, BTRIM(p_comment_text));
END;
$$;

-- Returns one review's comments as a tree, parents before their replies.
CREATE OR REPLACE FUNCTION public.get_comments(p_review_id INTEGER)
RETURNS TABLE (
    id                INTEGER,
    review_id         INTEGER,
    parent_comment_id INTEGER,
    member_id         INTEGER,
    member_username   VARCHAR,
    comment_text      VARCHAR,
    created_at        TIMESTAMP,
    is_deleted        BOOLEAN,
    depth             INTEGER
)
LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM review r WHERE r.id = p_review_id) THEN
        RAISE EXCEPTION 'Review not found.' USING ERRCODE = 'RV404';
    END IF;

    RETURN QUERY
    WITH RECURSIVE tree AS (
        SELECT c.*, 0 AS lvl, ARRAY[c.id] AS path
        FROM comment c
        WHERE c.review_id = p_review_id AND c.parent_comment_id IS NULL
        UNION ALL
        SELECT c.*, t.lvl + 1, t.path || c.id
        FROM comment c
        JOIN tree t ON c.parent_comment_id = t.id
    )
    SELECT t.id, t.review_id, t.parent_comment_id,
           t.member_id,
           CASE WHEN t.deleted_at IS NULL THEN m.username END,
           t.comment_text, t.created_at,
           t.deleted_at IS NOT NULL,
           t.lvl
    FROM tree t
    JOIN member m ON m.id = t.member_id
    ORDER BY t.path;
END;
$$;

-- A comment with replies is soft-deleted, so other members' replies are kept.
-- A comment without replies is removed, along with any deleted parents left empty.
CREATE OR REPLACE PROCEDURE public.delete_comment(
    p_member_id  INTEGER,
    p_comment_id INTEGER
)
LANGUAGE plpgsql AS $$
DECLARE
    v_comment comment%ROWTYPE;
    v_parent  INTEGER;
BEGIN
    IF p_comment_id IS NULL THEN
        RAISE EXCEPTION 'Comment ID is required.' USING ERRCODE = 'RV400';
    END IF;

    SELECT * INTO v_comment FROM comment WHERE id = p_comment_id FOR UPDATE;
    IF NOT FOUND OR v_comment.deleted_at IS NOT NULL THEN
        RAISE EXCEPTION 'Comment not found.' USING ERRCODE = 'RV404';
    END IF;
    IF v_comment.member_id IS DISTINCT FROM p_member_id THEN
        RAISE EXCEPTION 'You can only delete your own comment.' USING ERRCODE = 'RV403';
    END IF;

    IF EXISTS (SELECT 1 FROM comment WHERE parent_comment_id = p_comment_id) THEN
        UPDATE comment
        SET comment_text = NULL, deleted_at = LOCALTIMESTAMP
        WHERE id = p_comment_id;
        RETURN;
    END IF;

    DELETE FROM comment WHERE id = p_comment_id;

    v_parent := v_comment.parent_comment_id;
    WHILE v_parent IS NOT NULL LOOP
        DELETE FROM comment c
        WHERE c.id = v_parent
          AND c.deleted_at IS NOT NULL
          AND NOT EXISTS (SELECT 1 FROM comment child WHERE child.parent_comment_id = c.id)
        RETURNING c.parent_comment_id INTO v_parent;
        IF NOT FOUND THEN
            v_parent := NULL;
        END IF;
    END LOOP;
END;
$$;