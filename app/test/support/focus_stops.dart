library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

int tapTargetsInside(Finder of) =>
    find.descendant(of: of, matching: find.byType(InkWell)).evaluate().length;
