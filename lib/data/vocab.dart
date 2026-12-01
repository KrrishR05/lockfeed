/// Everyday vocabulary for the "Learn a Language" topic. English → word in that language.
/// Scripts that aren't Latin include a romanised pronunciation in brackets.
class Language {
  const Language(this.code, this.name, this.words, {this.reverse = false});
  final String code;
  final String name;
  final Map<String, String> words;

  /// true for "English (for Hindi speakers)": prompts are in Hindi, answers in English.
  final bool reverse;
}

const _es = {
  'hello': 'hola', 'goodbye': 'adiós', 'thank you': 'gracias', 'please': 'por favor', 'yes': 'sí',
  'water': 'agua', 'food': 'comida', 'house': 'casa', 'friend': 'amigo', 'family': 'familia',
  'mother': 'madre', 'father': 'padre', 'brother': 'hermano', 'sister': 'hermana', 'book': 'libro',
  'school': 'escuela', 'cat': 'gato', 'dog': 'perro', 'red': 'rojo', 'blue': 'azul', 'green': 'verde',
  'one': 'uno', 'two': 'dos', 'three': 'tres', 'four': 'cuatro', 'five': 'cinco', 'ten': 'diez',
  'good morning': 'buenos días', 'good night': 'buenas noches', 'sorry': 'lo siento',
  'how are you?': '¿cómo estás?', 'love': 'amor', 'sun': 'sol', 'moon': 'luna', 'day': 'día',
  'night': 'noche', 'today': 'hoy', 'happy': 'feliz', 'big': 'grande', 'small': 'pequeño',
  'to eat': 'comer', 'to drink': 'beber', 'to sleep': 'dormir', 'to read': 'leer',
};

const _fr = {
  'hello': 'bonjour', 'goodbye': 'au revoir', 'thank you': 'merci', 'please': 's’il vous plaît', 'yes': 'oui',
  'no': 'non', 'water': 'eau', 'house': 'maison', 'friend': 'ami', 'family': 'famille', 'mother': 'mère',
  'father': 'père', 'brother': 'frère', 'sister': 'sœur', 'book': 'livre', 'school': 'école', 'cat': 'chat',
  'dog': 'chien', 'red': 'rouge', 'blue': 'bleu', 'green': 'vert', 'one': 'un', 'two': 'deux', 'three': 'trois',
  'four': 'quatre', 'five': 'cinq', 'ten': 'dix', 'good night': 'bonne nuit', 'sorry': 'désolé',
  'how are you?': 'comment ça va ?', 'love': 'amour', 'sun': 'soleil', 'moon': 'lune', 'day': 'jour',
  'night': 'nuit', 'today': 'aujourd’hui', 'tomorrow': 'demain', 'big': 'grand', 'small': 'petit',
  'to eat': 'manger', 'to drink': 'boire', 'to sleep': 'dormir', 'to read': 'lire',
};

const _de = {
  'hello': 'hallo', 'goodbye': 'auf Wiedersehen', 'thank you': 'danke', 'please': 'bitte', 'yes': 'ja',
  'no': 'nein', 'water': 'Wasser', 'food': 'Essen', 'house': 'Haus', 'friend': 'Freund', 'family': 'Familie',
  'mother': 'Mutter', 'father': 'Vater', 'brother': 'Bruder', 'sister': 'Schwester', 'book': 'Buch',
  'school': 'Schule', 'cat': 'Katze', 'dog': 'Hund', 'red': 'rot', 'blue': 'blau', 'green': 'grün',
  'one': 'eins', 'two': 'zwei', 'three': 'drei', 'four': 'vier', 'five': 'fünf', 'ten': 'zehn',
  'good morning': 'guten Morgen', 'good night': 'gute Nacht', 'love': 'Liebe', 'sun': 'Sonne', 'moon': 'Mond',
  'day': 'Tag', 'night': 'Nacht', 'today': 'heute', 'happy': 'glücklich', 'big': 'groß', 'small': 'klein',
  'to eat': 'essen', 'to drink': 'trinken', 'to sleep': 'schlafen', 'to read': 'lesen',
};

