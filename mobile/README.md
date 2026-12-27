# Kuttu Pustakam • కుట్టు పుస్తకం • 1.8.1+13

Local Android hackathon build. Use fictional records and images only. The release variant uses debug signing. Do not uninstall a previous copy to resolve a signing conflict. Uninstalling or clearing app data may erase the only copy of the ledger.

## Spoken prices and review

Use the price microphone in guided intake or Payments. Say one price, for example “ధర ఐదు వందల యాభై రూపాయలు” or “₹1,250.50”. Check the displayed amount and confirm Save. Unclear input leaves the existing price untouched. The parser supports digits and a limited set of Telugu, English and Hindi number words. It does not infer payments. Edit accepted phrases in lib/models/spoken_price.dart and add regression cases to test/spoken_price_test.dart.

[Order review](docs/screens/order-review.png) groups customer details, amounts, garment, measurements and bag information. Edit returns to the draft. Change the layout in lib/features/orders/order_review.dart. Speech tests use simulated transcripts. Check first-utterance capture on a physical phone in both device and Sarvam modes.

## Finding your way around

[Home](docs/screens/studio-home.png) · [Order](docs/screens/details-after.png) · [Measurements](docs/screens/measurements.png) · [Payments](docs/screens/payments.png)

Speak and New order stay at the bottom of Home. Tap a total to filter, then tap it again to return. The camera at the end of the empty search field opens a measurement photo. The speaker beside an order reads the bag information. Choose the customer, garment or a task row on the order screen to edit it. Use the arrow at the top to return from measurements. Each spoken measurement stays in the draft until reviewed and saved. The payment bar shows the proportion paid. The large number above it shows the outstanding balance.

For UI changes start in lib/widgets/theme.dart for typography and colour, studio_art.dart for the custom machine and seams, features/home/ledger_header.dart for totals and bottom actions, and features/orders/measurement_sheet.dart and payment_summary.dart for the two task views. Check test/studio_test.dart across the three locales. The screenshot harness uses fictional data.

## Ask the ledger

Use the existing Home mic once per turn or the chat bubble for text. The reply appears under the mic. Tap the speaker to repeat, expand earlier questions or use the close icon to clear. An ordinary new order request still opens guided intake. Order lookup is read-only. Changes require the editor and save review.

[Telugu screenshot with synthetic records](docs/screens/conversation.png). Try a saved fictional name with “అనూష బాకీ ఎంత?” and then “ఆమె కవర్ ఎక్కడ?” or “మరి కొలతలు?”. Try “ఈరోజు ఏవి?”, “రేపటి ఆర్డర్లు”, “గడువు దాటినవి” or “మొత్తం లెక్క”. English and Hindi questions are also supported. The app handles one topic per turn. Names and tag matches need human verification. Shared or similar names may be ambiguous. Choose a candidate before relying on a reply. Unpriced orders cannot establish the full balance. Today, tomorrow and overdue queries use the local calendar and only unambiguous YYYY-MM-DD dates on open orders. Other date text is left untouched and counted as unclear.

The active selection expires after five minutes and resets on search, filtering, saved changes or ending the conversation. The last five exchanges plus the current one stay in memory until cleared. No recording or chat archive is added to the ledger by the question feature. Prior ledger history and images are not indexed as facts. This is a bounded order assistant, not a general chatbot. It can misinterpret names, translations and complex questions.

Tap the cloud icon on Home to connect directly to Sarvam. The 105B Conversations request includes the current text and previous topic only. It returns an intent and a verbatim subject. The phone looks up records, computes money and prepares replies locally. Opted-in Saaras, Mayura and Bulbul may receive audio, query text and spoken reply content respectively. Without Sarvam, local rules still support common queries. Device voice depends on installed recognition and TTS.

