import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logit/screens/calories_screen.dart';
import 'package:logit/screens/finance_screen.dart';
import 'package:logit/screens/native_features.dart'
    if (dart.library.js_interop) 'package:logit/screens/web_features.dart'
    as platform;
import 'package:logit/web_import/import_action.dart';

void main() {
  runApp(const LogitApp());
}

class LogitApp extends StatelessWidget {
  const LogitApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Logit',
      debugShowCheckedModeBanner: false,
      theme:
          ThemeData(
            brightness: Brightness.dark,
            fontFamilyFallback:
                kIsWeb ? const ['Noto Sans SC', 'Noto Color Emoji'] : null,
          ).copyWith(
            scaffoldBackgroundColor: const Color(0xFF0D0D1A),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF0D0D1A),
              elevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFB388FF), // 星云紫
              secondary: Color(0xFF80DEEA), // 极光青
              surface: Color(0xFF1A1A2E),
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF1A1A2E),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              elevation: 0,
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              backgroundColor: Color(0xFF12122A),
              selectedItemColor: Color(0xFFB388FF),
              unselectedItemColor: Color(0xFF5A5A8A),
              type: BottomNavigationBarType.fixed,
              elevation: 0,
            ),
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
  int _selectedIndex = 0;
  int _importRevision = 0;

  @override
  Widget build(BuildContext context) {
    // 状态栏透明
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          FinanceScreen(importRevision: _importRevision),
          ...platform.additionalScreens,
          CaloriesScreen(importRevision: _importRevision),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF12122A),
          border: Border(
            top: BorderSide(
              color: const Color(0xFFB388FF).withOpacity(0.15),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                onTap: (i) => setState(() => _selectedIndex = i),
                backgroundColor: Colors.transparent,
                elevation: 0,
                selectedItemColor: const Color(0xFFB388FF),
                unselectedItemColor: const Color(0xFF5A5A8A),
                selectedLabelStyle: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.account_balance_wallet_rounded),
                    label: 'Finance',
                  ),
                  ...platform.additionalTabs,
                  BottomNavigationBarItem(
                    icon: Icon(Icons.local_fire_department_rounded),
                    label: 'Calories',
                  ),
                ],
              ),
            ),
            if (kIsWeb)
              SafeArea(
                top: false,
                left: false,
                child: PwaImportAction(
                  onImported: () => setState(() => _importRevision++),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
