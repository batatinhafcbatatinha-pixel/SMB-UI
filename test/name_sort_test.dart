import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smb_media_viewer/utils/name_sort.dart';

void main() {
  test('sortByName matches the pairwise compareNames order', () {
    final random = Random(7);
    const names = ['b.mp4', 'B.mp4', 'a.JPG', 'A.jpg', 'Ábaco.png', '10.mp4'];
    final items = <Map<dynamic, dynamic>>[
      for (var i = 0; i < 500; i++)
        {
          'name': '${names[random.nextInt(names.length)]}$i',
          'path': '/x/$i',
        },
      for (final name in names) {'name': name, 'path': '/y/$name'},
      {'path': '/no-name'},
    ];
    final expected = List.of(items)..sort(compareNames);
    final actual = List.of(items);
    sortByName(actual);
    expect(
      actual.map((item) => item['name']),
      orderedEquals(expected.map((item) => item['name'])),
    );
    expect(actual.first['name'], isNull);
    expect(actual.toSet(), items.toSet());
  });
}
