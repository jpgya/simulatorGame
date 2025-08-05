import 'package:flutter/material.dart';
// Provider は GameService がコンストラクタ経由なので不要ならコメントアウト
// import 'package:provider/provider.dart';
import '../models/map_tile_model.dart';
import '../services/game_service.dart';
import '../utils/constants.dart'; // For tileBuildingData

import 'package:flutter/material.dart';
// Provider は GameService がコンストラクタ経由なので不要ならコメントアウト
// import 'package:provider/provider.dart';
import '../models/map_tile_model.dart';
import '../services/game_service.dart';
import '../utils/constants.dart'; // For tileBuildingData

class TileInfoPanel extends StatelessWidget {
  final MapTile tile;
  final int x;
  final int y;
  final GameService gameService;
  final VoidCallback onClose;
  final VoidCallback onUpgradeBuilding;
  final VoidCallback onSellBuilding;
  final VoidCallback onStartDemolition;
  final Function(int tileX, int tileY) onStartBuildProcess;
  // ★追加: タイル購入のためのコールバック
  final VoidCallback onPurchaseTile;

  const TileInfoPanel({
    super.key,
    required this.tile,
    required this.x,
    required this.y,
    required this.gameService,
    required this.onClose,
    required this.onUpgradeBuilding,
    required this.onSellBuilding,
    required this.onStartDemolition,
    required this.onStartBuildProcess,
    required this.onPurchaseTile, // ★追加
  });

  @override
  Widget build(BuildContext context) {
    final buildingDataEntry = tileBuildingData.entries.firstWhere(
            (entry) => entry.value['id'] == tile.buildingId,
        orElse: () => tileBuildingData.entries.firstWhere((e) => e.key == tile.type, orElse: () => tileBuildingData.entries.first)
    );
    final buildingData = buildingDataEntry.value;

    String ownerDisplayName = "なし";
    if (tile.owner == Owner.player) {
      ownerDisplayName = gameService.player.name;
    } else if (tile.owner != Owner.none && tile.owner != Owner.city) {
      try {
        final ai = gameService.aiCompanies.firstWhere((a) => a.ownerTag == tile.owner);
        ownerDisplayName = ai.name;
      } catch (e) {
        ownerDisplayName = tile.owner.toString().split('.').last;
      }
    } else if (tile.owner == Owner.city) {
      ownerDisplayName = "市";
    }

    bool canDemolish = gameService.canDemolishTile(x, y);

    // ★ 1. 「購入ボタン」を表示するかどうかの条件判定
    bool canPurchaseTile = tile.owner == Owner.none &&
        (tile.type == TileType.empty || tile.type == TileType.forest) && // 購入可能なタイルタイプを想定
        gameService.player.money >= tile.cost;

    // ★ 2. 「建設ボタン」を表示するかどうかの条件判定を修正
    //    タイルがプレイヤーのものであり、かつ空き地または森林である場合に建設可能
    //    かつ、建設可能な建物がアンロックされている必要がある
    bool canStartBuildingProcess =
        tile.owner == gameService.player.ownerTag &&
            (tile.type == TileType.empty || tile.type == TileType.forest) &&
            gameService.hasAnyUnlockBuildings(); // gameServiceにこのメソッドがあることを確認してください


    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.blueGrey[800],
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16.0),
          topRight: Radius.circular(16.0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'タイル情報 ($x, $y)',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildInfoRow('タイプ:', tile.type.displayName, context),
          if (tile.owner != Owner.none)
            _buildInfoRow('所有者:', ownerDisplayName, context),

          // 土地価格は、未所有で空き地・森林の場合に表示
          if (tile.owner == Owner.none && (tile.type == TileType.empty || tile.type == TileType.forest))
            _buildInfoRow('土地価格:', '\$${tile.cost.toStringAsFixed(0)}', context),

          // 既存の建物情報 (建物がある場合)
          if (tile.type != TileType.empty && tile.type != TileType.water && tile.type != TileType.park && tile.type != TileType.road && tile.type != TileType.mountain && tile.type != TileType.forest) ...[
            const Divider(color: Colors.white54, height: 20, thickness: 1),
            Text(
              tile.buildingName.isNotEmpty ? tile.buildingName : (buildingData['name'] as String? ?? '建物'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.amberAccent),
            ),
            const SizedBox(height: 4),
            if (tile.type == TileType.underConstruction) ...[
              _buildInfoRow('建設完了まで:', '${(tile.constructionDuration?.inSeconds ?? tile.constructionTurnsLeft)} 秒', context, color: Colors.orangeAccent),
              LinearProgressIndicator(
                value: tile.constructionProgress,
                backgroundColor: Colors.grey[700],
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.lightGreenAccent),
              ),
            ] else ...[
              _buildInfoRow('基本収益:', '\$${(buildingData['revenue_per_turn'] as double? ?? 0.0).toStringAsFixed(0)} /秒', context),
              _buildInfoRow('維持費:', '\$${(buildingData['maintenance_cost'] as double? ?? 0.0).toStringAsFixed(0)} /秒', context),
              if ((buildingData['rp_generation'] as int? ?? 0) > 0)
                _buildInfoRow('研究P産出:', '${buildingData['rp_generation']} /秒', context),
              _buildInfoRow('レベル:', '${tile.level}', context),
            ],
            const SizedBox(height: 10),
            if (tile.owner == Owner.player && tile.type != TileType.underConstruction)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.upgrade),
                    label: const Text('アップグレード'),
                    onPressed: onUpgradeBuilding,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.lightGreen.shade700),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.sell),
                    label: const Text('売却'),
                    onPressed: onSellBuilding,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent.shade400),
                  ),
                  if (canDemolish) ...[
                    const SizedBox(width: 3),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.delete_forever, color: Colors.white),
                      label: const Text('解体'),
                      onPressed: onStartDemolition,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800),
                    ),
                  ],
                ],
              )
            else if (canDemolish && tile.owner != Owner.player)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    icon: const Icon(Icons.delete_forever, color: Colors.white),
                    label: const Text('解体'),
                    onPressed: onStartDemolition,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800),
                  ),
                ],
              )
          ]
          // ★ 3. 「購入ボタン」と「建設ボタン」の表示ロジック変更
          else if (canPurchaseTile) ...[ // ★未所有で、購入可能なタイルで、資金があれば「購入」ボタン
            const Divider(color: Colors.white54, height: 20, thickness: 1),
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.shopping_cart),
                label: Text('土地を購入 (\$${tile.cost.toStringAsFixed(0)})'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade600),
                onPressed: onPurchaseTile,
              ),
            ),
          ]
          else if (canStartBuildingProcess) ...[ // ★プレイヤー所有の空き地・森林で、建設可能な建物があれば「建設」ボタン
              const Divider(color: Colors.white54, height: 20, thickness: 1),
              Center(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.construction),
                  label: const Text('建設する'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600),
                  onPressed: () {
                    onStartBuildProcess(x, y);
                  },
                ),
              ),
            ],

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, BuildContext context, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.bold, fontSize: 13),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: color ?? Colors.white, fontSize: 14),
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}

