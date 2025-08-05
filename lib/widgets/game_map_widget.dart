import 'dart:math' as math; // dart:math をインポート
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_service.dart';
import '../models/map_tile_model.dart';
import 'building_selection_page.dart';
import 'tile_info_panel.dart'; // 詳細情報パネル
import '../utils/constants.dart'; // buildableTileTypesなど

class GameMapWidget extends StatefulWidget {
  final dynamic currentFilter; // main.dart から渡されるフィルター情報
  final Function(String) onMapInfoChanged; // マップ情報を親に伝えるコールバック

  const GameMapWidget({
    super.key,
    this.currentFilter,
    required this.onMapInfoChanged,
  });

  @override
  State<GameMapWidget> createState() => _GameMapWidgetState();
}

class _GameMapWidgetState extends State<GameMapWidget> {
  MapTile? _selectedTile;
  int _selectedX = -1, _selectedY = -1;

  final double _minScale = 0.5;
  final double _maxScale = 2.5;

  bool _isBuildMode = false;
  TileType? _selectedBuildingTypeForBuild;

  final TransformationController _transformationController =
  TransformationController();

  @override
  void initState() {
    super.initState();
    // 初期表示時の中央揃えとズームに関するコメントアウトされたコードはそのまま保持
  }

  // ★★★ ここから追加する _purchaseTile メソッド ★★★
  void _purchaseTile(BuildContext scaffoldContext, GameService gameService, int x, int y) {
    final tileToPurchase = gameService.getTile(x, y);
    // 購入条件: 未所有 AND (空き地 OR 森林) AND プレイヤーの資金が十分
    if (tileToPurchase.owner == Owner.none &&
        (tileToPurchase.type == TileType.empty || tileToPurchase.type == TileType.forest) &&
        gameService.player.money >= tileToPurchase.cost) {

      bool success = gameService.purchaseTile(x, y); // GameService側の購入処理

      if (mounted) { // mounted のチェックは State内でのみ有効
        Navigator.of(scaffoldContext).pop(); // まずボトムシートを閉じる (scaffoldContext はボトムシートの親のcontext)

        if (success) {
          ScaffoldMessenger.of(scaffoldContext).showSnackBar( // スナックバーは閉じた後のScaffoldのcontextで表示
            SnackBar(
                content: Text('タイル ($x, $y) を \$${tileToPurchase.cost.toStringAsFixed(0)} で購入しました。'),
                duration: snackBarDuration),
          );
          setState(() { // マップの状態を更新
            _selectedTile = gameService.getTile(x,y); // 更新されたタイル情報を取得
            // _selectedX, _selectedY は変更なし
            widget.onMapInfoChanged(
                "タイル情報: (${_selectedX},${_selectedY}) ${_selectedTile!.type.displayName} (所有: ${gameService.player.name})");
          });
        } else {
          ScaffoldMessenger.of(scaffoldContext).showSnackBar(
            const SnackBar(
                content: Text('タイルの購入に失敗しました。理由を確認してください。'), // GameServiceから具体的な理由を取得できるとより良い
                duration: snackBarDuration),
          );
        }
      }
    } else {
      // 購入できない理由を伝える
      if (mounted) {
        String reason = "不明な理由です";
        if (tileToPurchase.owner != Owner.none) {
          reason = "タイルは既に所有されています。";
        } else if (!(tileToPurchase.type == TileType.empty || tileToPurchase.type == TileType.forest)) {
          reason = "このタイルタイプは購入できません。";
        } else if (gameService.player.money < tileToPurchase.cost) {
          reason = "資金が不足しています。";
        }
        // ボトムシートを閉じずにメッセージを表示 (scaffoldContext を使用)
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          SnackBar(
              content: Text('このタイルは購入できません。$reason'),
              duration: snackBarDuration),
        );
        // この場合、Navigator.pop() は呼び出さないので、タイル情報パネルは開いたままになる
      }
    }
  }
  // ★★★ _purchaseTile メソッドの定義ここまで ★★★


  void _onTileTap(int x, int y, MapTile tile, GameService gameService) {
    setState(() {
      if (_selectedX == x && _selectedY == y && !_isBuildMode) {
        _selectedTile = null;
        _selectedX = -1;
        _selectedY = -1;
        widget.onMapInfoChanged(
            gameService.getCurrentMapFilterName(widget.currentFilter));
      } else {
        _selectedTile = tile;
        _selectedX = x;
        _selectedY = y;

        if (!_isBuildMode) {
          widget.onMapInfoChanged(
              "タイル情報: (${x},${y}) ${tile.type.displayName} ${tile.owner != Owner.none ? '(所有: ${tile.owner.toString().split('.').last})' : '(未所有)'}");
          _showTileInfoPanel(context, tile, x, y);
        } else if (_selectedBuildingTypeForBuild != null) {
          // ★ 変更 ★ 古いビルドモードの直接建設ロジックは、新しいフローと重複するため、
          //           一旦コメントアウトするか、より詳細な制御が必要になります。
          //           今回は、タイル情報パネルからの建設フローを優先するため、
          //           この else if ブロックの _confirmAndBuild 呼び出しは削除対象の
          //           メソッドを指している可能性が高いため、注意が必要です。
          //           新しいフローでは、この分岐は通常通らないはずです。
          if (gameService.canBuildOnTile( // GameService側の修正が必要
              x, y, _selectedBuildingTypeForBuild!)) {
            // ▼▼▼ 削除対象の古い _confirmAndBuild を呼び出している可能性 ▼▼▼
            // _confirmAndBuild(
            //     context, gameService, x, y, _selectedBuildingTypeForBuild!);
            // ★ 変更 ★ 新しいフローでは、タイル選択後に情報パネルが表示され、そこから建設プロセスが開始されるため、
            //           この直接的な建設確認呼び出しは通常不要になります。
            //           もし残す場合は、呼び出す _confirmAndBuild が正しいものであるか確認が必要です。
            //           今回は、この直接建設ロジックは一度コメントアウトし、
            //           タイル情報パネルからのフローに一本化することを推奨します。
            print("ビルドモードでタイル ($x, $y) がタップされましたが、建設確認はタイル情報パネル経由で行われます。");
            // 必要であれば、ここで選択中の建物を表示するなどのUIフィードバックを検討
          } else {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('ここには建設できません。理由を確認してください。'),
                    duration: snackBarDuration),
              );
            }
          }
        }
      }
    });
  }

  // game_map_widget.dart

