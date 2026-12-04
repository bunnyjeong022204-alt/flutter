import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/story.dart';

/// 기기에 글자를 저장하는 최소한의 기능. 테스트와 저장할 수 없는 환경에서는 메모리를 쓴다.
abstract interface class KeyValueStore {
  String? read(String key);

  /// 저장하지 못하면 false.
  Future<bool> write(String key, String value);
}

class PrefsStore implements KeyValueStore {
  PrefsStore(this._prefs);

  static Future<PrefsStore> open() async =>
      PrefsStore(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<bool> write(String key, String value) async {
    try {
      return await _prefs.setString(key, value);
    } on Exception catch (e) {
      debugPrint('저장하지 못했어요: $e');
      return false;
    }
  }
}

class MemoryStore implements KeyValueStore {
  final values = <String, String>{};

  /// 저장 실패를 흉내 낸다.
  bool failWrites = false;

  @override
  String? read(String key) => values[key];

  @override
  Future<bool> write(String key, String value) async {
    if (failWrites) return false;
    values[key] = value;
    return true;
  }
}

/// 저장한 페이지, 만들다 만 통화, 보기 설정. 두 책은 여기의 같은 기록을 본다.
class Library extends ChangeNotifier {
  Library(this._store, {this.persistent = true}) {
    _records = _load(_recordsKey, DailyRecord.fromJson);
    _drafts = _load(_draftsKey, CallDraft.fromJson);
    _textHidden = _readHidden();
    _settings = _readSettings();
  }

  static const _recordsKey = 'records.v1';
  static const _draftsKey = 'drafts.v1';
  static const _textHiddenKey = 'pictureBook.textHidden.v1';
  static const _settingsKey = 'diary.settings.v1';
  static const _soundKey = 'app.sound.v1';
  static const _photoPrefix = 'journal.photo.v1.';

  /// 다이어리 안 두 보기의 기본 이름.
  static const defaultJournalLabel = '일지';
  static const defaultPictureLabel = '그림';
  static const maxDrafts = 10;

  final KeyValueStore _store;

  /// false 면 앱을 닫을 때 사라지는 저장소를 쓰는 중이다.
  final bool persistent;

  late List<DailyRecord> _records;
  late List<CallDraft> _drafts;
  late Set<String> _textHidden;
  late Map<String, Object?> _settings;

  /// 설정에서 바꾼 일지 보기의 이름. 내부 식별자는 바뀌지 않는다.
  String get journalLabel => _label('journal', defaultJournalLabel);

  /// 설정에서 바꾼 그림 보기의 이름.
  String get pictureLabel => _label('picture', defaultPictureLabel);

  /// 일지에 사용자의 원문만 보여 줄지(기본), AI 정리글을 보여 줄지. 보기 설정일 뿐 글은 그대로다.
  bool get journalShowsOriginal => _settings['journalSource'] != 'ai';

  String _label(String key, String fallback) {
    final value = _settings[key];
    return value is String && value.trim().isNotEmpty ? value.trim() : fallback;
  }

  /// 효과음을 켜 두었는지. 고른 적이 없으면 켜져 있다(사용자 결정, 2026-12-03).
  bool get soundEnabled => _store.read(_soundKey) != 'off';

  /// 효과음 켜기/끄기를 이 브라우저에 저장한다. 앱을 다시 열어도 유지된다.
  Future<bool> setSoundEnabled(bool on) =>
      _store.write(_soundKey, on ? 'on' : 'off');

  /// 다이어리 설정을 저장한다. 이름을 비우면 기본 이름으로 돌아간다.
  Future<bool> saveSettings({
    required String journalLabel,
    required String pictureLabel,
    required bool journalShowsOriginal,
  }) async {
    final next = {
      'journal': journalLabel.trim(),
      'picture': pictureLabel.trim(),
      'journalSource': journalShowsOriginal ? 'original' : 'ai',
    };
    final ok = await _store.write(_settingsKey, jsonEncode(next));
    if (ok) {
      _settings = next;
      notifyListeners();
    }
    return ok;
  }

  Map<String, Object?> _readSettings() {
    try {
      final raw = _store.read(_settingsKey);
      if (raw == null || raw.isEmpty) return {};
      return (jsonDecode(raw) as Map).cast<String, Object?>();
    } catch (e) {
      debugPrint('다이어리 설정을 읽지 못했어요: $e');
      return {};
    }
  }

  /// 날짜(기록)마다 하나인 일지 사진. 이 기기에만 있고 서버로 보내지 않는다.
  Uint8List? photoFor(String recordId) {
    final raw = _store.read('$_photoPrefix$recordId');
    if (raw == null || raw.isEmpty) return null;
    try {
      return base64Decode(raw);
    } on FormatException {
      return null;
    }
  }

  /// 사진을 바꾸거나(bytes) 뺀다(null). 하루 한 장이라 새 사진은 이전 사진을 대신한다.
  Future<bool> setPhoto(String recordId, Uint8List? bytes) async {
    final ok = await _store.write(
      '$_photoPrefix$recordId',
      bytes == null ? '' : base64Encode(bytes),
    );
    if (ok) notifyListeners();
    return ok;
  }

