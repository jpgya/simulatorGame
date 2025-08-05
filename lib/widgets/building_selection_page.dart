// lib/widgets/building_selection_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_service.dart';
import '../models/map_tile_model.dart';
import '../utils/constants.dart'; // tileBuildingData や snackBarDuration のため

class BuildingSelectionPage extends StatefulWidget {
  final int tileX;
  final int tileY;
  // GameService は Provider 経由で取得することもできるが、
  // ここでは明確に渡す想定としておく
  final GameService gameService;
  final Function(String) onMapInfoChanged; // マップ情報を更新するコールバック

  const BuildingSelectionPage({
    super.key,
    required this.tileX,
    required this.tileY,
    required this.gameService,
    required this.onMapInfoChanged,
  });

  @override
  State<BuildingSelectionPage> createState() => _BuildingSelectionPageState();
}

class _BuildingSelectionPageState extends State<BuildingSelectionPage> {
  late List<TileType> _buildableBuildings;
  MapTile? _tileData; // 建設対象のタイル情報

  @override
  void initState() {
    super.initState();
    _tileData = widget.gameService.getTile(widget.tileX, widget.tileY);
    _loadBuildableBuildings();
  }

  void _loadBuildableBuildings() {
    setState(() {
      _buildableBuildings = widget.gameService.getBuildableBuildingsForTile(
        widget.tileX,
        widget.tileY,
      );
    });
  }

  void _confirmAndBuild(BuildContext pageContext, TileType buildingTypeToBuild) {
    final buildingData = tileBuildingData[buildingTypeToBuild]!;
    // TileInfoPanel にあったような確認ダイアログをここでも表示
    final tile = widget.gameService.getTile(widget.tileX, widget.tileY);
    final landCost = (tile.owner == Owner.none && (tile.type == TileType.empty || tile.type == TileType.forest))
        ? tile.cost
        : 0.0; // 通常、このページに来る時点で土地は所有済みのはず
    final buildCost = buildingData['build_cost'] as double? ?? 0.0;
    final totalCost = buildCost + landCost; // landCost は0のはず

    showDialog(
      context: pageContext, // このページの BuildContext を使用
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('${buildingData['name']} の建設確認'),
          content: Text('(${widget.tileX}, ${widget.tileY}) に ${buildingData['name']} を建設しますか？\n費用: \$${totalCost.toStringAsFixed(0)}'),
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
                  backgroundColor: Theme.of(pageContext).colorScheme.primary),
              onPressed: () {
                Navigator.of(dialogContext).pop(); // 確認ダイアログを閉じる
                _executeBuild(pageContext, buildingTypeToBuild);
              },
            ),
          ],
        );
      },
    );
  }

  void _executeBuild(BuildContext pageContext, TileType buildingTypeToBuild) {
    bool success = widget.gameService.buildOnTile(
      widget.tileX,
      widget.tileY,
      buildingTypeToBuild,
    );

    if (mounted) { // mounted チェック
      if (success) {
        final buildingData = tileBuildingData[buildingTypeToBuild]!;
        ScaffoldMessenger.of(pageContext).showSnackBar( // pageContext を使用
          SnackBar(
              content: Text('${buildingData['name']} の建設を開始しました。'),
              duration: snackBarDuration),
        );
        // 建設成功後、前の画面（マップ画面）に戻る
        Navigator.of(pageContext).pop();
        // マップ情報を更新する
        final updatedTile = widget.gameService.getTile(widget.tileX, widget.tileY);
        widget.onMapInfoChanged(
            "タイル情報: (${widget.tileX},${widget.tileY}) ${updatedTile.type.displayName} (所有: ${widget.gameService.player.name})");

      } else {
        ScaffoldMessenger.of(pageContext).showSnackBar( // pageContext を使用
          const SnackBar(
              content: Text('建設に失敗しました。条件を確認してください。'),
              duration: snackBarDuration),
        );
        // 建設失敗時はページに残るか、あるいは前の画面に戻るか選択
        // ここではページに残る想定
        _loadBuildableBuildings(); // 状態が変化した可能性があるので再読み込み
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // GameService を Provider から取得する場合
    // final gameService = Provider.of<GameService>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Text('建築メニュー (${widget.tileX}, ${widget.tileY})'),
      ),
      body: _tileData == null
          ? const Center(child: Text('タイル情報の読み込みに失敗しました。'))
          : _buildableBuildings.isEmpty
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'この土地 (${widget.tileX}, ${widget.tileY}) に現在建築可能な建物はありません。',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Text(
                '現在のタイルタイプ: ${_tileData!.type.displayName}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_tileData!.owner != Owner.none)
                Text(
                  '所有者: ${_tileData!.owner.toString().split('.').last}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              // ここにヒント（例：研究所を建てて技術をアンロックなど）を追加できる
            ],
          ),
        ),
      )
          : ListView.builder(
        itemCount: _buildableBuildings.length,
        itemBuilder: (BuildContext listContext, int index) {
          final buildingType = _buildableBuildings[index];
          final buildingData = tileBuildingData[buildingType];
          if (buildingData == null) {
            return ListTile(title: Text('不明な建物: ${buildingType.name}'));
          }
          final String name = buildingData['name'] as String? ?? buildingType.displayName;
          final double cost = buildingData['build_cost'] as double? ?? 0.0;
          final String description = buildingData['description'] as String? ?? '詳細情報なし';
          final IconData icon = buildingData['icon'] as IconData? ?? Icons.business;

          return Card(
            margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            child: ListTile(
              leading: Icon(icon, size: 40),
              title: Text(name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('コスト: \$${cost.toStringAsFixed(0)}'),
                  Text(description, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              trailing: ElevatedButton(
                child: const Text('建設'),
                onPressed: () {
                  // 建設確認ダイアログを表示
                  _confirmAndBuild(context, buildingType);
                },
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