// ... (_GameMapWidgetState の他の部分)

  void _showTileInfoPanel(BuildContext context, MapTile tile, int x, int y) {
    final gameService = Provider.of<GameService>(context, listen: false);
    showModalBottomSheet(
      context: context, // この context は _GameMapWidgetState のものを指す
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) { // この context はボトムシート自身のもの
        return TileInfoPanel(
          tile: tile,
          x: x,
          y: y,
          gameService: gameService,
          onClose: () => Navigator.of(bottomSheetContext).pop(),
          onUpgradeBuilding: () {
            Navigator.of(bottomSheetContext).pop();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar( // スナックバー表示は元の context
                const SnackBar(
                    content: Text('アップグレード機能は未実装です。'),
                    duration: snackBarDuration),
              );
            }
          },
          onSellBuilding: () {
            Navigator.of(bottomSheetContext).pop();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar( // スナックバー表示は元の context
                const SnackBar(
                    content: Text('売却機能は未実装です。'),
                    duration: snackBarDuration),
              );
            }
          },
          onStartDemolition: () {
            // _confirmAndDemolish 内でパネルを閉じる場合、ここでの pop は不要なことも。
            // _confirmAndDemolish に渡す context は、ダイアログ表示に適した context を選択。
            // ここでは _showTileInfoPanel に渡された context (this.context と同義) を使う。
            _confirmAndDemolish(context, gameService, x, y);
            // もし _confirmAndDemolish がポップしないなら、ここで Navigator.of(bottomSheetContext).pop();
          },
          onStartBuildProcess: (tileX, tileY) {
            Navigator.of(bottomSheetContext).pop(); // まずタイル情報パネルを閉じる

            // 新しい建築選択ページへ遷移
            Navigator.push(
              context, // MapWidget の context を使う
              MaterialPageRoute(
                builder: (context) => BuildingSelectionPage(
                  tileX: tileX,
                  tileY: tileY,
                  gameService: gameService,
                  onMapInfoChanged: widget.onMapInfoChanged,
                ),
              ),
            ).then((_) {
              // BuildingSelectionPage から戻ってきたときにマップのタイル情報を更新する
              if (mounted && _selectedX == tileX && _selectedY == tileY) {
                final updatedTile = gameService.getTile(tileX, tileY);
                setState(() {
                  _selectedTile = updatedTile;
                });
                widget.onMapInfoChanged(
                    "タイル情報: ($tileX,$tileY) ${updatedTile.type.displayName} (所有: ${updatedTile.owner != Owner.none ? gameService.player.name : '未所有'})");
              }
            });
          },

          // ★★★ onPurchaseTile パラメータを追加 ★★★
          onPurchaseTile: () {
            // _purchaseTile メソッドがパネルを閉じる処理を行うことを想定。
            // _purchaseTile に渡す context は、ダイアログ/スナックバー表示と
            // Navigator.pop を適切に行える context を渡す。
            // ここでは _showTileInfoPanel に渡された context を使う。
            _purchaseTile(context, gameService, x, y);
            // もし _purchaseTile がポップしないなら、ここで Navigator.of(bottomSheetContext).pop();
          },
        );
      },
    );
  }

