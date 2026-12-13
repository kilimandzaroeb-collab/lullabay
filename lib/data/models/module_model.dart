/// Model modułu edukacyjnego aplikacji Lullabay
/// Oparty na materiałach z folderu books/
class Module {
  final String id;
  final String title;
  final String description;
  final List<String> topics;

  const Module({
    required this.id,
    required this.title,
    required this.description,
    required this.topics,
  });
}

/// 6 modułów MVP (zatwierdzone przez użytkownika)
final List<Module> mvpModules = [
  Module(
    id: 'pregnancy',
    title: 'Ciąża',
    description: 'Tygodnie ciąży, rozwój płodu, zmiany w ciele matki.',
    topics: ['Tydzień 1–12', 'Tydzień 13–27', 'Tydzień 28–40'],
  ),
  Module(
    id: 'sleep',
    title: 'Sen',
    description: 'Uspokajanie niemowlęcia, rytm snu, metody 5 S.',
    topics: ['Noworodek', '3–6 miesięcy', '6–12 miesięcy'],
  ),
  Module(
    id: 'nutrition',
    title: 'Żywienie',
    description: 'Karmienie piersią, rozszerzanie diety, przepisy.',
    topics: ['Karmienie piersią', 'Rozszerzanie diety', 'Przepisy'],
  ),
  Module(
    id: 'development',
    title: 'Rozwój',
    description: 'Kamienie milowe, rozwój poznawczy i sensoryczny.',
    topics: ['0–3 miesiące', '3–6 miesięcy', '6–12 miesięcy'],
  ),
  Module(
    id: 'parenting',
    title: 'Rodzicielstwo',
    description: 'Relacje w rodzinie, dyscyplina, komunikacja, wsparcie partnera.',
    topics: ['Komunikacja', 'Granice', 'Wsparcie partnera'],
  ),
  Module(
    id: 'play',
    title: 'Zabawy',
    description: 'Aktywności rozwojowe, zabawy sensoryczne, Montessori, kreatywność.',
    topics: ['Sensoryczne', 'Montessori', 'Kreatywność'],
  ),
];
