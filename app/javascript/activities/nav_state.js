"use strict";

// Remembers which collapsible sections were open in the filter nav, so
// submitting a filter does not collapse the section the user was working in.
// A plain page load or reload starts from the server defaults, so a section the
// user opened once does not become permanently open.

document.addEventListener("DOMContentLoaded", () => {
  const nav = document.querySelector("#activities-filter-nav .page-nav-component");
  if (!nav) return;

  const toggles = Array.from(nav.querySelectorAll('[data-bs-toggle="collapse"]'));
  const panels = Array.from(nav.querySelectorAll(".collapse"));
  if (!toggles.length) return;

  // Keep the activity and action pages separate: actions only have Focus, and
  // its open state should not be overridden by the sections remembered from the
  // activity filters.
  const key = document.querySelector("#activities-focus-collapse")
    ? "activities-filter-nav-open-action"
    : "activities-filter-nav-open";
  const restoreKey = "activities-filter-nav-restore";

  const sectionId = (toggle) => {
    const target = toggle.getAttribute("data-bs-target") || toggle.getAttribute("href") || "";
    return target.replace(/^#/, "");
  };

  const read = () => {
    try {
      return JSON.parse(window.sessionStorage.getItem(key) || "null");
    } catch {
      return null;
    }
  };

  const save = (ids) => {
    try {
      window.sessionStorage.setItem(key, JSON.stringify(ids));
    } catch {
      // Storage can be unavailable (private mode); nothing to do
    }
  };

  const openPanels = () =>
    panels.filter((panel) => panel.classList.contains("show")).map((panel) => panel.id);

  const setOpen = (toggle, open) => {
    const panel = nav.querySelector(`#${sectionId(toggle)}`);
    if (!panel) return;

    panel.classList.toggle("show", open);
    toggle.classList.toggle("collapsed", !open);
    toggle.setAttribute("aria-expanded", String(open));
  };

  // Remember that the next load is a filter submission, not a plain reload.
  document.addEventListener("submit", (event) => {
    if (!event.target.matches("form.activities-filter-form")) return;

    try {
      window.sessionStorage.setItem(restoreKey, "1");
    } catch {
      // Storage can be unavailable (private mode); nothing to do
    }
  });

  const shouldRestore = () => {
    try {
      const restore = window.sessionStorage.getItem(restoreKey) === "1";
      window.sessionStorage.removeItem(restoreKey);
      return restore;
    } catch {
      return false;
    }
  };

  // Only override the server-rendered defaults after a filter submission.
  const stored = shouldRestore() ? read() : null;
  if (Array.isArray(stored)) {
    toggles.forEach((toggle) => setOpen(toggle, stored.includes(sectionId(toggle))));
  } else {
    // Start from the server defaults, so a later submission keeps only the
    // sections that are open on this page.
    save(openPanels());
  }

  // Save on the opening/closing events, before a filter click can submit.
  panels.forEach((panel) => {
    panel.addEventListener("show.bs.collapse", () => {
      const open = new Set(openPanels());
      open.add(panel.id);
      save([...open]);
    });

    panel.addEventListener("hide.bs.collapse", () => {
      const open = new Set(openPanels());
      open.delete(panel.id);
      save([...open]);
    });
  });
});
