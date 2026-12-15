extension View {
    public func allowsHitTesting(_ isHitTestingAllowed: Bool) -> some View {
        AllowsHitTestingModifier(content: self, isHitTestingAllowed: isHitTestingAllowed)
    }
}

struct AllowsHitTestingModifier<Content: View> {
    let body: TupleView1<Content>
    let isHitTestingAllowed: Bool

    init(content: Content, isHitTestingAllowed: Bool) {
        self.body = TupleView1(content)
        self.isHitTestingAllowed = isHitTestingAllowed
    }
}

@MainActor
extension AllowsHitTestingModifier: TypeSafeView {
    typealias Children = TupleView1<Content>.Children

    func children<Backend: BaseAppBackend>(
        backend: Backend,
        snapshots: [ViewGraphSnapshotter.NodeSnapshot]?,
        environment: EnvironmentValues
    ) -> Children {
        body.children(
            backend: backend,
            snapshots: snapshots,
            environment: environment
        )
    }

    @CastBackend<BackendFeatures.HitTestabilityControlling>(backendGenericName: "NewBackend")
    func asWidget<Backend: BaseAppBackend>(
        _ children: Children,
        backend: Backend
    ) -> Backend.Widget {
        let container = backend.createHitTestabilityControlContainer()
        backend.insert(children.child0.widget.into(), into: container, at: 0)

        return container as! Backend.Widget
    }

    func computeLayout<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: Children,
        proposedSize: ProposedViewSize,
        environment: EnvironmentValues,
        backend: Backend
    ) -> ViewLayoutResult {
        children.child0.computeLayout(
            with: body.view0,
            proposedSize: proposedSize,
            environment: environment
        )
    }

    @CastBackend<BackendFeatures.HitTestabilityControlling>(backendGenericName: "NewBackend")
    func commit<Backend: BaseAppBackend>(
        _ widget: Backend.Widget,
        children: Children,
        layout: ViewLayoutResult,
        environment: EnvironmentValues,
        backend: Backend
    ) {
        let size = children.child0.commit().size.vector
        backend.setSize(of: widget, to: size)

        backend.updateHitTestabilityControlContainer(
            widget,
            allowsHitTesting: isHitTestingAllowed
        )
    }
}
