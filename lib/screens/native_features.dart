import 'package:flutter/material.dart';
import 'package:logit/screens/running_screen.dart';
import 'package:logit/screens/snapcal_screen.dart';

const additionalScreens = <Widget>[RunningScreen()];
const additionalTabs = <BottomNavigationBarItem>[
  BottomNavigationBarItem(
    icon: Icon(Icons.directions_run_rounded),
    label: 'Running',
  ),
];

void openSnapCal(BuildContext context) {
  Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const SnapCalScreen()));
}
