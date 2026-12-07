import 'package:by_faith_app/services/amharic_audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? m(String path) {
    final r = AmharicAudioService.matchFile(path);
    return r == null ? null : '${r.book.code} ${r.chapter}';
  }

  test('matches common Amharic audio Bible file names', () {
    expect(m('Genesis_01.mp3'), 'GEN 1');
    expect(m('GEN001.mp3'), 'GEN 1');
    expect(m('01_Genesis_003.mp3'), 'GEN 3');
    expect(m('B04___03_John________AMHEVGN2DA.mp3'), 'JHN 3');
    expect(m('A01___50_Genesis_____AMHEVGO2DA.mp3'), 'GEN 50');
    expect(m('1 John 2.mp3'), '1JN 2');
    expect(m('John 2.mp3'), 'JHN 2');
    expect(m('2_Kings_05.mp3'), '2KI 5');
    expect(m('ዘፍጥረት 3.mp3'), 'GEN 3');
    expect(m('የዮሐንስ ወንጌል 3.mp3'), 'JHN 3');
    expect(m('Jude.mp3'), 'JUD 1');
    expect(m('43_003.mp3'), 'JHN 3');
    expect(m('/music/Psalms/119.mp3'), 'PSA 119');
    expect(m('/music/19/023.mp3'), 'PSA 23');
    expect(m('random song.mp3'), null);
    expect(m('Genesis_99.mp3'), null);
    // WordProject ZIP layouts.
    expect(m('65/1.mp3'), 'JUD 1');
    expect(m('43/21.mp3'), 'JHN 21');
    expect(m('17_43/3.mp3'), 'JHN 3');
  });

  test('url template', () {
    final john = AmharicAudioService.bookByCode('JHN')!;
    expect(john.order, 43);
  });
}
