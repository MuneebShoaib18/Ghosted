// The page talks to the backend through /api. nginx passes those requests on.
const $ = (id) => document.getElementById(id);
const fields = ["company", "role", "applied_on", "status", "replied_on"];
let editingId = null; // null = adding a new one, number = editing that one

async function api(path, method = "GET", body) {
  const response = await fetch("/api" + path, {
    method,
    headers: { "Content-Type": "application/json" },
    body: body && JSON.stringify(body),
  });
  if (response.status === 204) return null;
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.error || "The server is not responding. Try again in a moment.");
  return data;
}

// Runs an action and shows any problem under the form.
async function run(action) {
  $("message").textContent = "";
  try {
    await action();
  } catch (error) {
    $("message").textContent = error.message;
  }
}

async function refresh() {
  const [applications, stats] = await Promise.all([api("/applications"), api("/stats")]);

  $("stat-total").textContent = stats.total;
  $("stat-rate").textContent = stats.reply_rate === null ? "–" : stats.reply_rate + "%";
  $("stat-days").textContent = stats.avg_reply_days ?? "–";
  $("stat-ghosted").textContent = stats.ghosted;
  $("ghost-label").textContent = `Ghosted (${stats.ghost_after_days}+ days of silence)`;

  $("empty").hidden = applications.length > 0;
  $("table").hidden = applications.length === 0;
  $("rows").replaceChildren(...applications.map(makeRow));
}

function makeRow(item) {
  const row = document.createElement("tr");
  row.classList.toggle("is-ghosted", item.ghosted);

  // textContent (not innerHTML) so typed text can never run as code.
  for (const value of [item.company, item.role, item.applied_on, item.replied_on || "–"]) {
    row.insertCell().textContent = value;
  }

  const label = document.createElement("span");
  label.textContent = item.ghosted ? "Ghosted" : item.status;
  label.className = "label " + label.textContent;
  row.insertCell().append(label);

  row.insertCell().append(
    makeButton("Edit", item, () => startEdit(item)),
    makeButton("Delete", item, () => remove(item)),
  );
  return row;
}

function makeButton(text, item, onClick) {
  const button = document.createElement("button");
  button.type = "button";
  button.className = "plain";
  button.textContent = text;
  button.setAttribute("aria-label", `${text} ${item.company}`);
  button.addEventListener("click", onClick);
  return button;
}

function startEdit(item) {
  editingId = item.id;
  for (const name of fields) $(name).value = item[name] ?? "";
  updateForm();
  $("company").focus();
}

function resetForm() {
  editingId = null;
  $("form").reset();
  $("applied_on").value = today();
  updateForm();
}

// Shows the reply date only when the company has replied.
function updateForm() {
  const replied = $("status").value !== "Applied";
  $("replied-field").hidden = !replied;
  $("replied_on").required = replied;
  $("applied_on").max = $("replied_on").max = today();

  const editing = editingId !== null;
  $("form-title").textContent = editing ? "Edit application" : "Add an application";
  $("save").textContent = editing ? "Save changes" : "Add application";
  $("cancel").hidden = !editing;
}

// Today's date as YYYY-MM-DD in the user's own time zone.
function today() {
  return new Date().toLocaleDateString("en-CA");
}

function remove(item) {
  if (!confirm(`Delete the application to ${item.company}?`)) return;
  run(async () => {
    await api("/applications/" + item.id, "DELETE");
    if (editingId === item.id) resetForm();
    await refresh();
  });
}

$("form").addEventListener("submit", (event) => {
  event.preventDefault();
  const data = Object.fromEntries(fields.map((name) => [name, $(name).value]));
  run(async () => {
    if (editingId === null) await api("/applications", "POST", data);
    else await api("/applications/" + editingId, "PUT", data);
    resetForm();
    await refresh();
  });
});
$("status").addEventListener("change", updateForm);
$("cancel").addEventListener("click", resetForm);

resetForm();
run(refresh);
