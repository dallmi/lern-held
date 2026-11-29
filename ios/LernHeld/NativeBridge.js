/* Lern-Held – native Brücke (wird von der iOS-App VOR index.html eingespielt).

   1) Sprachausgabe: ersetzt window.speechSynthesis / SpeechSynthesisUtterance durch
      die native iOS-Sprachausgabe (AVSpeechSynthesizer). Vorteile gegenüber der
      Web-Version: funktioniert sofort ohne „ersten Tipp", nutzt Premium-/Enhanced-
      Stimmen und ist auch bei eingeschaltetem Lautlos-Schalter hörbar.
   2) Speicher: spiegelt alle "lernheld-*"-Einträge aus localStorage in den
      nativen App-Speicher, damit Sammel-Album & Statistik nie verloren gehen
      (iOS darf Web-Speicher unter Platzmangel löschen).

   Die beiden Platzhalter (LH_VOICES / LH_STORAGE, mit doppelten Unterstrichen)
   ersetzt die App beim Start durch JSON. index.html selbst bleibt unverändert und läuft weiter im Browser. */
(function () {
  "use strict";
  var handler = window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.lernheld;
  if (!handler) return;
  function post(msg) { try { handler.postMessage(msg); } catch (e) {} }

  window.__lernheldNative = true;

  /* ------------------------------------------------------------------
     SPEICHER
     ------------------------------------------------------------------ */
  var PREFIX = "lernheld-";
  var snapshot = __LH_STORAGE__ || {};
  try {
    var ls = window.localStorage;
    Object.keys(snapshot).forEach(function (k) {
      if (k.indexOf(PREFIX) === 0 && ls.getItem(k) !== snapshot[k]) ls.setItem(k, snapshot[k]);
    });
    // Einträge, die es nur im Web-Speicher gibt (z. B. nach einem Update), einmal nach nativ übernehmen
    for (var i = 0; i < ls.length; i++) {
      var key = ls.key(i);
      if (key && key.indexOf(PREFIX) === 0 && !(key in snapshot)) post({ type: "storage", op: "set", key: key, value: ls.getItem(key) });
    }
  } catch (e) {}

  try {
    var proto = window.Storage && window.Storage.prototype;
    if (proto) {
      var origSet = proto.setItem, origRemove = proto.removeItem, origClear = proto.clear;
      var isLocal = function (s) { try { return s === window.localStorage; } catch (e) { return false; } };
      proto.setItem = function (k, v) {
        origSet.call(this, k, v);
        k = String(k);
        if (isLocal(this) && k.indexOf(PREFIX) === 0) post({ type: "storage", op: "set", key: k, value: String(v) });
      };
      proto.removeItem = function (k) {
        origRemove.call(this, k);
        k = String(k);
        if (isLocal(this) && k.indexOf(PREFIX) === 0) post({ type: "storage", op: "remove", key: k });
      };
      proto.clear = function () {
        origClear.call(this);
        if (isLocal(this)) post({ type: "storage", op: "clear" });
      };
    }
  } catch (e) {}

  /* ------------------------------------------------------------------
     SPRACHE
     ------------------------------------------------------------------ */
  var VOICES = (__LH_VOICES__ || []).map(function (v) {
    return Object.freeze({
      name: v.name, lang: v.lang, voiceURI: v.id,
      localService: true, "default": !!v.isDefault
    });
  });

  function Listeners() { this.map = {}; }
  Listeners.prototype.add = function (t, fn) { if (typeof fn === "function") (this.map[t] = this.map[t] || []).push(fn); };
  Listeners.prototype.remove = function (t, fn) { var a = this.map[t]; if (a) this.map[t] = a.filter(function (f) { return f !== fn; }); };
  Listeners.prototype.emit = function (target, t, ev) {
    var h = target["on" + t];
    var all = (typeof h === "function" ? [h] : []).concat(this.map[t] || []);
    all.forEach(function (fn) {
      try { fn.call(target, ev); } catch (err) { setTimeout(function () { throw err; }); }
    });
  };

  function NativeUtterance(text) {
    this.text = text == null ? "" : String(text);
    this.lang = "";
    this.voice = null;
    this.rate = 1;
    this.pitch = 1;
    this.volume = 1;
    this.onstart = this.onend = this.onerror = this.onpause = this.onresume = this.onboundary = this.onmark = null;
    Object.defineProperty(this, "_l", { value: new Listeners() });
  }
  NativeUtterance.prototype.addEventListener = function (t, fn) { this._l.add(t, fn); };
  NativeUtterance.prototype.removeEventListener = function (t, fn) { this._l.remove(t, fn); };
  NativeUtterance.prototype._emit = function (type, extra) {
    var ev = { type: type, target: this, utterance: this, charIndex: 0, charLength: 0, elapsedTime: 0, name: "" };
    if (extra) for (var k in extra) ev[k] = extra[k];
    this._l.emit(this, type, ev);
  };

  var nextId = 1;
  var pending = {};       // id -> utterance (in Reihenfolge der Ansage)
  var order = [];         // ids
  var paused = false;
  var synthListeners = new Listeners();

  function forget(id) {
    delete pending[id];
    order = order.filter(function (x) { return x !== id; });
  }

  var synth = {
    onvoiceschanged: null,
    get speaking() { return order.length > 0 && !paused; },
    get pending() { return order.length > 1; },
    get paused() { return paused; },
    getVoices: function () { return VOICES.slice(); },
    speak: function (u) {
      if (!u) return;
      var id = nextId++;
      pending[id] = u;
      order.push(id);
      var num = function (x, d) { x = Number(x); return isFinite(x) ? x : d; };
      post({
        type: "speech", cmd: "speak", id: id,
        text: String(u.text == null ? "" : u.text),
        lang: String(u.lang || (u.voice && u.voice.lang) || document.documentElement.lang || ""),
        voice: u.voice && u.voice.voiceURI ? String(u.voice.voiceURI) : "",
        rate: num(u.rate, 1), pitch: num(u.pitch, 1), volume: num(u.volume, 1)
      });
    },
    cancel: function () {
      var gone = order.map(function (id) { return pending[id]; });
      pending = {}; order = []; paused = false;
      post({ type: "speech", cmd: "cancel" });
      // wie im Browser: abgebrochene Ansagen melden sich mit einem Fehler-Event
      gone.forEach(function (u, i) {
        setTimeout(function () { u._emit("error", { error: i === 0 ? "interrupted" : "canceled" }); }, 0);
      });
    },
    pause: function () { if (!paused && order.length) { paused = true; post({ type: "speech", cmd: "pause" }); } },
    resume: function () { if (paused) { paused = false; post({ type: "speech", cmd: "resume" }); } },
    addEventListener: function (t, fn) { synthListeners.add(t, fn); },
    removeEventListener: function (t, fn) { synthListeners.remove(t, fn); },
    dispatchEvent: function () { return true; }
  };

  /* Wird von Swift aufgerufen: window.__lernheldSpeechEvent(id, "start" | "end" | "error") */
  window.__lernheldSpeechEvent = function (id, type) {
    var u = pending[id];
    if (!u) return;            // schon per cancel() verworfen
    if (type === "start") { u._emit("start"); return; }
    forget(id);
    if (type === "end") u._emit("end");
    else u._emit("error", { error: "synthesis-failed" });
  };

  try {
    Object.defineProperty(window, "speechSynthesis", { value: synth, configurable: true, enumerable: true, writable: false });
  } catch (e) { window.speechSynthesis = synth; }
  window.SpeechSynthesisUtterance = NativeUtterance;

  // Stimmen sind sofort da – trotzdem wie im Browser einmal „voiceschanged" melden
  setTimeout(function () { synthListeners.emit(synth, "voiceschanged", { type: "voiceschanged", target: synth }); }, 0);
})();
