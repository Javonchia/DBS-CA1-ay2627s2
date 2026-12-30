// The stored routines raise codes such as RV403; the last three digits are the HTTP status.
const handleDbError = (res, err) => {
  if (/^RV\d{3}$/.test(err.code)) {
    return res.status(Number(err.code.slice(2))).json({ success: false, message: err.message });
  }
  // Values PostgreSQL could not convert, e.g. "abc" for a number
  if (["22P02", "22003", "22007", "22008"].includes(err.code)) {
    return res.status(400).json({ success: false, message: "Invalid input. Check the values entered." });
  }
  console.error(err);
  return res.status(500).json({ success: false, message: "Server error." });
};

module.exports = handleDbError;
