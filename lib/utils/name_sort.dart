/// Case-insensitive name order, falling back to the raw name for a stable order.
int compareNames(Map a, Map b) {
  final an = a['name'] as String? ?? '';
  final bn = b['name'] as String? ?? '';
  final c = an.toLowerCase().compareTo(bn.toLowerCase());
  return c != 0 ? c : an.compareTo(bn);
}

/// Sorts [items] in place in the same order as [compareNames], but lowercases
/// each name once instead of twice per comparison. Sorting a 29k-entry folder
/// with [compareNames] made close to a million string copies.
void sortByName(List<Map<dynamic, dynamic>> items) {
  final keyed = [
    for (final item in items)
      (
        lower: (item['name'] as String? ?? '').toLowerCase(),
        name: item['name'] as String? ?? '',
        item: item,
      ),
  ];
  keyed.sort((a, b) {
    final c = a.lower.compareTo(b.lower);
    return c != 0 ? c : a.name.compareTo(b.name);
  });
  for (var i = 0; i < keyed.length; i++) {
    items[i] = keyed[i].item;
  }
}
