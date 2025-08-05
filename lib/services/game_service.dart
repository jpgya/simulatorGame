// lib/services/game_service.dart

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/building_in_progress.dart';
import '../models/map_tile_model.dart';
import '../utils/constants.dart';
import 'package:collection/collection.dart'; // final targetStockInfo = _stockMarket.firstWhere( ... ); // 元のコードを置き換える


// targetStockInfo が null でない場合は、ここで処理を続行
// financial_models.dart のインポート - パスが正しいか確認してください
// もし financial_models.dart が存在しない、または GameService 末尾の定義を使う場合は、このインポートをコメントアウト
// FinancialRecord をインポート

// (Player, AiCompany, StockInfo クラスは変更なしのため省略)
// ...

class Player {
  String name;
  double money;
  Owner ownerTag;
  Map<String, int> ownedStocks;
  List<ResearchItem> ongoingResearch;
  DateTime establishedDate;
  String companyGoal;
  int researchPoints;
  List<FinancialRecord> financialHistory;
  List<ResearchItem> completedResearch;
  List<BuildingInProgress> buildingsInProgress;

  ResearchItem? get currentResearch {
    if (ongoingResearch.isNotEmpty) {
      return ongoingResearch.first;
    }
    return null;
  }

  Player({
    this.name = 'プレイヤー',
    this.money = initialPlayerMoney,
    this.ownerTag = Owner.player,
    Map<String, int>? ownedStocks,
    List<ResearchItem>? ongoingResearch,
    DateTime? establishedDate,
    this.companyGoal = '世界一の企業になる！',
    this.researchPoints = 0,
    List<FinancialRecord>? financialHistory,
    List<ResearchItem>? completedResearch,
    List<BuildingInProgress>? buildingsInProgress,
  })  : this.ownedStocks = ownedStocks ?? {},
        this.ongoingResearch = ongoingResearch ?? [],
        this.establishedDate = establishedDate ?? DateTime.now(),
        this.buildingsInProgress = buildingsInProgress ?? [],
        this.financialHistory = financialHistory ?? [],
        this.completedResearch = completedResearch ?? [];






  void addMoney(double amount) {
    money += amount;
  }

  bool spendMoney(double amount) {
    if (money >= amount) {
      money -= amount;
      return true;
    }
    return false;
  }

  void addFinancialRecord(FinancialRecord record) {
    financialHistory.add(record);
    if (financialHistory.length > 100) {
      financialHistory.removeAt(0);
    }
  }

  void completeResearch(ResearchItem research) {
    ongoingResearch.removeWhere((item) => item.id == research.id);
    if (!completedResearch.any((item) => item.id == research.id)) {
      completedResearch.add(research);
    }
  }

  void cancelResearch(ResearchItem research) {
    ongoingResearch.removeWhere((item) => item.id == research.id);
    // GameService側で詳細なキャンセル処理と通知を行うため、ここでは単純な削除のみで良い場合も
  }
}

// AI企業情報
class AiCompany {
  final String id;
  String name;
  double money;
  Owner ownerTag;
  Map<String, int> ownedStocks; // ★ AiCompanyも株式を保有できるようにするなら必要

  AiCompany({
    required this.id,
    required this.name,
    this.money = initialPlayerMoney / 2,
    required this.ownerTag,
    Map<String, int>? ownedStocks, // ★
  }) : this.ownedStocks = ownedStocks ?? {}; // ★

  void addMoney(double amount) {
    money += amount;
  }

  bool spendMoney(double amount) {
    if (money >= amount) {
      money -= amount;
      return true;
    }
    return false;
  }
}

// 株価情報
class StockInfo {
  final String companyId; // Player or AiCompany の ownerTag.toString() と一致させる想定
  String companyName;
  double currentPrice;
  List<double> priceHistory;
  int totalShares;        // 発行済株式総数
  double dividendPerShare;
  // int availableShares; // ★ 市場で取引可能な株式数 (オプション)

  StockInfo({
    required this.companyId,
    required this.companyName,
    this.currentPrice = 100.0,
    List<double>? priceHistory,
    this.totalShares = 10000,
    this.dividendPerShare = 0.5,
    // this.availableShares = 8000, // 例: 発行済みの一部が市場に出ている
  }) : this.priceHistory = priceHistory ?? [100.0];

  void updatePrice(Random random) {
    double changePercent = (random.nextDouble() - 0.5) * baseStockPriceFluctuation * 2;
    double changeAmount = currentPrice * changePercent;
    currentPrice += changeAmount;
    if (currentPrice < 1.0) currentPrice = 1.0;

    priceHistory.add(currentPrice);
    if (priceHistory.length > 50) {
      priceHistory.removeAt(0);
    }
  }
}


class GameService extends ChangeNotifier {
  late List<List<MapTile>> _gameMap;
  late Player _player;
  late List<AiCompany> _aiCompanies;
  late List<StockInfo> _stockMarket;
  late List<ResearchItem> _availableResearch; // 全ての研究データ（状態含む）

  Timer? _gameLoopTimer;
  Timer? _stockMarketTimer;
  final Random _random = Random();

  bool _isPaused = false;
  int _currentTurn = 0;

  List<List<MapTile>> get gameMap => _gameMap;
  Player get player => _player;
  List<AiCompany> get aiCompanies => _aiCompanies;
  List<StockInfo> get stockMarket => _stockMarket;
  List<ResearchItem> get allResearchData => _availableResearch; // UI用: 全研究データ
  bool get isPaused => _isPaused;
  int get currentTurn => _currentTurn;

  GameService() {
    _initializeGame();
    _startGameLoop();
    _startStockMarketUpdates();
  }

  void _initializeGame() {
    _player = Player();
    _initializeAiCompanies();
    _initializeMap();
    _initializeStockMarket();
    _initializeResearch(); // _availableResearch を初期化
    _currentTurn = 0;
    _player.addFinancialRecord(FinancialRecord(
        turn: _currentTurn,
        date: _player.establishedDate,
        totalIncome: 0,
        totalExpenses: 0,
        netProfit: 0,
        details: ['ゲーム開始時の初期状態']));
    notifyListeners();
  }

  void _initializeMap() {
    _gameMap = List.generate(
      mapHeight,
          (y) => List.generate(
        mapWidth,
            (x) {
          if (_random.nextDouble() < 0.05) return MapTile(x: x, y: y, type: TileType.water, cost: 0);
          if (_random.nextDouble() < 0.03) return MapTile(x: x, y: y, type: TileType.mountain, cost: 0);
          if (_random.nextDouble() < 0.1) return MapTile(x: x, y: y, type: TileType.forest, cost: 1500);
          return MapTile(x: x, y: y, type: TileType.empty, cost: 1000 + _random.nextInt(1000).toDouble());
        },
      ),
    );
  }

