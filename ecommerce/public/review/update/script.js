const reviewIdInput = document.getElementById("reviewId");
reviewIdInput.value = new URLSearchParams(location.search).get("reviewId") || "";

document.getElementById("updateForm").addEventListener("submit", async (e) => {
  e.preventDefault();
  try {
    const data = await api("/api/review/update", "PUT", {
      reviewId: reviewIdInput.value || null,
      rating: document.getElementById("rating").value || null,
      reviewText: document.getElementById("reviewText").value,
    });
    showMessage(data.message, data.success ? "success" : "error");
    if (data.success) setTimeout(() => (window.location.href = "/review/retrieve/all"), 1000);
  } catch (err) {
    showMessage("Cannot reach the server.", "error");
  }
});