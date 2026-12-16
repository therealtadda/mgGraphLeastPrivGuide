(() => {
  const control = document.createElement("div");
  control.className = "theme-control";
  control.innerHTML = `
    <label for="theme-choice">Color theme</label>
    <select id="theme-choice" name="theme">
      <option value="system">Follow your system</option>
      <option value="light">Light</option>
      <option value="dark">Dark</option>
    </select>
  `;

  const content = document.querySelector(".main-content");
  if (!content) return;
  content.prepend(control);

  const key = "mg-graph-scope-theme";
  const root = document.documentElement;
  const selector = control.querySelector("select");
  const systemPreference = window.matchMedia("(prefers-color-scheme: dark)");
  let mode = ["system", "light", "dark"].includes(root.dataset.themeMode)
    ? root.dataset.themeMode
    : "system";

  selector.value = mode;
  selector.addEventListener("change", () => {
    mode = selector.value;
    try {
      window.localStorage.setItem(key, mode);
    } catch (error) {
      console.warn("Theme preference could not be saved to local storage.", error);
    }
    applyTheme();
  });

  systemPreference.addEventListener("change", () => {
    if (mode === "system") applyTheme();
  });

  function applyTheme() {
    root.dataset.themeMode = mode;
    root.dataset.theme = mode === "system"
      ? systemPreference.matches ? "dark" : "light"
      : mode;
  }
})();