  /// 날짜가 빠른 것부터. 기록하지 않은 날은 페이지가 없다.
  List<DailyRecord> get records => List.unmodifiable(
    [..._records]..sort((a, b) => a.date.compareTo(b.date)),
  );

  /// 최근에 시작한 통화부터.
  List<CallDraft> get drafts => List.unmodifiable(
    [..._drafts]..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );

  /// 그림책의 이 페이지에서 글을 함께 볼지. 글을 지우는 것이 아니라 화면 설정이다.
  bool showTextFor(String recordId) => !_textHidden.contains(recordId);

  DailyRecord? recordById(String id) {
    for (final record in _records) {
      if (record.id == id) return record;
    }
    return null;
  }

  DailyRecord? recordOn(DateTime date) {
    for (final record in _records) {
      if (dateKey(record.date) == dateKey(date)) return record;
    }
    return null;
  }

  /// 날짜당 하나의 기록만 둔다. 다른 기록을 같은 날짜에 저장해 기존 내용을 덮지 않는다.
  Future<bool> save(DailyRecord record) {
    final duplicateDate = _records.any(
      (current) =>
          current.id != record.id &&
          dateKey(current.date) == dateKey(record.date),
    );
    if (duplicateDate) return Future.value(false);

    return _replaceRecords([
      for (final current in _records)
        if (current.id != record.id) current,
      record,
    ]);
  }

  /// 기록을 지운다. 그 기록에만 붙어 있던 사진도 함께 지운다.
  Future<bool> delete(String id) async {
    _textHidden.remove(id);
    if (photoFor(id) != null) await _store.write('$_photoPrefix$id', '');
    return _replaceRecords([
      for (final r in _records)
        if (r.id != id) r,
    ]);
  }

  Future<bool> saveDraft(CallDraft draft) {
    final next = [
      draft,
      for (final d in drafts)
        if (d.sessionId != draft.sessionId) d,
    ];
    return _replaceDrafts(next.take(maxDrafts).toList());
  }

  Future<bool> removeDraft(String sessionId) => _replaceDrafts([
    for (final d in _drafts)
      if (d.sessionId != sessionId) d,
  ]);

  /// 저장한 페이지와 보관 중인 대화를 모두 지운다.
  Future<bool> deleteEverything() async {
    for (final record in _records) {
      if (photoFor(record.id) != null) {
        await _store.write('$_photoPrefix${record.id}', '');
      }
    }
    final drafts = await _replaceDrafts([]);
    final records = await _replaceRecords([]);
    _textHidden = {};
    await _store.write(_textHiddenKey, '[]');
    // 읽지 못해 따로 보관했던 원본도 지운다.
    var backups = true;
    for (final key in [_recordsKey, _draftsKey]) {
      if (_store.read('$key.unreadable') != null) {
        backups = await _store.write('$key.unreadable', '') && backups;
      }
    }
    return drafts && records && backups;
  }

  Future<void> setShowText(String recordId, bool value) async {
    if (value) {
      _textHidden.remove(recordId);
    } else {
      _textHidden.add(recordId);
    }
    notifyListeners();
    await _store.write(_textHiddenKey, jsonEncode(_textHidden.toList()));
  }

  Set<String> _readHidden() {
    try {
      final raw = _store.read(_textHiddenKey);
      if (raw == null) return {};
      return {...(jsonDecode(raw) as List).cast<String>()};
    } catch (e) {
      debugPrint('글 보기 설정을 읽지 못했어요: $e');
      return {};
    }
  }

  Future<bool> _replaceRecords(List<DailyRecord> next) async {
    final ok = await _store.write(
      _recordsKey,
      jsonEncode([for (final r in next) r.toJson()]),
    );
    if (ok) {
      _records = next;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> _replaceDrafts(List<CallDraft> next) async {
    final ok = await _store.write(
      _draftsKey,
      jsonEncode([for (final d in next) d.toJson()]),
    );
    if (ok) {
      _drafts = next;
      notifyListeners();
    }
    return ok;
  }

  /// 읽지 못하는 항목은 건너뛰되, 덮어쓰기 전에 원본을 따로 남겨 둔다.
  List<T> _load<T>(String key, T Function(Map<String, dynamic>) parse) {
    final raw = _store.read(key);
    if (raw == null || raw.isEmpty) return [];
    final items = <T>[];
    var damaged = false;
    try {
      for (final item in jsonDecode(raw) as List) {
        try {
          items.add(parse(item as Map<String, dynamic>));
        } catch (e) {
          damaged = true;
          debugPrint('$key 의 항목을 읽지 못했어요: $e');
        }
      }
    } catch (e) {
      damaged = true;
      debugPrint('$key 를 읽지 못했어요: $e');
    }
    if (damaged) _store.write('$key.unreadable', raw);
    return items;
  }
}
