const money = (v) => (v === null || v === undefined ? "–" : `S$${Number(v).toFixed(2)}`);
const text = (v) => v ?? "–";
const date = (v) =>
  v ? new Date(v).toLocaleDateString("en-SG", { day: "2-digit", month: "short", year: "numeric" }) : "–";

// Columns as [heading, value] pairs, for the detail view and the grouped view
const DETAIL_COLUMNS = [
  ["Order ID", (r) => `#${r.orderId}`],
  ["Order Date", (r) => date(r.orderDatetime)],
  ["Customer Name", (r) => text(r.customerName)],
  ["Gender", (r) => text(r.gender)],
  ["Product Name", (r) => text(r.productName)],
  ["Category", (r) => text(r.productType)],
  ["Qty", (r) => r.quantity],
  ["Unit Price", (r) => money(r.unitPrice)],
  ["Total Amount", (r) => money(r.totalAmount)],
  ["Status", (r) => text(r.status)],
];

const GROUP_COLUMNS = [
  ["Group", (r) => text(r.groupLabel)],
  ["Orders", (r) => r.orderCount],
  ["Customers", (r) => r.customerCount],
  ["Qty Sold", (r) => r.quantity],
  ["Total Amount", (r) => money(r.totalAmount)],
  ["Avg Order Value", (r) => money(r.avgOrderValue)],
];

let lastColumns = DETAIL_COLUMNS;
let lastRows = [];

document.addEventListener("DOMContentLoaded", () => {
  const token = localStorage.getItem("token");
  const role = localStorage.getItem("role");

  // Redirect non-admins away
  if (!token || parseInt(role) !== 1) {
    window.location.href = "/auth/login";
    return;
  }

  document.getElementById("navUsername").textContent = localStorage.getItem("username") || "Admin";
  loadSummary();
});

async function loadSummary() {
  const value = (id) => document.getElementById(id).value;
  const groupBy = value("groupBy");
  const msgEl = document.getElementById("message");
  msgEl.className = "message hidden";

  const params = new URLSearchParams();
  Object.entries({
    startDate: value("startDate"),
    endDate: value("endDate"),
    productType: value("productCategory"),
    gender: value("genderFilter"),
    status: value("statusFilter"),
    ageGroup: value("ageGroup"),
    groupBy,
    sortBy: value("sortBy"),
    limit: value("limit"),
  }).forEach(([key, v]) => v && params.append(key, v));

  try {
    const res = await fetch(`/api/admin/dashboard/salesOrderSummary?${params}`, {
      headers: { Authorization: `Bearer ${localStorage.getItem("token")}` },
    });
    if (res.status === 401 || res.status === 403) return logout();
    const data = await res.json();
    if (!data.success) {
      clearTable();
      return showMessage(msgEl, data.message, "error");
    }
    lastColumns = groupBy === "none" ? DETAIL_COLUMNS : GROUP_COLUMNS;
    renderTable(data.data);
    updateStatCards(data.data);
  } catch (err) {
    clearTable();
    showMessage(msgEl, "Server error. Please try again.", "error");
  }
}

// Cells are set with textContent so database values are never run as HTML
function renderTable(rows) {
  lastRows = rows;
  document.getElementById("resultCount").textContent = `${rows.length} record${rows.length !== 1 ? "s" : ""} found`;

  const head = document.createElement("tr");
  lastColumns.forEach(([heading]) => head.appendChild(Object.assign(document.createElement("th"), { textContent: heading })));
  document.getElementById("summaryTableHead").replaceChildren(head);

  const body = document.getElementById("summaryTableBody");
  body.replaceChildren(...rows.map((row) => {
    const tr = document.createElement("tr");
    lastColumns.forEach(([, get]) => tr.appendChild(Object.assign(document.createElement("td"), { textContent: get(row) })));
    return tr;
  }));
  if (rows.length === 0) {
    body.innerHTML = `<tr><td colspan="${lastColumns.length}" class="table-placeholder">No records match your filters.</td></tr>`;
  }
}

// The totals are calculated by get_sale_order_summary and repeated on every row
function updateStatCards(rows) {
  const s = rows[0] || { summaryOrders: 0, summaryRevenue: 0, summaryCustomers: 0, summaryAvgOrder: 0 };
  document.getElementById("statTotalOrders").textContent = s.summaryOrders;
  document.getElementById("statTotalRevenue").textContent = money(s.summaryRevenue);
  document.getElementById("statTotalCustomers").textContent = s.summaryCustomers;
  document.getElementById("statAvgOrder").textContent = money(s.summaryAvgOrder);
}

function clearTable() {
  lastRows = [];
  document.getElementById("resultCount").textContent = "No data loaded";
  document.getElementById("summaryTableBody").innerHTML = `
    <tr><td colspan="${lastColumns.length}" class="table-placeholder">Use the filters above and click <strong>Search</strong> to load data.</td></tr>`;
  ["statTotalOrders", "statTotalRevenue", "statTotalCustomers", "statAvgOrder"]
    .forEach((id) => (document.getElementById(id).textContent = "–"));
}

function resetFilters() {
  ["startDate", "endDate", "productCategory", "genderFilter", "statusFilter", "ageGroup", "limit"]
    .forEach((id) => (document.getElementById(id).value = ""));
  document.getElementById("groupBy").value = "none";
  document.getElementById("sortBy").value = "order_date";
  document.getElementById("message").className = "message hidden";
  loadSummary();
}

function exportCSV() {
  if (lastRows.length === 0) {
    return showMessage(document.getElementById("message"), "No data to export. Search first.", "error");
  }
  const cell = (v) => {
    let s = String(v);
    if (/^[=+\-@]/.test(s)) s = `'${s}`; // stop Excel treating text as a formula
    return `"${s.replace(/"/g, '""')}"`;
  };
  const lines = [
    lastColumns.map(([heading]) => cell(heading.toUpperCase())),
    ...lastRows.map((row) => lastColumns.map(([, get]) => cell(get(row)))),
  ].map((cols) => cols.join(","));

  // The leading BOM lets Excel read UTF-8 correctly
  const blob = new Blob(["\uFEFF" + lines.join("\r\n")], { type: "text/csv;charset=utf-8" });
  const link = document.createElement("a");
  link.href = URL.createObjectURL(blob);
  link.download = "sales_order_summary.csv";
  link.click();
  URL.revokeObjectURL(link.href);
}

function showMessage(el, msg, type) {
  el.textContent = msg;
  el.className = `message ${type}`;
}

function logout() {
  localStorage.clear();
  window.location.href = "/auth/login";
}