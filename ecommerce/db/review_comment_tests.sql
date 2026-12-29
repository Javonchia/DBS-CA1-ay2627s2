-- Run each statement on its own in pgAdmin on a fresh set of review/comment tables.
-- Member 2 = johnsmith, 3 = janetaylor, 4 = mikewong.

CALL create_review(2, 1, 5, 'Awesome');           -- works
CALL create_review(2, 1, 4, 'Again');             -- error: already reviewed
CALL create_review(2, 2, 5, 'Not bought');        -- error: no completed order
CALL create_review(2, 5, 6, 'Bad rating');        -- error: rating 1 to 5
CALL create_review(2, 5, 3, '   ');               -- error: text required
CALL create_review(2, 999, 3, 'No product');      -- error: product does not exist
SELECT * FROM get_reviews(2);                     -- note the review id

CALL update_review(3, 1, 1, 'Hijack');            -- error: not your review
CALL update_review(2, 1, 4, 'Still good');        -- works, updated_at changes

CALL create_comment(2, 1, 'My own review');       -- error: top-level on own review
CALL create_comment(3, 1, 'Is it heavy?');        -- works (comment 1)
CALL create_comment(2, 1, 'Not at all', 1);       -- works: author replies (comment 2)
CALL create_comment(2, 1, 'Me again', 2);         -- error: author replying to own comment
CALL create_comment(4, 1, 'Thanks both', 2);      -- works (comment 3)
SELECT * FROM get_comments(1);                    -- depth 0, 1, 2

CALL delete_comment(4, 1);                        -- error: not your comment
CALL delete_comment(3, 1);                        -- soft delete: has replies
SELECT * FROM get_comments(1);                    -- comment 1 shows is_deleted = true

CALL delete_review(3, 1);                         -- error: not your review
CALL delete_review(2, 1);                         -- works
SELECT * FROM comment WHERE review_id = 1;        -- 0 rows