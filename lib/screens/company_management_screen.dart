import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_service.dart';
import '../utils/constants.dart';
import '../models/map_tile_model.dart';
 // FinancialRecord をインポート

class CompanyManagementScreen extends StatelessWidget {
  const CompanyManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GameService>(
      builder: (context, gameService, child) {
        // final playerCompany = gameService.player; // PlayerCompany を Player に変更するため、変数名を player に変更推奨
        final player = gameService.player; // Player 型のインスタンス

        return DefaultTabController(
          length: 3, // Overview, Finances, Properties
          child: Scaffold(
            appBar: TabBar(
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Colors.grey[600],
              indicatorColor: Theme.of(context).colorScheme.primary,
              tabs: const [
                Tab(icon: Icon(Icons.business_center_outlined), text: '概要'),
                Tab(icon: Icon(Icons.account_balance_wallet_outlined), text: '財務'),
                Tab(icon: Icon(Icons.home_work_outlined), text: '資産'),
              ],
            ),
            body: TabBarView(
              children: [
                _buildOverviewTab(context, gameService, player), // playerCompany を player に変更
                _buildFinancesTab(context, gameService, player),  // playerCompany を player に変更
                _buildPropertiesTab(context, gameService, player),// playerCompany を player に変更
              ],
            ),
          ),
        );
      },
    );
  }

  // 引数の型を Player に変更
  Widget _buildOverviewTab(BuildContext context, GameService gameService, Player player) {
    // final player = playerCompany; // playerCompany を直接 player として受け取るため不要

    final stockInfo = gameService.stockMarket.firstWhere(
            (s) => s.companyId == player.ownerTag.toString(), // playerCompany を player に変更
        orElse: () => StockInfo(companyId: player.ownerTag.toString(), companyName: player.name, currentPrice: 10, totalShares: 1000000, priceHistory: [10]) // playerCompany を player に変更
    );
    final marketCap = stockInfo.currentPrice * stockInfo.totalShares;
    final ownedProperties = gameService.gameMap.expand((row) => row).where((tile) => tile.owner == player.ownerTag && tile.type != TileType.empty).toList(); // playerCompany を player に変更


    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text(
                    player.name, // playerCompany を player に変更
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  // Player クラスに追加した establishedDate を使用
                  Text("設立日: ${player.establishedDate.year}年${player.establishedDate.month}月${player.establishedDate.day}日", style: Theme.of(context).textTheme.bodySmall),
                  const Divider(height: 24, thickness: 1),
                  _buildInfoRow('現在の現金:', '\$${player.money.toStringAsFixed(0)}', context, valueColor: player.money >= 0 ? Colors.green.shade700 : Colors.red.shade700), // playerCompany を player に変更
                  _buildInfoRow('時価総額:', '\$${marketCap.toStringAsFixed(0)}', context),
                  // gameService.getPlayerPropertyValue() は GameService に実装済みなのでこのまま
                  _buildInfoRow('総資産価値:', '\$${(player.money + gameService.getPlayerPropertyValue()).toStringAsFixed(0)}', context),
                  _buildInfoRow('保有物件数:', '${ownedProperties.length} 件', context),
                  // Player クラスに追加した researchPoints を使用
                  _buildInfoRow('研究ポイント (RP):', '${player.researchPoints}', context, valueColor: Colors.purple.shade700),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text("主な収支源 (最近のトレンド):", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          // Player クラスに追加した financialHistory を使用
          _buildIncomeExpenseChart(context, player.financialHistory), // gameService.player は player と同じ

          const SizedBox(height: 16),
          Text("企業目標:", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              // Player クラスに追加した companyGoal を使用
              child: Text(player.companyGoal.isNotEmpty ? player.companyGoal : "未設定", style: Theme.of(context).textTheme.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }

  // 引数の型を Player に変更
  Widget _buildFinancesTab(BuildContext context, GameService gameService, Player player) {
    // final player = playerCompany; // playerCompany を直接 player として受け取るため不要

    double totalAssets = player.money + gameService.getPlayerPropertyValue();
    double totalLiabilities = 0;
    double netWorth = totalAssets - totalLiabilities;

    final stockInfo = gameService.stockMarket.firstWhere((s) => s.companyId == player.ownerTag.toString()); // playerCompany を player に変更

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text("財務状況サマリー", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildInfoRow('総資産:', '\$${totalAssets.toStringAsFixed(0)}', context),
                  _buildInfoRow('  現金:', '\$${player.money.toStringAsFixed(0)}', context, indent: 15), // playerCompany を player に変更
                  _buildInfoRow('  不動産評価額:', '\$${gameService.getPlayerPropertyValue().toStringAsFixed(0)}', context, indent: 15),
                  const Divider(height: 15, thickness: 0.5),
                  _buildInfoRow('総負債:', '\$${totalLiabilities.toStringAsFixed(0)}', context),
                  const Divider(height: 15, thickness: 0.5),
                  _buildInfoRow('純資産 (自己資本):', '\$${netWorth.toStringAsFixed(0)}', context, isBold: true),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text("株式情報", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildInfoRow('発行済株式総数:', '${stockInfo.totalShares} 株', context),
                  _buildInfoRow('現在の株価:', '\$${stockInfo.currentPrice.toStringAsFixed(2)}', context),
                  _buildInfoRow('時価総額:', '\$${(stockInfo.totalShares * stockInfo.currentPrice).toStringAsFixed(0)}', context),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Player クラスに追加した financialHistory を使用
          Text("収支履歴 (過去${player.financialHistory.length}ターン)", style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          // Player クラスに追加した financialHistory を使用
          _buildFinancialHistoryList(context, player.financialHistory), // gameService.player は player と同じ
        ],
      ),
    );
  }

  // 引数の型を Player に変更
  Widget _buildPropertiesTab(BuildContext context, GameService gameService, Player player) {
    // final player = playerCompany; // playerCompany を直接 player として受け取るため不要
    final ownedTiles = gameService.gameMap.expand((row) => row)
        .where((tile) => tile.owner == player.ownerTag && tile.type != TileType.empty) // playerCompany を player に変更
        .toList();

    if (ownedTiles.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Text("まだ物件を所有していません。\nマップから土地を購入し、建物を建設しましょう。", textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey)),
      ));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8.0),
      itemCount: ownedTiles.length,
      itemBuilder: (context, index) {
        final tile = ownedTiles[index];
        final buildingData = tileBuildingData[tile.type] ?? {};

        // MapTile に x, y があるので直接使用する
        String tileLocation = "(${tile.x}, ${tile.y})";

        return Card(
          elevation: 1.5,
          margin: const EdgeInsets.symmetric(vertical: 5.0, horizontal: 8.0),
          child: ListTile(
            // tile.type.icon と tile.type.displayName は TileTypeExtension で定義済みなのでそのまま使える
            // tile.color は MapTile のゲッターで定義済み
            leading: Icon(tile.type.icon, size: 32, color: tile.color),
            title: Text(tile.buildingName.isNotEmpty ? tile.buildingName : (buildingData['name'] as String? ?? tile.type.displayName)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("場所: $tileLocation, タイプ: ${tile.type.displayName}"),
                if (tile.type == TileType.underConstruction)
                  Text("建設完了まで: ${tile.constructionDuration?.inSeconds ?? tile.constructionTurnsLeft} 秒 (進捗: ${(tile.constructionProgress * 100).toStringAsFixed(0)}%)", style: TextStyle(color: Colors.orange.shade700))
                else ...[
                  Text("基本収益: \$${(buildingData['revenue_per_turn'] as double? ?? 0.0).toStringAsFixed(0)}/秒, 維持費: \$${(buildingData['maintenance_cost'] as double? ?? 0.0).toStringAsFixed(0)}/秒"),
                  Text("レベル: ${tile.level}"),
                ]
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, BuildContext context, {Color? valueColor, double indent = 0, bool isBold = false}) {
    return Padding(
      padding: EdgeInsets.only(left: indent, top: 4.0, bottom: 4.0, right: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey[700], fontWeight: isBold ? FontWeight.bold : FontWeight.normal),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: isBold ? FontWeight.bold : FontWeight.w500, color: valueColor),
              softWrap: true,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  // _buildIncomeExpenseChart は FinancialRecord を引数に取るので、クラスが正しく定義・インポートされていればOK
  Widget _buildIncomeExpenseChart(BuildContext context, List<FinancialRecord> history) {
    if (history.isEmpty) {
      return const Center(child: Text("収支データがありません。"));
    }
    final recentHistory = history.length > 10 ? history.sublist(history.length - 10) : history;

    List<FlSpot> incomeSpots = [];
    List<FlSpot> expenseSpots = [];
    List<FlSpot> netProfitSpots = [];
    double maxY = 0;
    double minY = 0;

    for (int i = 0; i < recentHistory.length; i++) {
      final record = recentHistory[i];
      incomeSpots.add(FlSpot(i.toDouble(), record.totalIncome));
      expenseSpots.add(FlSpot(i.toDouble(), record.totalExpenses.abs()));
      netProfitSpots.add(FlSpot(i.toDouble(), record.netProfit));

      if (record.totalIncome > maxY) maxY = record.totalIncome;
      if (record.totalExpenses.abs() > maxY) maxY = record.totalExpenses.abs();
      if (record.netProfit > maxY) maxY = record.netProfit;
      if (record.netProfit < minY) minY = record.netProfit;
    }
    if (maxY == 0 && minY == 0) maxY = 100;
    else if (maxY == minY) { maxY += 100; minY -=100; }
    else { maxY *= 1.1; minY *= (minY < 0 ? 1.1 : 0.9); }
    if (minY > 0) minY = 0;


    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: true,
            getDrawingHorizontalLine: (value) => FlLine(color: Colors.blueGrey.withOpacity(0.1), strokeWidth: 0.5),
            getDrawingVerticalLine: (value) => FlLine(color: Colors.blueGrey.withOpacity(0.1), strokeWidth: 0.5),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false, reservedSize: 20)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text(value.toInt().toString(), style: const TextStyle(color: Colors.black54, fontSize: 9));
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: true, border: Border.all(color: Colors.blueGrey.withOpacity(0.2))),
          lineBarsData: [
            LineChartBarData(
              spots: incomeSpots,
              isCurved: false,
              color: Colors.green.shade400,
              barWidth: 2,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
              spots: expenseSpots,
              isCurved: false,
              color: Colors.red.shade400,
              barWidth: 2,
              dotData: const FlDotData(show: false),
            ),
            LineChartBarData(
                spots: netProfitSpots,
                isCurved: true,
                color: Colors.blue.shade600,
                barWidth: 2.5,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(show:true, color: Colors.blue.withOpacity(0.1))
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (List<LineBarSpot> touchedBarSpots) {
                return touchedBarSpots.map((barSpot) {
                  final flSpot = barSpot;
                  String text;
                  Color textColor = Colors.white; // Default color

                  if (flSpot.barIndex == 0) { // Income
                    text = '収入: \$${flSpot.y.toStringAsFixed(0)}';
                    textColor = Colors.green.shade900;
                  } else if (flSpot.barIndex == 1) { // Expense
                    text = '支出: \$${flSpot.y.toStringAsFixed(0)}';
                    textColor = Colors.red.shade900;
                  } else { // Net Profit
                    text = '純利益: \$${flSpot.y.toStringAsFixed(0)}';
                    textColor = Colors.blue.shade900;
                  }
                  return LineTooltipItem(
                    text,
                    // TextStyle の color を bar の色に合わせるのではなく、明確に指定
                    TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12),
                  );
                }).toList();
              },
            ),
          ),
        ),
      ),
    );
  }

  // _buildFinancialHistoryList は FinancialRecord を引数に取るので、クラスが正しく定義・インポートされていればOK
  Widget _buildFinancialHistoryList(BuildContext context, List<FinancialRecord> history) {
    if (history.isEmpty) {
      return const Center(child: Text("財務履歴がありません。"));
    }
    final reversedHistory = history.reversed.toList();

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reversedHistory.length,
      itemBuilder: (context, index) {
        final record = reversedHistory[index];
        return Card(
          elevation: 0.5,
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("ターン: ${record.turn} (日付: ${record.date.year}/${record.date.month}/${record.date.day})", style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                _buildHistoryRow("総収入:", record.totalIncome, Colors.green.shade700, context),
                _buildHistoryRow("総支出:", record.totalExpenses, Colors.red.shade700, context),
                _buildHistoryRow("純利益:", record.netProfit, record.netProfit >= 0 ? Colors.blue.shade800 : Colors.red.shade900, context, isBold: true),
                if (record.details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text("  詳細:", style: Theme.of(context).textTheme.labelSmall),
                  ...record.details.map((d) => Padding(
                    padding: const EdgeInsets.only(left: 12.0, top: 1),
                    child: Text("   • $d", style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, color: Colors.grey[600])),
                  )).toList(),
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryRow(String label, double value, Color valueColor, BuildContext context, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
        Text(
          '\$${value.toStringAsFixed(0)}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: valueColor, fontWeight: isBold ? FontWeight.bold : FontWeight.normal),
        ),
      ],
    );
  }
}
