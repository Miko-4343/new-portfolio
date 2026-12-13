// Renders entry.md (plain text with light markdown) into a volume page.
// Supported: ## heading, ### heading, paragraphs, **bold**, *italic*,
// [link text](https://...), - lists, > quotes, --- dividers,
// and ![caption](photo.jpg) on its own line for a photo.
(async () => {
  const el = document.querySelector("[data-md]");
  if (!el) return;

  const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
  const inline = (s) =>
    esc(s)
      .replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, '<a href="$2">$1</a>')
      .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
      .replace(/\*([^*]+)\*/g, "<em>$1</em>");

  function render(text) {
    const blocks = text.replace(/\r\n/g, "\n").trim().split(/\n\s*\n/);
    return blocks.map((block) => {
      const lines = block.split("\n").map((l) => l.trimEnd());
      const first = lines[0];
      if (/^---+$/.test(first.trim())) return "<hr>";
      if (/^###\s/.test(first)) return `<h3>${inline(first.replace(/^###\s+/, ""))}</h3>`;
      if (/^##?\s/.test(first)) return `<h2>${inline(first.replace(/^##?\s+/, ""))}</h2>`;
      const img = first.match(/^!\[([^\]]*)\]\(([^)\s]+)\)$/);
      if (img && lines.length === 1) {
        return `<figure><img src="${esc(img[2])}" alt="${esc(img[1])}" loading="lazy" decoding="async">` +
          (img[1] ? `<figcaption>${inline(img[1])}</figcaption>` : "") + `</figure>`;
      }
      if (lines.every((l) => /^- /.test(l))) {
        return "<ul>" + lines.map((l) => `<li>${inline(l.replace(/^- /, ""))}</li>`).join("") + "</ul>";
      }
      if (lines.every((l) => /^> ?/.test(l))) {
        return `<blockquote>${inline(lines.map((l) => l.replace(/^> ?/, "")).join(" "))}</blockquote>`;
      }
      return `<p>${lines.map(inline).join("<br>")}</p>`;
    }).join("\n");
  }

  try {
    const res = await fetch(el.dataset.md, { cache: "no-cache" });
    if (!res.ok) throw new Error(res.status);
    el.innerHTML = render(await res.text());
  } catch (e) {
    el.innerHTML = "<p class=\"muted\">Could not load this entry.</p>";
  }
})();
