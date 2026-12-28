const Review = require('../models/reviewModel');

exports.getCreateReviewPage = (req, res) => {
    res.render('review/create'); // Render your HTML/view template
};

exports.postCreateReview = async (req, res) => {
    try {
        const { productId, saleOrderId, rating, reviewText } = req.body;
        const memberId = req.session.user.id; // Assuming session authentication
        await Review.create(memberId, productId, saleOrderId, rating, reviewText);
        res.redirect('/review/retrieve/all/page');
    } catch (err) {
        res.render('review/create', { error: err.message });
    }
};