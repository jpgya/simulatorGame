import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_service.dart';
import '../utils/constants.dart'; // For ResearchItem and researchData
// TileType の定義場所に応じて以下のインポートを調整・追加してください
import '../models/map_tile_model.dart'; // 例: TileTypeがここにある場合 <- この行のコメントを解除
import 'package:flutter/foundation.dart' show listEquals;

class ResearchDevelopmentScreen extends StatefulWidget {
  const ResearchDevelopmentScreen({super.key});

  @override
  State<ResearchDevelopmentScreen> createState() => _ResearchDevelopmentScreenState();
}

class _ResearchDevelopmentScreenState extends State<ResearchDevelopmentScreen> {
  ResearchItem? _currentlyResearching;
  List<ResearchItem> _availableResearch = [];
  List<ResearchItem> _completedResearch = [];

  @override
  void initState() {
    super.initState();
    _updateResearchLists();
  }

  void _updateResearchLists() {
    final gameService = Provider.of<GameService>(context, listen: false);
    setState(() {
      _currentlyResearching = gameService.player.currentResearch;
      // gameService.getAvailableResearch() を gameService.getAvailableResearchForPlayer() に変更
      _availableResearch = gameService.getAvailableResearchForPlayer();
      _completedResearch = gameService.player.completedResearch;
    });
  }

  void _startResearch(BuildContext context, GameService gameService, ResearchItem research) {
    if (gameService.player.money >= research.researchCost && gameService.player.currentResearch == null) {
      bool success = gameService.startResearch(research);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${research.name} の研究を開始しました。'), duration: snackBarDuration),
        );
        _updateResearchLists();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('研究の開始に失敗しました。前提条件を確認してください。'), duration: snackBarDuration, backgroundColor: Colors.orangeAccent),
        );
      }
    } else if (gameService.player.currentResearch != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('現在、別の研究が進行中です。'), duration: snackBarDuration, backgroundColor: Colors.orangeAccent),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('研究資金が不足しています。'), duration: snackBarDuration, backgroundColor: Colors.redAccent),
      );
    }
  }

  void _cancelResearch(BuildContext context, GameService gameService) {
    final researchToCancel = _currentlyResearching;
    if (researchToCancel != null) {
      showDialog(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: const Text('研究中止の確認'),
              content: Text('${researchToCancel.name} の研究を中止しますか？\n（研究費用は返還されません）'),
              actions: <Widget>[
                TextButton(
                  child: const Text('いいえ'),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // 必要であればpadding追加
                  ),
                  child: const Text('はい、中止する'),
                  onPressed: () {
                    gameService.cancelResearch(researchToCancel);
                    Navigator.of(dialogContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('研究を中止しました。'), duration: snackBarDuration),
                    );
                    _updateResearchLists();
                  },
                ),
              ],
            );
          });
    }
  }

  // research_development_screen.dart の build メソッド内
// import 'package:flutter/foundation.dart' show listEquals; // ファイルの先頭に追加

