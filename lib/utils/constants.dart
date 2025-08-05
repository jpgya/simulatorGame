import 'package:flutter/material.dart';
import '../models/map_tile_model.dart'; // MapTileModelのTileTypeにアクセスするため

// マップのデフォルトサイズ
const int mapWidth = 20; // マップの幅（タイル数）- 広げる場合はここを調整
const int mapHeight = 20; // マップの高さ（タイル数）- 広げる場合はここを調整

// 建設可能な建物の種類とデータ
// TileType は map_tile_model.dart で定義されているものを使用
final Map<TileType, Map<String, dynamic>> tileBuildingData = {
  TileType.playerOwnedOffice: {
    'id': 'player_office',
    'name': '自社オフィス',
    'description': '会社の拠点となる基本的なオフィスビル。',
    'icon': Icons.business_center,
    'build_cost': 50000.0,
    'maintenance_cost': 500.0, // 単位時間あたりの維持費
    'revenue_per_turn': 0.0, // オフィス自体は直接的な収益を生み出さないモデル (単位時間あたり)
    'construction_time': 30, // 建設にかかる基本時間 (秒数やゲーム内時間に換算)
    'effects': {'morale_boost': 5}, // 例: 従業員の士気向上効果
  },
  TileType.playerOwnedFactory: {
    'id': 'player_factory',
    'name': '自社工場',
    'description': '製品を生産する工場。維持費と収益が発生。',
    'icon': Icons.factory_outlined,
    'build_cost': 120000.0,
    'maintenance_cost': 2000.0,
    'revenue_per_turn': 5000.0, // 生産品による収益
    'construction_time': 50,
    'effects': {'pollution': 10}, // 例: 環境汚染
  },
  TileType.playerOwnedShop: {
    'id': 'player_shop',
    'name': '自社店舗',
    'description': '商品を販売する店舗。集客により収益変動。',
    'icon': Icons.storefront_outlined,
    'build_cost': 80000.0,
    'maintenance_cost': 1000.0,
    'revenue_per_turn': 3000.0, // 平均収益
    'construction_time': 40,
    'effects': {'local_appeal_boost': 5},
  },
  TileType.playerOwnedResidential: {
    'id': 'player_residential',
    'name': '自社住宅',
    'description': '賃貸用の住宅物件。安定した家賃収入。',
    'icon': Icons.home_work_outlined,
    'build_cost': 150000.0,
    'maintenance_cost': 300.0,
    'revenue_per_turn': 1500.0,
    'construction_time': 45,
    'effects': {},
  },
  TileType.playerOwnedFarm: {
    'id': 'player_farm',
    'name': '自社農場',
    'description': '農作物を生産する農場。',
    'icon': Icons.agriculture_outlined,
    'build_cost': 70000.0,
    'maintenance_cost': 600.0,
    'revenue_per_turn': 2000.0,
    'construction_time': 35,
    'effects': {},
  },
  TileType.playerOwnedResearchLab: {
    'id': 'player_research_lab',
    'name': '自社研究所',
    'description': '新しい技術や製品を研究開発する施設。',
    'icon': Icons.science_outlined,
    'build_cost': 250000.0,
    'maintenance_cost': 3000.0,
    'revenue_per_turn': -1000.0, // 研究費としてマイナス収益もあり得る
    'construction_time': 60,
    'effects': {'research_points_bonus': 10}, // 研究ポイントブーストなど
  },
  TileType.playerOwnedLandmark: {
    'id': 'player_landmark_generic',
    'name': '記念碑タワー',
    'description': '都市の象徴となるランドマーク。観光客を呼び込む。',
    'icon': Icons.emoji_flags_outlined, // より具体的なアイコンが良い場合もある
    'build_cost': 500000.0,
    'maintenance_cost': 500.0,
    'revenue_per_turn': 1000.0, // 観光収入など
    'construction_time': 120,
    'effects': {'city_wide_appeal_boost': 5},
  },
  // AI企業用の建物データ (プレイヤー用と共有できる部分は共有し、異なる部分はAI専用IDで定義も可)
  // 例: AI企業は建設コストや維持費がプレイヤーと異なるなど
  TileType.aiOwnedOffice: { // playerOwnedOffice のデータをベースに、AI用の調整を加えるなど
    'id': 'ai_office', // IDはユニークに
    'name': 'オフィス (AI)',
    'description': 'AI企業のオフィスビル。',
    'icon': Icons.business_center,
    'build_cost': 45000.0, // AIは少し安いなど
    'maintenance_cost': 450.0,
    'revenue_per_turn': 0.0,
    'construction_time': 28,
    'effects': {},
  },
  TileType.aiOwnedFactory: {
    'id': 'ai_factory',
    'name': '工場 (AI)',
    'description': 'AI企業の工場。',
    'icon': Icons.factory_outlined,
    'build_cost': 110000.0,
    'maintenance_cost': 1900.0,
    'revenue_per_turn': 4800.0,
    'construction_time': 48,
    'effects': {'pollution': 12}, // AIは環境対策が甘いなど
  },
  // 他のAI用建物も同様に定義
};

