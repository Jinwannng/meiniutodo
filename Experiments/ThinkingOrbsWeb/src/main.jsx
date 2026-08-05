import React from "react";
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
const state = allowedStates.has(requestedState) ? requestedState : "working";
const requestedSize = Number(params.get("size") ?? 64);
const size = requestedSize === 20 ? 20 : 64;
const theme = params.get("theme") === "light" ? "light" : "auto";

createRoot(document.getElementById("root")).render(
  <ThinkingOrb
    state={state}
    size={size}
    theme={theme}
    aria-label={`MeiniuTodo ${state}`}
  />,
);
