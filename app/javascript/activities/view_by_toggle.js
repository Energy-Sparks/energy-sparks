"use strict";

// Switches the topic/aim list without reloading the whole page.
//
// The switch is a pair of radio buttons in its own form. Only the option list
// changes when switching, because the selection is always cleared. Without
// JavaScript the form submits normally and the server renders the new list, so
// this only intercepts the submit and swaps the list in place.

document.addEventListener("DOMContentLoaded", () => {
  const list = document.querySelector("#activities-view-by-options");
  const form = document.querySelector("form[data-view-by-form]");
  if (!list || !form) return;

  const inputs = Array.from(form.querySelectorAll("input[type=radio][name=view_by]"));
  if (!inputs.length) return;

  const currentViewBy = () =>
    new URL(window.location.href).searchParams.get("view_by") || "topic";

  // Record the entry we start from, so Back returns here as a normal history step
  window.history.replaceState({ viewBy: currentViewBy() }, "", window.location.href);

  const setSelected = (viewBy) => {
    inputs.forEach((input) => {
      const selected = input.value === viewBy;
      input.checked = selected;

      // The pills use server-rendered btn-primary/btn-secondary classes, so the
      // in-place switch has to move them along with the checked state.
      const label = form.querySelector(`label[for="${input.id}"]`);
      if (label) {
        label.classList.toggle("btn-primary", selected);
        label.classList.toggle("btn-secondary", !selected);

        const icon = label.querySelector("i");
        if (icon) icon.classList.toggle("text-white", selected);
      }
    });
  };

  const load = async (url, viewBy, { replace = false } = {}) => {
    const response = await fetch(url, {
      headers: { "X-Requested-With": "XMLHttpRequest" },
      credentials: "same-origin"
    });
    if (!response.ok) throw new Error(`Failed to switch list: ${response.status}`);

    const doc = new DOMParser().parseFromString(await response.text(), "text/html");
    const newList = doc.querySelector("#activities-view-by-options");
    if (!newList) throw new Error("Could not find the options list in the response");

    list.innerHTML = newList.innerHTML;

    const resolved =
      viewBy || new URL(url, window.location.origin).searchParams.get("view_by") || "topic";
    setSelected(resolved);

    // Keep the hidden view_by fields in the other forms in sync, so changing a
    // filter while on the switched list does not submit the old view_by.
    document.querySelectorAll('input[type="hidden"][name="view_by"]').forEach((input) => {
      input.value = resolved;
    });

    if (replace) {
      window.history.replaceState({ viewBy: resolved }, "", url);
    } else {
      window.history.pushState({ viewBy: resolved }, "", url);
    }
  };

  inputs.forEach((input) => {
    input.addEventListener("change", () => {
      form.requestSubmit();
    });
  });

  form.addEventListener("submit", (event) => {
    event.preventDefault();

    const url = `${form.action}?${new URLSearchParams(new FormData(form)).toString()}`;

    load(url).catch(() => {
      // Fall back to a normal navigation rather than leaving the list stale
      window.location.assign(url);
    });
  });

  window.addEventListener("popstate", (event) => {
    // The browser may restore a cached DOM, so always re-sync from the URL
    // rather than trusting the markup that came back with the entry.
    const viewBy = event.state?.viewBy || currentViewBy();
    load(window.location.href, viewBy, { replace: true }).catch(() => window.location.reload());
  });
});