// プレイヤーが建設メニューから選択できる建物のリスト
// tileBuildingDataのキーと一致させる
final List<TileType> buildableTileTypes = [
  TileType.playerOwnedOffice,
  TileType.playerOwnedFactory,
  TileType.playerOwnedShop,
  TileType.playerOwnedResidential,
  TileType.playerOwnedFarm,
  TileType.playerOwnedResearchLab,
  TileType.playerOwnedLandmark,
  // 新しい建設可能タイプを研究などでアンロックする場合、動的に管理する必要がある
];


// 研究開発項目のデータ例
class ResearchItem {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final double researchCost; // 研究に必要なコスト
  final int researchTime;   // 研究に必要な期間（ゲーム内時間単位, 例: 秒）
  final Map<String, dynamic> effects; // 研究完了時の効果 (例: 新しい建物アンロック、生産効率向上など)
  bool isResearched; // 研究済みかどうか
  int progress; // 研究進捗 (0 ~ researchTime)
  List<String> prerequisites; // 前提となる研究IDのリスト (オプション)

  ResearchItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.researchCost,
    required this.researchTime,
    this.effects = const {},
    this.isResearched = false,
    this.progress = 0,
    this.prerequisites = const [],
  });
}

final List<ResearchItem> researchData = [
  ResearchItem(
    id: 'unlock_basic_factory',
    name: '基本工場生産技術',
    description: '基本的な工場を建設可能にする技術。',
    icon: Icons.settings_input_component_outlined,
    researchCost: 10000.0,
    researchTime: 10, // 30秒
    effects: {'unlock_building_type': TileType.playerOwnedFactory},
  ),
  ResearchItem(
    id: 'factory_efficiency_1',
    name: '工場生産効率向上 I',
    description: '工場の生産ラインを改善し、生産効率を10%向上させます。',
    icon: Icons.precision_manufacturing_outlined,
    researchCost: 30000.0,
    researchTime: 110,
    effects: {'factory_efficiency_boost_percentage': 0.10},
    prerequisites: ['unlock_basic_factory'],
  ),
  ResearchItem(
    id: 'unlock_shop',
    name: '商業店舗展開技術',
    description: '商品を販売するための店舗を建設可能にします。',
    icon: Icons.add_business_outlined,
    researchCost: 20000.0,
    researchTime: 5,
    effects: {'unlock_building_type': TileType.playerOwnedShop},
  ),
  ResearchItem(
    id: 'advanced_material_science',
    name: '先端材料科学',
    description: '建物の耐久性を向上させ、維持費を5%削減する新素材。',
    icon: Icons.science_outlined,
    researchCost: 75000.0,
    researchTime: 120,
    effects: {'global_maintenance_reduction_percentage': 0.05},
    prerequisites: ['factory_efficiency_1'],
  ),
  ResearchItem(
    id: 'unlock_research_lab',
    name: '研究所設立許可',
    description: '高度な研究開発を行うための研究所を建設可能にします。',
    icon: Icons.biotech_outlined,
    researchCost: 100000.0,
    researchTime: 90,
    effects: {'unlock_building_type': TileType.playerOwnedResearchLab},
  ),
  // 他の研究項目を追加...
];


// ゲーム全体の定数
const double initialPlayerMoney = 250000.0; // 少し多めに
const int gameTicksPerSecond = 2; // 1秒間にゲーム内時間が2回進む (よりスムーズに)
const int secondsPerGameDay = 5;  // ゲーム内の1日が現実の5秒 (より早く感じる)
// 結果として、1ゲーム内日は 2 * 5 = 10 ゲームティックとなる

// 株価関連
const double baseStockPriceFluctuation = 0.03; // 株価の基本的な変動率 (少し抑えめに)
const int stockMarketUpdateIntervalSeconds = 3; // 株価更新間隔（秒）

// AI企業関連
const int maxAiCompanies = 2; // AI企業数を少し減らしてプレイヤーにフォーカス
const double aiInitialMoneyMultiplier = 0.6; // AIの初期資金をプレイヤーの何倍にするか

// UI関連
const Duration snackBarDuration = Duration(seconds: 2);
const Color playerColor = Colors.lightBlueAccent;
const Color aiCompanyColor1 = Colors.redAccent;
const Color aiCompanyColor2 = Colors.purpleAccent;

// 更地の基本コスト (GameServiceのdemolishTileで使用)
const double defaultEmptyLandCost = 500.0; // 値は適宜調整してください