  bool purchaseTile(int x, int y) {
    // 1. 座標のバリデーション (getTile内部でも行われるが、早期リターンも有効)
    if (x < 0 || x >= mapWidth || y < 0 || y >= mapHeight) {
      print("Error: Purchase coordinates ($x, $y) out of bounds.");
      return false;
    }

    final tile = getTile(x, y); // _gameMap[y][x] を直接参照する代わりに既存のメソッドを使用

    // 2. 購入条件のチェック
    if (tile.owner != Owner.none) {
      print("Tile ($x, $y) is already owned by ${tile.owner}. Cannot purchase.");
      return false;
    }
    // 購入可能なタイルタイプか (例: 空き地または森林のみ)
    if (tile.type != TileType.empty && tile.type != TileType.forest) {
      print("Tile ($x, $y) is of type ${tile.type}, which is not purchasable.");
      return false;
    }
    if (_player.money < tile.cost) {
      print("Not enough money to purchase tile ($x, $y). Cost: ${tile.cost}, Player has: ${_player.money}");
      return false;
    }

    // 3. 購入処理の実行
    if (_player.spendMoney(tile.cost)) { // PlayerクラスのspendMoneyメソッドを使用
      // _gameMap のタイル情報を更新
      // tile.copyWith を使うために、MapTileがcopyWithメソッドを持っていることを確認してください。
      // もし MapTile に copyWith がなければ、直接プロパティを更新します。
      // 例: _gameMap[y][x].owner = _player.ownerTag;
      _gameMap[y][x] = tile.copyWith(owner: _player.ownerTag);

      // 財務記録の追加
      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: 0,
          totalExpenses: tile.cost,
          netProfit: -tile.cost,
          details: ["土地 ($x, $y) を購入 (費用: \$${tile.cost.toStringAsFixed(0)})"]
      ));

      print("Tile ($x, $y) purchased successfully by ${_player.name} for \$${tile.cost}.");

      // 4. 状態変更の通知
      notifyListeners();
      return true; // 購入成功
    } else {
      // spendMoneyがfalseを返した場合 (通常は資金不足だが、他のロジックもPlayer側にある可能性)
      print("Tile purchase failed for ($x, $y) - spendMoney returned false. Player money: ${_player.money}, Tile cost: ${tile.cost}");
      return false; // 購入失敗
    }
  }

  void _initializeAiCompanies() {
    _aiCompanies = [];
    for (int i = 0; i < maxAiCompanies; i++) {
      Owner aiOwnerTag;
      String companyName;
      switch (i) {
        case 0:
          aiOwnerTag = Owner.ai1;
          companyName = 'Alpha Corp';
          break;
        case 1:
          aiOwnerTag = Owner.ai2;
          companyName = 'Beta Inc';
          break;
        case 2:
          aiOwnerTag = Owner.ai3;
          companyName = 'Gamma LLC';
          break;
        default:
          aiOwnerTag = Owner.none;
          companyName = 'Unknown AI';
      }
      if (aiOwnerTag != Owner.none) {
        _aiCompanies.add(AiCompany(id: 'ai_company_${i + 1}', name: companyName, ownerTag: aiOwnerTag));
      }
    }
  }

  void _initializeStockMarket() {
    _stockMarket = [];
    // プレイヤー企業
    _stockMarket.add(StockInfo(companyId: _player.ownerTag.toString(), companyName: _player.name));
    // AI企業
    for (var ai in _aiCompanies) {
      _stockMarket.add(StockInfo(companyId: ai.ownerTag.toString(), companyName: ai.name));
    }
  }

  void _initializeResearch() {
    // constants.dart の researchData を ResearchItem オブジェクトに変換
    _availableResearch = researchData.map((data) => ResearchItem(
      id: data.id,
      name: data.name,
      description: data.description,
      icon: data.icon, // IconData型であることを確認
      researchCost: data.researchCost,
      researchTime: data.researchTime, // Tick単位
      effects: data.effects,
      prerequisites: data.prerequisites,
      isResearched: false, // 初期状態は未研究
      progress: 0,       // 初期進捗0
    )).toList();
  }

  void _startGameLoop() {
    _gameLoopTimer?.cancel();
    _gameLoopTimer = Timer.periodic(Duration(milliseconds: 1000 ~/ gameTicksPerSecond), (timer) {
      if (!_isPaused) {
        _currentTurn++;
        _updateGameWorld();
      }
    });
  }

  void _startStockMarketUpdates() {
    _stockMarketTimer?.cancel();
    _stockMarketTimer = Timer.periodic(Duration(seconds: stockMarketUpdateIntervalSeconds), (timer) {
      if (!_isPaused) {
        _updateStockMarket();
      }
    });
  }

  void togglePause() {
    _isPaused = !_isPaused;
    notifyListeners();
  }

  void _updateGameWorld() {
    List<String> currentTurnDetails = [];
    double currentTurnIncome = 0;
    double currentTurnExpenses = 0;

    _updateConstructions();
    final economyResult = _processEconomy();
    currentTurnIncome += economyResult['income'] ?? 0;
    currentTurnExpenses += economyResult['expenses'] ?? 0;
    currentTurnDetails.addAll(List<String>.from(economyResult['details'] ?? [])); // 型安全に

    _updateResearchProgress();
    _processAiActions();

    // ターン終了時の財務記録
    _player.addFinancialRecord(FinancialRecord(
        turn: _currentTurn,
        date: DateTime.now(), // 毎ターン更新される時刻
        totalIncome: currentTurnIncome,
        totalExpenses: currentTurnExpenses,
        netProfit: currentTurnIncome - currentTurnExpenses,
        details: currentTurnDetails.isEmpty ? ['特に変動なし'] : currentTurnDetails
    ));
    notifyListeners();
  }

  void _updateConstructions() {
    bool changed = false;
    for (int y = 0; y < mapHeight; y++) {
      for (int x = 0; x < mapWidth; x++) {
        final tile = _gameMap[y][x];
        if (tile.type == TileType.underConstruction && tile.constructionStartTime != null && tile.constructionDuration != null) {
          if (DateTime.now().difference(tile.constructionStartTime!) >= tile.constructionDuration!) {
            // tile.buildingId から建設完了後の TileType を特定
            final targetBuildingEntry = tileBuildingData.entries.firstWhere(
                  (entry) => entry.value['id'] == tile.buildingId,
              orElse: () {
                print("警告: 建設完了処理で buildingId '${tile.buildingId}' に一致する建物データが見つかりません。デフォルトのオフィスにします。");
                return tileBuildingData.entries.firstWhere((e) => e.key == TileType.playerOwnedOffice); // フォールバック
              },
            );
            final completedBuildingType = targetBuildingEntry.key;
            final completedBuildingData = targetBuildingEntry.value;

            _gameMap[y][x] = tile.copyWith(
              type: completedBuildingType,
              buildingName: completedBuildingData['name'] as String? ?? tile.buildingName, // 建設完了後の名前
              // constructionTurnsLeft: 0, // Duration使うなら不要
              // constructionTotalTime: 0, // Duration使うなら不要
              optionalConstructionStartTime: () => null, // null許容に
              optionalConstructionDuration: () => null,  // null許容に
              // constructionProgress: 1.0, // UI側で計算されるなら不要
            );
            changed = true;
            print("建設完了: ($x, $y) - ${completedBuildingData['name']}");
          }
        }
      }
    }
    if (changed) notifyListeners();
  }


  Map<String, dynamic> _processEconomy() {
    double playerTotalIncomeThisTick = 0;
    double playerTotalMaintenanceThisTick = 0;
    int playerTotalResearchPointsThisTick = 0;
    List<String> details = [];

    for (int y = 0; y < mapHeight; y++) {
      for (int x = 0; x < mapWidth; x++) {
        final tile = _gameMap[y][x];
        if (tile.owner == _player.ownerTag && tile.type != TileType.underConstruction && tile.type != TileType.empty) {
          final data = tileBuildingData[tile.type];
          if (data != null) {
            double revenue = (data['revenue_per_turn'] as double? ?? 0.0);
            double maintenance = (data['maintenance_cost'] as double? ?? 0.0);
            int rpGeneration = (data['rp_generation'] as int? ?? 0);

            playerTotalIncomeThisTick += revenue;
            playerTotalMaintenanceThisTick += maintenance;
            playerTotalResearchPointsThisTick += rpGeneration;

            final displayName = tile.buildingName.isNotEmpty ? tile.buildingName : (data['name'] as String? ?? tile.type.displayName);
            if (revenue > 0) details.add("$displayName: \$${revenue.toStringAsFixed(0)} 収入");
            if (maintenance > 0) details.add("$displayName: \$${maintenance.toStringAsFixed(0)} 維持費");
            if (rpGeneration > 0) details.add("$displayName: ${rpGeneration} RP獲得");
          }
        }
      }
    }

    double netIncomeForTick = playerTotalIncomeThisTick - playerTotalMaintenanceThisTick;
    _player.addMoney(netIncomeForTick / gameTicksPerSecond); // 1tickあたりの収入
    _player.researchPoints += (playerTotalResearchPointsThisTick / gameTicksPerSecond).round(); // 1tickあたりのRP (端数処理)


    // ★★★ ここから追加する purchaseTile メソッド ★★★

    // ★★★ purchaseTile メソッドの定義ここまで ★★★



    // AIの経済処理 (簡略版)
    for (var ai in _aiCompanies) {
      double aiNetIncome = 0;
      for (int y = 0; y < mapHeight; y++) {
        for (int x = 0; x < mapWidth; x++) {
          final tile = _gameMap[y][x];
          if (tile.owner == ai.ownerTag && tile.type != TileType.underConstruction && tile.type != TileType.empty) {
            final data = tileBuildingData[tile.type];
            if (data != null) {
              aiNetIncome += (data['revenue_per_turn'] as double? ?? 0.0);
              aiNetIncome -= (data['maintenance_cost'] as double? ?? 0.0);
            }
          }
        }
      }
      ai.addMoney(aiNetIncome / gameTicksPerSecond);
    }
    return {
      'income': playerTotalIncomeThisTick / gameTicksPerSecond,
      'expenses': playerTotalMaintenanceThisTick / gameTicksPerSecond,
      'details': details
    };
  }


  void _updateResearchProgress() {
    bool researchCompletedThisTick = false;
    List<ResearchItem> justCompleted = [];

    for (var research in List<ResearchItem>.from(_player.ongoingResearch)) { // イテレート中の変更を避けるためコピー
      if (!research.isResearched) {
        research.progress += 1; // 1 tick 分進捗
        if (research.progress >= research.researchTime) {
          research.isResearched = true;
          _applyResearchEffects(research);
          // _player.completeResearch(research); // これは applyResearchEffects の後、またはここで行う
          justCompleted.add(research);
          researchCompletedThisTick = true;
          print("研究「${research.name}」が完了しました。");
        }
      }
    }

    if (justCompleted.isNotEmpty) {
      for (var completedResearch in justCompleted) {
        _player.completeResearch(completedResearch); // プレイヤーの完了リストに追加、進行中から削除
        // _availableResearch のisResearchedを更新
        final idx = _availableResearch.indexWhere((r) => r.id == completedResearch.id);
        if (idx != -1) {
          _availableResearch[idx].isResearched = true;
          _availableResearch[idx].progress = _availableResearch[idx].researchTime; // 念のため進捗も最大に
        }
      }
    }

    if (researchCompletedThisTick) {
      notifyListeners(); // 研究完了時にUI更新
    }
  }

  // game_service.dart