// ... (_GameMapWidgetState に _purchaseTile メソッドが実装されていること)
/*
void _purchaseTile(BuildContext scaffoldContext, GameService gameService, int x, int y) {
  final tileToPurchase = gameService.getTile(x, y);
  if (tileToPurchase.owner == Owner.none && gameService.player.money >= tileToPurchase.cost) {
    bool success = gameService.purchaseTile(x, y); // GameService に購入処理を実装
    if (mounted) { // mounted のチェックは State内でのみ有効
      Navigator.of(scaffoldContext).pop(); // まずボトムシートを閉じる (scaffoldContext はボトムシートの親のcontext)
      if (success) {
        ScaffoldMessenger.of(scaffoldContext).showSnackBar( // スナックバーは閉じた後のScaffoldのcontextで表示
          SnackBar(
              content: Text('タイル ($x, $y) を \$${tileToPurchase.cost.toStringAsFixed(0)} で購入しました。'),
              duration: snackBarDuration),
        );
        setState(() { // マップの状態を更新
          _selectedTile = gameService.getTile(x,y);
          widget.onMapInfoChanged(
              "タイル情報: (${_selectedX},${_selectedY}) ${_selectedTile!.type.displayName} (所有: ${gameService.player.name})");
        });
      } else {
        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
          const SnackBar(
              content: Text('タイルの購入に失敗しました。'),
              duration: snackBarDuration),
        );
      }
    }
  } else {
    // 購入できない理由を伝える場合は、ボトムシートを閉じずにメッセージを出すことも検討
    if (mounted) {
       // Navigator.of(scaffoldContext).pop(); // この場合は閉じない方が良いかもしれない
      ScaffoldMessenger.of(scaffoldContext).showSnackBar(
        const SnackBar(
            content: Text('このタイルは購入できません。条件を確認してください。'),
            duration: snackBarDuration),
      );
    }
  }
}
*/



  void _showBuildingSelectionDialog(BuildContext context, GameService gameService, int tileX, int tileY) {
    // ★ 変更 ★ GameServiceにgetBuildableBuildingsForTileが実装されるまで一時的に空リスト
    final List<TileType> buildableBuildings = []; // gameService.getBuildableBuildingsForTile(tileX, tileY);

    // ★ 参考 ★ 後でGameService実装後に戻すためのオリジナルコード:
    // final List<TileType> buildableBuildings = gameService.getBuildableBuildingsForTile(tileX, tileY);


    if (buildableBuildings.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('この場所に建設可能な建物がありません。'), duration: snackBarDuration),
        );
      }
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('何を建設しますか？ ($tileX, $tileY)'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: buildableBuildings.length,
              itemBuilder: (BuildContext listContext, int index) {
                final buildingType = buildableBuildings[index];
                final buildingData = tileBuildingData[buildingType];
                final String name = buildingData?['name'] as String? ?? buildingType.displayName;
                final double cost = buildingData?['build_cost'] as double? ?? 0.0;

                return ListTile(
                  title: Text(name),
                  subtitle: Text('コスト: \$${cost.toStringAsFixed(0)}'),
                  onTap: () {
                    Navigator.of(dialogContext).pop();
                    _confirmAndBuild(context, gameService, tileX, tileY, buildingType);
                  },
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('キャンセル'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // ★ この _confirmAndBuild メソッドを残します (建物選択ダイアログから呼び出される方) ★
  void _confirmAndBuild(BuildContext context, GameService gameService, int x, int y, TileType buildingTypeToBuild) {
    final buildingData = tileBuildingData[buildingTypeToBuild]!;
    final tile = gameService.getTile(x, y); // GameServiceからタイル情報を取得
    final landCost = (tile.owner == Owner.none && (tile.type == TileType.empty || tile.type == TileType.forest)) ? tile.cost : 0.0;
    final buildCost = buildingData['build_cost'] as double? ?? 0.0;
    final totalCost = buildCost + landCost;

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('${buildingData['name']} の建設確認'),
          content: Text('($x, $y) に ${buildingData['name']} を建設しますか？\n費用: \$${totalCost.toStringAsFixed(0)}'),
          actions: <Widget>[
            TextButton(
              child: const Text('キャンセル'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('建設実行'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                bool success = gameService.buildOnTile(x, y, buildingTypeToBuild); // GameService側のメソッド
                if (mounted) {
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('${buildingData['name']} の建設を開始しました。'),
                          duration: snackBarDuration),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('建設に失敗しました。条件を確認してください。'),
                          duration: snackBarDuration),
                    );
                  }
                }
                // ビルドモードからの直接建設ではないため、_exitBuildMode()の呼び出しは通常不要
              },
            ),
          ],
        );
      },
    );
  }

  void _enterBuildMode(TileType buildingType) {
    setState(() {
      _isBuildMode = true;
      _selectedBuildingTypeForBuild = buildingType;
      _selectedTile = null;
      _selectedX = -1;
      _selectedY = -1;
      final buildingData = tileBuildingData[buildingType];
      widget.onMapInfoChanged(
          "建設モード: ${buildingData?['name'] ?? buildingType.displayName}");
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${tileBuildingData[buildingType]?['name'] ?? buildingType.displayName} を建設する場所を選択。'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'キャンセル',
            onPressed: _exitBuildMode,
          ),
        ),
      );
    }
  }

  void _exitBuildMode() {
    setState(() {
      _isBuildMode = false;
      _selectedBuildingTypeForBuild = null;
      if (_selectedTile != null) {
        widget.onMapInfoChanged(
            "タイル情報: (${_selectedX},${_selectedY}) ${_selectedTile!.type.displayName} ${_selectedTile!.owner != Owner.none ? '(所有: ${_selectedTile!.owner.toString().split('.').last})' : '(未所有)'}");
      } else {
        if (mounted) {
          final gameService = Provider.of<GameService>(context, listen: false);
          widget.onMapInfoChanged(gameService.getCurrentMapFilterName(widget.currentFilter));
        }
      }
    });
  }

  // ▼▼▼ 削除 ▼▼▼ (ここからが重複していた古い _confirmAndBuild メソッド)
  /*
  void _confirmAndBuild(BuildContext context, GameService gameService, int x,
      int y, TileType buildingType) {
    // ... (古い方の実装がここにあった) ...
  }
  */
  // ▲▲▲ 削除 ▲▲▲

  void _confirmAndDemolish(
      BuildContext context, GameService gameService, int x, int y) {
    final tile = gameService.getTile(x, y);
    if (tile.type == TileType.empty ||
        tile.type == TileType.underConstruction ||
        !gameService.canDemolishTile(x, y)) { // GameService側で canDemolishTile の定義が必要
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('このタイルは解体できません。'),
              duration: snackBarDuration),
        );
      }
      return;
    }
    final buildingData = tileBuildingData[tile.type];
    final buildingName = buildingData?['name'] ?? tile.type.displayName;
    final demolitionCost = gameService.getDemolitionCost(x, y); // GameService側で getDemolitionCost の定義が必要
    final costText = demolitionCost > 0
        ? "費用: \$${demolitionCost.toStringAsFixed(0)}"
        : (demolitionCost < 0
        ? "払い戻し: \$${(-demolitionCost).toStringAsFixed(0)}"
        : "費用なし");

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('$buildingName の解体確認'),
          content: Text('($x, $y) の $buildingName を解体しますか？\n$costText'),
          actions: <Widget>[
            TextButton(
              child: const Text('キャンセル'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
            ElevatedButton(
              child: const Text('解体実行'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                bool success = gameService.demolishTile(x, y); // GameService側で demolishTile の定義が必要
                if (mounted) {
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('$buildingName を解体しました。'),
                          duration: snackBarDuration),
                    );
                    setState(() {
                      _selectedTile = null;
                      _selectedX = -1;
                      _selectedY = -1;
                      widget.onMapInfoChanged(gameService
                          .getCurrentMapFilterName(widget.currentFilter));
                    });
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('解体に失敗しました。'),
                          duration: snackBarDuration),
                    );
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameService>(
      builder: (context, gameService, child) {
        if (gameService.gameMap.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        const double baseTileSize = 30.0;
        final mapWidthTiles = gameService.gameMap[0].length;
        final mapHeightTiles = gameService.gameMap.length;
        final mapDisplayWidth = mapWidthTiles * baseTileSize;
        final mapDisplayHeight = mapHeightTiles * baseTileSize;

        return LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                InteractiveViewer(
                  transformationController: _transformationController,
                  scaleEnabled: true,
                  panEnabled: true,
                  minScale: _minScale,
                  maxScale: _maxScale,
                  boundaryMargin: const EdgeInsets.all(50.0),
                  constrained: false,
                  child: SizedBox(
                    width: mapDisplayWidth,
                    height: mapDisplayHeight,
                    child: Stack(
                      children: List.generate(
                        mapHeightTiles * mapWidthTiles,
                            (index) {
                          final y = index ~/ mapWidthTiles;
                          final x = index % mapWidthTiles;
                          final tile = gameService.getTile(x, y);

                          bool isFilteredOut = false;
                          if (widget.currentFilter != null) {
                            if (widget.currentFilter is Owner &&
                                tile.owner != widget.currentFilter) {
                              isFilteredOut = true;
                            } else if (widget.currentFilter is TileType &&
                                tile.type != widget.currentFilter) {
                              isFilteredOut = true;
                            }
                          }

                          // ★ 変更 ★ GameService側の canBuildOnTile の実装に依存するため注意
                          bool isPotentialBuildSite = _isBuildMode &&
                              _selectedBuildingTypeForBuild != null &&
                              gameService.canBuildOnTile(
                                  x, y, _selectedBuildingTypeForBuild!);
                          bool isSelectedForBuild = _selectedX == x &&
                              _selectedY == y &&
                              _isBuildMode &&
                              isPotentialBuildSite;

                          return Positioned(
                            left: x * baseTileSize,
                            top: y * baseTileSize,
                            width: baseTileSize,
                            height: baseTileSize,
                            child: GestureDetector(
                              onTap: () => _onTileTap(x, y, tile, gameService),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.all(0.5),
                                decoration: BoxDecoration(
                                  color: isFilteredOut
                                      ? Colors.grey.shade800.withOpacity(0.6)
                                      : (isPotentialBuildSite
                                      ? Colors.green.withOpacity(0.3)
                                      : tile.color),
                                  border: Border.all(
                                    color: (_selectedX == x &&
                                        _selectedY == y &&
                                        !_isBuildMode)
                                        ? Colors.yellowAccent
                                        : (isSelectedForBuild
                                        ? Colors.greenAccent
                                        : (isPotentialBuildSite
                                        ? Colors.green.shade700
                                        : Colors.black
                                        .withOpacity(0.3))),
                                    width: (_selectedX == x &&
                                        _selectedY == y &&
                                        !_isBuildMode) ||
                                        isSelectedForBuild
                                        ? 2.0
                                        : 0.7,
                                  ),
                                  borderRadius: BorderRadius.circular(2.0),
                                  boxShadow: (_selectedX == x &&
                                      _selectedY == y &&
                                      !_isBuildMode) ||
                                      isSelectedForBuild
                                      ? [
                                    BoxShadow(
                                        color: Colors.yellowAccent
                                            .withOpacity(0.5),
                                        blurRadius: 3,
                                        spreadRadius: 1)
                                  ]
                                      : [],
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (tile.type.icon != null)
                                      Icon(
                                        tile.type.icon,
                                        size: baseTileSize * 0.6,
                                        color: tile.owner == Owner.player
                                            ? playerColor.withOpacity(0.9)
                                            : (tile.owner == Owner.none
                                            ? Colors.black54
                                            : (tile.owner == Owner.ai1
                                            ? aiCompanyColor1
                                            .withOpacity(0.8)
                                            : aiCompanyColor2
                                            .withOpacity(0.8))),
                                      ),
                                    if (tile.type ==
                                        TileType.underConstruction &&
                                        tile.constructionProgress < 1.0)
                                      Positioned.fill(
                                        child: Align(
                                          alignment: Alignment.bottomCenter,
                                          child: LinearProgressIndicator(
                                            value: tile.constructionProgress,
                                            backgroundColor:
                                            Colors.grey.withOpacity(0.5),
                                            valueColor:
                                            const AlwaysStoppedAnimation<
                                                Color>(Colors.amberAccent),
                                            minHeight: baseTileSize * 0.12,
                                          ),
                                        ),
                                      ),
                                    if (tile.level > 1)
                                      Positioned(
                                        top: 1,
                                        right: 1,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 2, vertical: 0.5),
                                          decoration: BoxDecoration(
                                            color:
                                            Colors.black.withOpacity(0.5),
                                            borderRadius:
                                            BorderRadius.circular(2),
                                          ),
                                          child: Text(
                                            'Lv${tile.level}',
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 8,
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  right: 16,
                  child: FloatingActionButton(
                    mini: true,
                    onPressed: () {
                      if (mapDisplayWidth > 0 && mapDisplayHeight > 0 && constraints.maxWidth > 0 && constraints.maxHeight > 0) {
                        final initialScaleX = constraints.maxWidth / mapDisplayWidth;
                        final initialScaleY = constraints.maxHeight / mapDisplayHeight;
                        final targetScale = math.min(math.max(_minScale, math.min(initialScaleX, initialScaleY)), _maxScale);

                        final scaledMapWidth = mapDisplayWidth * targetScale;
                        final scaledMapHeight = mapDisplayHeight * targetScale;

                        final translateX = (constraints.maxWidth - scaledMapWidth) / 2;
                        final translateY = (constraints.maxHeight - scaledMapHeight) / 2;

                        _transformationController.value = Matrix4.identity()
                          ..translate(translateX, translateY)
                          ..scale(targetScale);
                      } else {
                        _transformationController.value = Matrix4.identity()..scale(_minScale);
                      }
                    },
                    child: const Icon(Icons.center_focus_strong),
                  ),
                ),
                if (_isBuildMode)
                  Positioned(
                    top: 10,
                    left: 10,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.cancel),
                      label: Text(
                          "${tileBuildingData[_selectedBuildingTypeForBuild]?['name'] ?? _selectedBuildingTypeForBuild?.displayName ?? ''} 建設中止"),
                      onPressed: _exitBuildMode,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _transformationController.dispose();
    super.dispose();
  }
}