Modify lib/models/conversation.dart for ledger facts, ../conversation.mjs for the provider contract, features/home/conversation_panel.dart for presentation and home_page.dart for session management. Telugu defaults to Hind Guntur. With Telugu selected, open Settings on Home and tap Telugu lettering to choose Hind Guntur, Mandali or Noto Sans Telugu. Profile stores the family locally. See lib/l10n/language.dart and lib/widgets/theme.dart for fallback order. Fonts and SIL licenses from [Google Fonts](https://github.com/google/fonts/tree/main/ofl) ship in assets/fonts. No runtime font download is required.

## First order

1. Enter the tailor's name and choose తెలుగు, English or हिन्दी. Telugu is the initial choice. Change either in settings later. Existing customer text stays as entered.
2. Tap the microphone and say “కొత్త ఆర్డర్ తీసుకో” or use New order. Pick a phone contact or enter a number and say the name. Saving a new phone contact requires the Android contacts screen and your approval.
3. Photograph one page closely and squarely, or select a photo. Read the proposed measurements against the original. Speak a correction or type it, then confirm. The next camera prompt is for the cover.
4. Centre the cover in good light. Confirm its colour and visible lettering. Record the handwritten tag and physical shelf yourself. Update the location when moving it. There is no tracking sensor.
5. Review the garment, name, number, measurements, units, due date, status and price before saving. Compare duplicate candidates. Enter each payment once and check the balance. Unknown prices cannot establish a zero balance.
6. Try “అనూష బాకీ ఎంత?” or “అనూష కవర్ ఎక్కడ?” with a fictional matching order. Check the photo, number and tag before taking any bag. Search by text if speech fails. Spelling variants, shared phones and identical names require judgement.

## Order details

[Previous view](docs/screens/details-before.png) · [Overview](docs/screens/details-after.png) · [Measurements](docs/screens/measurements.png) · [Practice](docs/screens/practice.png). These are Flutter test renders with fictional records. Run flutter test --no-pub test/render_details.dart on this Windows setup with FLUTTER_ROOT set to refresh the after views under build/.

Tap the name to edit customer details, or garment and due date to update work status. Three large rows open measurements, bag and payments. Back returns to the summary without discarding the draft. Save appears for new or edited orders and still requires review. The top overflow menu holds typed order notes, previous changes and deletion.

## Tap or hold to add measurements

Practice appears after setup or once for an existing profile. The first lesson is a single tap and a pause. The second uses a hold and release. Each lesson displays what the device heard for the user to check. The example is a prompt and is never recorded as a real order. Practice uses the local recognizer only. Skip when unavailable, or replay through settings. The mic practice flag is stored with profile preferences. Ledger files are unchanged.

A tap starts listening. Pause after one phrase. The device recognizer ends its own session. With Sarvam enabled the app checks Android recording peaks every 120 ms and ends after about 1.45 seconds of quiet following at least two above-threshold readings. An optional stop control is available in noise. No detected voice after about 7.5 seconds ends without upload. Fans, sewing machines, quiet speech and long pauses can affect these thresholds. Check transcripts before saving. The ordinary order-note flow still asks for a choice of original or cleaned text.


On the measurement step or the editor's measurement row, hold the green mic until it changes to listening. Say one line such as “షోల్డర్ 33” and release. Wait for the line to appear. Repeat for each measurement. The app appends the raw transcript without converting units or numbers. Review all lines, edit if needed and press Continue to proceed to the cover. The editor keeps the draft until Save and final confirmation. Tapping and holding both append a line. Use the pencil to replace or correct an existing value. The bottom general order mic is separate.

The hold flow uses local speech when available or Dictate when enabled. A first-use permission prompt can interrupt the hold. Grant permission and hold again. Use short phrases. Android recognition can stop on silence before release. Dictate has a 24-second safety timer. Transcription appears after processing, with cleaned evidence for comparison when available. Pending unsaved lines are not durable if the process closes.

Modify features/orders/measurement_mic.dart for gesture handling, services/assistant.dart for capture and features/orders/draft.dart for append semantics. Keep the active microphone at a stable ListView index as progress indicators appear.

## Local and optional processing

Manual CRUD, search, payments, photos and backups require no server. The Android system camera and photo picker handle capture. If unavailable use the gallery or enter details directly. Grant microphone access only when needed. Device recognition requires Android 12+ with a compatible local recognizer and language pack. Device playback requires a compatible TTS voice. Keep using text when voice is unavailable. Some system controls follow the Android locale.

## Direct Sarvam test mode

On the phone, tap the cloud icon on Home, enter a temporary Sarvam API key and choose Allow. The switch enables requests. The first actual request checks provider access. Tap the cloud again to disconnect before handing over the phone. Re-enter the key after closing the session or restarting. The app does not write it into the APK, profile or backups. Do not share keys in chat or build flags. Rotate previously shared keys.

This private test build sends HTTPS requests directly to api.sarvam.ai. Internet is required. No laptop, USB, port forwarding or Node process is required for Android. A compromised phone or keyboard could expose the session secret. For distribution use an authenticated service with server-side secrets, rate limits and per-user authorization. The separate browser demo still uses server.mjs.

When enabled, audio, notebook photos, notes, previous fields for reconciliation, queries and spoken replies can leave the phone directly to Sarvam. This may include names, numbers, locations and balances. Retention and billing at the provider have not been validated. Cover recognition runs locally, but spoken descriptions may use cloud playback.

- [Dictate clip](https://docs.sarvam.ai/api-reference/dictate/clip) for spoken order notes and guided measurement corrections. Compare the transcript with the cleaned version, choose the original if numbers differ, or cancel. Accepted evidence is kept with the order. Missing cleanup falls back to raw. Missing raw text fails. The app caps recording at 24 seconds, the mobile client rejects declared Dictate durations over 30 seconds, files over 6 MB and oversized notes. Use short clips under 1,000 characters. Playback reads up to 950 code points. Review the full visible text.
- [Saaras v4](https://docs.sarvam.ai/api-reference/speech-to-text/transcribe) handles commands. [105B Conversations](https://docs.sarvam.ai/api-reference/chat/chat-completions-v1) proposes literal fields. A matching substring may still be assigned to the wrong field. [Mayura](https://docs.sarvam.ai/api-reference/text/translate-text) assists search and [Bulbul v3](https://docs.sarvam.ai/api-reference/text-to-speech/convert) reads text. The selected intersection is te-IN, hi-IN and en-IN. See [Dictate language coverage](https://docs.sarvam.ai/api/api-guides-tutorials/dictate/how-to/audio-and-languages). Provider availability and language quality still require testing.
- [Document AI Extract](https://docs.sarvam.ai/doc-ai/extract/overview) is asked for pen-written measurement lines only. The app also filters common RALCO branding, English calendar text and isolated day numbers. sho = shoulder and luu = loose. Unknown marks and fractions stay literal. No assumed units. This is prompt-based separation plus filtering. Overlapping handwriting may be lost and printed characters may slip through. Check the photo. Offline, keep the image and dictate or enter measurements. ML Kit reads Latin cover lettering only. Cover detection is offline. Frame the bag so it fills the centre and include several motifs. Repeated, contrasting five-pointed stars and dots are estimated from connected shapes. Small, faded, overlapping, folded or outline motifs can be missed. Similar shapes can be confused. A prominent Latin brand next to a recognized Shopping Mall descriptor can be spoken with the colour before human review. Other lettering is separate and requires explicit selection. ML Kit may miss a stylized logo. When the brand is missing or incorrect, dictate or edit it. Neither the full OCR output nor branch addresses are included in the automatic spoken shop summary. Edit or dictate a replacement before approving. Old descriptions are unchanged. Retake or edit old scans to remove incorrect lettering.

## Recovery

Export from profile settings before updates. Keep the completed file private on separate secure storage. The unencrypted JSON contains payments, history and embedded photos, excludes the local profile and is limited to 48 MiB including encoding. Large ledgers, missing photos and low memory can prevent export. Confirm a trial restore on a separate synthetic ledger before relying on it. Import validates structural data and media references, previews a count and replaces the ledger after approval. It does not merge. Only restore trusted exports. A valid file structure does not authenticate the contents.

App storage uses book.json and private image files. Legacy lists are read in place. The next confirmed write uses schema 2 with a flushed temporary file and rename. previous.json retains one prior generation including referenced media. Loading failure offers recovery instead of silently starting empty. Recovery preserves damaged data for diagnosis. A previous generation can lose the latest edit. Unsaved drafts or camera results can be lost if Android kills the process. Retake and verify. Do not downgrade older readers onto a schema 2 ledger.

## Change guide

    lib/main.dart                       bootstrap, recovery and navigation root
    lib/l10n/{language,messages}.dart    locale registry, copy and templates
    lib/models/order.dart               fields, validation, payments and totals
    lib/models/{search,questions}.dart  index, matching and account answers
    lib/models/diary.dart               shorthand and print filters
    lib/storage/{book,profile}.dart     versioning, media, backup and preferences
    lib/services/bridge.dart            session and Dictate contract
    lib/services/sarvam_http.dart       direct HTTPS and multipart upload
    lib/services/sarvam_models.dart     diary and 105B response validation
    lib/services/{assistant,photos}.dart  device calls, voice and photo proposals
    lib/features/setup/                 onboarding, mic practice, profile and backup UI
    lib/features/home/                  search, dashboard and order cards
    lib/features/orders/                overview, focused editor, mic, draft and intake
    lib/widgets/                        theme, dialogs and repeated controls
    android/app/src/main/java/in/selvedge/tailor_book/
      MainActivity.java                 method routing, contacts and permissions
      PhoneAudio.java / PhoneSpeech.java recording, playback and local recognition
      BagScanner.java / CoverFeatures.java  optional OCR and local colour/shape estimates
      Documents.java                     Android document picker
    ../server.mjs / ../diary.mjs         browser demo calls and diary schema
    test/ / tool/profile.dart            regression suite and synthetic benchmark

Change guided steps in intake.dart, draft state in draft.dart and the final review in order_page.dart. When adding fields update validation, backup round trips, prompts and literal checks together. Preserve stored status IDs. Add languages across the enum, messages, inline tr templates, question patterns, shorthand, server allowlist and speech tests. Check all product language lists before enabling a locale. The active language is app-wide for one tailor. Use Material icons with tooltips or adjacent text.

## Reproduce with existing tools

From mobile using Android Studio JBR 21 as JAVA_HOME and existing SDK caches, run

    flutter analyze --no-pub
    flutter test --no-pub -r expanded
    dart tool/profile.dart
    flutter build apk --release --no-pub
    node --test ../server.test.mjs

The APK appears in build/app/outputs/flutter-apk/app-release.apk. The landing page serves a separate checked copy at the project root. Refresh fictional captures with FLUTTER_ROOT set to the local SDK and flutter test --no-pub test/render_site.dart. See ../AUDIT.md for remaining validation and security work.

Run the pure Java image checks from mobile using JBR 21 in PowerShell.

    javac -d build/cover-check android/app/src/main/java/in/selvedge/tailor_book/CoverFeatures.java tool/CoverFeaturesTest.java
    java -cp build/cover-check in.selvedge.tailor_book.CoverFeaturesTest

## Setup and display
First launch uses features/setup/setup_page.dart for language and name and mic_practice.dart for tap and hold. Change the shared layout in features/setup/lesson_page.dart. Run flutter test --no-pub test/render_details.dart with FLUTTER_ROOT set to verify all four screen positions, transcript review and keyboard clearance. Illustrations are drawn offline in widgets/lesson_art.dart. Existing profiles skip completed steps. Use Settings to repeat practice.

features/setup/settings_page.dart saves each preference locally and exposes the existing backup controls. Export contains private information in plain text. Store it securely. Restore replaces the order book after confirmation. Profile preferences are separate from order backups.

widgets/app_zoom.dart scales the navigator with adjusted keyboard and safe-area insets. App zoom defaults to 100%, ranges from 90% to 120%, and caps enlargement to keep at least 320 logical pixels when available. Android text preferences remain active. Verify keyboard, TalkBack, landscape, camera return and restore on hardware before distribution.
