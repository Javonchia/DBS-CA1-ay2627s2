const reviewModel = require("../models/reviewModel");
const handleDbError = require("../utils/handleDbError");

// The member id always comes from the verified token, never from the request body.

const create = async (req, res) => {
  const { productId, rating, reviewText } = req.body;
  try {
    await reviewModel.createReview(req.user.id, productId, rating, reviewText);
    res.status(201).json({ success: true, message: "Review created." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const update = async (req, res) => {
  const { reviewId, rating, reviewText } = req.body;
  try {
    await reviewModel.updateReview(req.user.id, reviewId, rating, reviewText);
    res.json({ success: true, message: "Review updated." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const remove = async (req, res) => {
  const { reviewId } = req.body;
  try {
    await reviewModel.deleteReview(req.user.id, reviewId);
    res.json({ success: true, message: "Review deleted." });
  } catch (err) {
    handleDbError(res, err);
  }
};

const getMine = async (req, res) => {
  try {
    const reviews = await reviewModel.getReviews(req.user.id);
    res.json({ success: true, reviews });
  } catch (err) {
    handleDbError(res, err);
  }
};

module.exports = { create, update, remove, getMine };