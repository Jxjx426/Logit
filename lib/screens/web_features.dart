import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

const additionalScreens = <Widget>[];
const additionalTabs = <BottomNavigationBarItem>[];

void openSnapCal(BuildContext context) {
  (web.HTMLAnchorElement()
        ..href = 'https://snap-cal-gamma.vercel.app/'
        ..target = '_blank'
        ..rel = 'noopener noreferrer')
      .click();
}