const _hi = {
  'hello': 'नमस्ते (namaste)', 'thank you': 'धन्यवाद (dhanyavaad)', 'yes': 'हाँ (haan)', 'no': 'नहीं (nahin)',
  'water': 'पानी (paani)', 'food': 'खाना (khaana)', 'house': 'घर (ghar)', 'friend': 'दोस्त (dost)',
  'mother': 'माँ (maa)', 'father': 'पिता (pita)', 'brother': 'भाई (bhai)', 'sister': 'बहन (behen)',
  'book': 'किताब (kitaab)', 'cat': 'बिल्ली (billi)', 'dog': 'कुत्ता (kutta)', 'red': 'लाल (laal)',
  'blue': 'नीला (neela)', 'green': 'हरा (hara)', 'one': 'एक (ek)', 'two': 'दो (do)', 'three': 'तीन (teen)',
  'four': 'चार (chaar)', 'five': 'पाँच (paanch)', 'ten': 'दस (das)', 'sun': 'सूरज (sooraj)',
  'moon': 'चाँद (chaand)', 'day': 'दिन (din)', 'night': 'रात (raat)', 'today': 'आज (aaj)',
  'happy': 'खुश (khush)', 'big': 'बड़ा (bada)', 'small': 'छोटा (chhota)', 'to drink': 'पीना (peena)',
  'to sleep': 'सोना (sona)', 'to read': 'पढ़ना (padhna)', 'love': 'प्यार (pyaar)',
  'good night': 'शुभ रात्रि (shubh raatri)', 'how are you?': 'आप कैसे हैं? (aap kaise hain?)',
};

const _mr = {
  'hello': 'नमस्कार (namaskar)', 'thank you': 'धन्यवाद (dhanyavaad)', 'yes': 'हो (ho)', 'no': 'नाही (nahi)',
  'water': 'पाणी (paani)', 'food': 'जेवण (jevan)', 'house': 'घर (ghar)', 'friend': 'मित्र (mitra)',
  'mother': 'आई (aai)', 'father': 'बाबा (baba)', 'brother': 'भाऊ (bhau)', 'sister': 'बहीण (bahin)',
  'book': 'पुस्तक (pustak)', 'school': 'शाळा (shaala)', 'cat': 'मांजर (maanjar)', 'dog': 'कुत्रा (kutra)',
  'red': 'लाल (laal)', 'blue': 'निळा (nila)', 'green': 'हिरवा (hirva)', 'one': 'एक (ek)', 'two': 'दोन (don)',
  'three': 'तीन (teen)', 'four': 'चार (chaar)', 'five': 'पाच (paach)', 'ten': 'दहा (daha)',
  'sun': 'सूर्य (surya)', 'moon': 'चंद्र (chandra)', 'day': 'दिवस (divas)', 'night': 'रात्र (raatra)',
  'today': 'आज (aaj)', 'tomorrow': 'उद्या (udya)', 'happy': 'आनंदी (aanandi)', 'big': 'मोठा (motha)',
  'small': 'लहान (lahaan)', 'to drink': 'पिणे (pine)', 'to sleep': 'झोपणे (jhopne)', 'to read': 'वाचणे (vaachne)',
  'how are you?': 'तुम्ही कसे आहात? (tumhi kase aahat?)',
};

const _ja = {
  'hello': 'こんにちは (konnichiwa)', 'goodbye': 'さようなら (sayōnara)', 'thank you': 'ありがとう (arigatō)',
  'please': 'おねがいします (onegaishimasu)', 'yes': 'はい (hai)', 'no': 'いいえ (iie)', 'water': 'みず (mizu)',
  'food': 'たべもの (tabemono)', 'house': 'いえ (ie)', 'friend': 'ともだち (tomodachi)', 'book': 'ほん (hon)',
  'school': 'がっこう (gakkō)', 'cat': 'ねこ (neko)', 'dog': 'いぬ (inu)', 'red': 'あか (aka)', 'blue': 'あお (ao)',
  'one': 'いち (ichi)', 'two': 'に (ni)', 'three': 'さん (san)', 'four': 'よん (yon)', 'five': 'ご (go)',
  'ten': 'じゅう (jū)', 'good morning': 'おはよう (ohayō)', 'good night': 'おやすみ (oyasumi)',
  'sorry': 'ごめんなさい (gomen nasai)', 'sun': 'たいよう (taiyō)', 'moon': 'つき (tsuki)', 'today': 'きょう (kyō)',
  'tomorrow': 'あした (ashita)', 'big': 'おおきい (ōkii)', 'small': 'ちいさい (chiisai)', 'to eat': 'たべる (taberu)',
  'to drink': 'のむ (nomu)', 'to sleep': 'ねる (neru)', 'to read': 'よむ (yomu)',
};

