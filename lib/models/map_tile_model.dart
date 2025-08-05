import 'package:flutter/material.dart';

// マップタイルの種類を定義
enum TileType {
  empty,      // 空き地 (建設可能)
  water,      // 水辺 (建設不可)
  park,       // 公園 (景観用、建設不可)
  road,       // 道路 (インフラ)
  mountain,   // 山 (建設不可、景観用)
  forest,     // 森 (建設可能だがコスト増など)

  // プレイヤー所有の建物
  playerOwnedOffice,
  playerOwnedFactory,
  playerOwnedShop,    // 新規: プレイヤー所有の店舗
  playerOwnedResidential, // 新規: プレイヤー所有の住宅
  playerOwnedFarm,
  playerOwnedResearchLab, // 新規: プレイヤー所有の研究所
  playerOwnedLandmark,  // 新規: プレイヤー所有のランドマーク(汎用)

  // AI企業所有の建物 (区別する場合)
  aiOwnedOffice,
  aiOwnedFactory,
  aiOwnedShop,
  aiOwnedResidential,

  // 特殊なタイル
  underConstruction, // 建設中
  ruins,             // 廃墟
}

// タイルの所有者を定義
enum Owner {
  none,   // 無主地
  player, // プレイヤー
  ai1,    // AI企業1
  ai2,    // AI企業2
  ai3,    // AI企業3 (必要に応じて増やす)
  city,   // 市 (公共施設など)
}

// TileTypeに対応するアイコンや色を定義する拡張機能
extension TileTypeExtension on TileType {
  IconData get icon {
    switch (this) {
      case TileType.empty:
        return Icons.texture_outlined; // 空き地のデフォルトアイコン
      case TileType.water:
        return Icons.water_drop_outlined;
      case TileType.park:
        return Icons.park_outlined;
      case TileType.road:
        return Icons.edit_road_outlined;
      case TileType.mountain:
        return Icons.landscape_outlined;
      case TileType.forest:
        return Icons.forest_outlined;

      case TileType.playerOwnedOffice:
      case TileType.aiOwnedOffice:
        return Icons.business_center_outlined;
      case TileType.playerOwnedFactory:
      case TileType.aiOwnedFactory:
        return Icons.factory_outlined;
      case TileType.playerOwnedShop:
      case TileType.aiOwnedShop:
        return Icons.storefront_outlined;
      case TileType.playerOwnedResidential:
      case TileType.aiOwnedResidential:
        return Icons.home_work_outlined;
      case TileType.playerOwnedFarm:
        return Icons.agriculture_outlined;
      case TileType.playerOwnedResearchLab:
        return Icons.science_outlined; // 研究所のアイコン
      case TileType.playerOwnedLandmark:
        return Icons.emoji_flags_outlined; // ランドマークの汎用アイコン

      case TileType.underConstruction:
        return Icons.construction_outlined;
      case TileType.ruins:
        return Icons.broken_image_outlined;
      default:
        return Icons.square_outlined; // 不明なタイプの場合
    }
  }

  Color get defaultColor {
    switch (this) {
      case TileType.empty:
        return Colors.brown.shade200; // 茶色がかった緑
      case TileType.water:
        return Colors.blue.shade300;
      case TileType.park:
        return Colors.green.shade300;
      case TileType.road:
        return Colors.grey.shade400;
      case TileType.mountain:
        return Colors.brown.shade500;
      case TileType.forest:
        return Colors.green.shade700;

      case TileType.playerOwnedOffice:
      case TileType.playerOwnedFactory:
      case TileType.playerOwnedShop:
      case TileType.playerOwnedResidential:
      case TileType.playerOwnedFarm:
      case TileType.playerOwnedResearchLab:
      case TileType.playerOwnedLandmark:
        return Colors.blue.shade100; // プレイヤー所有の建物のベースカラー

      case TileType.aiOwnedOffice:
      case TileType.aiOwnedFactory:
      case TileType.aiOwnedShop:
      case TileType.aiOwnedResidential:
        return Colors.red.shade100; // AI所有の建物のベースカラー (例)

      case TileType.underConstruction:
        return Colors.orange.shade200;
      case TileType.ruins:
        return Colors.grey.shade600;
      default:
        return Colors.grey.shade200;
    }
  }

