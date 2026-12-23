import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/handlers/radio_speech.dart';

void main() {
  test(
    'speech gating bounds pre-roll and preserves both speech boundaries',
    () {
      final gate = SpeechAudioGate();
      for (var i = 0; i < 15; i++) {
        final update = gate.process(
          Float32List(512)..[0] = i.toDouble(),
          false,
        );
        expect(update.audio, isEmpty);
        expect(update.ended, isFalse);
      }
      final opened = gate.process(Float32List(512)..[0] = 15, true);
      expect(opened.audio.map((f) => f[0]), List.generate(11, (i) => i + 5));
      expect(gate.process(Float32List(512), true).audio, hasLength(1));
      expect(gate.process(Float32List(512), false).ended, isTrue);
      expect(gate.process(Float32List(512), false).ended, isFalse);
      gate.reset();
      expect(gate.process(Float32List(512), true).audio, hasLength(1));
    },
  );

  test(
    'backlog rejects excess audio and resumes only below its low-water mark',
    () {
      final queue = SpeechAudioBacklog();
      expect(queue.enqueue(16000 * 10), isTrue);
      expect(queue.enqueue(1), isFalse);
      expect(queue.milliseconds, 10000);
      queue.acknowledge(16000 * 4);
      expect(queue.overloaded, isTrue);
      expect(queue.enqueue(1), isFalse);
      queue.acknowledge(16000);
      expect(queue.overloaded, isFalse);
      expect(queue.milliseconds, 5000);
    },
  );

  test('only deliberate overlap removes matching boundary words', () {
    expect(appendSpeechText('Calling CQ', 'CQ again'), 'Calling CQ CQ again');
    expect(
      appendSpeechText('Calling CQ.', 'cq again', overlap: true),
      'Calling CQ. again',
    );
    expect(
      appendSpeechText('Check one two', 'one two three', overlap: true),
      'Check one two three',
    );
    expect(
      appendSpeechText('Calling CQ', 'different words', overlap: true),
      'Calling CQ different words',
    );
  });

  test(
    'normalizes complete phonetic callsigns without guessing ordinary text',
    () {
      expect(
        RadioSpeechVocabulary.normalizeCallsigns(
          'Calling kilo six alpha bravo charlie, from whiskey one alpha whiskey.',
        ),
        'Calling K6ABC, from W1AW.',
      );
      for (final text in [
        'Alpha Bravo, meet Mike at Hotel.',
        'one four six point five two megahertz',
        'kilo for alpha bravo charlie',
        'kilo six',
        'K6ABC calling CQ',
        '你好，收到。',
      ]) {
        expect(RadioSpeechVocabulary.normalizeCallsigns(text), text);
      }
    },
  );

  test('normalizes spoken radio numbers, times, and Maidenhead locators', () {
    expect(
      RadioSpeechNumbers.normalize(
        'frequency one four six point five two, report five nine',
      ),
      'frequency 146.520, report 59',
    );
    expect(
      RadioSpeechNumbers.normalize(
        'time zero nine three zero; grid square is foxtrot november three one',
      ),
      'time 09:30; grid square is FN31',
    );
    expect(
      RadioSpeechNumbers.normalize(
        'one more, eight stations, time twenty six sixty',
      ),
      'one more, eight stations, time twenty six sixty',
    );
    expect(
      RadioSpeechNumbers.normalize(
        'locator foxtrot november three one papa romeo',
      ),
      'locator FN31PR',
    );
  });

  test('speech alert terms match complete callsigns and phrases only', () {
    final alerts = SpeechAlertMatcher.parse('W1AW\nnet control\nW1AW\n');
    expect(
      alerts.matchingTerms(
        'W1AW is net control; W1AWX is not W1AW.',
        ownCallsign: 'K6ABC',
      ),
      ['W1AW', 'net control'],
    );
    expect(alerts.matchingTerms('K6ABCX is not K6ABC', ownCallsign: 'K6ABC'), [
      'K6ABC',
    ]);
    expect(
      () => SpeechAlertMatcher.parse(
        List.generate(65, (index) => 'term$index').join('\n'),
      ),
      throwsFormatException,
    );
    expect(() => SpeechAlertMatcher.parse('x' * 81), throwsFormatException);
  });

  test('callsign hints are phonetic and reject malformed context', () {
    expect(
      RadioSpeechVocabulary.hotwords('K6ABC'),
      contains('kilo six alpha bravo charlie'),
    );
    expect(
      RadioSpeechVocabulary.hotwords('INVALID/PHRASE:99'),
      RadioSpeechVocabulary.hotwords(''),
    );
  });

  test(
    'known callsigns repair split text and a bounded phonetic mishearing',
    () {
      String normalize(String text) => RadioSpeechVocabulary.normalizeCallsigns(
        text,
        knownCallsigns: ['k6abc-7', 'K6ABC', 'W4AW'],
      );
      expect(
        normalize('K6 ABC, calling kilo six alpha bravo three.'),
        'K6ABC, calling K6ABC.',
      );
      expect(normalize('whiskey for alpha whiskey'), 'W4AW');
      expect(normalize('kilo six alpha bravo delta'), 'K6ABD');
      expect(
        normalize('whiskey for kilo six alpha bravo charlie'),
        'whiskey for K6ABC',
      );
      expect(normalize('K6AB3'), 'K6ABC');
      expect(normalize('kilo six alpha bravo-3'), 'K6AB-3');
      for (final text in [
        'K6 XYZ',
        'K6 ABC-7',
        'K6 ABC.NET',
        'kilo six three',
      ]) {
        expect(normalize(text), text);
      }
      expect(
        RadioSpeechVocabulary.normalizeCallsigns(
          'kilo six alpha bravo three',
          knownCallsigns: ['K6ABC', 'K6ABD'],
        ),
        'kilo six alpha bravo three',
      );
    },
  );

  test('literal phrase rules take precedence and never cascade', () {
    final rules = SpeechReplacements.parse(
      'ess ell => letters\ncue ess ell => QSL\nQSL => acknowledged\n'
      'kilo six alpha bravo charlie => Net control\nV.H.F. => VHF',
    );
    expect(
      rules.apply(
        'CUE  ess ell, kilo six alpha bravo charlie, V.H.F.; IQSL QSL QSLé.',
        normalize: RadioSpeechVocabulary.normalizeCallsigns,
      ),
      'QSL, Net control, VHF; IQSL acknowledged QSLé.',
    );
    for (final input in [
      'missing delimiter',
      'phrase => ',
      'cue ess => A\nCUE   ess => B',
    ]) {
      expect(() => SpeechReplacements.parse(input), throwsFormatException);
    }
  });
}
