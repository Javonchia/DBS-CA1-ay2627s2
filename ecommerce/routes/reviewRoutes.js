const express = require("express");
const router = express.Router();
const reviewController = require("../controllers/reviewController");
const { verifyToken } = require("../middleware/auth");

router.get("/retrieve/all", verifyToken, reviewController.getMine);
router.post("/create", verifyToken, reviewController.create);
router.put("/update", verifyToken, reviewController.update);
router.delete("/delete", verifyToken, reviewController.remove);

module.exports = router;
