(function () {
  var RETRY_LIMIT = 2;
  var RETRY_RESET_WINDOW_MS = 5 * 60 * 1000;
  var REPORT_PATH = "/importmap_sentinel/report_failure";

  function storageKey(entryPoint) {
    return "importmap-sentinel:retry:" + entryPoint;
  }

  function readRetryState(entryPoint) {
    try {
      var raw = sessionStorage.getItem(storageKey(entryPoint));
      var parsed = raw ? JSON.parse(raw) : {};
      return { count: parsed.count || 0, lastAttemptAt: parsed.lastAttemptAt || 0 };
    } catch (e) {
      return { count: 0, lastAttemptAt: 0 };
    }
  }

  function writeRetryState(entryPoint, state) {
    try {
      sessionStorage.setItem(storageKey(entryPoint), JSON.stringify(state));
    } catch (e) {}
  }

  function candidateUrls() {
    var el = document.querySelector("script[data-importmap-sentinel-candidates]");
    if (!el) return {};
    try {
      return JSON.parse(el.textContent);
    } catch (e) {
      return {};
    }
  }

  function csrfToken() {
    var meta = document.querySelector('meta[name="csrf-token"]');
    return meta ? meta.content : null;
  }

  function reportEntryFailure(event, entryPoint) {
    var now = Date.now();
    var state = readRetryState(entryPoint);

    if (now - state.lastAttemptAt > RETRY_RESET_WINDOW_MS) {
      state = { count: 0, lastAttemptAt: now };
    }

    if (state.count >= RETRY_LIMIT) {
      window.dispatchEvent(new CustomEvent("importmap-sentinel:give-up", { detail: { entryPoint: entryPoint } }));
      return;
    }

    state.count += 1;
    state.lastAttemptAt = now;
    writeRetryState(entryPoint, state);

    if (navigator.sendBeacon) {
      var payload = new FormData();
      payload.append("entry_point", entryPoint);
      payload.append("candidate_urls", JSON.stringify(candidateUrls()));
      var token = csrfToken();
      if (token) payload.append("authenticity_token", token);
      navigator.sendBeacon(REPORT_PATH, payload);
    }

    location.reload();
  }

  window.ImportmapSentinel = { reportEntryFailure: reportEntryFailure };
})();