// ... (他のコード)

  void _applyResearchEffects(ResearchItem research) {
    print("研究完了: ${research.name} - 効果適用: ${research.effects}");
    if (research.effects.containsKey('unlock_building')) {
      final buildingIdEffect = research.effects['unlock_building'] as String?; // IDで管理
      if (buildingIdEffect != null) {
        final entry = tileBuildingData.entries.firstWhere(
                (e) => e.value['id'] == buildingIdEffect,
            orElse: () {
              print("警告: 研究効果でアンロックされる建物ID '$buildingIdEffect' が見つかりません。フォールバックとしてプレイヤーオフィスデータを使用します。");
              // TileType.office を TileType.playerOwnedOffice に変更
              // また、tileBuildingData[TileType.playerOwnedOffice] が null でないことを保証する必要がある
              final fallbackBuildingData = tileBuildingData[TileType.playerOwnedOffice];
              if (fallbackBuildingData == null) {
                final errorMessage = "致命的エラー: フォールバック先の TileType.playerOwnedOffice のデータが tileBuildingData に見つかりません。";
                print(errorMessage);
                // ここでエラーをスローするか、さらに安全なフォールバックを行う
                // 開発中はエラーを明確にするために throw するのが良いかもしれません。
                // 本番環境では、ゲームがクラッシュしないように、より安全な MapEntry を返すことを検討できます。
                // 例えば、空のデータを持つ MapEntry や、特定の「エラータイル」を示す MapEntry など。
                // しかし、データ不整合の根本原因を特定することが重要です。
                throw Exception(errorMessage);
              }
              return MapEntry(TileType.playerOwnedOffice, fallbackBuildingData);
            }
        );
        print("${entry.value['name']} が建設可能になりました！");
        // ★ TODO ★ 実際の建設可能リストの更新ロジックが必要（例：プレイヤーのアンロック済み建物リストを更新）
        // 例えば、_player に unlockedBuildingIds (Set<String>) のようなプロパティを持たせるなど。
        // _player.unlockedBuildingIds.add(buildingIdEffect);
      }
    }
    if (research.effects.containsKey('add_research_points')) {
      final points = research.effects['add_research_points'] as int?;
      if (points != null) {
        _player.researchPoints += points;
        print("${research.name} の効果で研究ポイントを $points 獲得しました。");
      }
    }
    // 他の効果もここに追加
    notifyListeners(); // 効果適用後、関連するUIが更新されるように
  }

