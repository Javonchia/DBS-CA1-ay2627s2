const { query } = require("../config/database");

const createComment = (memberId, reviewId, text, parentCommentId) =>
  query("CALL public.create_comment($1, $2, $3, $4)", [memberId, reviewId, text, parentCommentId]);

const deleteComment = (memberId, commentId) =>
  query("CALL public.delete_comment($1, $2)", [memberId, commentId]);

// One database round trip for all the reviews on a page
const getComments = async (reviewIds) => {
  const result = await query(
    `SELECT c.*
     FROM unnest($1::int[]) WITH ORDINALITY AS r(review_id, review_order)
     CROSS JOIN LATERAL public.get_comments(r.review_id)
          WITH ORDINALITY AS c(id, review_id, parent_comment_id, member_id, member_username,
                               comment_text, created_at, is_deleted, depth, comment_order)
     ORDER BY r.review_order, c.comment_order`,
    [reviewIds]
  );
  return result.rows;
};

module.exports = { createComment, deleteComment, getComments };