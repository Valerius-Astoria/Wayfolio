//
//  InstantTabSwitchHook.swift
//  Wayfolio
//
//  Created by ZAKA on 11/30/26.
//

import SwiftUI
import UIKit

/// Replaces the system TabView ease-in-out with an instant swap.
struct InstantTabSwitchHook<Tab: Hashable>: UIViewRepresentable {
    @Binding var selection: Tab
    var tabs: [Tab]
    var isTabBarHidden: Bool = false

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, tabs: tabs, isTabBarHidden: isTabBarHidden)
    }

    func makeUIView(context: Context) -> ProbeView {
        let view = ProbeView()
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        view.onAttached = { [coordinator = context.coordinator] probe in
            coordinator.attach(from: probe)
        }
        return view
    }

    func updateUIView(_ uiView: ProbeView, context: Context) {
        context.coordinator.selection = $selection
        context.coordinator.tabs = tabs
        context.coordinator.isTabBarHidden = isTabBarHidden
        uiView.onAttached = { [coordinator = context.coordinator] probe in
            coordinator.attach(from: probe)
        }
        context.coordinator.attach(from: uiView)
        context.coordinator.applyTabBarVisibility()
    }

    final class Coordinator: NSObject, UITabBarControllerDelegate {
        var selection: Binding<Tab>
        var tabs: [Tab]
        var isTabBarHidden: Bool
        private weak var tabBarController: UITabBarController?
        private var isApplying = false

        init(selection: Binding<Tab>, tabs: [Tab], isTabBarHidden: Bool) {
            self.selection = selection
            self.tabs = tabs
            self.isTabBarHidden = isTabBarHidden
        }

        func attach(from view: UIView) {
            DispatchQueue.main.async { [weak self] in
                guard let self, let tabBarController = view.nearestTabBarController() else { return }
                self.tabBarController = tabBarController
                tabBarController.delegate = self
                self.applyTabBarVisibility(in: tabBarController)
            }
        }

        func applyTabBarVisibility(in tabBarController: UITabBarController? = nil) {
            let controller = tabBarController ?? self.tabBarController
            guard let controller, controller.isTabBarHidden != isTabBarHidden else { return }
            controller.setTabBarHidden(isTabBarHidden, animated: false)
        }

        func tabBarController(_ tabBarController: UITabBarController, shouldSelectTab tab: UITab) -> Bool {
            select(tab, in: tabBarController)
            return false
        }

        func tabBarController(_ tabBarController: UITabBarController, shouldSelect viewController: UIViewController) -> Bool {
            guard let index = tabBarController.viewControllers?.firstIndex(of: viewController) else { return true }
            select(index: index, in: tabBarController)
            return false
        }

        func tabBarController(
            _ tabBarController: UITabBarController,
            animationControllerForTransitionFrom fromVC: UIViewController,
            to toVC: UIViewController
        ) -> (any UIViewControllerAnimatedTransitioning)? {
            InstantTabTransition()
        }

        private func select(_ tab: UITab, in tabBarController: UITabBarController) {
            applyWithoutAnimation {
                tabBarController.selectedTab = tab
                tabBarController.view.layoutIfNeeded()
            }
            if let index = tabBarController.tabs.firstIndex(where: { $0.identifier == tab.identifier }) {
                syncSelection(index: index)
            }
        }

        private func select(index: Int, in tabBarController: UITabBarController) {
            applyWithoutAnimation {
                tabBarController.selectedIndex = index
                tabBarController.view.layoutIfNeeded()
            }
            syncSelection(index: index)
        }

        private func syncSelection(index: Int) {
            guard tabs.indices.contains(index) else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                selection.wrappedValue = tabs[index]
            }
        }

        private func applyWithoutAnimation(_ updates: () -> Void) {
            guard !isApplying else { return }
            isApplying = true
            let wereEnabled = UIView.areAnimationsEnabled
            UIView.setAnimationsEnabled(false)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            updates()
            CATransaction.commit()
            UIView.setAnimationsEnabled(wereEnabled)
            isApplying = false
        }
    }
}

final class ProbeView: UIView {
    var onAttached: ((UIView) -> Void)?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            onAttached?(self)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if window != nil {
            onAttached?(self)
        }
    }
}

/// Zero-length tab content swap, used if the system still asks for a transition.
private final class InstantTabTransition: NSObject, UIViewControllerAnimatedTransitioning {
    func transitionDuration(using transitionContext: (any UIViewControllerContextTransitioning)?) -> TimeInterval { 0 }

    func animateTransition(using context: any UIViewControllerContextTransitioning) {
        guard let toView = context.view(forKey: .to),
              let toVC = context.viewController(forKey: .to) else {
            context.completeTransition(false)
            return
        }
        toView.frame = context.finalFrame(for: toVC)
        context.containerView.addSubview(toView)
        context.completeTransition(true)
    }
}

private extension UIView {
    func nearestTabBarController() -> UITabBarController? {
        var responder: UIResponder? = self
        while let current = responder {
            if let tab = current as? UITabBarController {
                return tab
            }
            if let viewController = current as? UIViewController {
                if let tab = viewController.tabBarController { return tab }
                if let tab = viewController.children.compactMap({ $0 as? UITabBarController }).first {
                    return tab
                }
            }
            responder = current.next
        }
        return superview?.nearestTabBarController()
    }
}
