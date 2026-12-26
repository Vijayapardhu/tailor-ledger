# కుట్టు పుస్తకం · Telugu tailoring book

Use [Kuttu-Pustakam.apk](../Kuttu-Pustakam.apk) on Android 7 or newer. This is a locally built hackathon release signed with the laptop’s existing Android debug keystore. No store publishing, customer messages or automatic installation. Use fictional names, dummy numbers and synthetic samples only. This app starts empty. It does not import or share the separate browser ledger.

## Guided order in version 1.1

Use synthetic samples only. For example, prepare a single note with **measurements Chest 34 in, sleeve 12 in** and a white paper bag with large **CMR** lettering. The app has no preloaded examples. A spoken instruction requires a supported Telugu voice or the Sarvam session described below. The app also shows each prompt on screen.

1. Press **నొక్కి మాట్లాడండి** and say **కొత్త ఆర్డర్ తీసుకోవాలి**, or tap **కొత్త ఆర్డర్**. A bottom sheet asks **ఫోన్ నంబర్ ఎంచుకోండి**.
2. Tap **కాంటాక్ట్** to choose one name and number. Alternatively press **చెప్పండి** and say **కొత్త కస్టమర్** or **new customer**. You can also tap **కొత్త కస్టమర్**. Enter a fictional number such as 0000000000. Tap **తర్వాత · పేరు చెప్పండి**. After prompting for the name the app starts the microphone. Say **అనూష**. Use the keyboard option if needed. Check the selected contact on the next screen. A new typed number is stored with the order. The optional prefilled Contacts screen requires a final Android save. Choose a device-only account or uncheck the option to prevent contact sync.
3. At **కొలతల ఫోటో ఇవ్వండి**, choose **కెమెరా** or **గ్యాలరీ**. Compare the displayed measurements and units with the photo. Tap the picture to zoom. Check the full transcript if only a portion was extracted. Only measurements are proposed here. Text from the photo cannot change the chosen name, number or price. If anything is wrong, use **మళ్ళీ చెప్పండి** to dictate the complete corrected measurements or **సవరించండి** to edit. If the photo is unreadable, retry or dictate the measurements.
4. Tap **OK**, or press **OK చెప్పండి** and say **ఓకే**. The assistant asks for the customer's cover and opens the camera automatically after the prompt. Centre the cover and keep its printed markings visible. Cancelling leaves the camera and gallery buttons available. Review the estimated shade and visible lettering, correct any mistakes and confirm again. If the cover isn't available you can defer it.
5. Enter or speak a price such as **500**, or leave the price unknown. Optionally say the storage location and garment using the individual mic buttons. **అడ్వాన్స్, తేదీ, ఇతర వివరాలు** opens the editor to add a payment, date, bag tag and other details. **నేనే నమోదు చేస్తాను** switches to the editor at any time. No order is committed until **సరిచూశాను · సేవ్**. If prompted, check similar orders before saving.
6. Ask **అనూష ఏ కవర్ తెచ్చింది?** or **Which cover did Anusha bring?** on the home mic. The assistant reads the saved description and last recorded location for a single candidate. Check the actual cover against the photo. For multiple orders choose the photo and tap the speaker. Open the order to change its location when moved. The app cannot detect physical moves.
7. Ask **అనూష బాకీ ఎంత?**, **How much is Anusha’s outstanding money?** or **Anusha baki?**. A name selects a candidate phone account. If different accounts have the same name, select the number before hearing the balance. Approximate name matches can be wrong. Verify the shown name and number. Unknown prices are flagged separately. A ₹500 order with a ₹100 payment contributes ₹400 outstanding. **బాకీ ఎంత?** asks for the whole book. Tap a saved order, use **చెల్లింపు చేర్చండి** to record money received, then confirm and save. Delivery status and payment status are independent.

Voice input starts from an explicit mic action. In Sarvam mode press **అయింది** to finish a recording early. The standalone home **కొలతల ఫోటో** shortcut still opens the original direct photo editor. Use **కొత్త ఆర్డర్** for the guided conversation.

