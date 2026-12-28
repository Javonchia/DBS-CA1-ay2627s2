-- Review and comment tables. Run after CreateDbTable.sql and SeedData.sql.
-- Re-running this file removes all existing reviews and comments.

DROP TABLE IF EXISTS public.comment;
DROP TABLE IF EXISTS public.review;

CREATE TABLE public.review (
    id          SERIAL PRIMARY KEY,
    member_id   INTEGER NOT NULL,
    product_id  INTEGER NOT NULL,
    rating      SMALLINT NOT NULL,
    review_text VARCHAR(1000) NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT LOCALTIMESTAMP,
    updated_at  TIMESTAMP NOT NULL DEFAULT LOCALTIMESTAMP,

    CONSTRAINT fk_review_member  FOREIGN KEY (member_id)  REFERENCES public.member(id),
    CONSTRAINT fk_review_product FOREIGN KEY (product_id) REFERENCES public.product(id),
    -- One review per member per product, even if it was ordered many times
    CONSTRAINT uq_review_member_product UNIQUE (member_id, product_id),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_review_text   CHECK (BTRIM(review_text) <> '')
);

CREATE TABLE public.comment (
    id                SERIAL PRIMARY KEY,
    review_id         INTEGER NOT NULL,
    member_id         INTEGER NOT NULL,
    parent_comment_id INTEGER,                 -- NULL = top-level comment
    comment_text      VARCHAR(500),            -- NULL once soft-deleted
    created_at        TIMESTAMP NOT NULL DEFAULT LOCALTIMESTAMP,
    deleted_at        TIMESTAMP,

    CONSTRAINT fk_comment_review FOREIGN KEY (review_id)
        REFERENCES public.review(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_member FOREIGN KEY (member_id) REFERENCES public.member(id),
    -- Needed as the target of the composite foreign key below
    CONSTRAINT uq_comment_id_review UNIQUE (id, review_id),
    -- A reply must belong to the same review as its parent
    CONSTRAINT fk_comment_parent FOREIGN KEY (parent_comment_id, review_id)
        REFERENCES public.comment(id, review_id) ON DELETE CASCADE,
    CONSTRAINT chk_comment_text CHECK (
        (deleted_at IS NULL AND comment_text IS NOT NULL AND BTRIM(comment_text) <> '')
        OR (deleted_at IS NOT NULL AND comment_text IS NULL)
    )
);

CREATE INDEX idx_review_product ON public.review(product_id);
CREATE INDEX idx_comment_review ON public.comment(review_id);
CREATE INDEX idx_comment_parent ON public.comment(parent_comment_id);