import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_redux/flutter_redux.dart';
import 'package:redux/redux.dart';

/// FileName redux_extension
///
/// @Description redux拓展，减少模板代码

/// 通过直接通过context获取对应store
/// old: StoreProvider.of<State>(context);
/// new: context.of<FundDetailsState>();
extension ReduxContextExtension on BuildContext {
  /// 获取store
  Store<S> ofStore<S>({bool listen = false}) {
    return StoreProvider.of<S>(this, listen: listen);
  }

  /// 分发action
  dynamic dispatchAction<S>(dynamic action, {bool listen = false}) {
    return StoreProvider.of<S>(this, listen: listen).dispatch(action);
  }
}

/// Store的类扩展，监听State的值变化
extension StoreListener<State> on Store<State> {
  /// 监听State的值的变化
  /// [convert]把State转成具体需要监听的某个属性
  /// [handler]变化后的回调，会返回变化后的值
  StreamSubscription<Value> listenChange<Value>({
    required Value Function(State state) converter,
    required void Function(Value value) handler,
  }) {
    return onChange.map((state) => converter(state)).distinct().listen(handler);
  }
}