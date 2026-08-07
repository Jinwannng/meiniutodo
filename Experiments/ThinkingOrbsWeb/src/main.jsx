import React from "react";
import { flushSync } from "react-dom";
import { createRoot } from "react-dom/client";
import { ThinkingOrb } from "thinking-orbs";

const allowedStates = new Set([
  "working",
  "searching",
  "solving",
  "listening",
  "connecting",
  "weaving",
  "composing",
  "breathing",
  "shaping",
]);

const params = new URLSearchParams(window.location.search);
const requestedState = params.get("state") ?? "working";
const requestedSize = Number(params.get("size") ?? 64);
const requestedSpeed = Number(params.get("speed") ?? 0.95);
let state = allowedStates.has(requestedState) ? requestedState : "working";
let size = requestedSize === 20 ? 20 : 64;
let speed = Number.isFinite(requestedSpeed) && requestedSpeed > 0
  ? requestedSpeed
  : 0.95;
let theme = params.get("theme") === "dark" ? "dark" : "light";

const root = createRoot(document.getElementById("root"));

function render() {
  flushSync(() => {
    root.render(
      <ThinkingOrb
        state={state}
        size={size}
        speed={speed}
        theme={theme}
        aria-label={`MeiniuTodo ${state}`}
      />,
    );
  });
}

window.MeiniuThinkingOrbs = {
  update(next = {}) {
    const nextState = allowedStates.has(next.state) ? next.state : state;
    const nextSize = next.size === 20 || next.size === 64 ? next.size : size;
    const nextSpeed = Number.isFinite(next.speed) && next.speed > 0
      ? next.speed
      : speed;
    const nextTheme = next.theme === "dark" || next.theme === "light"
      ? next.theme
      : theme;

    if (
      nextState === state
      && nextSize === size
      && nextSpeed === speed
      && nextTheme === theme
    ) {
      return;
    }

    state = nextState;
    size = nextSize;
    speed = nextSpeed;
    theme = nextTheme;
    render();
  },
};

render();
window.webkit?.messageHandlers?.thinkingOrbsReady?.postMessage("ready");
