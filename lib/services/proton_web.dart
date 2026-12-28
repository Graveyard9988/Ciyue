import "dart:convert";

import "package:ciyue/models/language.dart";
import "package:ciyue/services/proton_translate.dart";

bool isProtonPage(Uri url) =>
    url.scheme == "https" &&
    url.host == protonWeb.host &&
    url.port == 443 &&
    url.userInfo.isEmpty &&
    url.path == "/";

const _labels = {
  "auto": "Auto",
  "fa": "Persian",
  "de": "German",
  "es": "Spanish",
  "ru": "Russian",
  "vi": "Vietnamese",
  "bn": "Bangla",
  "nb": "Norwegian",
  "zh": "Chinese (Simplified)",
  "zh_HK": "Chinese (Traditional)",
  "zh_TW": "Chinese (Traditional)",
};

/// Drive only the visible text form. Wait for each picker to re-render before
/// advancing. Never submit to the site's default language on a selector miss.
String protonFormScript(String text, String from, String to) {
  String? label(String code) => _labels[code] ?? languageMap[code];
  final args = jsonEncode([label(from), label(to), text]);
  return '''
(() => {
  if (window !== window.top || location.origin !== "${protonWeb.origin}" ||
      location.pathname !== "/") return "blocked";
  const [from, to, text] = $args;
  if (!from || !to || to === "Auto") return "unsupported";
  const all = selector => [...document.querySelectorAll(selector)]
    .filter(el => el.getClientRects().length);
  const input = all("main textarea.translate-text__input")[0];
  if (!input || input.disabled || input.readOnly) return "wait";
  if (input.value) return input.value === text ? "done" : "occupied";
  const welcome = all('[role="dialog"] [aria-label="Welcome to Proton Translate"]')[0];
  if (welcome) {
    welcome.querySelector('button[aria-label="Close"]')?.click();
    return "wait";
  }
  const tabs = all("main .translate-languages__current");
  const more = all("main .translate-languages__more");
  const pressed = all('main .translate-languages__tab[aria-pressed="true"]');
  const labels = tabs.length === 2 ? tabs : pressed;
  const buttons = tabs.length === 2 ? tabs : more;
  if (labels.length !== 2 || buttons.length !== 2) return "wait";
  for (const [i, name] of [from, to].entries()) {
    if (labels[i].innerText.trim() === name) continue;
    const options = all('button.translate-picker__option');
    if (options.length) {
      if (buttons[i].getAttribute("aria-expanded") !== "true") return "wait";
      const match = options.find(el => el.innerText.trim() === name);
      if (!match) return "unsupported";
      match.click();
    } else if (buttons[i].getAttribute("aria-expanded") !== "true") {
      buttons[i].click();
    }
    return "wait";
  }
  if (all('[role="dialog"]').length) return "wait";
  if (input.maxLength > 0 && text.length > input.maxLength) return "unsupported";
  Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype, "value").set.call(input, text);
  input.dispatchEvent(new Event("input", {bubbles: true}));
  return "done";
})()
''';
}
