"use strict";

// The quick-preview button sits inside the card link, so initialise a Bootstrap
// popover from the card's hidden content and stop the link navigation.
document.addEventListener("DOMContentLoaded", () => {
  if (!window.bootstrap?.Popover) return;

  const triggers = Array.from(document.querySelectorAll(".activities-quick-preview"));
  if (!triggers.length) return;

  triggers.forEach((trigger) => {
    const template = document.querySelector(trigger.dataset.previewContent);
    if (!template) return;

    new bootstrap.Popover(trigger, {
      boundary: "viewport",
      content: template.innerHTML,
      fallbackPlacements: [],
      customClass: trigger.closest(".task-activity")
        ? "activities-preview-activity"
        : "activities-preview-action",
      html: true,
      placement: "bottom",
      sanitize: false,
      trigger: "click",
    });
  });

  document.addEventListener("click", (event) => {
    if (event.target.closest(".activities-quick-preview")) {
      event.preventDefault();
      return;
    }

    const close = event.target.closest(".activities-preview-close");
    if (close) {
      const trigger = document.getElementById(close.dataset.previewTrigger);
      if (trigger) bootstrap.Popover.getInstance(trigger)?.hide();
      return;
    }

    // Clicking outside the popover closes it.
    if (!event.target.closest(".popover")) {
      triggers.forEach((trigger) => bootstrap.Popover.getInstance(trigger)?.hide());
    }
  });

  document.addEventListener("show.bs.popover", (event) => {
    triggers.forEach((other) => {
      if (other !== event.target) bootstrap.Popover.getInstance(other)?.hide();
    });
    event.target.setAttribute("aria-expanded", "true");
  });

  document.addEventListener("hide.bs.popover", (event) => {
    event.target.setAttribute("aria-expanded", "false");
  });
});
