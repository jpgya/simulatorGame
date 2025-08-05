import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/company_management_screen.dart';
import 'screens/research_development_screen.dart';
import 'screens/stock_market_screen.dart';
import 'widgets/game_map_widget.dart';
import 'services/game_service.dart';
import 'models/map_tile_model.dart'; // Owner と TileType のためにインポート

// import 'utils/constants.dart'; // 必要に応じて

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => GameService(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'リアルタイム経営シミュレーション',
      theme: ThemeData(
        brightness: Brightness.light, // 白を基調
        primaryColor: Colors.blueGrey[700], // 少し落ち着いたアクセントカラー
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.grey[50], // AppBarは少し色を変える
          elevation: 1.0,
          iconTheme: IconThemeData(color: Colors.blueGrey[800]),
          titleTextStyle: TextStyle(
            color: Colors.blueGrey[800],
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        tabBarTheme: TabBarThemeData( // TabBarTheme -> TabBarThemeData に修正
          labelColor: Colors.blueAccent[700],
          unselectedLabelColor: Colors.blueGrey[300],
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: UnderlineTabIndicator(
            borderSide: BorderSide(color: Colors.blueAccent[700]!, width: 2.0),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent[400],
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        cardTheme: CardThemeData( // CardTheme -> CardThemeData に修正
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.0),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        // 他のテーマ設定
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [
    const GameMapTab(), // マップ表示専用のタブウィジェット
    const StockMarketScreen(),
    const CompanyManagementScreen(),
    const ResearchDevelopmentScreen(), // 研究開発画面を追加
  ];

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      // AppBar は各画面で持つか、ここで共通のものを定義するか選択
      // ここではタブ名を表示するシンプルなAppBar
      appBar: AppBar(
        title: Text(_getAppBarTitle(_currentIndex)),
        actions: [
          // ゲームの一時停止/再開ボタン
          Consumer<GameService>(
            builder: (context, gameService, child) {
              return IconButton(
                icon: Icon(gameService.isPaused ? Icons.play_arrow : Icons.pause),
                tooltip: gameService.isPaused ? 'ゲーム再開' : 'ゲーム一時停止',
                onPressed: () {
                  gameService.togglePause();
                },
              );
            },
          ),
        ],
      ),

      body: IndexedStack( // タブ切り替え時に状態を保持する
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed, // タブが多い場合はfixedが良い
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            label: 'マップ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.show_chart_outlined),
            label: '株市場',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.business_center_outlined),
            label: '会社運営',
          ),
          BottomNavigationBarItem( // 研究タブのアイテム
            icon: Icon(Icons.science_outlined),
            label: '研究開発',
          ),
        ],
      ),
    );
  }

  String _getAppBarTitle(int index) {
    switch (index) {
      case 0:
        return 'マップ';
      case 1:
        return '株式市場';
      case 2:
        return '会社運営';
      case 3:
        return '研究開発';
      default:
        return 'ゲーム';
    }
  }
}

// マップタブ専用のウィジェット (左上の情報表示のため)
class GameMapTab extends StatefulWidget {
  const GameMapTab({super.key});

  @override
  State<GameMapTab> createState() => _GameMapTabState();
}

class _GameMapTabState extends State<GameMapTab> {
  // マップフィルターの状態 (GameServiceと連携することも検討)
  dynamic _currentMapFilter; // 例: Owner.player, TileType.commercial など
  String _currentMapInfo = "全体マップ"; // 初期値

  void _updateMapInfo(String info) {
    if (mounted) {
      setState(() {
        _currentMapInfo = info;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final gameService = Provider.of<GameService>(context, listen: false);

    return Column(
      children: [

        // マップ左上の情報表示エリア (より洗練されたUIに)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          color: Colors.grey[100],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [

              Text("表示: $_currentMapInfo", style: const TextStyle(fontSize: 14, color: Colors.black87)),
              PopupMenuButton<dynamic>(
                tooltip: "表示フィルター",
                onSelected: (dynamic value) {
                  setState(() {
                    _currentMapFilter = value;
                    _currentMapInfo = gameService.getCurrentMapFilterName(value);
                  });
                  // TODO: GameMapWidget にフィルター情報を渡して再描画させる
                  // (GameService経由でフィルター状態を管理し、GameMapWidgetがそれを監視するのが良い)
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<dynamic>>[
                  const PopupMenuItem<dynamic>(
                    value: null, // 'null' を全体マップの識別子とする
                    child: Text('全体マップ'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<dynamic>(
                    value: Owner.player, // インポートにより解決される
                    child: Text('自社物件'),
                  ),
                  // AI企業の所有物を表示するフィルター (動的に生成)
                  ...gameService.aiCompanies.map((ai) {
                    return PopupMenuItem<dynamic>(
                      value: ai.ownerTag,
                      child: Text('${ai.name} の物件'),
                    );
                  }).toList(),
                  const PopupMenuDivider(),
                  // TileTypeごとのフィルター (例)
                  const PopupMenuItem<dynamic>(
                    value: TileType.playerOwnedFactory, // インポートにより解決される
                    child: Text('工場施設'),
                  ),
                  const PopupMenuItem<dynamic>(
                    value: TileType.playerOwnedShop, // インポートにより解決される
                    child: Text('商業施設'),
                  ),
                ],
                child: const Icon(Icons.filter_list, color: Colors.black54),
              ),
            ],
          ),
        ),
        Expanded(child: GameMapWidget(
          currentFilter: _currentMapFilter, // GameMapWidgetにフィルター情報を渡す
          onMapInfoChanged: _updateMapInfo, // マップウィジェットからの情報変更を受け取るコールバック
        )),
      ],
    );
  }
}