/// English for adult Hindi speakers: everyday and work words people actually use, not toddler nouns.
/// English word -> Hindi meaning (with romanisation). In reverse mode the prompt shows the Hindi,
/// the answer is the English word.
const _en = {
  'available': 'उपलब्ध (uplabdh)', 'busy': 'व्यस्त (vyast)', 'ready': 'तैयार (taiyaar)',
  'important': 'महत्वपूर्ण (mahatvapurn)', 'enough': 'पर्याप्त (paryaapt)', 'early': 'जल्दी (jaldi)',
  'late': 'देर (der)', 'careful': 'सावधान (saavdhaan)', 'honest': 'ईमानदार (imaandaar)',
  'confident': 'आत्मविश्वासी (aatmavishwaasi)', 'polite': 'विनम्र (vinamra)', 'patient': 'धैर्यवान (dhairyavaan)',
  'confused': 'उलझन में (uljhan mein)', 'tired': 'थका हुआ (thaka hua)', 'worried': 'चिंतित (chintit)',
  'meeting': 'बैठक (baithak)', 'appointment': 'अपॉइंटमेंट / मुलाकात (mulaakaat)', 'decision': 'निर्णय (nirnay)',
  'opportunity': 'अवसर (avsar)', 'experience': 'अनुभव (anubhav)', 'salary': 'वेतन (vetan)',
  'customer': 'ग्राहक (graahak)', 'account': 'खाता (khaata)', 'receipt': 'रसीद (raseed)',
  'advice': 'सलाह (salaah)', 'mistake': 'गलती (galti)', 'reason': 'कारण (kaaran)',
  'problem': 'समस्या (samasya)', 'solution': 'समाधान (samaadhaan)', 'answer': 'उत्तर (uttar)',
  'to agree': 'सहमत होना (sahmat hona)', 'to explain': 'समझाना (samjhaana)', 'to improve': 'सुधारना (sudhaarna)',
  'to decide': 'तय करना (tay karna)', 'to suggest': 'सुझाव देना (sujhaav dena)', 'to allow': 'अनुमति देना (anumati dena)',
  'to borrow': 'उधार लेना (udhaar lena)', 'to return': 'वापस करना (vaapas karna)', 'to deliver': 'पहुँचाना (pahunchaana)',
  'to manage': 'संभालना (sambhaalna)', 'to complete': 'पूरा करना (poora karna)', 'to cancel': 'रद्द करना (radd karna)',
  'to remember': 'याद रखना (yaad rakhna)', 'to forget': 'भूलना (bhoolna)', 'to prepare': 'तैयारी करना (taiyaari karna)',
  'to continue': 'जारी रखना (jaari rakhna)', 'to receive': 'प्राप्त करना (praapt karna)',
  'however': 'हालाँकि (haalaanki)', 'instead': 'के बजाय (ke bajaay)', 'already': 'पहले से (pehle se)',
  'almost': 'लगभग (lagbhag)', 'maybe': 'शायद (shaayad)', 'usually': 'आमतौर पर (aamtaur par)',
  'nowadays': 'आजकल (aajkal)', 'nearby': 'पास में (paas mein)',
};

const kLanguages = <Language>[
  Language('es', 'Spanish', _es),
  Language('fr', 'French', _fr),
  Language('de', 'German', _de),
  Language('hi', 'Hindi', _hi),
  Language('mr', 'Marathi', _mr),
  Language('ja', 'Japanese', _ja),
  Language('en', 'English (for Hindi speakers)', _en, reverse: true),
];

Language languageByCode(String? code) => kLanguages.firstWhere((l) => l.code == code, orElse: () => kLanguages.first);
