import Foundation
import StoreKit
import GameKit
import UIKit

// Godot may poll from a different thread while a StoreKit sheet is open.
private final class StoreSnapshot: @unchecked Sendable {
    static let shared = StoreSnapshot()
    private let lock = NSLock()
    private var json = #"{"owned":false,"jws":"","error":""}"#
    private var multiplayerLocked = true
    private var communicationLocked = true

    func update(owned: Bool, jws: String, error: String, multiplayer: Bool, communication: Bool) {
        let values: [String: Any] = ["owned": owned, "jws": jws, "error": error,
                                     "multiplayerRestricted": multiplayer, "communicationRestricted": communication]
        guard let bytes = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys]),
              let result = String(data: bytes, encoding: .utf8) else { return }
        lock.lock()
        defer { lock.unlock() }
        json = result
        multiplayerLocked = multiplayer
        communicationLocked = communication
    }

    func read() -> (String, Bool, Bool) {
        lock.lock()
        defer { lock.unlock() }
        return (json, multiplayerLocked, communicationLocked)
    }
}

@MainActor private final class CapyStore {
    static let shared = CapyStore()
    var productID = ""
    var owned = false
    var signedTransaction = ""
    var message = ""
    var storeActionPending = false
    var updates: Task<Void, Never>?
    var refreshID = 0
    var authenticationUI: UIViewController?
    var userRequestedMultiplayer = false
    var activeObserver: NSObjectProtocol?

    func configure(_ id: String) {
        guard !id.isEmpty, id != productID else { return }
        updates?.cancel()
        productID = id
        owned = false
        signedTransaction = ""
        message = ""
        publish()
        updates = Task {
            for await result in Transaction.updates {
                guard !Task.isCancelled else { return }
                if case .verified(let transaction) = result, transaction.productID == productID {
                    await refresh()
                    await transaction.finish()
                }
            }
        }
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            Task { @MainActor in
                guard let self else { return }
                self.authenticationUI = controller
                self.presentAuthenticationIfRequested()
                self.publish()
            }
        }
        if activeObserver == nil {
            activeObserver = NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification,
                object: nil, queue: .main) { _ in
                Task { @MainActor in
                    CapyStore.shared.publish()
                    await CapyStore.shared.refresh()
                }
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        refreshID += 1
        let request = refreshID
        var signed = ""
        for await result in Transaction.currentEntitlements {
            if case .verified(let tx) = result, tx.productID == productID, tx.productType == .nonConsumable,
               tx.revocationDate == nil, !tx.isUpgraded {
                signed = result.jwsRepresentation
                break
            }
        }
        guard request == refreshID else { return }
        owned = !signed.isEmpty
        signedTransaction = signed
        if owned { message = "" }
        publish()
    }

    func purchase() async {
        guard !storeActionPending, !productID.isEmpty else { return }
        storeActionPending = true
        defer { storeActionPending = false; publish() }
        message = ""
        publish()
        do {
            guard let item = try await Product.products(for: [productID]).first,
                  item.type == .nonConsumable else {
                message = "The Full Game purchase is unavailable on this store."
                return
            }
            switch try await item.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result, transaction.productID == productID else {
                    message = "The App Store could not verify this purchase."
                    return
                }
                await refresh()
                await transaction.finish()
            case .pending: message = "The purchase is waiting for approval."
            case .userCancelled: break
            @unknown default: message = "Please check your App Store purchase status."
            }
        } catch { message = error.localizedDescription }
    }

    func restore() async {
        guard !storeActionPending else { return }
        storeActionPending = true
        defer { storeActionPending = false; publish() }
        do {
            try await AppStore.sync()
            message = ""
            await refresh()
            if !owned { message = "No Full Game purchase was found on this Apple account." }
        } catch { message = error.localizedDescription }
    }

    func publish() {
        let player = GKLocalPlayer.local
        StoreSnapshot.shared.update(owned: owned, jws: signedTransaction, error: message,
            multiplayer: !player.isAuthenticated || player.isMultiplayerGamingRestricted,
            communication: !player.isAuthenticated || player.isUnderage || player.isPersonalizedCommunicationRestricted)
    }

    func prepareMultiplayer() {
        userRequestedMultiplayer = true
        presentAuthenticationIfRequested()
        publish()
    }

    func presentAuthenticationIfRequested() {
        guard userRequestedMultiplayer, let controller = authenticationUI,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
              var parent = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
        while let next = parent.presentedViewController { parent = next }
        guard parent !== controller else { return }
        userRequestedMultiplayer = false
        authenticationUI = nil
        parent.present(controller, animated: true)
    }
}

@_cdecl("capy_store_configure") public func capyStoreConfigure(_ raw: UnsafePointer<CChar>) {
    let product = String(cString: raw)
    Task { @MainActor in CapyStore.shared.configure(product) }
}
@_cdecl("capy_store_purchase") public func capyStorePurchase() { Task { @MainActor in await CapyStore.shared.purchase() } }
@_cdecl("capy_store_restore") public func capyStoreRestore() { Task { @MainActor in await CapyStore.shared.restore() } }
@_cdecl("capy_store_prepare") public func capyStorePrepare() { Task { @MainActor in CapyStore.shared.prepareMultiplayer() } }
@_cdecl("capy_store_status") public func capyStoreStatus() -> UnsafeMutablePointer<CChar>? { strdup(StoreSnapshot.shared.read().0) }
@_cdecl("capy_store_multiplayer") public func capyStoreMultiplayer() -> Bool { StoreSnapshot.shared.read().1 }
@_cdecl("capy_store_communication") public func capyStoreCommunication() -> Bool { StoreSnapshot.shared.read().2 }
