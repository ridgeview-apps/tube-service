import Models
import SwiftUI

/// A view that a pushed screen zooms in from.
public enum NavigationTransitionSource: Hashable, Sendable {
    case busStopMap(around: LocationName?)
    case stationMap
}

extension EnvironmentValues {
    /// Shared by a navigation stack's transition sources and the screens that zoom in from them.
    @Entry public var navigationTransitionNamespace: Namespace.ID?
}

extension View {
    /// Marks this view as where a screen using `zoomTransition(from:)` zooms in from.
    public func navigationTransitionSource(_ source: NavigationTransitionSource) -> some View {
        modifier(NavigationTransitionSourceModifier(source: source))
    }

    /// Zooms this screen in from `source` when it's pushed, and back into it when it's popped.
    public func zoomTransition(from source: NavigationTransitionSource) -> some View {
        modifier(ZoomTransitionModifier(source: source))
    }
}

private struct NavigationTransitionSourceModifier: ViewModifier {
    let source: NavigationTransitionSource

    @Environment(\.navigationTransitionNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.matchedTransitionSource(id: source, in: namespace)
        } else {
            content
        }
    }
}

private struct ZoomTransitionModifier: ViewModifier {
    let source: NavigationTransitionSource

    @Environment(\.navigationTransitionNamespace) private var namespace

    func body(content: Content) -> some View {
        if let namespace {
            content.navigationTransition(.zoom(sourceID: source, in: namespace))
        } else {
            content
        }
    }
}
