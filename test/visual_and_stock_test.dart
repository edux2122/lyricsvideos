import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lyricsvideos/models/app_settings.dart';
import 'package:lyricsvideos/models/lyric_cue.dart';
import 'package:lyricsvideos/models/stock_asset.dart';
import 'package:lyricsvideos/services/stock_search.dart';
import 'package:lyricsvideos/services/visual_chat.dart';
import 'package:lyricsvideos/services/visual_director.dart';

void main() {
  test('lyric analysis suggests mood, query, template, and flow', () {
    final suggestion = suggestVisuals('Neon lights on the city street at night');
    expect(suggestion.mood, anyOf('city', 'night'));
    expect(suggestion.searchQuery, isNotEmpty);
    expect(suggestion.templateId, 'neon_night');
    expect(suggestion.lyricFlow, isNotEmpty);
  });

  test('lyric flow can be changed by the user', () {
    final cues = [
      LyricCue(id: '1', text: 'one', startMs: 0, endMs: 1000),
      LyricCue(id: '2', text: 'two', startMs: 1000, endMs: 2000),
    ];
    applyLyricFlow(cues, 'alternate');
    expect(cues[0].placement, LyricPlacement.bottom);
    expect(cues[1].placement, LyricPlacement.top);
    applyLyricFlow(cues, 'center');
    expect(cues.every((cue) => cue.placement == LyricPlacement.center), isTrue);
  });

  test('empty provider keys fail before any network call', () async {
    const settings = AppSettings();
    expect(
      () => searchStock(
        provider: StockProvider.pexels,
        query: 'night city',
        settings: settings,
      ),
      throwsA(
        isA<StockSearchException>().having(
          (error) => error.message,
          'message',
          contains('Pexels needs a free API key'),
        ),
      ),
    );
    expect(
      () => searchStock(
        provider: StockProvider.pixabay,
        query: 'night city',
        settings: settings,
      ),
      throwsA(
        isA<StockSearchException>().having(
          (error) => error.message,
          'message',
          contains('Pixabay needs a free API key'),
        ),
      ),
    );
    expect(
      () => searchStock(
        provider: StockProvider.google,
        query: 'night city',
        settings: settings,
      ),
      throwsA(
        isA<StockSearchException>().having(
          (error) => error.message,
          'message',
          contains('Google search needs'),
        ),
      ),
    );
  });

  test('official provider JSON maps to stock assets', () {
    final pexels = parsePexels({
      'photos': [
        {
          'id': 11,
          'url': 'https://www.pexels.com/photo/11',
          'photographer': 'Ada',
          'width': 1200,
          'height': 800,
          'src': {'medium': 'https://images.example/m.jpg', 'large': 'https://images.example/l.jpg'},
        },
      ],
    }, StockMediaKind.image);
    expect(pexels.single.credit, contains('Ada'));
    expect(pexels.single.downloadUrl, 'https://images.example/l.jpg');

    final pixabay = parsePixabay({
      'hits': [
        {
          'id': 22,
          'pageURL': 'https://pixabay.com/photos/22',
          'user': 'Bea',
          'webformatURL': 'https://cdn.example/w.jpg',
          'largeImageURL': 'https://cdn.example/l.jpg',
        },
      ],
    }, StockMediaKind.image);
    expect(pixabay.single.credit, contains('Bea'));

    final google = parseGoogle({
      'items': [
        {
          'link': 'https://images.example/g.jpg',
          'displayLink': 'example.com',
          'cacheId': 'abc',
          'image': {
            'thumbnailLink': 'https://images.example/t.jpg',
            'contextLink': 'https://example.com/page',
            'width': 640,
            'height': 480,
          },
        },
      ],
    });
    expect(google.single.provider, StockProvider.google);
    expect(google.single.credit, contains('example.com'));
  });

  test('keyless NASA and Commons JSON maps to browsable assets', () {
    final nasa = parseNasa({
      'collection': {
        'items': [
          {
            'data': [
              {'nasa_id': 'PIA06337', 'title': 'The Night Sky on Mars'},
            ],
            'links': [
              {'href': 'http://images-assets.nasa.gov/image/PIA06337/PIA06337~thumb.jpg'},
            ],
          },
        ],
      },
    }, StockMediaKind.image);
    expect(nasa.single.provider, StockProvider.nasa);
    expect(nasa.single.previewUrl, startsWith('https://'));
    expect(nasa.single.credit, contains('Night Sky'));
    expect(
      chooseNasaDownloadHref(
        [
          'https://images-assets.nasa.gov/image/201105250013HQ/201105250013HQ~orig.tif',
          'https://images-assets.nasa.gov/image/201105250013HQ/201105250013HQ~medium.jpg',
          'https://images-assets.nasa.gov/image/201105250013HQ/201105250013HQ~thumb.jpg',
        ],
        StockMediaKind.image,
      ),
      contains('~medium.jpg'),
    );

    final commons = parseCommons({
      'query': {
        'pages': {
          '1': {
            'index': 1,
            'title': 'File:Concert.jpg',
            'imageinfo': [
              {
                'url': 'https://upload.wikimedia.org/concert.jpg',
                'thumburl': 'https://upload.wikimedia.org/concert-thumb.jpg',
                'descriptionurl': 'https://commons.wikimedia.org/wiki/File:Concert.jpg',
                'extmetadata': {
                  'Artist': {'value': '<a href="#">Ada</a>'},
                },
              },
            ],
          },
        },
      },
    }, StockMediaKind.image);
    expect(commons.single.credit, contains('Ada'));
    expect(commons.single.provider, StockProvider.commons);
  });

  test('Commons busy responses are recognized', () {
    expect(
      isCommonsBusyError({
        'error': {
          'code': 'cirrussearch-too-busy-error',
          'info': 'Search is currently too busy. Please try again later.',
        },
      }),
      isTrue,
    );
    expect(isCommonsBusyError({'query': {'pages': {}}}), isFalse);
  });

  test('Commons search retries a busy API and then returns results', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls += 1;
      expect(request.url.host, 'commons.wikimedia.org');
      expect(request.headers['User-Agent'], commonsUserAgent);
      if (calls < 3) {
        return http.Response(
          jsonEncode({
            'error': {
              'code': 'cirrussearch-too-busy-error',
              'info': 'Search is currently too busy. Please try again later.',
            },
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({
          'query': {
            'pages': {
              '1': {
                'index': 1,
                'title': 'File:Concert.jpg',
                'imageinfo': [
                  {
                    'url': 'https://upload.wikimedia.org/concert.jpg',
                    'thumburl': 'https://upload.wikimedia.org/concert-thumb.jpg',
                    'descriptionurl': 'https://commons.wikimedia.org/wiki/File:Concert.jpg',
                    'extmetadata': {
                      'Artist': {'value': 'Ada'},
                    },
                  },
                ],
              },
            },
          },
        }),
        200,
      );
    });
    final results = await searchStock(
      provider: StockProvider.commons,
      query: 'concert stage',
      settings: const AppSettings(),
      client: client,
    );
    expect(calls, 3);
    expect(results.single.credit, contains('Ada'));
  });

  test('Commons search keeps the busy error after retries', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls += 1;
      return http.Response(
        jsonEncode({
          'error': {
            'code': 'cirrussearch-too-busy-error',
            'info': 'Search is currently too busy. Please try again later.',
          },
        }),
        200,
      );
    });
    await expectLater(
      () => searchStock(
        provider: StockProvider.commons,
        query: 'concert stage',
        settings: const AppSettings(),
        client: client,
      ),
      throwsA(
        isA<StockSearchException>().having(
          (error) => error.message,
          'message',
          contains('Search is currently too busy'),
        ),
      ),
    );
    expect(calls, 4);
  });

  test('NASA keyless search maps live-shaped JSON without a key', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'images-api.nasa.gov');
      expect(request.url.queryParameters['q'], 'earth');
      return http.Response(
        jsonEncode({
          'collection': {
            'items': [
              {
                'data': [
                  {'nasa_id': 'PIA00342', 'title': 'The Earth & Moon'},
                ],
                'links': [
                  {'href': 'https://images-assets.nasa.gov/image/PIA00342/PIA00342~thumb.jpg'},
                ],
              },
            ],
          },
        }),
        200,
      );
    });
    final results = await searchStock(
      provider: StockProvider.nasa,
      query: 'earth',
      settings: const AppSettings(),
      client: client,
    );
    expect(results.single.id, 'PIA00342');
    expect(results.single.credit, contains('Earth'));
  });

  test('chat refuses to invent a reply when no model is configured', () async {
    expect(
      () => askVisualChat(
        prompt: 'dark concert stage',
        lyrics: 'light light on the empty stage.',
        settings: const AppSettings(),
      ),
      throwsA(
        isA<VisualChatException>().having(
          (error) => error.message,
          'message',
          contains('No chat model is configured'),
        ),
      ),
    );
  });

  test('chat plan parser applies only a complete model JSON reply', () {
    final plan = parseVisualChatResponse(jsonEncode({
      'choices': [
        {
          'message': {
            'content':
                '{"reply":"Use a dark stage.","mood":"night","templateId":"neon_night","lyricFlow":"center","searchQuery":"concert stage"}',
          },
        },
      ],
    }));
    expect(plan.templateId, 'neon_night');
    expect(plan.lyricFlow, 'center');
    expect(plan.searchQuery, 'concert stage');
  });
}
