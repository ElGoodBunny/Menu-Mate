import '../daten/stoff.dart';

/// Zweites Netz hinter der KI: sucht eindeutige Zutaten im Text der Karte.
/// Übersieht die KI „Satésauce“, findet sie diese Liste trotzdem.
///
/// Im Zweifel lieber ein Treffer zu viel. Ein falscher Treffer kostet eine
/// Nachfrage, ein übersehener kann gefährlich sein.
class Stichworte {
  /// Wortgrenze, die Umlaute kennt. `\b` tut das nicht.
  static const _a = r'(?<![a-zäöüß])';
  static const _z = r'(?![a-zäöüß])';

  static final Map<Stoff, RegExp> _muster = {
    Stoff.gluten: RegExp(
      'gluten|weizen|dinkel|roggen|gerste|grünkern|seitan|bulgur|couscous|'
      'brot|brötchen|toast|baguette|ciabatta|bruschetta|focaccia|crouton|'
      'pizza|pasta|spaghetti|penne|tagliatelle|linguine|lasagne|ravioli|'
      'tortellini|gnocchi|spätzle|maultasche|(?<!reis|glas)nudel|ramen|udon|'
      'panier|schnitzel|tempura|knödel|strudel|tiramis|pfannkuchen|waffel',
    ),
    Stoff.krebstiere: RegExp(
      'krebs|garnele|shrimp|krabbe|hummer|languste|scampi|gambas|gamberetti|'
      'prawn|crevette|meeresfrüchte|frutti di mare',
    ),
    Stoff.ei: RegExp(
      '$_a(ei|eier)$_z|spiegelei|rührei|eigelb|omelett|frittata|'
      'mayonnaise|$_a(mayo)$_z|aioli|hollandaise|béarnaise|carbonara|'
      'tiramis|meringue|baiser',
    ),
    Stoff.fisch: RegExp(
      '(?<!tinten)fisch|lachs|tuna|sardelle|sardine|anchov|acciughe|'
      'kabeljau|forelle|dorsch|matjes|hering|zander|dorade|seelachs|'
      'makrele|branzino|kaviar|bouillabaisse|worcester',
    ),
    Stoff.erdnuss: RegExp('erdnuss|erdnüss|peanut|$_a(sat[eéa]y?)|gado'),
    Stoff.soja: RegExp('soja|$_a(soy)|tofu|edamame|$_a(miso)|teriyaki|tempeh'),
    Stoff.milch: RegExp(
      '(?<!kokos|soja|hafer|mandel|reis)milch|käse|cheese|sahne|$_a(rahm)|'
      '(?<!erdnuss|kakao|mandel)butter(?!nut)|joghurt|quark|mozzarella|'
      'parmesan|parmigiano|grana|pecorino|gorgonzola|ricotta|mascarpone|'
      'burrata|$_a(feta)|halloumi|gouda|emmentaler|camembert|$_a(brie)$_z|'
      'cheddar|caprese|béchamel|carbonara|tiramis|panna cotta|crème',
    ),
    Stoff.schalenfruechte: RegExp(
      '(?<!erd|kokos|muskat|butter)n[uü]ss|mandel|cashew|pistazi|pecan|'
      'pekan|macadamia|nougat|marzipan|amaretti|praline|dukkah|krokant',
    ),
    Stoff.sellerie: RegExp('sellerie|waldorf'),
    Stoff.senf: RegExp('$_a(senf)|senf|mustard'),
    Stoff.sesam: RegExp('sesam|tahin|hummus|$_a(halva)|gomasio'),
    Stoff.sulfite: RegExp('sulfit|geschwefelt'),
    Stoff.lupine: RegExp('lupin'),
    Stoff.weichtiere: RegExp(
      'muschel|vongole|calamar|tintenfisch|oktopus|octopus|pulpo|sepia|'
      'auster|schnecke|meeresfrüchte|frutti di mare',
    ),
    Stoff.schwein: RegExp(
      'schwein|speck|bacon|pancetta|guanciale|(?<!puten|rinder|lachs)schinken|'
      'prosciutto|salami|chorizo|mortadella|kassler|mett$_z|carbonara|'
      'amatriciana|saltimbocca|spareribs|pulled pork',
    ),
    Stoff.rind: RegExp(
      r'(?<![a-zäöüß])rind(?!e)|rinder|kalb|beef|bolognese|bresaola|carpaccio|'
      'ossobuco|tafelspitz|rumpsteak|entrecôte|entrecote',
    ),
    Stoff.gefluegel: RegExp(
      '(?<!puten)hähnchen|huhn|hühn|hendl|chicken|pute|truthahn|geflügel|'
      '$_a(ente|enten|entenbrust|gans|gänse)$_z|pollo',
    ),
    Stoff.fleisch: RegExp(
      'fleisch(?!los)|wurst|würst|lamm|$_a(reh|hirsch|wild)$_z|hirsch|'
      'steak|gyros|döner|kebab|frikadelle|hackb|cevapcici|gulasch|schnitzel',
    ),
    Stoff.alkohol: RegExp(
      '(?<!sch)wein(?!blatt|blätter|essig|trauben|berg)|prosecco|sekt$_z|'
      'champagner|$_a(rum|bier|cognac|brandy|likör|marsala|grappa|sherry)'
      '|bierteig|biersauce|amaretto|tiramis',
    ),
    Stoff.gelatine: RegExp('gelatine|panna cotta|aspik|sülze'),
    Stoff.honig: RegExp('honig|honey|baklava'),
  };

  /// „ohne Nüsse“, „keine Milch“, „glutenfrei“.
  static final _verneint = RegExp(
    r'(ohne|keine?n?|frei von)\s+[a-zäöüß]+|[a-zäöüß]+frei(e[rsnm]?)?'
    '$_z',
  );

  /// Stoffe, die eindeutig im Text stehen, mit dem gefundenen Wort.
  static Map<Stoff, String> suche(String text) =>
      _treffer(text.toLowerCase().replaceAll(_verneint, ' '));

  /// Stoffe, die nur verneint vorkommen. Die Karte verspricht etwas, das
  /// sollte jemand im Restaurant bestätigen.
  static Set<Stoff> nurVerneint(String text) => _treffer(
    text.toLowerCase(),
  ).keys.toSet().difference(suche(text).keys.toSet());

  static Map<Stoff, String> _treffer(String klein) => {
    for (final MapEntry(key: stoff, value: muster) in _muster.entries)
      if (muster.firstMatch(klein) case final m?) stoff: m[0]!,
  };
}
