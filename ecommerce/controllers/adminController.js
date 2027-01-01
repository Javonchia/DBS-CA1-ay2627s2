const adminModel = require("../models/adminModel");
const handleDbError = require("../utils/handleDbError");

const salesOrderSummary = async (req, res) => {
  try {
    const data = await adminModel.getSaleOrderSummary(req.query);
    res.json({ success: true, data });
  } catch (err) {
    handleDbError(res, err);
  }
};

module.exports = { salesOrderSummary };