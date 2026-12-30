// Pre-fill the product chosen on the products page
const productId = localStorage.getItem("selectedProductId");
const productName = localStorage.getItem("selectedProductName");
if (productId) document.getElementById("productId").value = productId;
if (productName) document.getElementById("heading").textContent = `Create Review for ${productName}`;

// The heading no longer applies once a different product id is typed
document.getElementById("productId").addEventListener("input", () => {
  document.getElementById("heading").textContent = "Create Review";
});

document.getElementById("createForm").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    // Empty fields are sent as null so the stored procedure can report them
    const data = await api("/api/review/create", "POST", {
      productId: document.getElementById("productId").value || null,
      rating: document.getElementById("rating").value || null,
      reviewText: document.getElementById("reviewText").value,
    });
    showMessage(data.message, data.success ? "success" : "error");
    if (data.success) setTimeout(() => (window.location.href = "/review/retrieve/all"), 1000);
  } catch (err) {
    showMessage("Cannot reach the server.", "error");
  }
});