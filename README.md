# Kuttu Pustakam

[Visit the website](https://vijayaapardhu.dev/tailor-ledger/) · [Download the Android APK v1.8.0](https://github.com/Vijayapardhu/tailor-ledger/releases/download/v1.8.0/Kuttu-Pustakam.apk) · [Setup guide](https://vijayaapardhu.dev/tailor-ledger/setup.html)

Kuttu Pustakam is a voice-first Android order book for tailors. Track measurements, fabric bags and payments in Telugu, Hindi or English.

**Android 7+ · 89.9 MB · Debug-signed hackathon preview.** Use fictional data and back up existing orders before updating. The Android app connects directly to Sarvam over the internet with a temporary session key. Manual orders, search and payments work offline.

Start with the [Android guide and file tree](mobile/README.md) and [audit, test evidence and open risks](AUDIT.md). The Android ledger starts empty.

Run **node landing/serve.mjs** from this folder and open [the local landing page](http://127.0.0.1:4180/). LANDING_PORT overrides 4180. No provider key is involved. The landing page links to the setup guide and the APK on GitHub Releases. APK binaries are excluded from Git. For an existing Playwright environment run **python landing/check.py** with the local site running. Captures show fictional test orders. Change layout in landing/index.html and site.css, language examples in site.js, and refresh the two screenshots with mobile/test/render_site.dart. The spoken phrases on the website are examples only.

## Original Selvedge browser demo

Run `node server.mjs` in this folder with Node 26 (tested) and open http://127.0.0.1:4173 in the same machine's browser. No packages or build step. Use a narrow browser or device emulation for mobile. The server binds to loopback only. Stop with Ctrl+C.

Six fictional orders initialize once per browser origin. Search A12 to see two possible bags. Compare customer, contact, garment and physical tag. Open the correct card, edit Bag location and save when moved. Search TEST002 or Meera for other examples. Status filters narrow results. Unknown fields can remain blank. Supply at least one identifier. Duplicate warnings are advisory. Delete requires confirmation.

Storage is plain localStorage in this browser profile. Clearing site data erases orders. No backups, sync, authentication, movement history, physical tracking or customer messaging. Use one tab. Dates are local calendar dates. Measurements are free text with one unit selector, so label individual mixed units. Search ignores punctuation and case, without fuzzy spelling. Only synthetic data, photos and voice samples should be used.

## Optional Sarvam

Provide an existing SARVAM_API_KEY in the server process environment before starting Node or in the ignored .env file in this directory. Refresh the page after changes. Never put a key in browser code. Key presence enables controls but does not validate access. Calls may cost money. Without a key the assistant shows manual mode. There are no simulated AI responses in the app.

Open an order or New order, expand Sarvam assistant and choose an action. Files go to Sarvam via the local server on Read file. Use one cropped synthetic order per JPEG/PNG or a short recorded audio file such as WAV (6 MB limit). No in-app recorder. Compare preview to transcript. Read file replaces the source note on success. Translation and comparison use that editable note (keep under 1000 characters). Compare sends up to ten full orders selected by literal normalized identifier containment. It can miss matches or include unrelated ones. Speech uses the current form summary after confirmation. Play the returned audio manually.

Outputs show the source and an uncertainty warning. Compare asks for field evidence and conflicts. Models may still misread, omit or invent details. Verify against the original, leave unresolved data blank and enter confirmed values yourself. No automatic writes or merges. Successful output requires review before save. Closing the dialog discards drafts and review evidence. Remote processing may continue after closing. Only manual fields persist. Provider retention is outside this app.

Official references used for the adapters

- [Document AI Extract](https://docs.sarvam.ai/doc-ai/extract/overview) — schema-based note transcription, 30 polls at three-second intervals, partial results rejected.
- [Saaras v4](https://docs.sarvam.ai/api-reference/speech-to-text/transcribe) — audio transcription.
- [Sarvam 105B](https://docs.sarvam.ai/api-reference/chat/chat-completions-v1) — structured suggestions and comparison.
- [Mayura v1](https://docs.sarvam.ai/api-reference/text/translate-text) — auto-detect to Indian English.
- [Bulbul v3](https://docs.sarvam.ai/api-reference/text-to-speech/convert) — English playback.

## Verification

Run `node --test` for mocked adapters, partial job failure, bad media, empty response, throttling, missing key and origin checks. With server running, `python smoke.py` uses existing Python Playwright and Chromium in an isolated 375px browser context for manual CRUD, search, reload, movement and mocked AI failure/review. Neither test needs an API key. No live Sarvam requests verified. Model availability, handwriting quality, language and codec support, speech accuracy and account permissions remain untested.

