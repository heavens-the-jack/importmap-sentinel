const test = require("node:test");
const assert = require("node:assert/strict");
const vm = require("node:vm");
const fs = require("node:fs");
const path = require("node:path");

const shimSource = fs.readFileSync(
  path.join(__dirname, "../../lib/importmap/sentinel/shim.js"),
  "utf8"
);

function buildContext({ candidates = {}, csrfToken = "token123" } = {}) {
  const store = {};
  const sentBeacons = [];
  const dispatchedEvents = [];
  let reloadCount = 0;

  const sessionStorage = {
    getItem: (key) => (key in store ? store[key] : null),
    setItem: (key, value) => {
      store[key] = value;
    },
  };

  const candidatesJson = JSON.stringify(candidates);
  const documentStub = {
    querySelector: (selector) => {
      if (selector === "script[data-importmap-sentinel-candidates]") {
        return { textContent: candidatesJson };
      }
      if (selector === 'meta[name="csrf-token"]') {
        return csrfToken ? { content: csrfToken } : null;
      }
      return null;
    },
  };

  const navigatorStub = {
    sendBeacon: (url, body) => {
      sentBeacons.push({ url, body });
      return true;
    },
  };

  const locationStub = {
    reload: () => {
      reloadCount += 1;
    },
  };

  const windowStub = {
    dispatchEvent: (event) => {
      dispatchedEvents.push(event);
    },
  };

  const sandbox = {
    sessionStorage,
    document: documentStub,
    navigator: navigatorStub,
    location: locationStub,
    window: windowStub,
    FormData,
    CustomEvent,
  };

  vm.createContext(sandbox);
  vm.runInContext(shimSource, sandbox);

  return {
    sandbox,
    store,
    sentBeacons,
    dispatchedEvents,
    reloadCount: () => reloadCount,
  };
}

function formDataToObject(formData) {
  const obj = {};
  for (const [key, value] of formData.entries()) obj[key] = value;
  return obj;
}

test("reports failure and reloads on first attempt", () => {
  const ctx = buildContext({ candidates: { lit: "https://esm.sh/lit@3" } });

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  assert.equal(ctx.sentBeacons.length, 1);
  assert.equal(ctx.sentBeacons[0].url, "/importmap_sentinel/report_failure");

  const payload = formDataToObject(ctx.sentBeacons[0].body);
  assert.equal(payload.entry_point, "application");
  assert.deepEqual(JSON.parse(payload.candidate_urls), { lit: "https://esm.sh/lit@3" });
  assert.equal(payload.authenticity_token, "token123");

  assert.equal(ctx.reloadCount(), 1);
});

test("omits authenticity_token when no csrf meta tag is present", () => {
  const ctx = buildContext({ csrfToken: null });

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  const payload = formDataToObject(ctx.sentBeacons[0].body);
  assert.equal("authenticity_token" in payload, false);
});

test("increments the retry count across repeated failures within the reset window", () => {
  const ctx = buildContext();

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");
  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  assert.equal(ctx.reloadCount(), 2);
  const state = JSON.parse(ctx.store["importmap-sentinel:retry:application"]);
  assert.equal(state.count, 2);
});

test("gives up after exceeding the retry limit instead of reloading again", () => {
  const ctx = buildContext();

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");
  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");
  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  assert.equal(ctx.reloadCount(), 2);
  assert.equal(ctx.sentBeacons.length, 2);
  assert.equal(ctx.dispatchedEvents.length, 1);
  assert.equal(ctx.dispatchedEvents[0].type, "importmap-sentinel:give-up");
  assert.equal(ctx.dispatchedEvents[0].detail.entryPoint, "application");
});

test("resets the retry counter once the reset window has elapsed", () => {
  const ctx = buildContext();
  const key = "importmap-sentinel:retry:application";

  ctx.store[key] = JSON.stringify({ count: 2, lastAttemptAt: Date.now() - 10 * 60 * 1000 });

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  assert.equal(ctx.reloadCount(), 1);
  assert.equal(ctx.sentBeacons.length, 1);
  assert.equal(ctx.dispatchedEvents.length, 0);
});

test("keeps retry counters independent per entry point", () => {
  const ctx = buildContext();

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");
  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");
  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "application");

  ctx.sandbox.window.ImportmapSentinel.reportEntryFailure({}, "admin");

  assert.equal(ctx.reloadCount(), 3);
});
