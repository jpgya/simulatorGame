// lib/models/building_in_progress.dart

import '../utils/tile_type.dart';
import 'map_tile_model.dart'; // TileType を使うため (パスは適宜調整)

class BuildingInProgress {
  final String id; // ユニークな建設ID
  final TileType buildingType; // 建設中の建物の種類
  final int x; // タイルのX座標
  final int y; // タイルのY座標
  double remainingTime; // 建設完了までの残り時間 (秒単位)
  final DateTime startTime; // 建設開始時刻
  String? notificationId; // (オプション) ローカル通知を使用する場合のID

  BuildingInProgress({
    required this.id,
    required this.buildingType,
    required this.x,
    required this.y,
    required this.remainingTime,
    required this.startTime,
    this.notificationId,
  });

  // (オプション) オブジェクトのコピーを作成するメソッド (状態更新に便利)
  BuildingInProgress copyWith({
    String? id,
    TileType? buildingType,
    int? x,
    int? y,
    double? remainingTime,
    DateTime? startTime,
    String? notificationId,
    bool removeNotificationId = false, // notificationId を null にする場合
  }) {
    return BuildingInProgress(
      id: id ?? this.id,
      buildingType: buildingType ?? this.buildingType,
      x: x ?? this.x,
      y: y ?? this.y,
      remainingTime: remainingTime ?? this.remainingTime,
      startTime: startTime ?? this.startTime,
      notificationId: removeNotificationId ? null : notificationId ?? this.notificationId,
    );
  }

  @override
  String toString() {
    return 'BuildingInProgress(id: $id, type: ${buildingType.name}, x: $x, y: $y, remaining: ${remainingTime.toStringAsFixed(1)}s)';
  }
}