// ... (他のコード)


  void _processAiActions() {
    for (var ai in _aiCompanies) {
      // 一定確率でAIが行動 (例: 建設)
      if (_random.nextDouble() < 0.1 / gameTicksPerSecond) { // 頻度調整
        List<MapTile> emptyTiles = [];
        for (int y = 0; y < mapHeight; y++) {
          for (int x = 0; x < mapWidth; x++) {
            if (_gameMap[y][x].type == TileType.empty && _gameMap[y][x].owner == Owner.none) {
              emptyTiles.add(_gameMap[y][x]);
            }
          }
        }

        if (emptyTiles.isNotEmpty) {
          final targetTile = emptyTiles[_random.nextInt(emptyTiles.length)];
          // AIが建設可能な建物のリスト (constants.dart 等で定義)
          // ここでは簡略化のため、オフィス、工場、店舗をランダムに
          final buildableForAi = [TileType.aiOwnedOffice, TileType.aiOwnedFactory, TileType.aiOwnedShop]; // constants.dartにAI用建物を定義
          if (buildableForAi.isEmpty) continue; // AIが建設できるものがない場合

          final buildingTypeToBuild = buildableForAi[_random.nextInt(buildableForAi.length)];
          final buildingData = tileBuildingData[buildingTypeToBuild];

          if (buildingData != null) {
            final landCost = targetTile.cost; // AIも土地コストを支払う
            final buildingCost = buildingData['build_cost'] as double? ?? 10000.0; // デフォルトコスト
            final totalCost = buildingCost + landCost;

            if (ai.spendMoney(totalCost)) {
              final constructionTimeSeconds = (buildingData['construction_time'] as int? ?? 10) * secondsPerGameDay ~/ gameTicksPerSecond;

              _gameMap[targetTile.y][targetTile.x] = targetTile.copyWith(
                type: TileType.underConstruction,
                owner: ai.ownerTag,
                buildingId: buildingData['id'] as String, // AIが建てる建物のID
                buildingName: buildingData['name'] as String, // AIが建てる建物の名前
                constructionStartTime: DateTime.now(),
                constructionDuration: Duration(seconds: constructionTimeSeconds),
                cost: 0, // 土地代支払い済み
                level: 1,
              );
              print("AI ${ai.name} が (${targetTile.x}, ${targetTile.y}) に ${buildingData['name']} の建設を開始。");
              notifyListeners();
            }
          }
        }
      }
      // TODO: AIの他の行動 (研究、株式売買など)
    }
  }

  void _updateStockMarket() {
    for (var stock in _stockMarket) {
      stock.updatePrice(_random);
    }
    notifyListeners();
  }

  MapTile getTile(int x, int y) {
    if (x >= 0 && x < mapWidth && y >= 0 && y < mapHeight) {
      return _gameMap[y][x];
    }
    // 範囲外アクセスの場合、デフォルトのタイルやエラーを返す代わりに、
    // Nullable MapTile? を返し、呼び出し側でnullチェックする方が安全な場合もある
    print("警告: タイル座標 ($x, $y) が範囲外です。デフォルトの空タイルを返します。");
    return MapTile(x: x, y: y, type: TileType.empty, owner: Owner.none, cost: 0); // フォールバック
    // throw RangeError('Tile coordinates ($x, $y) are out of bounds.');
  }


  // --- 建設関連メソッド ---

  // ★ NEW ★ 指定されたタイルに建設可能な建物のリストを返す
  List<TileType> getBuildableBuildingsForTile(int x, int y) {
    final tile = getTile(x, y);
    List<TileType> buildable = [];

    // 建設可能な地形か？ (水、山以外)
    if (tile.type == TileType.water || tile.type == TileType.mountain) {
      return [];
    }
    // 建設中の場所には建設できない
    if (tile.type == TileType.underConstruction) {
      return [];
    }

    // 所有権の確認: プレイヤー所有または未所有の土地のみ
    if (tile.owner != Owner.none && tile.owner != _player.ownerTag) {
      return [];
    }

    // 全ての建物タイプをチェック
    for (var entry in tileBuildingData.entries) {
      final buildingType = entry.key;
      final buildingInfo = entry.value;

      // プレイヤーが建設可能な建物か (AI専用でない、など)
      if (buildingInfo['is_ai_only'] == true) { // 'is_ai_only' フラグを tileBuildingData に追加する想定
        continue;
      }

      // 研究によるアンロックが必要な建物か
      final requiredResearchId = buildingInfo['required_research'] as String?;
      if (requiredResearchId != null) {
        if (!_player.completedResearch.any((r) => r.id == requiredResearchId)) {
          // print("建物 ${buildingInfo['name']} は研究 $requiredResearchId が未完了のため建設不可");
          continue; // 前提研究が未完了
        }
      }

      // ★ TODO ★ その他の建設条件（例：特定の隣接タイルが必要など）をここに追加

      // 建設コストがプレイヤーの所持金を超えていないか (canBuildOnTileでもチェックするが、リスト表示時点でもある程度フィルタリング)
      final landCost = (tile.owner == Owner.none && (tile.type == TileType.empty || tile.type == TileType.forest)) ? tile.cost : 0.0;
      final buildingCost = buildingInfo['build_cost'] as double? ?? double.infinity;
      if (_player.money >= (buildingCost + landCost)) {
        buildable.add(buildingType);
      }
    }
    // print("Buildable buildings for ($x, $y): ${buildable.map((t) => t.displayName).toList()}");
    return buildable;
  }

  // ★ NEW ★ プレイヤーが何か一つでもアンロック済みの建設可能な建物を持っているか
  bool hasAnyUnlockBuildings() {
    // 全ての建物データを見て、プレイヤーが建設可能（研究アンロック済みなど）なものが1つでもあればtrue
    for (var entry in tileBuildingData.entries) {
      final buildingInfo = entry.value;
      if (buildingInfo['is_ai_only'] == true) continue;

      final requiredResearchId = buildingInfo['required_research'] as String?;
      if (requiredResearchId != null) {
        if (_player.completedResearch.any((r) => r.id == requiredResearchId)) {
          return true; // アンロック済みの建物が見つかった
        }
      } else {
        return true; // 研究不要で建設可能な建物が見つかった
      }
    }
    return false; // アンロック済みの建設可能な建物がない
  }

  // 既存のcanBuildOnTile: ログを追加、条件を明確化
  bool canBuildOnTile(int x, int y, TileType buildingTypeToBuild) {
    // print("canBuildOnTile CHECKING: Tile ($x,$y), Building: ${buildingTypeToBuild.displayName}, Player Money: ${_player.money}");
    final tile = getTile(x, y);
    // print("  Tile at ($x,$y): type=${tile.type}, owner=${tile.owner}, cost=${tile.cost}");

    final buildingData = tileBuildingData[buildingTypeToBuild];
    if (buildingData == null) {
      print("  CANNOT BUILD: Building data for ${buildingTypeToBuild.displayName} is null.");
      return false;
    }
    // print("  Building data: ${buildingData['name']}, build_cost: ${buildingData['build_cost']}");

    // 1. 地形チェック (水、山は不可)
    if (tile.type == TileType.water || tile.type == TileType.mountain) {
      print("  CANNOT BUILD: Invalid terrain type ${tile.type} for ${buildingTypeToBuild.displayName}.");
      return false;
    }

    // 2. 建設中タイルには建設不可
    if (tile.type == TileType.underConstruction) {
      print("  CANNOT BUILD: Tile ($x,$y) is already under construction.");
      return false;
    }

    // 3. 所有権チェック: プレイヤー所有の更地/森林、または未所有の更地/森林のみ
    //    - プレイヤー所有の建物がある場合は、上書き建設のロジックが必要（ここでは不可とする）
    //    - 他人所有の土地には建設不可
    if (tile.owner != Owner.none && tile.owner != _player.ownerTag) {
      print("  CANNOT BUILD: Tile ($x,$y) is owned by ${tile.owner}, not by player or unowned.");
      return false;
    }
    if (tile.owner == _player.ownerTag && tile.type != TileType.empty && tile.type != TileType.forest) {
      print("  CANNOT BUILD: Player owns tile ($x,$y) but it's not empty/forest (type: ${tile.type}). Overwriting not yet supported here.");
      return false; // プレイヤー所有だが更地/森林ではない
    }
    // ターゲットタイルが更地(empty)か森林(forest)であること (それ以外のタイプの上に建てる場合は別途処理が必要)
    if (tile.type != TileType.empty && tile.type != TileType.forest) {
      // 例外: 道路の上に特定の施設を建てる、など特別なルールがあればここに追加
      print("  CANNOT BUILD: Target tile ($x,$y) is neither empty nor forest (type: ${tile.type}).");
      return false;
    }


    // 4. 研究アンロックチェック
    final requiredResearchId = buildingData['required_research'] as String?;
    if (requiredResearchId != null) {
      if (!_player.completedResearch.any((r) => r.id == requiredResearchId)) {
        final researchName = _availableResearch.firstWhere((r) => r.id == requiredResearchId, orElse: () => ResearchItem(id:requiredResearchId, name: "ID: $requiredResearchId", description: "", icon: Icons.error, researchCost:0, researchTime:0, effects:{}, prerequisites:[])).name;
        print("  CANNOT BUILD: Building ${buildingData['name']} requires research '$researchName' ($requiredResearchId) which is not completed.");
        return false;
      }
    }

    // 5. コストチェック
    final landCost = (tile.owner == Owner.none) ? tile.cost : 0.0; // 未所有の土地の場合のみ土地コスト発生
    final buildingCost = buildingData['build_cost'] as double? ?? double.infinity;
    if (buildingCost == double.infinity) {
      print("  CANNOT BUILD: 'build_cost' for ${buildingData['name']} is missing or invalid.");
      return false;
    }
    final totalCost = buildingCost + landCost;
    // print("  Calculated costs: landCost=$landCost, buildingCost=$buildingCost, totalCost=$totalCost");

    if (_player.money < totalCost) {
      print("  CANNOT BUILD: Insufficient funds. Player has \$${_player.money.toStringAsFixed(0)}, needs \$${totalCost.toStringAsFixed(0)} for ${buildingData['name']}.");
      return false;
    }

    // print("  CAN BUILD: All conditions met for ${buildingData['name']} at ($x,$y).");
    return true;
  }

  // 既存のbuildOnTile: 戻り値 bool, ログ強化
  bool buildOnTile(int x, int y, TileType buildingTypeToBuild) {
    if (!canBuildOnTile(x, y, buildingTypeToBuild)) {
      print(
          "Build attempt FAILED (pre-check): Cannot build ${buildingTypeToBuild.displayName} at ($x, $y). Conditions not met or insufficient funds.");
      return false;
    }

    final tile = getTile(x, y);
    final buildingData =
    tileBuildingData[buildingTypeToBuild]!; // canBuildOnTileでnullチェック済みのはず

    final landCost = (tile.owner == Owner.none &&
        (tile.type == TileType.empty || tile.type == TileType.forest))
        ? tile.cost
        : 0.0;
    final buildingSpecificCost = buildingData['build_cost'] as double;
    final totalCost = buildingSpecificCost + landCost;

    if (_player.spendMoney(totalCost)) {
      // --- ここから BuildingInProgress のロジックを追加 ---
      final double constructionTimeSeconds =
      (buildingData['construction_time'] as num? ?? 10.0).toDouble(); // 'construction_time' を使用

      // 新しい建設タスクを作成
      final newConstruction = BuildingInProgress(
        id: '${x}_${y}_${buildingTypeToBuild.name}_${DateTime.now().millisecondsSinceEpoch}', // ユニークなID
        buildingType: buildingTypeToBuild,
        x: x,
        y: y,
        remainingTime: constructionTimeSeconds, // ★★★ 秒数を設定 ★★★
        startTime: DateTime.now(),
        // notificationId:  // 必要なら通知IDも生成して設定
      );
      _player.buildingsInProgress.add(newConstruction);
      // --- BuildingInProgress のロジックここまで ---

      // マップタイルの更新 (これは既存のロジックを維持しつつ、役割を明確化)
      // タイルは「建設中」であることと、どの建物が建設されているかの参照を持つ
      _gameMap[y][x] = tile.copyWith(
        type: TileType.underConstruction,
        owner: _player.ownerTag,
        buildingId: buildingData['id'] as String, // 建設完了時にどの建物タイプになるかのID
        buildingName: buildingData['name'] as String, // 表示名
        // constructionStartTime や constructionDuration は BuildingInProgress で管理するため、
        // MapTile には必須ではないかもしれないが、表示用に残しても良い。
        // ただし、二重管理にならないように注意。
        constructionStartTime: newConstruction.startTime, // BuildingInProgress と同期
        constructionDuration: Duration(seconds: constructionTimeSeconds.round()), // BuildingInProgress と同期

        cost: 0, // 土地代・建設費支払い済み
        level: 1,
      );

      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: 0,
          totalExpenses: totalCost,
          netProfit: -totalCost,
          details: [
            "${buildingData['name']} の建設開始 (費用: \$${totalCost.toStringAsFixed(0)})"
          ]));

      print(
          "Build SUCCESS: Started construction of ${buildingData['name']} at ($x, $y). Cost: \$${totalCost.toStringAsFixed(0)}. Duration: $constructionTimeSeconds sec.");

      // 通知のスケジュール (もしあれば)
      // _scheduleConstructionNotification(newConstruction);

      notifyListeners();
      return true;
    }
    print(
        "Build FAILED (post-check): Failed to build ${buildingTypeToBuild.displayName} at ($x, $y) - Insufficient funds (Player: \$${_player.money.toStringAsFixed(0)}, Need: \$${totalCost.toStringAsFixed(0)}). This might indicate an issue if canBuildOnTile passed.");
    return false;
  }



  // --- 解体関連メソッド (既存のものを確認・微調整) ---
  bool canDemolishTile(int x, int y) {
    final tile = getTile(x, y);
    if (tile.owner != _player.ownerTag) {
      // print("Cannot demolish: Tile ($x,$y) not owned by player (Owner: ${tile.owner})");
      return false;
    }
    // 建設不可能な地形や、特定の施設は解体不可とする場合
    if (tile.type == TileType.empty ||
        tile.type == TileType.water ||
        tile.type == TileType.mountain ||
        tile.type == TileType.forest || // 森林も解体というより伐採・整地コスト
        tile.type == TileType.underConstruction) { // 建設中はキャンセル処理を別途設けるべき
      // print("Cannot demolish: Tile ($x,$y) is ${tile.type.displayName}, which is not demolishable or is under construction.");
      return false;
    }
    // ここで、tileBuildingData を参照して 'is_demolishable': false のようなフラグをチェックすることも可能
    // final buildingData = tileBuildingData[tile.type];
    // if (buildingData != null && buildingData['is_demolishable'] == false) {
    //   print("Cannot demolish: ${tile.type.displayName} at ($x,$y) is marked as non-demolishable.");
    //   return false;
    // }

    // print("Can demolish: Tile ($x,$y) is ${tile.type.displayName} and owned by player.");
    return true;
  }

  double getDemolitionCost(int x, int y) {
    if (!canDemolishTile(x, y)) return 0.0; // 解体不可ならコスト0 (UI側ではボタンを非表示にすべき)

    final tile = getTile(x, y);
    final buildingData = tileBuildingData[tile.type];
    if (buildingData != null) {
      // 解体コスト: 建設コストのX% (マイナスなら払い戻し)
      // 例: 解体費用として建設コストの5%がかかる場合
      // return (buildingData['build_cost'] as double? ?? 0.0) * 0.05;
      // 例: 解体で建設コストの20%が払い戻される場合
      return -((buildingData['build_cost'] as double? ?? 0.0) * 0.2); // 払い戻しはマイナス値
    }
    return 0.0; // 建物データがなければコスト0 (またはデフォルトの固定解体費用)
  }

  bool demolishTile(int x, int y) {
    if (!canDemolishTile(x, y)) {
      print("Demolish FAILED (pre-check): Cannot demolish tile at ($x, $y).");
      return false;
    }

    final tile = getTile(x, y);
    final originalBuildingName = tile.buildingName.isNotEmpty
        ? tile.buildingName
        : (tileBuildingData[tile.type]?['name'] ?? tile.type.displayName);
    final demolitionReturnOrCost = getDemolitionCost(x, y); // 正なら費用、負なら払い戻し

    String financialDetail;

    if (demolitionReturnOrCost > 0) { // 費用がかかる場合
      if (!_player.spendMoney(demolitionReturnOrCost)) {
        print("Demolish FAILED: Insufficient funds to pay demolition cost of \$${demolitionReturnOrCost.toStringAsFixed(0)} for $originalBuildingName at ($x,$y).");
        return false;
      }
      financialDetail = "$originalBuildingName を解体 (費用: \$${demolitionReturnOrCost.toStringAsFixed(0)})";
    } else { // 払い戻しがある場合 (demolitionReturnOrCost <= 0)
      _player.addMoney(-demolitionReturnOrCost); // -(-value) = +value
      if (demolitionReturnOrCost < 0) {
        financialDetail = "$originalBuildingName を解体 (払い戻し: \$${(-demolitionReturnOrCost).toStringAsFixed(0)})";
      } else {
        financialDetail = "$originalBuildingName を解体 (費用なし)";
      }
    }

    // タイルを更地に戻す。元の土地の地形(例: forest)に戻すか、完全にemptyにするかは仕様による。
    // ここでは、所有権はプレイヤーのまま、タイプをemptyにし、コストは一般的な土地のコストとする。
    // もし元の土地が購入されたもので、その購入コストを保持したい場合は、MapTileにoriginalCostのようなプロパティが必要。
    _gameMap[y][x] = MapTile(
      x: x,
      y: y,
      type: TileType.empty, // 解体後は更地に
      owner: _player.ownerTag, // 所有権は維持 (または Owner.none にして未所有に戻すか選択)
      cost: defaultEmptyLandCost, // constants.dart に定義された更地の基本コスト
      // buildingId, buildingNameなどをクリア
    );

    _player.addFinancialRecord(FinancialRecord(
        turn: _currentTurn,
        date: DateTime.now(),
        totalIncome: demolitionReturnOrCost < 0 ? -demolitionReturnOrCost : 0,
        totalExpenses: demolitionReturnOrCost > 0 ? demolitionReturnOrCost : 0,
        netProfit: -demolitionReturnOrCost,
        details: [financialDetail]
    ));
    print("Demolish SUCCESS: Demolished $originalBuildingName at ($x, $y). Financial effect: \$${(-demolitionReturnOrCost).toStringAsFixed(0)}");
    notifyListeners();
    return true;
  }
  // --- ここまで 解体関連メソッド ---


  // --- 株式関連メソッド (既存のものを確認・微調整) ---
  bool buyStock(String companyId, int sharesToBuy) {
    if (sharesToBuy <= 0) return false;
    final stock = _stockMarket.firstWhere((s) => s.companyId == companyId, orElse: () {
      print("Stock purchase ERROR: Stock for company ID '$companyId' not found.");
      throw Exception("Stock not found for $companyId"); // または return false
    });
    final cost = stock.currentPrice * sharesToBuy;

    // ★ TODO: 市場で実際に購入可能な株式数をより正確に管理する
    // 例: StockInfoに `marketShares` (市場に出ている株数) を持たせる
    // int availableToBuy = stock.marketShares; // 仮のプロパティ
    // if (availableToBuy < sharesToBuy) {
    //   print("Stock purchase FAILED: Not enough shares of ${stock.companyName} available on the market to buy $sharesToBuy. Available: $availableToBuy");
    //   return false;
    // }

    if (_player.spendMoney(cost)) {
      _player.ownedStocks[companyId] = (_player.ownedStocks[companyId] ?? 0) + sharesToBuy;
      // stock.marketShares -= sharesToBuy; // 市場の株数を減らす
      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: 0,
          totalExpenses: cost,
          netProfit: -cost,
          details: ["${stock.companyName}株 $sharesToBuy 株購入 (1株\$${stock.currentPrice.toStringAsFixed(2)}, 計\$${cost.toStringAsFixed(0)})"]));
      print("Stock purchase SUCCESS: Player bought $sharesToBuy shares of ${stock.companyName} for \$${cost.toStringAsFixed(0)}.");
      notifyListeners();
      return true;
    }
    print("Stock purchase FAILED: Insufficient funds to buy $sharesToBuy shares of ${stock.companyName}. Need \$${cost.toStringAsFixed(0)}, Has \$${_player.money.toStringAsFixed(0)}.");
    return false;
  }

  bool sellStock(String companyId, int sharesToSell) {
    if (sharesToSell <= 0) return false;
    final currentOwned = _player.ownedStocks[companyId] ?? 0;
    if (currentOwned < sharesToSell) {
      print("Stock sell FAILED: Attempted to sell $sharesToSell shares of company ID '$companyId', but player only owns $currentOwned.");
      return false;
    }

    final stock = _stockMarket.firstWhere((s) => s.companyId == companyId, orElse: () {
      print("Stock sell ERROR: Stock for company ID '$companyId' not found.");
      throw Exception("Stock not found for $companyId"); // または return false
    });
    final income = stock.currentPrice * sharesToSell;

    _player.addMoney(income);
    _player.ownedStocks[companyId] = currentOwned - sharesToSell;
    if (_player.ownedStocks[companyId] == 0) {
      _player.ownedStocks.remove(companyId);
    }
    // stock.marketShares += sharesToSell; // ★ 市場の株数を増やす (オプション)
    _player.addFinancialRecord(FinancialRecord(
        turn: _currentTurn,
        date: DateTime.now(),
        totalIncome: income,
        totalExpenses: 0,
        netProfit: income,
        details: ["${stock.companyName}株 $sharesToSell 株売却 (1株\$${stock.currentPrice.toStringAsFixed(2)}, 計\$${income.toStringAsFixed(0)})"]));
    print("Stock sell SUCCESS: Player sold $sharesToSell shares of ${stock.companyName} for \$${income.toStringAsFixed(0)}.");
    notifyListeners();
    return true;
  }
  // --- ここまで 株式関連メソッド ---


  // --- 企業買収メソッド (既存のものを確認・微調整) ---
  bool acquireCompany(String targetCompanyOwnerTagString) {
    // 自分自身は買収できない
    if (targetCompanyOwnerTagString == _player.ownerTag.toString()) {
      print("Acquisition FAILED: Player cannot acquire their own company.");
      return false;
    }

    // final targetStockInfo = _stockMarket.firstWhere( ... ); // 元のコードを置き換える
    final StockInfo? targetStockInfo = _stockMarket.firstWhereOrNull(
            (s) => s.companyId == targetCompanyOwnerTagString
    );

    if (targetStockInfo == null) {
      print("Acquisition ERROR: Stock info for target company owner tag '$targetCompanyOwnerTagString' not found.");
      return false; // 要素が見つからなかった場合、早期にリターン
    }
// targetStockInfo が null でない場合は、ここで処理を続行

    AiCompany? targetAiCompany;
    try {
      targetAiCompany = _aiCompanies.firstWhere((ai) => ai.ownerTag.toString() == targetCompanyOwnerTagString);
    } catch (e) {
      print("Acquisition WARNING: AI company with owner tag '$targetCompanyOwnerTagString' not found in AI list. This might be a non-AI company or already acquired.");
      // AI企業ではない場合 (例えば、他のプレイヤー企業など将来的に拡張する場合) の処理を考慮
      // 現状ではAI企業のみを買収対象とする
      // return false; // 厳密にはAI企業リストにいないとおかしい
    }

    // 企業価値評価 (時価総額 + プレミアム)
    final marketCap = targetStockInfo.currentPrice * targetStockInfo.totalShares;
    final premiumRate = 0.20; // 20%のプレミアム
    final acquisitionCost = marketCap * (1 + premiumRate);

    if (_player.spendMoney(acquisitionCost)) {
      double acquiredCash = 0;
      if (targetAiCompany != null) {
        acquiredCash = targetAiCompany.money;
        _player.addMoney(acquiredCash); // AIの現金を獲得

        // AI企業のマップ上の資産をプレイヤーに移管
        for (int y = 0; y < mapHeight; y++) {
          for (int x = 0; x < mapWidth; x++) {
            if (_gameMap[y][x].owner == targetAiCompany.ownerTag) {
              _gameMap[y][x] = _gameMap[y][x].copyWith(owner: _player.ownerTag);
            }
          }
        }
        _aiCompanies.remove(targetAiCompany); // AI企業リストから削除
        print("Acquisition: AI Company ${targetAiCompany.name} removed from active AI list.");
      } else {
        print("Acquisition WARNING: Target company was not found in AI list, but proceeding with stock market removal. Cash and assets might not be transferred if it wasn't an AI.");
      }

      _stockMarket.remove(targetStockInfo); // 買収された企業の株式を市場から削除
      _player.ownedStocks.remove(targetCompanyOwnerTagString); // プレイヤーが持っていた買収対象の株もなくなる

      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: acquiredCash,
          totalExpenses: acquisitionCost, // 支払った総額
          netProfit: acquiredCash - acquisitionCost,
          details: ["${targetStockInfo.companyName} を買収 (費用: \$${acquisitionCost.toStringAsFixed(0)}, うち現金獲得: \$${acquiredCash.toStringAsFixed(0)})"]));
      print("Acquisition SUCCESS: Player acquired ${targetStockInfo.companyName} for \$${acquisitionCost.toStringAsFixed(0)}.");
      notifyListeners();
      return true;
    }
    print("Acquisition FAILED: Insufficient funds to acquire ${targetStockInfo.companyName}. Need \$${acquisitionCost.toStringAsFixed(0)}, Has \$${_player.money.toStringAsFixed(0)}.");
    return false;
  }
  // --- ここまで 企業買収メソッド ---


  // --- 研究関連メソッド (既存のものを確認・微調整) ---
  bool startResearch(ResearchItem researchItemFromUi) {
    // _availableResearch から最新の ResearchItem を取得して処理する
    // final researchToStart = _availableResearch.firstWhere(...); // 元のコードを置き換える
    final ResearchItem? researchToStart = _availableResearch.firstWhereOrNull(
            (r) => r.id == researchItemFromUi.id
    );

    if (researchToStart == null) {
      print("Start Research ERROR: Research with ID '${researchItemFromUi.id}' not found in available research list.");
      return false; // 要素が見つからなかった場合、早期にリターン
    }
// researchToStart が null でない場合は、ここで処理を続行


    if (researchToStart.isResearched) {
      print("Start Research INFO: Research '${researchToStart.name}' is already completed.");
      return false;
    }
    if (_player.ongoingResearch.any((r) => r.id == researchToStart.id)) {
      print("Start Research INFO: Research '${researchToStart.name}' is already in progress.");
      return false;
    }

    // ★ TODO ★ 同時研究数の上限チェック (MAX_CONCURRENT_RESEARCH など定数で管理)
    // if (_player.ongoingResearch.length >= MAX_CONCURRENT_RESEARCH) {
    //   print("Start Research FAILED: Maximum number of concurrent research projects reached.");
    //   return false;
    // }

    if (!arePrerequisitesMet(researchToStart)) {
      List<String> unmetPrerequisitesNames = researchToStart.prerequisites
          .where((pId) => !_player.completedResearch.any((cr) => cr.id == pId))
          .map((pId) => _availableResearch.firstWhere((r) => r.id == pId, orElse: () => ResearchItem(id:pId, name:"ID $pId", description:"", icon: Icons.error, researchCost:0, researchTime:0, effects:{}, prerequisites:[])).name)
          .toList();
      print("Start Research FAILED: Prerequisites for '${researchToStart.name}' not met. Missing: ${unmetPrerequisitesNames.join(', ')}");
      return false;
    }

    if (_player.spendMoney(researchToStart.researchCost)) {
      researchToStart.progress = 0; // 進捗をリセットして開始
      researchToStart.isResearched = false; // 念のため
      _player.ongoingResearch.add(researchToStart); // プレイヤーの進行中リストに追加

      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: 0,
          totalExpenses: researchToStart.researchCost,
          netProfit: -researchToStart.researchCost,
          details: ["${researchToStart.name} の研究開始 (費用: \$${researchToStart.researchCost.toStringAsFixed(0)})"]));
      print("Start Research SUCCESS: Started research on '${researchToStart.name}'. Cost: \$${researchToStart.researchCost.toStringAsFixed(0)}");
      notifyListeners();
      return true;
    }
    print("Start Research FAILED: Insufficient funds to start research on '${researchToStart.name}'. Need \$${researchToStart.researchCost.toStringAsFixed(0)}, Has \$${_player.money.toStringAsFixed(0)}.");
    return false;
  }

  // getAvailableResearch: プレイヤーが「まだ完了しておらず」かつ「現在進行中でもない」研究のリストを返す
  List<ResearchItem> getAvailableResearchForPlayer() {
    return _availableResearch.where((r) {
      final isCompletedByPlayer = _player.completedResearch.any((cr) => cr.id == r.id);
      final isOngoingByPlayer = _player.ongoingResearch.any((or) => or.id == r.id);
      return !isCompletedByPlayer && !isOngoingByPlayer;
    }).toList();
  }

  // cancelResearch: 既存のPlayerクラスのものをGameServiceに移動し、詳細処理追加
  void cancelResearch(ResearchItem researchToCancel) {
    final ongoingIndex = _player.ongoingResearch.indexWhere((r) => r.id == researchToCancel.id);
    if (ongoingIndex != -1) {
      ResearchItem cancelledResearch = _player.ongoingResearch.removeAt(ongoingIndex);

      // 研究コストの一部返金 (例: 50%返金、ただし進捗による変動も考慮可能)
      double refundRate = 0.25; // 25%固定で返金
      // double refundRate = 0.5 * (1 - (cancelledResearch.progress / cancelledResearch.researchTime)); // 進捗に応じて返金額を減らす場合
      double refundAmount = cancelledResearch.researchCost * refundRate;
      _player.addMoney(refundAmount);

      // _availableResearch リスト内の対応する研究の進捗をリセット
      final availableResearchRef = _availableResearch.firstWhere((r) => r.id == cancelledResearch.id);
      availableResearchRef.progress = 0;
      // isResearched は false のはず

      _player.addFinancialRecord(FinancialRecord(
          turn: _currentTurn,
          date: DateTime.now(),
          totalIncome: refundAmount,
          totalExpenses: 0,
          netProfit: refundAmount,
          details: ["${cancelledResearch.name} の研究をキャンセル (返金: \$${refundAmount.toStringAsFixed(0)})"]
      ));
      print("Research CANCELLED: '${cancelledResearch.name}'. Refund: \$${refundAmount.toStringAsFixed(0)}.");
      notifyListeners();
    } else {
      print("Cancel Research WARNING: Research '${researchToCancel.name}' not found in ongoing research list.");
    }
  }

  // getResearchRemainingSeconds: 既存のものを使用
  int getResearchRemainingSeconds(ResearchItem research) {
    // プレイヤーの進行中リストから最新の情報を取得
    final ongoing = _player.ongoingResearch.firstWhere((r) => r.id == research.id, orElse: () => research);
    if (!ongoing.isResearched && ongoing.progress < ongoing.researchTime) {
      // double ticksPerSecond = gameTicksPerSecond.toDouble(); // gameTicksPerSecond が 1秒あたりのtick数
      int remainingTicks = ongoing.researchTime - ongoing.progress;
      // 1 tick が (1000 / gameTicksPerSecond) ミリ秒なので、
      // 残り秒数 = remainingTicks * (1000 / gameTicksPerSecond) / 1000
      return (remainingTicks / gameTicksPerSecond.toDouble()).ceil();
    }
    return 0;
  }

  // arePrerequisitesMet: 既存のものを使用
  bool arePrerequisitesMet(ResearchItem research) {
    if (research.prerequisites.isEmpty) {
      return true;
    }
    for (String prerequisiteId in research.prerequisites) {
      if (!_player.completedResearch.any((completed) => completed.id == prerequisiteId)) {
        return false;
      }
    }
    return true;
  }
  // --- ここまで 研究関連メソッド ---


  // ★ NEW ★ UIでフィルター名を表示するために使用
  String getCurrentMapFilterName(dynamic filter) {
    if (filter == null) return "全体マップ"; // または "フィルターなし"
    if (filter is Owner) {
      if (filter == Owner.player) return _player.name; // プレイヤーの会社名
      if (filter == Owner.none) return "未所有";
      try {
        // AI企業の名前を返す
        return _aiCompanies.firstWhere((ai) => ai.ownerTag == filter).name;
      } catch(e) {
        // マッチするAIが見つからない場合 (ありえないはずだがフォールバック)
        return filter.toString().split('.').last; // "ai1", "ai2" など
      }
    }
    if (filter is TileType) {
      return filter.displayName; // TileType の拡張メソッドで定義した表示名
    }
    return filter.toString(); // その他のフィルタータイプの場合
  }


  // --- その他ユーティリティメソッド ---
  double getPlayerPropertyValue() {
    double totalValue = 0;
    // 土地の価値
    for (int y = 0; y < mapHeight; y++) {
      for (int x = 0; x < mapWidth; x++) {
        final tile = _gameMap[y][x];
        if (tile.owner == _player.ownerTag) {
          if (tile.type == TileType.empty || tile.type == TileType.forest) {
            totalValue += tile.cost; // 更地・森林の土地コスト
          } else if (tile.type != TileType.water && tile.type != TileType.mountain && tile.type != TileType.underConstruction) {
            final buildingData = tileBuildingData[tile.type];
            if (buildingData != null) {
              totalValue += (buildingData['build_cost'] as double? ?? 0.0); // 建物の建設コストを価値とする
            }
          }
        }
      }
    }
    // TODO: 株式資産、現金なども含める場合はここに追加
    return totalValue;
  }


  @override
  void dispose() {
    _gameLoopTimer?.cancel();
    _stockMarketTimer?.cancel();
    super.dispose();
  }
} // End of GameService class


// FinancialRecordクラス (変更なし、ファイル末尾または別ファイルに)
class FinancialRecord {
  final int turn;
  final DateTime date;
  final double totalIncome;
  final double totalExpenses;
  final double netProfit;
  final List<String> details;

  FinancialRecord({
    required this.turn,
    required this.date,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.details,
  });
}
