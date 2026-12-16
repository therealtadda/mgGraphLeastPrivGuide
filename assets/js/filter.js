(() => {
  const filter = document.getElementById("scope-filter");
  if (!filter) return;

  const categories = [...document.querySelectorAll(".scope-category")];
  const rows = [...document.querySelectorAll(".scope-row")];
  const status = document.getElementById("filter-status");
  const copyStatus = document.getElementById("copy-status");

  filter.addEventListener("input", () => {
    const terms = filter.value.trim().toLocaleLowerCase().split(/\s+/).filter(Boolean);
    let visible = 0;
    for (const category of categories) {
      let categoryVisible = false;
      for (const row of category.querySelectorAll(".scope-row")) {
        const text = `${category.dataset.category} ${row.textContent}`.toLocaleLowerCase();
        const matches = terms.every((term) => text.includes(term));
        row.hidden = !matches;
        if (matches) { visible++; categoryVisible = true; }
      }
      category.hidden = !categoryVisible;
    }
    status.textContent = `${visible} of ${rows.length} tasks`;
  });

  if (navigator.clipboard && window.isSecureContext) {
    for (const button of document.querySelectorAll(".copy-button")) {
      button.hidden = false;
      button.addEventListener("click", async () => {
        try {
          await navigator.clipboard.writeText(button.dataset.copy);
          copyStatus.textContent = `Copied: ${button.getAttribute("aria-label")}`;
        } catch (error) {
          copyStatus.textContent = "Copy failed. Select and copy the displayed text instead.";
          console.error("Clipboard write failed", error);
        }
      });
    }
  }
})();
