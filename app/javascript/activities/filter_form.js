"use strict";

// Drives the filter forms.
//
// Three behaviours:
//
// - **Immediate** (task type, country, stage, sort, topic/aim). One control, so
//   submitting on change is what you want.
// - **Deferred, on close** (`data-apply-on-close`, the offcanvas). Several
//   filters are edited together, so nothing submits until the panel closes.
// - **Deferred, on demand** (`data-apply-when-dirty`). Multi-select lists with
//   no panel and no natural "done" signal. Any automatic rule (a timer, or
//   submitting on blur) can fire between two clicks and reload the page
//   mid-selection, so the Apply button is revealed once something changes and
//   the user applies when finished.
//
// Without this script every form still works, via its Apply button.

const SCROLL_KEY = "activities-filter-scroll";

// Hide the fallback Apply buttons as soon as the module runs. Without JavaScript
// they stay visible in the markup and the forms still work.
document.querySelectorAll(".activities-filter-submit, .activities-apply-when-dirty")
  .forEach((button) => button.classList.add("d-none"));

document.addEventListener("DOMContentLoaded", () => {
  restoreScroll();

  const forms = Array.from(document.querySelectorAll("form.activities-filter-form"));

  if (!forms.length) return;

  forms.forEach((form) => {
    // Every submit path goes through the submit event (change, panel close, or
    // the Apply button), so remember the scroll position in one place.
    form.addEventListener("submit", rememberScroll);

    // The topic/aim switch has its own module, which swaps the list in place
    if (form.dataset.viewByForm !== undefined) return;

    if (form.dataset.applyOnClose !== undefined) {
      submitOnClose(form);
      return;
    }

    if (form.dataset.applyWhenDirty !== undefined) {
      revealApplyWhenDirty(form);
      return;
    }

    form.addEventListener("change", () => {
      form.requestSubmit();
    });
  });

  // Sorting is also a page reload, and jumping to the top is just as jarring
  document.querySelectorAll("form.activities-sort-form").forEach((form) => {
    form.addEventListener("submit", rememberScroll);
  });
});

// A filter submit is a navigation to a new URL, so the browser starts at the top.
// Remember where the user was, and put them back after the page renders.
//
// The scrolling element differs: normally the document, but a body with
// `overflow-x: hidden` can become the scroll container instead, so read and
// write both.
function rememberScroll() {
  const y = window.scrollY || document.body.scrollTop || 0;
  try {
    window.sessionStorage.setItem(SCROLL_KEY, String(y));
  } catch {
    // Storage can be unavailable (private mode); nothing to do
  }
}

function restoreScroll() {
  let saved = null;
  try {
    saved = window.sessionStorage.getItem(SCROLL_KEY);
    window.sessionStorage.removeItem(SCROLL_KEY);
  } catch {
    return;
  }

  const y = parseInt(saved, 10);
  if (Number.isNaN(y) || y <= 0) return;

  const apply = () => {
    window.scrollTo(0, y);
    document.body.scrollTop = y;
  };

  // Now, and again after the first paint, in case layout settles
  apply();
  requestAnimationFrame(apply);
}

// Submits when the offcanvas closes, but only if something changed, so opening
// and closing without edits does not reload the page.
function submitOnClose(form) {
  const panel = form.closest(".offcanvas");
  if (!panel) return;

  let changed = false;

  form.addEventListener("change", () => {
    changed = true;
    markDirty(form);
  });

  panel.addEventListener("hidden.bs.offcanvas", () => {
    if (!changed) return;

    changed = false;
    form.requestSubmit();
  });
}

// Shows the Apply button as soon as the selection changes. The button starts
// visible in the markup so the no-JavaScript path works, so hide it first.
function revealApplyWhenDirty(form) {
  const buttons = form.querySelectorAll(".activities-apply-when-dirty");

  form.addEventListener("change", () => {
    markDirty(form);

    buttons.forEach((button) => {
      button.classList.remove("d-none");
    });
  });
}

// Shows the pending state, so it is clear the change has not been applied yet.
// Bootstrap's shadow utility does the highlighting; no bespoke class needed.
function markDirty(form) {
  form.querySelectorAll(".activities-apply-now").forEach((button) => {
    button.classList.add("shadow");
  });
}
