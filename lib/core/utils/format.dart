String formatCount(int count) => count.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => '.',
);

String pluralize(int count, String singular, String plural) =>
    count == 1 ? singular : plural;
