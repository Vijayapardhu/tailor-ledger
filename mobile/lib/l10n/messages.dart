import 'language.dart';
export 'language.dart';

abstract final class Msg {
  static String get app => tr('కుట్టు పుస్తకం', 'Kuttu Pustakam', 'सिलाई बही');
  static String get name => tr('పేరు · Name', 'Name', 'नाम');
  static String get phone => tr('ఫోన్ · Phone', 'Phone', 'फ़ोन');
  static String get garment => tr('దుస్తులు · Garment', 'Garment', 'कपड़ा');
  static String get sizes => tr(
    'కొలతలు · Measurements & units',
    'Measurements & units',
    'नाप और इकाई',
  );
  static String get due =>
      tr('ఇవ్వాల్సిన రోజు · Due date', 'Due date', 'देने की तारीख');
  static String get tag => tr('ట్యాగ్ · Bag tag', 'Bag tag', 'थैली का टैग');
  static String get cover => tr(
    'కవర్ గుర్తులు · Colour / print',
    'Bag colour and print',
    'थैली का रंग और छपाई',
  );
  static String get location =>
      tr('పెట్టిన చోటు · Location', 'Storage location', 'रखने की जगह');
  static String get price => tr('మొత్తం ₹ · Price', 'Price ₹', 'कीमत ₹');
  static String get noCover => tr(
    'కవర్ గుర్తులు నమోదు కాలేదు',
    'No bag description recorded',
    'थैली का विवरण नहीं है',
  );
  static String get noPlace => tr(
    'పెట్టిన చోటు నమోదు కాలేదు',
    'No location recorded',
    'जगह दर्ज नहीं है',
  );
  static String get identify => tr(
    'పేరు, ఫోన్ లేదా ట్యాగ్ చెప్పండి',
    'Enter a name, phone or tag',
    'नाम, फ़ोन या टैग दें',
  );
  static String get checkPhone =>
      tr('ఫోన్ నంబర్ సరిచూడండి', 'Check the phone number', 'फ़ोन नंबर जाँचें');
  static String get checkPrice =>
      tr('మొత్తం సరిచూడండి', 'Check the price', 'कीमत जाँचें');
  static String get overpaid => tr(
    'చెల్లింపు మొత్తం కంటే ఎక్కువ',
    'Payment exceeds price',
    'भुगतान कीमत से ज़्यादा है',
  );
  static String get unknownAccount => tr(
    'ఆ పేరుతో ఖాతా దొరకలేదు. పేరు లేదా ఫోన్ నంబర్ మళ్ళీ చెప్పండి.',
    'No match. Say a name or phone number again.',
    'खाता नहीं मिला। नाम या नंबर फिर बोलें।',
  );
  static String get chooseAccount => tr(
    'ఒకేలా వినిపించే పేర్లు ఉన్నాయి. ఫోన్ నంబర్ చూసి ఎంచుకోండి.',
    'Similar names. Choose the phone number.',
    'एक जैसे नाम हैं। नंबर देखकर चुनें।',
  );
  static String get thisAccount => tr('ఈ ఖాతా', 'This account', 'यह खाता');
  static String get unpriced => tr(
    'బాకీ లెక్కించడానికి ధర నమోదు కాలేదు.',
    'No price recorded. Balance unknown.',
    'कीमत नहीं है। बकाया पता नहीं है।',
  );
  static String get settled =>
      tr('బాకీ లేదు.', 'Nothing outstanding.', 'कोई बकाया नहीं।');
  static String get noTts => tr(
    'తెలుగు వాయిస్ అందుబాటులో లేదు · Read text on screen',
    'Voice unavailable. Read the text on screen.',
    'आवाज़ उपलब्ध नहीं। स्क्रीन पर पढ़ें।',
  );
  static String get micPermission => tr(
    'మైక్ అనుమతి ఇవ్వండి',
    'Allow microphone access',
    'माइक की अनुमति दें',
  );
  static String get listening =>
      tr('వింటున్నాను…', 'Listening…', 'सुन रहे हैं…');
  static String get speakNow => tr('చెప్పండి…', 'Speak now…', 'अब बोलें…');
  static String get cancel => tr('రద్దు', 'Cancel', 'रद्द करें');
  static String get done => tr('అయింది', 'Done', 'पूरा हुआ');
  static String get okay => tr('సరే', 'OK', 'ठीक है');
  static String get all => tr('అన్నీ', 'All', 'सभी');
  static String get outstanding => tr('బాకీలు', 'Outstanding', 'बकाया');
  static String get pending => tr('పని మిగిలింది', 'Open orders', 'बाकी काम');
  static String get missing => tr('ధర లేదు', 'No price', 'कीमत नहीं');
  static String get account => tr('ఖాతా', 'Account', 'खाता');
  static String get consent => tr(
    'డెమో డేటా మాత్రమే. మైక్ రికార్డింగ్, కొలతల ఫోటో, ప్రశ్నలు, నోట్స్, సవరణలు, చదివే ఆర్డర్ వివరాలు ఫోన్ నుండి నేరుగా Sarvam కు వెళ్తాయి. కవర్ ఫోటో ఫోన్‌లోనే ఉంటుంది. కీ ఈ సెషన్‌లో మాత్రమే ఉంటుంది. అనుమతించాలా?',
    'For this session Sarvam receives clips, measurement photos, questions, notes, draft fields and text for speech directly from this phone. The key stays in memory until switched off or the session ends. Bag images stay local. Use fictional data. Allow processing?',
    'इस सत्र में ऑडियो, नाप की फोटो, सवाल, नोट, ऑर्डर और पढ़ा जाने वाला पाठ सीधे फ़ोन से Sarvam को भेजा जाएगा। थैली की फोटो फ़ोन में रहेगी। केवल काल्पनिक डेटा लें। कुंजी केवल इस सत्र के लिए है। अनुमति दें?',
  );
  static String get allow => tr('అనుమతించు', 'Allow', 'अनुमति दें');
  static String get unavailable => tr(
    'Sarvam అందుబాటులో లేదు · ఇంటర్నెట్, కీ తనిఖీ చేయండి',
    'Sarvam unavailable. Check internet and API key.',
    'Sarvam उपलब्ध नहीं। इंटरनेट और कुंजी जाँचें।',
  );
  static String get device => tr('ఫోన్', 'Phone', 'फ़ोन');
  static String get noTranslation => tr(
    'Mayura అందుబాటులో లేదు · అసలు మాటలతో వెతికాను',
    'Translation unavailable. Used your original words.',
    'अनुवाद नहीं मिला। मूल शब्दों से खोजा।',
  );
  static String get notFound => tr(
    'దొరకలేదు. పేరు లేదా ట్యాగ్ చెప్పండి',
    'No match. Say the name or tag.',
    'नहीं मिला। नाम या टैग बोलें।',
  );
  static String get micFailed => tr(
    'మైక్ పని చేయలేదు. టైప్ చేయండి లేదా Sarvam కనెక్ట్ చేయండి',
    'Speech unavailable. Check the microphone or type instead.',
    'आवाज़ उपलब्ध नहीं। माइक जाँचें या टाइप करें।',
  );
  static String get wait => tr('ఒక్క నిమిషం…', 'Please wait…', 'कृपया रुकें…');
  static String get tapSpeak =>
      tr('నొక్కి మాట్లాడండి', 'Tap to speak', 'दबाकर बोलें');
  static String get example => tr(
    '“కొత్త ఆర్డర్”  •  “బ్లౌజ్ ఎక్కడ?”',
    '“New order” or “Where is the blouse?”',
    '“नया ऑर्डर” या “ब्लाउज़ कहाँ है?”',
  );
  static String get newOrder => tr('కొత్త ఆర్డర్', 'New order', 'नया ऑर्डर');
  static String get notePhoto =>
      tr('కొలతల ఫోటో', 'Measure photo', 'नाप की फोटो');
  static String get search => tr(
    'పేరు, ఫోన్, ట్యాగ్ లేదా కవర్',
    'Name, phone, tag or bag',
    'नाम, फ़ोन, टैग या थैली',
  );
  static String get empty =>
      tr('మొదటి ఆర్డర్ తీసుకోండి', 'Start your first order', 'पहला ऑर्डर लें');
  static String get noOrders =>
      tr('ఆర్డర్లు లేవు', 'No orders found', 'ऑर्डर नहीं मिले');
  static String get unknownPlace =>
      tr('చోటు తెలియదు', 'Location unknown', 'जगह पता नहीं');
  static String get where =>
      tr('ఎక్కడ ఉంది?', 'Hear bag and location', 'थैली और जगह सुनें');
  static String get choose =>
      tr('ఫోన్ నంబర్ ఎంచుకోండి', 'Choose a phone number', 'फ़ोन नंबर चुनें');
  static String get number => tr(
    'ఫోన్ నంబర్ నమోదు చేయండి',
    'Enter the phone number',
    'फ़ोन नंबर लिखें',
  );
  static String get customerName => tr(
    'కస్టమర్ పేరు చెప్పండి',
    'Say the customer’s name',
    'ग्राहक का नाम बोलें',
  );
  static String get photo => tr(
    'కొలతలు చెప్పండి లేదా ఫోటో ఇవ్వండి',
    'Speak or photograph measurements',
    'नाप बोलें या फोटो दें',
  );
  static String get correct => tr(
    'కొలతలు సరైనవేనా?',
    'Are the measurements right?',
    'क्या नाप सही हैं?',
  );
  static String get takeBag =>
      tr('కవర్ ఫోటో తీయండి', 'Photograph the bag', 'थैली की फोटो लें');
  static String get rightBag => tr(
    'కవర్ గుర్తులు సరైనవేనా?',
    'Is this the right description?',
    'क्या थैली का विवरण सही है?',
  );
  static String get howMuch => tr(
    'కుట్టు ధర ఎంత?',
    'What is the stitching price?',
    'सिलाई की कीमत क्या है?',
  );
  static String get chooseHint => tr(
    'ఫోన్ నంబర్ ఎంచుకోండి. లేదా మైక్ నొక్కి కొత్త కస్టమర్ అని చెప్పండి.',
    'Choose a phone number or tap the mic and say new customer.',
    'फ़ोन नंबर चुनें या माइक दबाकर नया ग्राहक बोलें।',
  );
  static String get enterHint => tr(
    'కొత్త కస్టమర్ ఫోన్ నంబర్ నమోదు చేయండి.',
    'Enter the new customer’s number.',
    'नए ग्राहक का नंबर लिखें।',
  );
  static String get sayName => tr(
    'కస్టమర్ పేరు చెప్పండి.',
    'Say the customer’s name.',
    'ग्राहक का नाम बोलें।',
  );
  static String get takeHint => tr(
    'వాళ్లు తెచ్చిన కవర్ ఫోటో తీయండి. గుర్తులు కనిపించేలా చూడండి.',
    'Take a photo of their bag. Show the printed markings.',
    'थैली की फोटो लें। छपाई साफ़ दिखाएँ।',
  );
  static String get noMarks => tr(
    'గుర్తులు చదవలేకపోయాను. కవర్ రంగు, గుర్తులు చెప్పండి.',
    'I couldn’t read the markings. Say its colour and print.',
    'छपाई नहीं पढ़ पाए। रंग और पहचान बोलें।',
  );
  static String get priceHint => tr(
    'కుట్టు ధర చెప్పండి. ఇంకా నిర్ణయించకపోతే తర్వాత నమోదు చేయండి.',
    'Say the price or add it later.',
    'कीमत बोलें या बाद में भरें।',
  );
  static String get moment => tr('ఒక్క క్షణం…', 'Working…', 'कृपया रुकें…');
  static String get retry => tr(
    'పూర్తి కాలేదు. మళ్ళీ ప్రయత్నించండి లేదా టైప్ చేయండి.',
    'Couldn’t finish. Retry or type instead.',
    'पूरा नहीं हुआ। फिर कोशिश करें या टाइप करें।',
  );
  static String get contactHint => tr(
    'కొత్త కస్టమర్ లేదా కాంటాక్ట్ అని చెప్పండి.',
    'Say new customer or contact.',
    'नया ग्राहक या संपर्क बोलें।',
  );
  static String get numberError =>
      tr('నంబర్ సరిచూడండి', 'Check the number', 'नंबर जाँचें');
  static String get nameError =>
      tr('పేరు మళ్ళీ చెప్పండి', 'Say the name again', 'नाम फिर बोलें');
  static String get plainName => tr('పేరు', 'Name', 'नाम');
  static String get bagPhoto => tr('కవర్ ఫోటో', 'Bag photo', 'थैली की फोटो');
  static String get check => tr('సరిచూడండి', 'Review', 'जाँचें');
  static String get reading =>
      tr('ఫోటో చదువుతున్నాను…', 'Reading photo…', 'फोटो पढ़ रहे हैं…');
  static String get shadeSource => tr(
    'ఫోన్ · రంగు, డిజైన్ అంచనా · ML Kit అక్షరాలు',
    'Device colour and pattern estimate · ML Kit lettering',
    'फ़ोन · रंग और डिज़ाइन का अनुमान · ML Kit अक्षर',
  );
  static String get shadeUnknown =>
      tr('రంగు స్పష్టంగా లేదు.', 'Colour unclear.', 'रंग स्पष्ट नहीं।');
  static String addPrint(String letters) => tr(
    'కవర్‌పై ఉంటే జోడించండి · $letters',
    'Add only if printed on the bag · $letters',
    'थैली पर लिखा हो तो जोड़ें · $letters',
  );
  static String get compare => tr(
    'ఫోటోతో పోల్చి సరిచూడండి.',
    'Check against the photo.',
    'फोटो से मिलाएँ।',
  );
  static String get missingSizes => tr(
    'కొలతలు కనిపించలేదు. మళ్ళీ ఫోటో తీయండి లేదా చెప్పండి.',
    'No measurements detected. Retake or dictate.',
    'नाप नहीं मिले। फिर फोटो लें या बोलें।',
  );
  static String get ambiguous => tr(
    ' కొన్ని వివరాలు అస్పష్టంగా ఉన్నాయి.',
    ' Some details are unclear.',
    ' कुछ विवरण अस्पष्ट हैं।',
  );
  static String get reviewSource => tr(
    ' అసలు టెక్స్ట్ సరిచూడండి.',
    ' Check the original text.',
    ' मूल पाठ जाँचें।',
  );
  static String get unclear => tr(
    'అస్పష్టమైన వివరాలు సరిచేయండి.',
    'Correct unclear details first.',
    'अस्पष्ट विवरण सुधारें।',
  );
  static String get verified => tr('సరిచూశాను', 'Reviewed', 'जाँच लिया');
  static String get notApproved => tr(
    'ఓకే అని వినిపించలేదు. మార్చాలంటే సవరించండి నొక్కండి.',
    'I didn’t hear OK. Use Edit to correct.',
    'ओके नहीं सुना। बदलाव के लिए संपादन चुनें।',
  );
  static String get digits => tr(
    'ధర అంకెల్లో నమోదు చేయండి',
    'Enter price in digits',
    'कीमत अंकों में दें',
  );
  static String get typed => tr('టైప్', 'Typed', 'टाइप');
  static String get camera => tr('కెమెరా', 'Camera', 'कैमरा');
  static String get gallery => tr('గ్యాలరీ', 'Gallery', 'गैलरी');
  static String get again => tr('మళ్ళీ చెప్పండి', 'Dictate again', 'फिर बोलें');
  static String get edit => tr('సవరించండి', 'Edit', 'सुधारें');
  static String get fullText => tr(
    'ఫోటోలో చదివిన పూర్తి టెక్స్ట్',
    'Full extracted text',
    'पूरा पढ़ा गया पाठ',
  );
  static String get approve => tr('OK చెప్పండి', 'Say OK', 'ओके बोलें');
  static String get retake =>
      tr('మళ్ళీ ఫోటో తీయండి', 'Retake photo', 'फिर फोटो लें');
  static String get contact => tr('కాంటాక్ట్', 'Contact', 'संपर्क');
  static String get newCustomer =>
      tr('కొత్త కస్టమర్', 'New customer', 'नया ग्राहक');
  static String get speak => tr('చెప్పండి', 'Speak', 'बोलें');
  static String get phoneNumber =>
      tr('ఫోన్ నంబర్', 'Phone number', 'फ़ोन नंबर');
  static String get next =>
      tr('తర్వాత · పేరు చెప్పండి', 'Next · Say name', 'आगे · नाम बोलें');
  static String get typeName =>
      tr('పేరు టైప్ చేయండి', 'Type name', 'नाम लिखें');
  static String get voiceName => tr('పేరు చెప్పండి', 'Say name', 'नाम बोलें');
  static String get oneOrder => tr(
    'ఒకే ఆర్డర్ కొలతలు స్పష్టంగా కనిపించేలా చూడండి.',
    'Show one order clearly.',
    'एक ही ऑर्डर साफ़ दिखाएँ।',
  );
  static String get dictateSizes =>
      tr('ఫోటో లేదు · కొలతలు చెప్పండి', 'Dictate measurements', 'नाप बोलें');
  static String get typeSizes =>
      tr('కొలతలు టైప్ చేయండి', 'Type measurements', 'नाप लिखें');
  static String get center => tr(
    'కవర్ మధ్యలో ఉంచండి. రంగు, పైనున్న అక్షరాలు కనిపించాలి.',
    'Centre the bag so its colour and print are visible.',
    'थैली बीच में रखें। रंग और छपाई दिखाएँ।',
  );
  static String get skipBag =>
      tr('కవర్ లేదు · తర్వాత', 'Add bag later', 'थैली बाद में');
  static String get sayPrice => tr('ధర చెప్పండి', 'Say price', 'कीमत बोलें');
  static String get typePrice => tr('ధర టైప్', 'Type price', 'कीमत लिखें');
  static String get sayPlace =>
      tr('చోటు చెప్పండి', 'Say location', 'जगह बोलें');
  static String get clothes => tr('దుస్తులు', 'Garment', 'कपड़ा');
  static String get openContacts => tr(
    'సేవ్ తర్వాత Contacts తెరవండి',
    'Open Contacts after saving',
    'सहेजने पर संपर्क खोलें',
  );
  static String get priceLater => tr(
    'ధర తర్వాత · సరిచూడండి',
    'Price later · Review',
    'कीमत बाद में · जाँचें',
  );
  static String get other => tr(
    'అడ్వాన్స్, తేదీ, ఇతర వివరాలు',
    'Advance, date and more',
    'अग्रिम, तारीख और विवरण',
  );
  static String get listen => tr('వినండి', 'Listen', 'सुनें');
  static String get details => tr('వివరాలు', 'Details', 'विवरण');
  static String get manual =>
      tr('నేనే నమోదు చేస్తాను', 'Enter manually', 'खुद भरें');
  static String get localMic =>
      tr('ఫోన్ మైక్', 'Phone microphone', 'फ़ोन माइक');
  static String get processing =>
      tr('మాటలు చదువుతున్నాను', 'Reading your note', 'नोट पढ़ रहे हैं');
  static String get draftError => tr(
    '105B అందుబాటులో లేదు. ఫోన్‌లో చదివిన వివరాలు సరిచూడండి.',
    '105B unavailable. Check the local reading.',
    '105B उपलब्ध नहीं। फ़ोन पर पढ़े विवरण जाँचें।',
  );
  static String get checkPaid =>
      tr('చెల్లింపు సరిచూడండి', 'Check payment', 'भुगतान जाँचें');
  static String get yes => tr('అవును', 'Yes', 'हाँ');
  static String get payment => tr('చెల్లింపు', 'Payment', 'भुगतान');
  static String get many => tr(
    'ఒకటి కంటే ఎక్కువ ఆర్డర్లు ఉన్నాయి. ప్రధాన స్క్రీన్‌లో ఫోటోలు సరిచూడండి.',
    'Several orders match. Compare photos on Home.',
    'कई ऑर्डर मिले। होम पर फोटो मिलाएँ।',
  );
  static String get centerPhoto => tr(
    'కవర్ మధ్యలో ఉండేలా ఫోటో తీయండి',
    'Centre the bag in the photo',
    'थैली बीच में रखें',
  );
  static String get oneNote => tr(
    'ఒక ఆర్డర్ కొలతలు మాత్రమే',
    'One order per photo',
    'एक फोटो में एक ऑर्डर',
  );
  static String get colourCheck => tr(
    'అంచనా మాత్రమే. రంగు, అక్షరాలు, ఫోటో సరిచూడండి.',
    'Estimated. Check colour and lettering against the photo.',
    'अनुमान है। रंग और छपाई जाँचें।',
  );
  static String get sayMarks => tr(
    'రంగు లేదా గుర్తులు చెప్పండి',
    'Describe the bag',
    'थैली का विवरण दें',
  );
  static String get finalHint => tr(
    'కస్టమర్, కొలతలు, యూనిట్లు, కవర్, బాకీ సరిచూశారా? నమోదు చేయని వివరాలు ఖాళీగా ఉంటాయి.',
    'Verify name, number, measurements, units, date, bag and amounts. Missing values stay blank.',
    'नाम, नंबर, नाप, इकाई, तारीख, थैली और रकम जाँचें। खाली विवरण खाली रहेंगे।',
  );
  static String get reviewOrder =>
      tr('వివరాలు సరైనవేనా?', 'Is the order correct?', 'क्या ऑर्डर सही है?');
  static String get verifiedSave =>
      tr('సరిచూశాను · సేవ్', 'Reviewed · Save', 'जाँचा · सहेजें');
  static String get saving => tr('సేవ్ చేస్తున్నాను', 'Saving', 'सहेज रहे हैं');
  static String get contactFailed => tr(
    'ఆర్డర్ సేవ్ అయింది. Contacts తెరవలేదు.',
    'Order saved. Couldn’t open Contacts.',
    'ऑर्डर सहेजा। संपर्क नहीं खुला।',
  );
  static String get deleteOrder =>
      tr('ఆర్డర్ తొలగించాలా?', 'Delete this order?', 'ऑर्डर हटाएँ?');
  static String get delete => tr('తొలగించు', 'Delete', 'हटाएँ');
  static String get deleting =>
      tr('తొలగిస్తున్నాను', 'Deleting', 'हटा रहे हैं');
  static String get leave =>
      tr('వెనక్కి వెళ్ళాలా?', 'Leave this order?', 'वापस जाएँ?');
  static String get discard =>
      tr('మార్పులు సేవ్ కావు.', 'Changes will be lost.', 'बदलाव खो जाएँगे।');
  static String get order =>
      tr('ఆర్డర్ వివరాలు', 'Order details', 'ऑर्डर विवरण');
  static String get save => tr('సేవ్', 'Save', 'सहेजें');
  static String get cloud => tr(
    'Sarvam · Saaras / 105B / Bulbul · డెమో మాత్రమే',
    'Sarvam · Voice and document processing',
    'Sarvam · आवाज़ और दस्तावेज़',
  );
  static String get local => tr(
    'ఫోన్‌లో మాత్రమే · ఫోటోలో ఇంగ్లీష్ అక్షరాలు మాత్రమే',
    'Phone only · Handwriting needs Sarvam',
    'केवल फ़ोन · लिखावट के लिए Sarvam चाहिए',
  );
  static String get howStored =>
      tr('ఎలా పెట్టాను?', 'Hear bag details', 'थैली का विवरण सुनें');
  static String get localOnly => tr(
    'ఫోన్‌లో మాత్రమే సేవ్ చేయండి',
    'Choose a local account',
    'फ़ोन में सहेजें',
  );
  static String get addDetails =>
      tr('వివరాలు చేర్చండి', 'Add details', 'विवरण जोड़ें');
  static String get noteTitle => tr(
    'నోట్ · పేరు, కొలతలు, ధర',
    'Note · Name, measurements, price',
    'नोट · नाम, नाप, कीमत',
  );
  static String get note => tr('నోట్', 'Note', 'नोट');
  static String get typeNote =>
      tr('నోట్ టైప్ చేయండి', 'Type a note', 'नोट लिखें');
  static String get status => tr('స్థితి', 'Status', 'स्थिति');
  static String get paymentAdd =>
      tr('చెల్లింపు చేర్చండి', 'Record payment', 'भुगतान दर्ज करें');
  static String get paidAmount =>
      tr('కట్టిన మొత్తం ₹', 'Amount received ₹', 'प्राप्त रकम ₹');
  static String get undo =>
      tr('చెల్లింపు తీసేయాలా?', 'Remove this payment?', 'भुगतान हटाएँ?');
  static String get removed =>
      tr('తీసేసిన చెల్లింపు', 'Removed payment', 'हटाया भुगतान');
  static String get history =>
      tr('ఆధారాలు · మార్పులు', 'Sources and changes', 'स्रोत और बदलाव');
  static String get hint => tr(
    'ఉదాహరణ · “కొలతలు పొడవు 14 అంగుళాలు, ధర 500, చోటు రెండో అర”',
    'Say measurements with units, price and location.',
    'नाप, इकाई, कीमत और जगह बोलें।',
  );
}
