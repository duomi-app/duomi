/// Accord automatique des textes selon la personne qui lit et son partenaire.
///
/// Les contenus sont écrits au masculin générique. Quand la personne qui lit
/// a choisi « elle », les mots qui s'accordent avec elle passent au féminin.
/// Les expressions qui parlent du partenaire s'accordent avec le partenaire.
enum Pronoun { il, elle }

const _readerWords = {
  'aimé': 'aimée',
  'seul': 'seule',
  'prévenu': 'prévenue',
  'devenu': 'devenue',
  'débordé': 'débordée',
  'écouté': 'écoutée',
  'désiré': 'désirée',
  'rejeté': 'rejetée',
  'fatigué': 'fatiguée',
  'épuisé': 'épuisée',
  'déçu': 'déçue',
  'prêt': 'prête',
  'soutenu': 'soutenue',
  'angoissé': 'angoissée',
  'rabaissé': 'rabaissée',
  'humilié': 'humiliée',
  'frappé': 'frappée',
  'poussé': 'poussée',
  'bousculé': 'bousculée',
  'menacé': 'menacée',
  'repoussé': 'repoussée',
  'surpris': 'surprise',
  'amoureux': 'amoureuse',
  'heureux': 'heureuse',
  'détendu': 'détendue',
  'choisi': 'choisie',
  'impressionné': 'impressionnée',
  'senti': 'sentie',
  'spécial': 'spéciale',
  'fier': 'fière',
  'touché': 'touchée',
  'marqué': 'marquée',
  'stressé': 'stressée',
  'contrarié': 'contrariée',
  'élevé': 'élevée',
  'dépensier': 'dépensière',
  'fâché': 'fâchée',
  'aidé': 'aidée',
};

final _partnerPhrases = <RegExp, String>{
  RegExp(r'\bMon partenaire\b'): 'Ma partenaire',
  RegExp(r'\bmon partenaire\b'): 'ma partenaire',
  RegExp(r'\bson partenaire\b'): 'sa partenaire',
  RegExp(r'\bton partenaire\b'): 'ta partenaire',
  RegExp(r'\bil a envie\b'): 'elle a envie',
  RegExp(r'\best fier de moi\b'): 'est fière de moi',
};

String agree(String text, {required Pronoun reader, required Pronoun partner}) {
  var out = text;
  // 1. Expressions qui parlent du partenaire, mises de côté pour ne pas être réaccordées.
  final kept = <String>[];
  _partnerPhrases.forEach((re, feminine) {
    out = out.replaceAllMapped(re, (m) {
      kept.add(partner == Pronoun.elle ? feminine : m[0]!);
      return '\u0000${kept.length - 1}\u0000';
    });
  });
  // 2. Mots qui s'accordent avec la personne qui lit.
  if (reader == Pronoun.elle) {
    _readerWords.forEach((masc, fem) {
      out = out.replaceAll(RegExp('(?<![\\p{L}])$masc(?![\\p{L}])', unicode: true), fem);
    });
  }
  // 3. On remet les expressions du partenaire.
  return out.replaceAllMapped(RegExp('\u0000(\\d+)\u0000'), (m) => kept[int.parse(m[1]!)]);
}

/// Élision devant un prénom : « de Alex » → « d'Alex », « que Inès » → « qu'Inès ».
bool _vowel(String name) => RegExp(r'^[aeiouyhàâäéèêëîïôöùûüAEIOUYHÀÂÄÉÈÊËÎÏÔÖÙÛÜ]').hasMatch(name);
String deName(String name) => _vowel(name) ? "d'$name" : 'de $name';
String queName(String name) => _vowel(name) ? "qu'$name" : 'que $name';
