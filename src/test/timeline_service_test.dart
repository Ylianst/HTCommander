import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:htcommander/aprsis/tnc2_codec.dart';
import 'package:htcommander/services/data_broker.dart';
import 'package:htcommander/services/data_broker_client.dart';
import 'package:htcommander/services/db/app_database_io.dart';
import 'package:htcommander/timeline/timeline_service.dart';

void main() {
  late AppDatabase db;
  late TimelineService service;
  var sstvFiles = <String>[];
  var nextRequest = 0;

  setUp(() async {
    DataBroker.reset();
    db = await AppDatabase.openInMemory();
    sstvFiles = <String>[];
    service = TimelineService(sstvImages: () async => sstvFiles)..init();
  });

  tearDown(() async {
    service.dispose();
    DataBroker.reset();
    await AppDatabase.close();
  });

  Future<Map<String, Object?>> view({List<int> edges = const []}) =>
      service.handle({
        'requestId': '${nextRequest++}',
        'type': 'view',
        'edges': edges,
        'maxMarks': 100,
        'tracks': ['comms', 'aprs', 'meshcore'],
      });

  Map<String, Map> rowsByKey(Map<String, Object?> response) => {
    for (final row in (response['rows'] as List).cast<Map>())
      row['k'] as String: row,
  };

  Future<void> addComms({
    required int time,
    String encoding = 'Voice',
    String? channel = 'Ch1',
    String text = 'hello',
    int duration = 0,
    String? filename,
  }) => db.db.insert('comms_events', {
    'time_ms': time,
    'encoding': encoding,
    'channel': channel,
    'is_received': 1,
    'text': text,
    'source': 'W1AW',
    'duration': duration,
    'filename': filename,
  });

  Future<void> addAprs(int timeMs, String tnc2) => db.db.insert('packets', {
    'time_us': timeMs * 1000,
    'incoming': 1,
    'channel_id': 0,
    'region_id': 0,
    'channel_name': 'APRS',
    'data': Tnc2Codec.decode(tnc2)!.toByteArray(),
    'encoding': 0,
    'frame_type': 0,
    'corrections': 0,
  });

  Future<void> addMesh(
    int timeMs,
    String kind,
    String peer,
    String text, {
    String radio = 'r1',
  }) => db.db.insert('meshcore_messages', {
    'time_ms': timeMs,
    'kind': kind,
    'peer': peer,
    'outgoing': 0,
    'sender': kind == 'user' ? null : 'Bob',
    'text': text,
    'state': 'received',
    'radio_key': radio,
  });

  test('indexes comms recordings as spans on their channel row', () async {
    await addComms(time: 1000, text: 'voice');
    await addComms(
      time: 5000,
      encoding: 'Recording',
      duration: 12,
      filename: 'rec.wav',
    );
    await addComms(time: 7000, channel: null);
    final response = await view(edges: [0, 60000]);
    expect(response['available'], isTrue);
    final rows = rowsByKey(response);
    expect(rows['comms/Ch1']!['l'], 'Ch1');
    final marks = (rows['comms/Ch1']!['m'] as List).cast<Map>();
    expect(marks, hasLength(2));
    expect(marks.last['s'], 5000);
    expect(marks.last['e'], 17000);
    expect(rows['comms/']!['n'], 1);

    final detail = await service.handle({
      'requestId': 'd',
      'type': 'detail',
      'id': marks.last['i'],
    });
    expect((detail['event'] as Map)['fl'], 'rec.wav');
  });

  test('classifies APRS messages, bulletins and telemetry', () async {
    await addAprs(1000, 'KB1XYZ>APRS,WIDE1-1::W1AW     :Hello there{12');
    await addAprs(2000, 'W1AW>APRS::KB1XYZ   :ack12');
    await addAprs(3000, 'KB1XYZ>APRS::BLN1     :Net tonight at 8');
    await addAprs(4000, 'KB1XYZ>APRS:T#005,199,000,255,073,123,01101001');
    await addAprs(5000, 'KB1XYZ>APRS::KB1XYZ   :PARM.Volts,Temp');
    final rows = rowsByKey(await view(edges: [0, 10000]));
    expect(rows['aprs/conversations']!['n'], 1);
    expect(rows['aprs/bulletins']!['n'], 1);
    expect(rows['aprs/telemetry']!['n'], 2);
  });

  test('continues on the same channel using the actual clip end', () async {
    Future<void> recording(int time, String name, {String? channel = 'Ch1'}) =>
        addComms(
          time: time,
          encoding: 'Recording',
          channel: channel,
          duration: 10,
          filename: '$name.wav',
        );

    await recording(1000, 'first');
    await recording(11000, 'overlap');
    await recording(12000, 'other', channel: 'Ch2');
    await addComms(time: 13000);
    await addComms(time: 14000, encoding: 'Recording');
    await recording(81499, 'exactly-30-seconds');
    await recording(1000, 'unknown', channel: null);
    await recording(12000, 'also-unknown', channel: null);
    final rows = rowsByKey(await view(edges: [0, 10000]));
    final first = (rows['comms/Ch1']!['m'] as List).single as Map;
    final unknown = (rows['comms/']!['m'] as List).single as Map;
    await recording(41499, 'second');

    Future<Map?> next(Object? id, int end) async {
      final response = await service.handle({
        'requestId': '${nextRequest++}',
        'type': 'nextRecording',
        'id': id,
        'end': end,
      });
      expect(response['available'], isTrue);
      return response['event'] as Map?;
    }

    final second = (await next(first['i'], 11500))!;
    expect(second['fl'], 'second.wav'); // 29,999 ms, outside the view.
    expect(await next(second['i'], 51499), isNull); // 30,000 ms.
    expect(await next(unknown['i'], 11000), isNull);
  });

  test('groups MeshCore messages by channel with direct messages', () async {
    await db.db.insert('meshcore_radios', {
      'radio_key': 'r1',
      'snapshot': jsonEncode({
        'channels': [
          {'key': '0', 'name': 'Public'},
        ],
      }),
    });
    await addMesh(1000, 'channel', '0', 'hi all');
    await addMesh(2000, 'user', 'abcdef', 'hi you');
    final rows = rowsByKey(await view(edges: [0, 10000]));
    expect(rows['mesh/r1/group/0']!['l'], 'Public');
    expect(rows['mesh/r1/user']!['n'], 1);
  });

  test('appends new rows and rebuilds after deletions', () async {
    await addComms(time: 1000);
    expect(rowsByKey(await view())['comms/Ch1']!['n'], 1);

    final changed = Completer<Object?>();
    final client = DataBrokerClient()
      ..subscribe(
        deviceId: 1,
        name: timelineChangedEvent,
        callback: (_, _, data) {
          if (!changed.isCompleted) changed.complete(data);
        },
      );
    await addComms(time: 2000);
    await service.refresh();
    expect(await changed.future.timeout(const Duration(seconds: 2)), isMap);
    expect(rowsByKey(await view())['comms/Ch1']!['n'], 2);
    client.dispose();

    await db.db.delete('comms_events', where: 'time_ms = 1000');
    await service.refresh();
    expect(rowsByKey(await view())['comms/Ch1']!['n'], 1);
  });

  test('keeps saved SSTV pictures whose history entry was trimmed', () async {
    await addComms(
      time: 1000,
      encoding: 'Picture',
      text: 'Robot 36',
      filename: 'SSTV_2026-10-07_07-50-09_Robot_36_Color.png',
    );
    sstvFiles = [
      'SSTV_2026-10-07_07-50-09_Robot_36_Color.png',
      'SSTV_2026-10-07_08-00-57_Martin_1.png',
      'notes.txt',
    ];
    final rows = rowsByKey(await view(edges: [0, 1 << 52]));
    expect(rows['comms/Ch1']!['n'], 1);
    final marks = (rows['comms/']!['m'] as List).cast<Map>();
    expect(marks, hasLength(1));
    expect(
      marks.single['s'],
      DateTime(2026, 10, 7, 8, 0, 57).millisecondsSinceEpoch,
    );
    final detail = await service.handle({
      'requestId': 'd',
      'type': 'detail',
      'id': marks.single['i'],
    });
    expect(
      (detail['event'] as Map)['fl'],
      'SSTV_2026-10-07_08-00-57_Martin_1.png',
    );
  });

  test('rejects buckets that do not ascend', () async {
    final response = await view(edges: [10, 5]);
    expect(response['error'], isNotNull);
  });
}
