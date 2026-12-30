const reviewIdInput = document.getElementById("reviewId");
reviewIdInput.value = new URLSearchParams(location.search).get("reviewId") || "";

document.getElementById("deleteForm").addEventListener("submit", async (e) => {
  e.preventDefault();
  if (!confirm("Delete this review and all of its comments?")) return;
  try {
    const data = await api("/api/review/delete", "DELETE", { reviewId: reviewIdInput.value || null });
    showMessage(data.message, data.success ? "success" : "error");
    if (data.success) setTimeout(() => (window.location.href = "/review/retrieve/all"), 1000);
  } catch (err) {
    showMessage("Cannot reach the server.", "error");
  }
});