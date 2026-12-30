async function loadReviews() {
  const list = document.getElementById("reviewList");
  try {
    const data = await api("/api/review/retrieve/all");
    if (!data.success) {
      list.textContent = "";
      return showMessage(data.message, "error");
    }
    if (data.reviews.length === 0) {
      list.textContent = "You have not written any reviews yet.";
      return;
    }
    list.innerHTML = data.reviews.map((r) => `
      <div class="card">
        <p><strong>Review ID: ${r.id}</strong></p>
        <p>Product Name: ${escapeHtml(r.productName)}</p>
        <p>Rating: <span class="stars">${"★".repeat(r.rating)}</span></p>
        <p>Review Text: ${escapeHtml(r.reviewText)}</p>
        <p>Last Updated: ${new Date(r.updatedAt).toLocaleString("en-SG")}</p>
        <button onclick="location.href='/review/update?reviewId=${r.id}'">Update</button>
        <button class="danger" onclick="location.href='/review/delete?reviewId=${r.id}'">Delete</button>
      </div>`).join("");
  } catch (err) {
    list.textContent = "";
    showMessage("Cannot reach the server.", "error");
  }
}

loadReviews();