  String get displayName {
    // 定数ファイル `tileBuildingData` から名前を取得するロジックを推奨
    // ここでは簡易的な表示名
    switch (this) {
      case TileType.empty:
        return '空き地';
      case TileType.water:
        return '水辺';
      case TileType.park:
        return '公園';
    // ... 他のタイルタイプも同様に ...
      default:
      // tileBuildingData などから詳細な名前を取得する
      // 例: return tileBuildingData[this]?['name'] ?? '不明なタイル';
        return name; // enumのキー名をそのまま返す (開発中用)
    }
  }
}


// マップ上の各タイルを表すモデル
class MapTile {
  final int x;
  final int y;
  TileType type;
  Owner owner;
  double cost; // 土地の価格
  String buildingId; // 建設されている建物のID (constants.dart のキーと紐づく)
  String buildingName; // 表示用の建物名
  int constructionTurnsLeft; // 建設完了までの残りターン数 (リアルタイムでは秒数などに変更)
  int constructionTotalTime; // 総建設時間 (進捗表示用)
  Map<String, dynamic> effects; // タイルが持つ効果 (例: 周辺地価上昇、汚染など)
  int level; // 建物のレベル (アップグレード機能用)

  // リアルタイムゲーム用の追加プロパティ
  DateTime? constructionStartTime;
  Duration? constructionDuration;


  MapTile({
    required this.x,
    required this.y,
    this.type = TileType.empty,
    this.owner = Owner.none,
    this.cost = 1000.0, // 空き地のデフォルト価格
    this.buildingId = '',
    this.buildingName = '',
    this.constructionTurnsLeft = 0,
    this.constructionTotalTime = 0,
    this.effects = const {},
    this.level = 1,
    this.constructionStartTime,
    this.constructionDuration,
  });

  // タイルの色を決定するロジック
  // 所有者や状態によって色を変える
  Color get color {
    if (owner == Owner.player) {
      if (type == TileType.underConstruction) return Colors.yellow.shade300;
      // プレイヤー所有の建物の種類に応じた色分けも可能
      return type.defaultColor.withGreen(150); // 少し明るい緑がかった色に
    } else if (owner != Owner.none && owner != Owner.city) {
      // AI企業の色分け (例)
      if (owner == Owner.ai1) return Colors.red.shade200;
      if (owner == Owner.ai2) return Colors.purple.shade200;
      if (owner == Owner.ai3) return Colors.orange.shade200;
    }
    return type.defaultColor;
  }

  // 建設の進捗率を計算 (0.0 ~ 1.0)
  double get constructionProgress {
    if (constructionTotalTime <= 0) return 0.0;
    if (constructionTurnsLeft <= 0 && constructionStartTime == null) return 1.0; // 既に建設済み

    if (constructionStartTime != null && constructionDuration != null) {
      // リアルタイムベースの進捗
      final elapsed = DateTime.now().difference(constructionStartTime!);
      if (elapsed >= constructionDuration!) return 1.0;
      return elapsed.inMilliseconds / constructionDuration!.inMilliseconds;
    } else {
      // ターンベースの進捗
      return (constructionTotalTime - constructionTurnsLeft) / constructionTotalTime;
    }
  }

  // MapTileのコピーを作成するメソッド (状態変更時に便利)
  MapTile copyWith({
    TileType? type,
    Owner? owner,
    double? cost,
    String? buildingId,
    String? buildingName,
    int? constructionTurnsLeft,
    int? constructionTotalTime,
    Map<String, dynamic>? effects,
    int? level,
    DateTime? constructionStartTime,
    ValueGetter<DateTime?>? optionalConstructionStartTime, // null許容で更新するため
    Duration? constructionDuration,
    ValueGetter<Duration?>? optionalConstructionDuration,
  }) {
    return MapTile(
      x: x,
      y: y,
      type: type ?? this.type,
      owner: owner ?? this.owner,
      cost: cost ?? this.cost,
      buildingId: buildingId ?? this.buildingId,
      buildingName: buildingName ?? this.buildingName,
      constructionTurnsLeft: constructionTurnsLeft ?? this.constructionTurnsLeft,
      constructionTotalTime: constructionTotalTime ?? this.constructionTotalTime,
      effects: effects ?? this.effects,
      level: level ?? this.level,
      constructionStartTime: optionalConstructionStartTime != null ? optionalConstructionStartTime() : (constructionStartTime ?? this.constructionStartTime),
      constructionDuration: optionalConstructionDuration != null ? optionalConstructionDuration() : (constructionDuration ?? this.constructionDuration),
    );
  }
}
