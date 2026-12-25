//
//  TaskModifier2.swift
//  OpenSwiftUI
//
//  Darling-specific: the task modifiers that apps built with the macOS 26.4 SDK call (`View.task(name:executorPreference:priority:_:)`
//  is inlined and constructs these). Upstream OpenSwiftUI has only `_TaskModifier` and `_TaskValueModifier`.

import OpenAttributeGraphShims
@_spi(ForOpenSwiftUIOnly)
import OpenSwiftUICore

@available(OpenSwiftUI_v3_0, *)
public struct _TaskModifier2: ViewModifier {
    public var name: String

    public var executorPreference: (any TaskExecutor)?

    public var priority: TaskPriority

    nonisolated(unsafe) public var action: @isolated(any) () async -> Void

    nonisolated public init(
        name: String,
        executorPreference: (any TaskExecutor)?,
        priority: TaskPriority,
        action: sending @escaping @isolated(any) () async -> Void
    ) {
        self.name = name
        self.executorPreference = executorPreference
        self.priority = priority
        self.action = action
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        Child.Value._makeView(
            modifier: _GraphValue(Child(modifier: modifier.value)),
            inputs: inputs,
            body: body
        )
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        Child.Value._makeViewList(
            modifier: _GraphValue(Child(modifier: modifier.value)),
            inputs: inputs,
            body: body
        )
    }

    nonisolated public static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        Child.Value._viewListCount(
            inputs: inputs,
            body: body
        )
    }

    private struct Child: Rule, AsyncAttribute {
        @Attribute
        var modifier: _TaskModifier2

        var value: Inner {
            Inner(base: modifier, isDetail: osuiDiagIsDetail())
        }
    }

    private struct Inner: ViewModifier {
        var base: _TaskModifier2
        var isDetail: Bool

        @State
        private var task: Task<Void, Never>?

        func body(content: Content) -> some View {
            let isDetail = self.isDetail
            let name = base.name
            content.modifier(_AppearanceActionModifier(
                appear: {
                    osuiDiagLog("task.appear", "Task2(\(name)) detail=\(isDetail) hasTask=\(task != nil)", limit: 80)
                    guard task == nil else { return }
                    let action = base.action
                    task = Task.detached(
                        name: base.name,
                        executorPreference: base.executorPreference,
                        priority: base.priority
                    ) {
                        osuiDiagLog("task.start", "Task2(\(name)) detail=\(isDetail)", limit: 80)
                        await action()
                        osuiDiagLog("task.done", "Task2(\(name)) detail=\(isDetail) cancelled=\(Task.isCancelled)", limit: 80)
                    }
                },
                disappear: {
                    if let task {
                        osuiDiagLog("task.cancel", "Task2(\(name)) detail=\(isDetail)", limit: 80)
                        task.cancel()
                        self.task = nil
                    }
                }
            ))
        }
    }
}

@available(OpenSwiftUI_v3_0, *)
public struct _TaskValueModifier2<Value>: ViewModifier where Value: Equatable {
    public var id: Value

    public var name: String

    public var executorPreference: (any TaskExecutor)?

    public var priority: TaskPriority

    nonisolated(unsafe) public var action: @isolated(any) () async -> Void

    nonisolated public init(
        id: Value,
        name: String,
        executorPreference: (any TaskExecutor)?,
        priority: TaskPriority,
        action: sending @escaping @isolated(any) () async -> Void
    ) {
        self.id = id
        self.name = name
        self.executorPreference = executorPreference
        self.priority = priority
        self.action = action
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        Child.Value._makeView(
            modifier: _GraphValue(Child(modifier: modifier.value)),
            inputs: inputs,
            body: body
        )
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        Child.Value._makeViewList(
            modifier: _GraphValue(Child(modifier: modifier.value)),
            inputs: inputs,
            body: body
        )
    }

    nonisolated public static func _viewListCount(
        inputs: _ViewListCountInputs,
        body: (_ViewListCountInputs) -> Int?
    ) -> Int? {
        Child.Value._viewListCount(
            inputs: inputs,
            body: body
        )
    }

    private struct Child: Rule, AsyncAttribute {
        @Attribute
        var modifier: _TaskValueModifier2<Value>

        var value: Inner {
            Inner(base: modifier, isDetail: osuiDiagIsDetail())
        }
    }

    private struct Inner: ViewModifier {
        var base: _TaskValueModifier2<Value>
        var isDetail: Bool

        struct TaskState {
            var task: Task<Void, Never>
            var id: Value
        }

        @State
        private var taskState: TaskState?

        private func start(label: String) -> TaskState {
            let action = base.action
            let isDetail = self.isDetail
            return TaskState(
                task: .detached(
                    name: base.name,
                    executorPreference: base.executorPreference,
                    priority: base.priority
                ) {
                    osuiDiagLog("task.start", "TaskVal2(\(label)) detail=\(isDetail)", limit: 80)
                    await action()
                    osuiDiagLog("task.done", "TaskVal2(\(label)) detail=\(isDetail) cancelled=\(Task.isCancelled)", limit: 80)
                },
                id: base.id
            )
        }

        func body(content: Content) -> some View {
            let isDetail = self.isDetail
            let label = "\(base.name):\(Value.self)"
            content.modifier(_AppearanceActionModifier(
                appear: {
                    osuiDiagLog("task.appear", "TaskVal2(\(label)) detail=\(isDetail) hasTask=\(taskState != nil)", limit: 80)
                    guard taskState == nil else { return }
                    taskState = start(label: label)
                },
                disappear: {
                    if let taskState {
                        osuiDiagLog("task.cancel", "TaskVal2(\(label)) detail=\(isDetail)", limit: 80)
                        taskState.task.cancel()
                        self.taskState = nil
                    }
                }
            ))
            .onChange(of: base.id) {
                osuiDiagLog("task.idChange", "TaskVal2(\(label)) detail=\(isDetail) hasTask=\(taskState != nil)", limit: 80)
                guard let taskState, taskState.id != base.id else { return }
                taskState.task.cancel()
                self.taskState = start(label: label)
            }
        }
    }
}

@available(*, unavailable)
extension _TaskValueModifier2: Sendable {}
