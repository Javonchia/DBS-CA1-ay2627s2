const { query } = require("../config/database");

const getSaleOrderSummary = async (filters) => {
  const { startDate, endDate, productType, gender, status, ageGroup, groupBy, sortBy, limit } = filters;
  const result = await query(
    "SELECT * FROM public.get_sale_order_summary($1, $2, $3, $4, $5, $6, $7, $8, $9)",
    [startDate, endDate, productType, gender, status, ageGroup, groupBy, sortBy, limit]
      .map((value) => value || null)
  );
  return result.rows;
};

module.exports = { getSaleOrderSummary };