// ...

  @override
  Widget build(BuildContext context) {
    return Consumer<GameService>(
      builder: (context, gameService, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) { // mounted チェックを早期に行う
            // gameService.getAvailableResearch() を gameService.getAvailableResearchForPlayer() に変更
            final latestAvailableResearch = gameService.getAvailableResearchForPlayer();
            final latestCompletedResearch = gameService.player.completedResearch;

            // リストの内容が実際に変更されたかを確認 (listEquals を使用)
            // ResearchItem が == と hashCode を適切にオーバーライドしていることが前提
            bool availableChanged = !listEquals(_availableResearch, latestAvailableResearch);
            bool completedChanged = !listEquals(_completedResearch, latestCompletedResearch);

            if (_currentlyResearching != gameService.player.currentResearch ||
                availableChanged ||
                completedChanged) {
              _updateResearchLists();
            }
          }
        });

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: TabBar(
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey[600],
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.hourglass_top_outlined), text: '進行中'),
                Tab(icon: Icon(Icons.lightbulb_outline), text: '利用可能'),
                Tab(icon: Icon(Icons.check_circle_outline), text: '完了済'),
              ],
            ),
            body: TabBarView(
              children: [
                _buildCurrentlyResearchingView(context, gameService),
                _buildAvailableResearchListView(context, gameService),
                _buildCompletedResearchListView(context, gameService),
              ],
            ),
          ),
        );
      },
    );
  }


  Widget _buildCurrentlyResearchingView(BuildContext context, GameService gameService) {
    if (_currentlyResearching == null) {
      // 142行目のエラーがこの Center を指している場合、Center に padding は不要
      return const Center(child: Text("現在進行中の研究はありません。"));
    }
    final research = _currentlyResearching!;
    int remainingSeconds = gameService.getResearchRemainingSeconds(research);
    double progressValue = 0;
    if (research.researchTime > 0) {
      progressValue = (research.researchTime - remainingSeconds * gameTicksPerSecond).toDouble() / research.researchTime.toDouble();
      progressValue = progressValue.clamp(0.0, 1.0);
    }


    // 142行目のエラーがこの Padding を指している場合は padding が必要
    return Padding(
      padding: const EdgeInsets.all(16.0), // <- Padding ウィジェットには padding が必要
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(research.icon, size: 60, color: Theme.of(context).primaryColor),
          const SizedBox(height: 20),
          Text(research.name, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(research.description, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: progressValue,
            minHeight: 10,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
          ),
          const SizedBox(height: 8),
          Text('残り時間: 約 ${remainingSeconds} 秒', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 30),
          ElevatedButton.icon(
            icon: const Icon(Icons.cancel_outlined),
            label: const Text('研究を中止する'),
            onPressed: () => _cancelResearch(context, gameService),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12) // padding を追加
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvailableResearchListView(BuildContext context, GameService gameService) {
    if (_availableResearch.isEmpty) {
      return const Center(child: Text("利用可能な研究はありません。"));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: _availableResearch.length,
      itemBuilder: (context, index) {
        final research = _availableResearch[index];
        final canAfford = gameService.player.money >= research.researchCost;
        final canStart = canAfford && gameService.player.currentResearch == null && gameService.arePrerequisitesMet(research);
        String prerequisitesText = "";
        if (research.prerequisites.isNotEmpty) {
          prerequisitesText = "前提: ";
          for (var preId in research.prerequisites) {
            final preResearch = researchData.firstWhere((r) => r.id == preId, orElse: () => ResearchItem(id: "unknown", name: "不明な研究", description: "", icon: Icons.help, researchCost: 0, researchTime: 0));
            prerequisitesText += "${preResearch.name}, ";
          }
          prerequisitesText = prerequisitesText.substring(0, prerequisitesText.length - 2);
        }

        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
          child: Opacity(
            opacity: canStart || gameService.player.currentResearch != null ? 1.0 : 0.6,
            child: ListTile(
              leading: Icon(research.icon, size: 30, color: canStart ? Theme.of(context).primaryColor : Colors.grey),
              title: Text(research.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(research.description, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                  const SizedBox(height: 4),
                  Text('コスト: \$${research.researchCost.toStringAsFixed(0)}, 時間: ${research.researchTime ~/ gameTicksPerSecond}秒', style: const TextStyle(fontSize: 12)),
                  if (prerequisitesText.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 3.0),
                      child: Text(prerequisitesText, style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.blueGrey[600])),
                    ),
                  if (gameService.player.currentResearch != null && !canStart)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text('他の研究が進行中です', style: TextStyle(fontSize: 11, color: Colors.orange.shade800)),
                    )
                  else if (!canAfford && gameService.player.currentResearch == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text('資金不足', style: TextStyle(fontSize: 11, color: Colors.red.shade700)),
                    )
                  else if (!gameService.arePrerequisitesMet(research) && gameService.player.currentResearch == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text('前提研究が未完了', style: TextStyle(fontSize: 11, color: Colors.deepOrange.shade600)),
                      ),
                ],
              ),
              trailing: ElevatedButton(
                onPressed: canStart
                    ? () => _startResearch(context, gameService, research)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: canStart ? Colors.green.shade600 : Colors.grey.shade400,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), // このpaddingは既に存在
                ),
                child: const Text('研究開始'),
              ),
              isThreeLine: true,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompletedResearchListView(BuildContext context, GameService gameService) {
    if (_completedResearch.isEmpty) {
      // 256行目のエラーがこの Center を指している場合、Center に padding は不要
      return const Center(child: Text("完了した研究はありません。"));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8.0), // ListView 自体の padding
      itemCount: _completedResearch.length,
      itemBuilder: (context, index) {
        final research = _completedResearch[index];
        String effectsText = "効果: ";
        if (research.effects.isEmpty) {
          effectsText += "なし";
        } else {
          research.effects.forEach((key, value) {
            if (key == 'unlock_building_type' && value is TileType) { // TileType を使用
              effectsText += "建物アンロック (${value.displayName}), ";
            } else if (key.contains("_percentage")) {
              effectsText += "$key (${(value as double) * 100}%), ";
            } else {
              effectsText += "$key ($value), ";
            }
          });
          effectsText = effectsText.substring(0, effectsText.length - 2);
        }

        // 256行目のエラーがこの Card を指している場合、Card 自体に padding は必須ではないが、
        // Card の子要素の Padding ウィジェット等で padding が必要になることがある。
        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6.0, horizontal: 8.0),
          child: ListTile(
            leading: Icon(research.icon, size: 30, color: Colors.green.shade700),
            title: Text(research.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(research.description, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
                const SizedBox(height: 4),
                Text(effectsText, style: TextStyle(fontSize: 12, color: Colors.blueGrey[700])),
              ],
            ),
            isThreeLine: true, // effectsTextが長い場合は true の方が見やすいかも
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, BuildContext context, {Color? valueColor}) {
    // このメソッド内の Padding ウィジェットには padding が指定されているはず
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: valueColor ?? Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
