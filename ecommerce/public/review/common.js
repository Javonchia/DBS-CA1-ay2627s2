// Helpers shared by the review pages
const token = localStorage.getItem("token");
if (!token) window.location.href = "/auth/login";
document.getElementById("navUsername").textContent = localStorage.getItem("username") || "User";

async function api(url, method = "GET", body) {
  const res = await fetch(url, {
    method,
    headers: { "Content-Type": "application/json", Authorization: `Bearer ${token}` },
    body: body ? JSON.stringify(body) : undefined,
  });
  // Expired or invalid token
  if (res.status === 401 || (res.status === 403 && (await res.clone().json()).message.includes("token"))) {
    logout();
  }
  return res.json();
}

function showMessage(msg, type) {
  const el = document.getElementById("message");
  el.textContent = msg;
  el.className = `message ${type}`;
}

function escapeHtml(value) {
  const div = document.createElement("div");
  div.textContent = value ?? "";
  return div.innerHTML;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}