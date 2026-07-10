(function () {
  var RETRY_LIMIT = 2;
  var RETRY_RESET_WINDOW_MS = 5 * 60 * 1000;
  var REPORT_PATH = "/importmap_sentinel/report_failure";
  var DEFAULT_ENTRY_POINT = "application";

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

  // iOS Safari ではモジュール読み込み失敗が onerror ではなく
  // unhandledrejection として発火するため、こちらでも捕捉する。
  function isCdnModuleError(reason) {
    if (!(reason instanceof TypeError)) return false;
    var msg = (reason.message || "").toLowerCase();
    // 単語ではなくフレーズ単位でマッチさせ、通常の fetch API 呼び出し失敗
    // （例: "Failed to fetch" 単体）との誤検知を避ける
    return (
      msg.indexOf("dynamically imported module") !== -1 || // Chrome
      msg.indexOf("module script") !== -1 || // Safari ("Failed to load module script")
      msg.indexOf("resolving module specifier") !== -1 || // Firefox
      msg.indexOf("a network error occurred") !== -1 // Safari（モジュール読み込み時の汎用メッセージ）
    );
  }

  function resolveRejectionEntryPoint(event) {
    // 現状は単一エントリーポイント運用のため固定値を返す。
    // 複数エントリーポイントに対応する場合はここを差し替える。
    return DEFAULT_ENTRY_POINT;
  }

  window.addEventListener("unhandledrejection", function (event) {
    if (Object.keys(candidateUrls()).length === 0) return;
    if (!isCdnModuleError(event.reason)) return;

    reportEntryFailure(event, resolveRejectionEntryPoint(event));
  });

  window.ImportmapSentinel = { reportEntryFailure: reportEntryFailure };
})();
