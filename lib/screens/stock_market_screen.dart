import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/game_service.dart';
import '../utils/constants.dart'; // For snackBarDuration

class StockMarketScreen extends StatefulWidget {
  const StockMarketScreen({super.key});

  @override
  State<StockMarketScreen> createState() => _StockMarketScreenState();
}

class _StockMarketScreenState extends State<StockMarketScreen> {
  StockInfo? _selectedStock;
  final TextEditingController _sharesController = TextEditingController();

  void _showTradeDialog(BuildContext context, GameService gameService, StockInfo stock, bool isBuying) {
    _sharesController.clear();
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('${stock.companyName}株の${isBuying ? "購入" : "売却"}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text('現在の株価: \$${stock.currentPrice.toStringAsFixed(2)}'),
              if (!isBuying)
                Text('保有株数: ${gameService.player.ownedStocks[stock.companyId] ?? 0} 株'),
              TextField(
                controller: _sharesController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: '株数',
                  hintText: '例: 100',
                  suffixText: '株',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('キャンセル'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              child: Text(isBuying ? '購入する' : '売却する'),
              onPressed: () {
                final shares = int.tryParse(_sharesController.text);
                if (shares != null && shares > 0) {
                  bool success = false;
                  if (isBuying) {
                    success = gameService.buyStock(stock.companyId, shares);
                  } else {
                    success = gameService.sellStock(stock.companyId, shares);
                  }
                  Navigator.of(dialogContext).pop(); // Close dialog
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('${stock.companyName}株を$shares株${isBuying ? "購入" : "売却"}しました。'),
                          duration: snackBarDuration),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('取引に失敗しました。資金または保有株数を確認してください。'),
                          duration: snackBarDuration,
                          backgroundColor: Colors.redAccent),
                    );
                  }
                  setState(() {
                    _selectedStock = gameService.stockMarket.firstWhere((s) => s.companyId == stock.companyId);
                  });
                } else {
                  ScaffoldMessenger.of(dialogContext).showSnackBar( // Show error in dialog
                    const SnackBar(content: Text('有効な株数を入力してください。'), duration: snackBarDuration, backgroundColor: Colors.orangeAccent),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showAcquireCompanyDialog(BuildContext context, GameService gameService, StockInfo stock) {
    // 買収対象はAI企業のみとする (プレイヤー自身は買収できない)
    AiCompany? targetCompany;
    try {
      targetCompany = gameService.aiCompanies.firstWhere((ai) => ai.ownerTag.toString() == stock.companyId);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('この企業は買収対象外です。'), duration: snackBarDuration),
      );
      return;
    }

    final marketCap = stock.currentPrice * stock.totalShares;
    final premium = 0.20; // 20%
    final acquisitionCost = marketCap * (1 + premium);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text('${stock.companyName} の企業買収'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('企業名: ${stock.companyName}'),
              Text('現在の時価総額: \$${marketCap.toStringAsFixed(0)}'),
              Text('買収プレミアム (20%): \$${(marketCap * premium).toStringAsFixed(0)}'),
              const Divider(height: 20),
              Text('推定買収総額: \$${acquisitionCost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text('現在の所持金: \$${gameService.player.money.toStringAsFixed(0)}',
                  style: TextStyle(color: gameService.player.money >= acquisitionCost ? Colors.green : Colors.red)),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('キャンセル'),
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
              onPressed: gameService.player.money >= acquisitionCost
                  ? () {
                Navigator.of(dialogContext).pop();
                bool success = gameService.acquireCompany(stock.companyId);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${stock.companyName}の買収に成功しました！'), duration: snackBarDuration, backgroundColor: Colors.green),
                  );
                  setState(() { _selectedStock = null; }); // 買収後は選択を解除
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('買収に失敗しました。'), duration: snackBarDuration, backgroundColor: Colors.redAccent),
                  );
                }
              }
                  : null, // 資金不足の場合は無効化
              child: const Text('買収実行'),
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
        if (gameService.stockMarket.isEmpty) {
          return const Center(child: Text("株市場のデータがありません。"));
        }

        return Padding(
          padding: const EdgeInsets.all(8.0),
          child: Column(
            children: [
              // 銘柄選択 (ドロップダウンなどでも良い)
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: gameService.stockMarket.length,
                  itemBuilder: (context, index) {
                    final stock = gameService.stockMarket[index];
                    bool isSelected = _selectedStock?.companyId == stock.companyId;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: isSelected ? Theme.of(context).primaryColorLight : Colors.grey[300],
                          child: Text(stock.companyName.substring(0,1), style: TextStyle(color: isSelected ? Theme.of(context).primaryColorDark : Colors.black54)),
                        ),
                        label: Text(stock.companyName),
                        backgroundColor: isSelected ? Colors.blueAccent.withOpacity(0.1) : Colors.grey[100],
                        shape: StadiumBorder(side: BorderSide(color: isSelected ? Colors.blueAccent : Colors.grey.shade300)),
                        onPressed: () {
                          setState(() {
                            _selectedStock = stock;
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
              const Divider(),
              // 選択された銘柄のチャートと情報
              Expanded(
                child: _selectedStock == null
                    ? const Center(child: Text("銘柄を選択してください。", style: TextStyle(fontSize: 16, color: Colors.grey)))
                    : _buildStockDetails(context, gameService, _selectedStock!),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStockDetails(BuildContext context, GameService gameService, StockInfo stock) {
    final spots = stock.priceHistory.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value);
    }).toList();

    double minY = stock.priceHistory.reduce((min, current) => current < min ? current : min) * 0.95;
    double maxY = stock.priceHistory.reduce((max, current) => current > max ? current : max) * 1.05;
    if (minY == maxY) { // 全ての株価が同じ場合
      minY *= 0.9;
      maxY *= 1.1;
    }
    if (minY < 0 ) minY = 0;


    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stock.companyName, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('現在の株価:', style: Theme.of(context).textTheme.titleMedium),
                      Text('\$${stock.currentPrice.toStringAsFixed(2)}', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.green.shade700, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('発行済株式総数:', style: Theme.of(context).textTheme.bodyMedium),
                      Text('${stock.totalShares} 株', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('時価総額:', style: Theme.of(context).textTheme.bodyMedium),
                      Text('\$${(stock.currentPrice * stock.totalShares).toStringAsFixed(0)}', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                  if (gameService.player.ownedStocks.containsKey(stock.companyId))
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('保有株数:', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.blueAccent)),
                          Text('${gameService.player.ownedStocks[stock.companyId]} 株', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.blueAccent, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // 株価チャート
          SizedBox(
            height: 250,
            child: Card(
              elevation: 1,
              color: Colors.grey[50],
              child: Padding(
                padding: const EdgeInsets.only(right: 18.0, top: 10, bottom: 10, left: 6),
                child: LineChart(
                  LineChartData(
                    minY: minY,
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      getDrawingHorizontalLine: (value) => FlLine(color: Colors.blueGrey.withOpacity(0.1), strokeWidth: 1),
                      getDrawingVerticalLine: (value) => FlLine(color: Colors.blueGrey.withOpacity(0.1), strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false, reservedSize: 22)), // X軸ラベル非表示
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          getTitlesWidget: (value, meta) {
                            return Text(value.toStringAsFixed(0), style: const TextStyle(color: Colors.black54, fontSize: 10));
                          },
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: true, border: Border.all(color: Colors.blueGrey.withOpacity(0.2))),
                    lineBarsData: [
                      LineChartBarData(
                        spots: spots,
                        isCurved: true,
                        color: Colors.blueAccent.shade400,
                        barWidth: 2.5,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: Colors.blueAccent.withOpacity(0.15),
                        ),
                      ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 250), // Optional animation
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // 取引ボタン
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('株を購入'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                onPressed: () => _showTradeDialog(context, gameService, stock, true),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.sell_outlined),
                label: const Text('株を売却'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                onPressed: (gameService.player.ownedStocks[stock.companyId] ?? 0) > 0
                    ? () => _showTradeDialog(context, gameService, stock, false)
                    : null, // 保有株がなければ無効
              ),
            ],
          ),
          const SizedBox(height: 20),
          // 企業買収ボタン (プレイヤー自身の株や、既に買収済みの場合は表示しないなど)
          if (stock.companyId != gameService.player.ownerTag.toString() &&
              gameService.aiCompanies.any((ai) => ai.ownerTag.toString() == stock.companyId)) // AI企業のみ対象
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.corporate_fare_outlined),
                label: Text('${stock.companyName}を買収する'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade800, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14)),
                onPressed: () => _showAcquireCompanyDialog(context, gameService, stock),
              ),
            ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
