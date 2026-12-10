import 'package:flutter_test/flutter_test.dart';
import 'package:subrosa_app/utils/html_icon_links.dart';

void main() {
  final pageAddress = Uri.parse('https://www.example.com/fr/accueil');

  List<String> addressesOf(String html) {
    return iconAddressesOfPage(
      html,
      pageAddress: pageAddress,
      targetSide: 128,
    ).map((address) => address.toString()).toList();
  }

  group('iconAddressesOfPage', () {
    test('resolves the relative links against the page', () {
      expect(
        addressesOf('<head><link rel="icon" href="/favicon.png"></head>'),
        ['https://www.example.com/favicon.png'],
      );
      expect(addressesOf('<link rel="icon" href="img/icon.png">'), [
        'https://www.example.com/fr/img/icon.png',
      ]);
      expect(
        addressesOf('<link rel="icon" href="//cdn.example.net/icon.png">'),
        ['https://cdn.example.net/icon.png'],
      );
    });

    test('resolves the links against the base address of the page', () {
      const html =
          '<base href="https://static.example.com/assets/">'
          '<link rel="icon" href="icon.png">';

      expect(addressesOf(html), ['https://static.example.com/assets/icon.png']);
    });

    test('reads the attributes in any order, case and quoting', () {
      expect(addressesOf("<LINK HREF='/a.png' REL='Shortcut Icon'>"), [
        'https://www.example.com/a.png',
      ]);
      expect(addressesOf('<link href=/b.png rel=icon />'), [
        'https://www.example.com/b.png',
      ]);
      expect(addressesOf('<link rel="icon" href="/c.png?v=1&amp;size=2">'), [
        'https://www.example.com/c.png?v=1&size=2',
      ]);
    });

    test(
      'sorts the large icons first, then the tiles, then the small icons',
      () {
        const html = '''
        <link rel="icon" href="/16.png" sizes="16x16">
        <link rel="icon" href="/unknown.ico">
        <link rel="apple-touch-icon" href="/touch.png" sizes="180x180">
        <link rel="icon" href="/512.png" sizes="512x512">
        <link rel="icon" href="/192.png" sizes="192x192">
        <link rel="icon" href="/64.png" sizes="64x64">
      ''';

        expect(addressesOf(html), [
          'https://www.example.com/192.png',
          'https://www.example.com/512.png',
          'https://www.example.com/64.png',
          'https://www.example.com/touch.png',
          'https://www.example.com/unknown.ico',
          'https://www.example.com/16.png',
        ]);
      },
    );

    test('reads the largest of several declared sizes', () {
      const html =
          '<link rel="icon" href="/multi.ico" sizes="16x16 32x32 256x256">'
          '<link rel="apple-touch-icon" href="/touch.png">';

      expect(addressesOf(html).first, 'https://www.example.com/multi.ico');
    });

    test(
      'leaves out the SVG icons, the dark theme icons and the other links',
      () {
        const html = '''
        <link rel="icon" type="image/svg+xml" href="/icon.svg">
        <link rel="icon" href="/vector.SVG?v=2">
        <link rel="mask-icon" href="/mask.png">
        <link rel="stylesheet" href="/style.css">
        <link rel="icon" media="(prefers-color-scheme: dark)" href="/dark.png">
        <link rel="icon" href="javascript:alert(1)">
        <link rel="icon" href="">
        <link rel="icon" href="/kept.png">
      ''';

        expect(addressesOf(html), ['https://www.example.com/kept.png']);
      },
    );

    test('upgrades the http links to https and keeps the data addresses', () {
      expect(
        addressesOf('<link rel="icon" href="http://www.example.com/a.png">'),
        ['https://www.example.com/a.png'],
      );
      expect(
        addressesOf(
          '<link rel="icon" href="data:image/png;base64,iVBORw0KGgo=">',
        ),
        ['data:image/png;base64,iVBORw0KGgo='],
      );
    });

    test('reads only the head of the page, without its comments', () {
      const html =
          '<head><!-- <link rel="icon" href="/old.png"> -->'
          '<link rel="icon" href="/new.png"></head>'
          '<body><link rel="icon" href="/body.png"></body>';

      expect(addressesOf(html), ['https://www.example.com/new.png']);
    });

    test('gives each address once, and nothing for a page without icon', () {
      expect(
        addressesOf(
          '<link rel="icon" href="/a.png"><link rel="shortcut icon" href="/a.png">',
        ),
        ['https://www.example.com/a.png'],
      );
      expect(
        addressesOf('<html><head><title>Exemple</title></head></html>'),
        isEmpty,
      );
      expect(addressesOf(''), isEmpty);
    });
  });
}
