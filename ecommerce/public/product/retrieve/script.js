let allProducts = [];

document.addEventListener("DOMContentLoaded", () => {
  const username = localStorage.getItem("username") || "User";
  document.getElementById("navUsername").textContent = username;

  const token = localStorage.getItem("token");
  if (!token) {
    window.location.href = "/auth/login";
    return;
  }

  if (new URLSearchParams(location.search).has("id")) {
    document.getElementById("listView").classList.add("hidden");
    document.getElementById("singleView").classList.remove("hidden");
    loadSingleProduct();
  } else {
    loadProducts();
  }
});

async function sendComment(url, method, body) {
  const res = await fetch(url, {
    method,
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${localStorage.getItem("token")}`,
    },
    body: JSON.stringify(body),
  });
  const data = await res.json();
  if (data.success) await loadSingleProduct();
  showSingleMessage(data.message, data.success ? "success" : "error");
}

// parentCommentId is null for a top-level comment.
// Buttons call window.createComment because a bare createComment inside onclick
// means the built-in document.createComment.
function createComment(reviewId, parentCommentId = null) {
  const inputId = parentCommentId ? `reply-${parentCommentId}` : `comment-${reviewId}`;
  const commentText = document.getElementById(inputId).value;
  return sendComment("/api/comment/create", "POST", { reviewId, parentCommentId, commentText })
    .catch(() => showSingleMessage("Cannot reach the server.", "error"));
}

function deleteComment(commentId) {
  if (!confirm("Delete this comment?")) return;
  return sendComment("/api/comment/delete", "DELETE", { commentId })
    .catch(() => showSingleMessage("Cannot reach the server.", "error"));
}

function toggleReply(commentId) {
  document.getElementById(`replyBox-${commentId}`).classList.toggle("hidden");
}

function escapeHtml(value) {
  const div = document.createElement("div");
  div.textContent = value ?? "";
  return div.innerHTML;
}

function showSingleMessage(msg, type) {
  const el = document.getElementById("singleMessage");
  el.textContent = msg;
  el.className = `message ${type}`;
  el.scrollIntoView({ block: "nearest" });
}

async function loadSingleProduct() {
  const id = new URLSearchParams(location.search).get("id");
  try {
    const res = await fetch(`/api/product/retrieve/${encodeURIComponent(id)}`, {
      headers: { Authorization: `Bearer ${localStorage.getItem("token")}` },
    });
    const data = await res.json();
    if (!data.success) return showSingleMessage(data.message, "error");
    renderProductDetail(data.product);
    renderReviews(data.reviews);
  } catch (err) {
    showSingleMessage("Failed to load the product.", "error");
  }
}

function renderProductDetail(p) {
  document.getElementById("productDetail").innerHTML = `
    <table class="detail-table">
      <tr><th>Name</th><th>Description</th><th>Unit Price</th><th>Country</th><th>Product Type</th><th>Image</th><th>Manufactured On</th></tr>
      <tr>
        <td>${escapeHtml(p.name)}</td>
        <td>${escapeHtml(p.description)}</td>
        <td>S$${parseFloat(p.unitPrice).toFixed(2)}</td>
        <td>${escapeHtml(p.country)}</td>
        <td>${escapeHtml(p.productType)}</td>
        <td style="font-size:2rem">🍶</td>
        <td>${new Date(p.manufacturedOn).toLocaleString("en-SG")}</td>
      </tr>
    </table>`;
}

function renderReviews(reviews) {
  const list = document.getElementById("reviewList");
  const me = Number(localStorage.getItem("memberId"));

  if (reviews.length === 0) {
    list.textContent = "No reviews yet.";
    return;
  }

  list.innerHTML = reviews.map((r) => {
    const isAuthor = r.memberId === me;
    return `
      <div class="review-card">
        <p><strong>Member Username: ${escapeHtml(r.memberUsername)}</strong></p>
        <p>Rating: <span class="stars">${"★".repeat(r.rating)}</span></p>
        <p>Review Text: ${escapeHtml(r.reviewText)}</p>
        <p>Last Updated: ${new Date(r.updatedAt).toLocaleString("en-SG")}</p>
        <div class="comments">
          ${r.comments.map((c) => renderComment(c, isAuthor, me)).join("")}
          ${isAuthor ? "" : `
            <div class="comment-form">
              <input id="comment-${r.id}" maxlength="500" placeholder="Add a comment"/>
              <button onclick="window.createComment(${r.id})">Comment</button>
            </div>`}
        </div>
      </div>`;
  }).join("");
}

// Buttons are hidden for convenience; the stored procedures enforce the rules
function renderComment(c, isReviewAuthor, me) {
  const indent = Math.min(c.depth, 5) * 24;
  if (c.isDeleted) {
    return `<div class="comment deleted" style="margin-left:${indent}px">[comment deleted]</div>`;
  }
  const mine = c.memberId === me;
  const canReply = !(isReviewAuthor && mine);
  return `
    <div class="comment" style="margin-left:${indent}px">
      <p><strong>${escapeHtml(c.memberUsername)}</strong>
         <small>${new Date(c.createdAt).toLocaleString("en-SG")}</small></p>
      <p>${escapeHtml(c.commentText)}</p>
      ${canReply ? `<button class="link-btn" onclick="toggleReply(${c.id})">Reply</button>` : ""}
      ${mine ? `<button class="link-btn" onclick="deleteComment(${c.id})">Delete</button>` : ""}
      <div class="comment-form hidden" id="replyBox-${c.id}">
        <input id="reply-${c.id}" maxlength="500" placeholder="Write a reply"/>
        <button onclick="window.createComment(${c.reviewId}, ${c.id})">Send</button>
      </div>
    </div>`;
}

async function loadProducts() {
  const token = localStorage.getItem("token");
  try {
    const res = await fetch("/api/product/retrieve/all", {
      headers: { Authorization: `Bearer ${token}` },
    });
    const data = await res.json();
    if (data.success) {
      allProducts = data.products;
      renderProducts(allProducts);
    } else {
      showError(data.message);
    }
  } catch (err) {
    showError("Failed to load products. Please try again.");
  }
}

function renderProducts(products) {
  const grid = document.getElementById("productGrid");
  const countEl = document.getElementById("productCount");

  countEl.textContent = `Showing ${products.length} product${products.length !== 1 ? "s" : ""}`;

  if (products.length === 0) {
    grid.innerHTML = `
      <div class="no-results">
        <div class="no-results-icon">🔍</div>
        <h3>No products found</h3>
        <p>Try adjusting your search or filter.</p>
      </div>`;
    return;
  }

  grid.innerHTML = products.map((p) => {
    const stockClass = p.stockQuantity === 0 ? "out" : p.stockQuantity < 20 ? "low" : "";
    const stockLabel = p.stockQuantity === 0 ? "Out of Stock" : `${p.stockQuantity} in stock`;
    return `
      <div class="product-card">
        <div class="product-image-wrapper">
          <div class="product-image-placeholder">🍶</div>
          <span class="product-type-badge">${p.productType || "Bottle"}</span>
        </div>
        <div class="product-body">
          <div class="product-name">${p.name}</div>
          <div class="product-description">${p.description || "No description available."}</div>
          <div class="product-country">🌏 Made in ${p.country || "N/A"}</div>
          <div class="product-meta">
            <span class="product-price">S$${parseFloat(p.unitPrice).toFixed(2)}</span>
            <span class="product-stock ${stockClass}">${stockLabel}</span>
          </div>
          <button class="btn-review" onclick="goToReview(${p.id}, '${encodeURIComponent(p.name)}')">
            ✍️ Write a Review
          </button>
          <button class="btn-review" onclick="location.href='/product/retrieve?id=${p.id}'">
            💬 View Reviews
          </button>
        </div>
      </div>`;
  }).join("");
}

function filterProducts() {
  const search = document.getElementById("searchInput").value.toLowerCase();
  const category = document.getElementById("categoryFilter").value;
  const sort = document.getElementById("sortFilter").value;

  let filtered = allProducts.filter((p) => {
    const matchSearch =
      p.name.toLowerCase().includes(search) ||
      (p.description && p.description.toLowerCase().includes(search));
    const matchCategory = !category || p.productType === category;
    return matchSearch && matchCategory;
  });

  if (sort === "price-asc") filtered.sort((a, b) => a.unitPrice - b.unitPrice);
  else if (sort === "price-desc") filtered.sort((a, b) => b.unitPrice - a.unitPrice);
  else if (sort === "name-asc") filtered.sort((a, b) => a.name.localeCompare(b.name));

  renderProducts(filtered);
}

function goToReview(productId, productName) {
  localStorage.setItem("selectedProductId", productId);
  localStorage.setItem("selectedProductName", decodeURIComponent(productName));
  window.location.href = "/review/create";
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}

function showError(msg) {
  const el = document.getElementById("message");
  el.textContent = msg;
  el.className = "message error";
}