## Phone mode and optional Sarvam

Phone mode is the default. Private JSON and photo copies are in Android’s no-backup directory. No database, login or sync. Uninstalling or clearing app data loses the book. There is no separate encryption, backup or recovery feature. The original gallery image can still be stored or synced by other apps. Camera and voice work depend on device support and permission.

On-device speech recognition needs Android 12+ and an available Telugu model. Spoken answers require an installed offline Telugu voice. Offline commands work best with the labels above and digits. The fallback scanner uses [bundled ML Kit Latin text recognition](https://developers.google.com/ml-kit/vision/text-recognition/v2/android) for printed text. It cannot reliably read Telugu handwriting. Cover colour is a pixel estimate in the central area. Lighting and backgrounds can mislead it. No dominant colour means the colour is omitted. Cover pictures stay local. Search uses normalized substrings and approximate Telugu/English name sounds. False matches and misses are possible. It never combines records.

For optional AI with the laptop and one USB-debugging phone, use a trusted connection and an existing key in the server environment or the ignored **tailor-ledger/.env** file. Keep the key out of the APK. From **tailor-ledger** run the following in PowerShell, skipping the last command if the server is already running.

```powershell
& "$env:ANDROID_HOME\platform-tools\adb.exe" reverse tcp:4173 tcp:4173
node server.mjs
```

Tap **Sarvam OFF** and accept the session prompt. Tap **Sarvam ON** to turn it off. The server binds only to 127.0.0.1. It does not authenticate individual local clients. Stop it when done and remove USB forwarding with `adb reverse --remove tcp:4173`. Without a computer connection, use phone mode. The server checks for a key, not account validity. Live processing requires internet and may incur charges.

- [Saaras](https://docs.sarvam.ai/api-reference/speech-to-text/transcribe) receives a microphone clip of up to 24 seconds. Tap **అయింది** when finished.
- [Document AI](https://docs.sarvam.ai/doc-ai/extract/overview) receives the measurement image. The bridge accepts JPEG/PNG up to 6 MB. It rejects partial jobs.
- [Sarvam 105B Conversations](https://docs.sarvam.ai/api-reference/chat/chat-completions-v1) receives a note and the current draft fields for reconciliation. Only literal fragments from the note can be offered as changes. This check cannot guarantee correct interpretation. Review dates, units and amounts. No fuzzy merge or automatic payment.
- [Mayura](https://docs.sarvam.ai/api-reference/text/translate-text) translates Telugu search phrases into English to help match contact names. Both queries are shown.
- [Bulbul](https://docs.sarvam.ai/api-reference/text-to-speech/convert) receives text for Telugu readback, including order or cover details when spoken. Readback is limited to 950 characters. The device voice is a fallback.

The laptop bridge does not store requests. Sarvam processing is remote, and provider retention is outside the app. Source text and changes remain in the order history. Corrections replace entire fields. Voice recordings are temporary. Unconfirmed drafts may be lost if Android kills the app. Unknown prices are excluded from money totals and counted separately. Amounts use integer paise. Customers sharing a number count as one account. Each order with no number counts separately. Dates are verbatim notes, with no automatic overdue inference.

## Rebuild and check

Built with Flutter 3.32.4, Dart 3.8.1, Android SDK 36, NDK 27.0.12077973, JDK 21 and Gradle 8.12. From this directory run `flutter pub get`, `dart analyze`, `flutter test` and `flutter build apk --release`. The output is **build/app/outputs/flutter-apk/app-release.apk**. From the parent directory run `node --test server.test.mjs`.

Flutter tests exercise calculations, contact grouping, local persistence, photo copying and failure recovery, and 375-pixel guided flows with simulated speech, contact selection, OCR and camera results, including cancellation and named balance questions. The Node tests use mocked HTTP responses. A separate live chat greeting succeeded. No handset or emulator installation, real microphone, camera, contact write, native OCR accuracy or end-to-end Sarvam phone flow has been verified.

