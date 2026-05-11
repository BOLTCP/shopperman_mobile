import 'dart:collection';
import 'package:flutter/material.dart';

class CategoryTreeState {
  static final CategoryTreeState _instance = CategoryTreeState._internal();
  factory CategoryTreeState() => _instance;
  CategoryTreeState._internal();

  // Persistent state for the entire app session
  final Set<String> _expandedNodes = <String>{};
  final Map<String, List<Map<String, dynamic>>> _loadedChildren = <String, List<Map<String, dynamic>>>{};
  final Map<String, bool> _loadingStates = <String, bool>{};

  // Getters
  Set<String> get expandedNodes => UnmodifiableSetView(_expandedNodes);
  Map<String, List<Map<String, dynamic>>> get loadedChildren => UnmodifiableMapView(_loadedChildren);
  Map<String, bool> get loadingStates => UnmodifiableMapView(_loadingStates);

  // Node state management
  bool isExpanded(String nodeId) {
    return _expandedNodes.contains(nodeId);
  }

  void toggleNode(String nodeId) {
    if (_expandedNodes.contains(nodeId)) {
      _expandedNodes.remove(nodeId);
    } else {
      _expandedNodes.add(nodeId);
    }
  }

  void expandNode(String nodeId) {
    _expandedNodes.add(nodeId);
  }

  void collapseNode(String nodeId) {
    _expandedNodes.remove(nodeId);
  }

  // Children management
  List<Map<String, dynamic>>? getChildren(String parentPath) {
    return _loadedChildren[parentPath];
  }

  void setChildren(String parentPath, List<Map<String, dynamic>> children) {
    _loadedChildren[parentPath] = children;
  }

  void addChildren(String parentPath, List<Map<String, dynamic>> children) {
    if (_loadedChildren.containsKey(parentPath)) {
      _loadedChildren[parentPath]!.addAll(children);
    } else {
      _loadedChildren[parentPath] = children;
    }
  }

  void clearChildren(String parentPath) {
    _loadedChildren.remove(parentPath);
  }

  // Loading state management
  bool isLoading(String parentPath) {
    return _loadingStates[parentPath] ?? false;
  }

  void setLoading(String parentPath, bool loading) {
    _loadingStates[parentPath] = loading;
  }

  // Reset methods
  void clearAll() {
    _expandedNodes.clear();
    _loadedChildren.clear();
    _loadingStates.clear();
  }

  void clearExpandedNodes() {
    _expandedNodes.clear();
  }

  void clearLoadedChildren() {
    _loadedChildren.clear();
  }

  // Debug methods
  void printState() {
    debugPrint('=== CategoryTreeState ===');
    debugPrint('Expanded nodes: ${_expandedNodes.length}');
    debugPrint('Loaded children paths: ${_loadedChildren.keys.length}');
    debugPrint('Loading states: ${_loadingStates.keys.length}');
    debugPrint('========================');
  }
}
