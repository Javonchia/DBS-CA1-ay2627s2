const commentModel = require("../models/commentModel");
const handleDbError = require("../utils/handleDbError");

const create = async (req, res) => {
  const { reviewId, commentText, parentCommentId } = req.body;
  try {
    await commentModel.createComment(req.user.id, reviewId, commentText, parentCommentId || null);
    res.status(201).json({ success: true, message: "Comment added." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const remove = async (req, res) => {
  const { commentId } = req.body;
  try {
    await commentModel.deleteComment(req.user.id, commentId);
    res.json({ success: true, message: "Comment deleted." });
  } catch (err) {
    handleDbError(res, err);
  }
};

module.exports = { create, remove };