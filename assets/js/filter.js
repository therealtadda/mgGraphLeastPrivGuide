(() => {
  const filter = document.getElementById("scope-filter");
  if (!filter) return;

  const categories = [...document.querySelectorAll(".scope-category")];
  const rows = [...document.querySelectorAll(".scope-row")];
  const status = document.getElementById("filter-status");
  const copyStatus = document.getElementById("copy-status");
  const refreshSectionNav = initSectionNav();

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
    refreshSectionNav();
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

  function initSectionNav() {
    const nav = document.getElementById("scope-section-nav");
    if (!nav) return () => {};

    const sections = [...nav.querySelectorAll("a[href^='#']")].flatMap((link) => {
      const heading = document.getElementById(link.hash.slice(1));
      if (!heading) return [];
      heading.tabIndex = -1;
      return [{ link, heading, category: heading.closest(".scope-category") }];
    });
    const inline = nav.parentElement;
    const details = nav.querySelector("details");
    const sidebar = document.getElementById("site-nav");
    const normalize = (path) => path.replace(/\/(?:index\.html)?$/, "");
    const sidebarItem = [...(sidebar?.querySelectorAll(".nav-list-link") ?? [])]
      .find((link) => link.origin === location.origin && normalize(link.pathname) === normalize(location.pathname))
      ?.closest("li");
    const desktop = window.matchMedia("(min-width: 50rem)");
    let active;
    let pending = false;

    function scheduleUpdate() {
      if (pending) return;
      pending = true;
      requestAnimationFrame(() => {
        pending = false;
        const atBottom = scrollY > 0 && scrollY + innerHeight >= document.documentElement.scrollHeight - 1;
        let current;
        for (const { link, heading, category } of sections) {
          if (category?.hidden) continue;
          if (!current || atBottom || heading.getBoundingClientRect().top <= 64) current = link;
          else break;
        }
        if (active === current) return;
        active?.removeAttribute("aria-current");
        active = current;
        active?.setAttribute("aria-current", "location");
        if (active && sidebarItem?.contains(nav)) {
          const item = active.getBoundingClientRect();
          const panel = sidebar.getBoundingClientRect();
          // Scroll only the sidebar, without moving the active document section.
          if (item.bottom > panel.bottom) sidebar.scrollTop += item.bottom - panel.bottom;
          else if (item.top < panel.top) sidebar.scrollTop += item.top - panel.top;
        }
      });
    }

    function positionNav() {
      const inSidebar = desktop.matches && Boolean(sidebarItem);
      (inSidebar ? sidebarItem : inline).append(nav);
      details.open = inSidebar;
      scheduleUpdate();
    }

    positionNav();
    desktop.addEventListener("change", positionNav);
    window.addEventListener("scroll", scheduleUpdate, { passive: true });
    window.addEventListener("resize", scheduleUpdate);
    window.addEventListener("hashchange", scheduleUpdate);
    window.addEventListener("pageshow", scheduleUpdate);
    return () => {
      for (const { link, category } of sections) {
        if (category) link.parentElement.hidden = category.hidden;
      }
      scheduleUpdate();
    };
  }
})();
