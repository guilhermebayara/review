function showTool(name) {
  document.querySelectorAll("main section").forEach((section) => {
    section.hidden = section.id !== name;
  });
  document.querySelectorAll("nav button").forEach((button) => {
    const current = button.dataset.tool === name;
    if (current) button.setAttribute("aria-current", "true");
    else button.removeAttribute("aria-current");
  });
}

document.querySelectorAll("[data-tool]").forEach((button) => {
  button.addEventListener("click", () => showTool(button.dataset.tool));
});

function formatBytes(size) {
  if (size < 1024) return `${size} B`;
  let value = size / 1024;
  let unit = "KB";
  if (value >= 1024) {
    value /= 1024;
    unit = "MB";
  }
  const text = value >= 10 ? value.toFixed(0) : value.toFixed(1);
  return `${text} ${unit}`;
}

async function inspectFiles(input) {
  const output = input.closest("form")?.querySelector(".file-facts");
  if (!output) return;
  const files = [...input.files];
  if (!files.length) {
    output.innerHTML = "";
    return;
  }
  output.innerHTML = `<ul>${files.map((file) => `<li><span class="name"></span></li>`).join("")}</ul>`;
  [...output.querySelectorAll(".name")].forEach((node, index) => {
    node.textContent = `${files[index].name} · ${formatBytes(files[index].size)}`;
  });
  const body = new FormData();
  files.forEach((file) => body.append("files", file));
  const password = input.form?.querySelector("[name=password]");
  if (password) body.append("password", password.value);
  try {
    const response = await fetch("/inspect", { method: "POST", body });
    if (response.ok) output.innerHTML = await response.text();
  } catch (_error) {
    output.insertAdjacentHTML("beforeend", "<p>Page count could not be read.</p>");
  }
}

document.querySelectorAll('input[type="file"]').forEach((input) => {
  input.addEventListener("change", () => inspectFiles(input));
});

document.querySelectorAll(".drop").forEach((zone) => {
  const input = zone.querySelector('input[type="file"]');
  if (!input) return;
  zone.addEventListener("dragover", (event) => {
    event.preventDefault();
    zone.classList.add("drag");
  });
  zone.addEventListener("dragleave", () => zone.classList.remove("drag"));
  zone.addEventListener("drop", (event) => {
    event.preventDefault();
    zone.classList.remove("drag");
    if (!event.dataTransfer) return;
    input.files = event.dataTransfer.files;
    input.dispatchEvent(new Event("change"));
  });
});

document.body.addEventListener("htmx:beforeRequest", () => {
  document.body.setAttribute("aria-busy", "true");
});
document.body.addEventListener("htmx:afterRequest", () => {
  document.body.removeAttribute("aria-busy");
});

document.getElementById("clear-session").addEventListener("click", async () => {
  const response = await fetch("/session/clear", { method: "POST" });
  document.getElementById("result").innerHTML = await response.text();
  document.querySelectorAll("form").forEach((form) => form.reset());
  document.querySelectorAll(".file-facts, #merge-panel, #reorder-panel, #redact-panel, #forms-panel").forEach((node) => {
    node.innerHTML = "";
  });
  showTool("home");
});

function setupRedact(root) {
  root.querySelectorAll("canvas.draw-box").forEach((canvas) => {
    const img = canvas.parentElement.querySelector("img");
    const field = root.querySelector("[name=rects]");
    const fit = () => {
      canvas.width = img.clientWidth;
      canvas.height = img.clientHeight;
    };
    if (img.complete) fit();
    else img.addEventListener("load", fit);
    let start = null;
    canvas.addEventListener("pointerdown", (event) => {
      start = [event.offsetX, event.offsetY];
    });
    canvas.addEventListener("pointerup", (event) => {
      if (!start || !canvas.width || !canvas.height) return;
      const pdfW = Number(canvas.dataset.pdfWidth);
      const pdfH = Number(canvas.dataset.pdfHeight);
      const x0 = (Math.min(start[0], event.offsetX) / canvas.width) * pdfW;
      const x1 = (Math.max(start[0], event.offsetX) / canvas.width) * pdfW;
      const y0 = (Math.min(start[1], event.offsetY) / canvas.height) * pdfH;
      const y1 = (Math.max(start[1], event.offsetY) / canvas.height) * pdfH;
      const line = `${canvas.dataset.page} ${x0.toFixed(1)} ${y0.toFixed(1)} ${x1.toFixed(1)} ${y1.toFixed(1)}`;
      field.value = field.value.trim() ? `${field.value.trim()}\n${line}` : line;
      const ctx = canvas.getContext("2d");
      ctx.strokeStyle = "#9f1d1d";
      ctx.lineWidth = 2;
      ctx.strokeRect(Math.min(start[0], event.offsetX), Math.min(start[1], event.offsetY), Math.abs(event.offsetX - start[0]), Math.abs(event.offsetY - start[1]));
      start = null;
    });
  });
}

function setupSignature(root) {
  const canvas = root.querySelector("#sign-pad");
  const input = root.querySelector('input[name="image"]');
  if (!canvas || !input) return;
  const ctx = canvas.getContext("2d");
  ctx.fillStyle = "#ffffff";
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.strokeStyle = "#111111";
  ctx.lineWidth = 2;
  let drawing = false;
  canvas.addEventListener("pointerdown", (event) => {
    drawing = true;
    ctx.beginPath();
    ctx.moveTo(event.offsetX, event.offsetY);
  });
  canvas.addEventListener("pointermove", (event) => {
    if (!drawing) return;
    ctx.lineTo(event.offsetX, event.offsetY);
    ctx.stroke();
  });
  canvas.addEventListener("pointerup", () => {
    drawing = false;
  });
  root.querySelector("#clear-drawing")?.addEventListener("click", () => {
    ctx.fillStyle = "#ffffff";
    ctx.fillRect(0, 0, canvas.width, canvas.height);
  });
  root.querySelector("#use-drawing")?.addEventListener("click", () => {
    canvas.toBlob((blob) => {
      if (!blob) return;
      const transfer = new DataTransfer();
      transfer.items.add(new File([blob], "signature.png", { type: "image/png" }));
      input.files = transfer.files;
    }, "image/png");
  });
}

document.body.addEventListener("htmx:afterSwap", (event) => {
  if (event.detail.target.id === "result") event.detail.target.scrollIntoView({ block: "nearest" });
  if (event.detail.target.id === "redact-panel") setupRedact(event.detail.target);
  if (event.detail.target.id === "forms-panel") setupSignature(event.detail.target);
});
