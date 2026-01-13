import 'dart:async';

import 'package:redux/redux.dart';
import 'package:flutter_redux/flutter_redux.dart';

/// region ActionStoreBuilder

/// redux action的store创建器
/// 用于创建异步action的Store对象，屏蔽内部管理的Middleware和Reducer，简化创建过程
///
/// created by junhualin on 2024年06月24日17:33:19
class ActionStoreBuilder {
  ActionStoreBuilder._();

  /// 创建局部Store<State>，需要使用StoreProvider添加到相应Widget节点上
  /// 屏蔽内部管理的Middleware和Reducer，简化创建过程
  ///
  /// initialParams：如果不需要共享参数时可以直接传[ActionShareParams]实例
  ///
  /// created by junhualin on 2024年06月04日20:56:19
  static Store<State> build<State, Params extends ActionShareParams>({
    required State initialState,
    required Params initialParams,
    bool syncStream = false,
    bool distinct = false,
  }) {
    return Store<State>(
      _UpdateActionReducer<State>().call,
      initialState: initialState,
      syncStream: syncStream,
      distinct: distinct,
      middleware: [_AsyncActionMiddleware<State, Params>(initialParams).call],
    );
  }

  /// 创建全局的Store<State>，内部调用[build]创建Store<State>，无需使用StoreProvider
  /// 不使用时需要使用StoreSubscription<State>#dispose移除全局状态
  ///
  /// 将创建的Store<State>添加到全局管理类中，在StoreProvider#of时可以查到到全局管理类中的Store<State>
  /// 存储的全局Store<State>以State的类型做为存储key，多次创建会覆盖之前创建的Store对象
  ///
  /// 屏蔽内部管理的Middleware和Reducer，和动态添加Store到全局的过程，简化创建过程
  ///
  /// initialParams：如果不需要共享参数时可以直接传[ActionShareParams]实例
  /// StoreSubscription<State>：返回值，用于手动移除全局状态，和获取生成的Store<State>对象。
  static StoreSubscription<State> buildGlobal<State, Params extends ActionShareParams>({
    required State initialState,
    required Params initialParams,
    bool syncStream = false,
    bool distinct = false,
  }) {
    // 添加StoreProvider全局默认未匹配处理器
    StoreProvider.defaultUnmatchedProviderHandler = _globalUnmatchedProviderHandler;

    // 创建一个状态store
    final store = build(
      initialState: initialState,
      initialParams: initialParams,
      syncStream: syncStream,
      distinct: distinct,
    );

    // 将store添加到全局
    _globalStoreMap[State] = store;

    // 返回store订阅，用于移除全局状态，或获取全局状态对象
    return StoreSubscription<State>._(store);
  }

  /// 获取通过[buildGlobal]创建的全局的Store<State>
  /// 返回值为Store<State>?，可能为空
  static Store<State>? getGlobalStore<State>() {
    final store = _globalStoreMap[State];
    if (store is Store<State>) {
      return store;
    }
    return null;
  }

  /// 存储全局状态
  static final Map<Type, Store> _globalStoreMap = {};

  /// 用于处理StoreProvider未匹配到StoreProvider的情况
  static Store? _globalUnmatchedProviderHandler(Type type) {
    return _globalStoreMap[type];
  }

  /// 移除全局状态
  static void _removeGlobalStore(Type type, Store store) {
    final currentState = _globalStoreMap[type];
    if (store == currentState) {
      _globalStoreMap.remove(type);
    }
  }
}

/// endregion

/// region action api

/// 用于需要AsyncAction间共享字段
/// 如果需要实现子类并在使用[AsyncAction]指定泛型为该子类型，并在子类中添加字段
/// 生命周期与[Store]一致
///
/// created by junhualin on 2024年06月03日12:05:30
class ActionShareParams {}

/// Redux异步执行器类
/// AsyncAction执行器是为了将执行行为收归到Action中来，让action承载任务分类和执行任务，便于维护
///
/// [ActionShareParams]为AsyncAction的入参，这里选用泛型的目的是在编译期就能检测问题，
/// 而不是等到运行时才能发现，减少强转类型带了的问题。
///
/// created by junhualin on 2023/6/25 16:23
abstract class AsyncAction<State, Params extends ActionShareParams> {
  /// 执行异步任务
  FutureOr call(Store<State> store, Params params);
}

/// Redux状态更新器类
/// 用来更新State收归到Action中来,让action承载任务分类和执行更新逻辑,便于维护
/// 在子类型定义需要更新的字段,在call方法中更新字段
///
/// created by junhualin on 2023/6/25 16:23
abstract class UpdateAction<State> {
  /// 执行状态更新
  State call(State state);
}

/// endregion

/// region action api 内部方法

/// Redux异步处理中间件类，抽象类，需要实现子类并在使用[AsyncAction]指定泛型为该子类型
/// 用于处理异步任务，如果需要保存中间态，需要在子类中添加字段或方法
/// created by junhualin on 2023/6/25 16:23
class _AsyncActionMiddleware<State, Params extends ActionShareParams>
    implements MiddlewareClass<State> {
  Params params;

  _AsyncActionMiddleware(this.params);

  @override
  dynamic call(Store<State> store, dynamic action, NextDispatcher next) {
    if (action is AsyncAction<State, Params>) {
      return action.call(store, params);
    }

    return next(action);
  }
}

/// reducer用于状态更新的分发,
/// 通过[UpdateAction]子类更新状态
///
/// created by junhualin on 2023/6/25 16:23
class _UpdateActionReducer<State> implements ReducerClass<State> {
  @override
  State call(State state, dynamic action) {
    // 通过UpdateAction更新
    if (action is UpdateAction<State>) {
      return action.call(state);
    }

    // 无更新
    return state;
  }
}

/// endregion

/// region global api

/// 用于订阅全局状态，提供移除和获取全局的状态Store
class StoreSubscription<State> {
  /// 全局状态
  final Store<State> store;

  /// 用于订阅作用域状态管理
  StoreSubscription._(this.store);

  /// 移除全局状态，移除后再获取全局状态会报找不到移除
  void dispose() {
    ActionStoreBuilder._removeGlobalStore(State, store);
  }
}

/// endregion
