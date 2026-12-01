/// States with their own question set in the "State PSC" topic (assets/q/states.json, made by
/// tools/make_states.py). Codes are short and stable; names are what the user sees.
const kStates = <(String, String)>[
  ('ap', 'Andhra Pradesh'),
  ('as', 'Assam'),
  ('br', 'Bihar'),
  ('cg', 'Chhattisgarh'),
  ('gj', 'Gujarat'),
  ('hr', 'Haryana'),
  ('hp', 'Himachal Pradesh'),
  ('jh', 'Jharkhand'),
  ('ka', 'Karnataka'),
  ('kl', 'Kerala'),
  ('mp', 'Madhya Pradesh'),
  ('mh', 'Maharashtra'),
  ('od', 'Odisha'),
  ('pb', 'Punjab'),
  ('rj', 'Rajasthan'),
  ('tn', 'Tamil Nadu'),
  ('tg', 'Telangana'),
  ('up', 'Uttar Pradesh'),
  ('uk', 'Uttarakhand'),
  ('wb', 'West Bengal'),
];

String stateName(String? code) => kStates.where((s) => s.$1 == code).map((s) => s.$2).firstOrNull ?? 'your state';
