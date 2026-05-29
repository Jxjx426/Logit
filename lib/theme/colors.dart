import 'package:flutter/material.dart';

/// ================================
/// 宇宙主题色常量
/// ================================

/// 背景色
const Color kBg = Color(0xFF0D0D1A);

/// 卡片色
const Color kCard = Color(0xFF1A1A2E);
const Color kCard2 = Color(0xFF16213E);

/// 强调色
const Color kPurple = Color(0xFFB388FF);
const Color kCyan = Color(0xFF80DEEA);
const Color kPink = Color(0xFFF48FB1);
const Color kGold = Color(0xFFFFD54F);
const Color kOrange = Color(0xFFFFAB76);

/// 边框色
const Color kBorder = Color(0xFF2A2A4A);

/// 渐变色定义
const LinearGradient kPrimaryGradient = LinearGradient(
  colors: [Color(0xFF6A1B9A), Color(0xFF1565C0)],
);

const LinearGradient kAppBarGradient = LinearGradient(
  colors: [
    Color(0xFF0A1628),
    Color(0xFF0D0D1A),
  ],
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
);

const LinearGradient kCardGradient = LinearGradient(
  colors: [Color(0xFF0A1628), Color(0xFF0F0F2A)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kDeepCardGradient = LinearGradient(
  colors: [Color(0xFF1A1A2E), Color(0xFF16213E)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kTodayGradient = LinearGradient(
  colors: [
    Color(0xFF6A1B9A),
    Color(0xFF4A148C),
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
