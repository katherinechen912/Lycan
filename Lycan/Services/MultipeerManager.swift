import Foundation
import MultipeerConnectivity

// MARK: - Multipeer Manager
// Keeps the current roomCode-based discovery model,
// but removes the broken retryCount/maxRetries merge
// and switches to continuous retry until connected or stopped.

final class MultipeerManager: NSObject {
    private let serviceType = "lycan-p2p"

    private(set) var myPeerId: MCPeerID
    private var session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    private var currentRoomCode: String?
    var targetRoomCode: String?

    private var invitedPeerNames: Set<String> = []

    private var isHostRole = false
    private var hostRoomCode: String = ""

    private var retryWorkItem: DispatchWorkItem?
    private let retryDelaySeconds: TimeInterval = 2.0

    var onDataReceived: ((String, LycanSyncPayload) -> Void)?
    var onPeerConnected: ((String) -> Void)?
    var onPeerDisconnected: ((String) -> Void)?

    var connectedPeers: [MCPeerID] {
        session.connectedPeers
    }

    init(displayName: String) {
        let safeName = displayName.isEmpty
            ? "Player_\(Int.random(in: 100...999))"
            : String(displayName.prefix(63))

        self.myPeerId = MCPeerID(displayName: safeName)
        self.session = MCSession(
            peer: myPeerId,
            securityIdentity: nil,
            encryptionPreference: .none
        )

        super.init()

        session.delegate = self
        print("[MPC] Initialized: '\(safeName)'")
    }

    // MARK: - Public Session Lifecycle

    func startHosting(code: String) {
        hostRoomCode = code
        isHostRole = true
        currentRoomCode = code
        targetRoomCode = nil

        startHostingAttempt()
    }

    func startJoining() {
        isHostRole = false
        currentRoomCode = nil

        startJoiningAttempt()
    }

    func stop() {
        cancelRetry()
        stopAdvertisingAndBrowsingOnly()
        invitedPeerNames.removeAll()

        session.disconnect()
        rebuildSession()

        currentRoomCode = nil
        targetRoomCode = nil
        isHostRole = false
        hostRoomCode = ""

        print("[MPC] Fully stopped.")
    }

    // MARK: - Internal Attempts

    private func startHostingAttempt() {
        cancelRetry()
        stopAdvertisingAndBrowsingOnly()
        invitedPeerNames.removeAll()
        rebuildSession()

        guard !hostRoomCode.isEmpty else {
            print("[MPC] HOST: Missing host room code, cannot advertise.")
            return
        }

        print("[MPC] HOST: startHostingAttempt with code '\(hostRoomCode)'")

        advertiser = MCNearbyServiceAdvertiser(
            peer: myPeerId,
            discoveryInfo: ["roomCode": hostRoomCode],
            serviceType: serviceType
        )
        advertiser?.delegate = self
        advertiser?.startAdvertisingPeer()

        print("[MPC] HOST: Advertising room '\(hostRoomCode)' as '\(myPeerId.displayName)'")
    }

    private func startJoiningAttempt() {
        cancelRetry()
        stopAdvertisingAndBrowsingOnly()
        invitedPeerNames.removeAll()
        rebuildSession()

        let wantedCode = targetRoomCode ?? ""
        guard !wantedCode.isEmpty else {
            print("[MPC] CLIENT: Missing target room code, cannot browse.")
            return
        }

        print("[MPC] CLIENT: startJoiningAttempt, target='\(wantedCode)'")

        browser = MCNearbyServiceBrowser(peer: myPeerId, serviceType: serviceType)
        browser?.delegate = self
        browser?.startBrowsingForPeers()

        print("[MPC] CLIENT: Browsing for room '\(wantedCode)' as '\(myPeerId.displayName)'")
    }

    // MARK: - Helpers

    private func stopAdvertisingAndBrowsingOnly() {
        advertiser?.stopAdvertisingPeer()
        advertiser?.delegate = nil
        advertiser = nil

        browser?.stopBrowsingForPeers()
        browser?.delegate = nil
        browser = nil
    }

    private func rebuildSession() {
        session.delegate = nil
        session.disconnect()

        session = MCSession(
            peer: myPeerId,
            securityIdentity: nil,
            encryptionPreference: .none
        )
        session.delegate = self
    }

    private func cancelRetry() {
        retryWorkItem?.cancel()
        retryWorkItem = nil
    }

    // MARK: - Infinite Retry

    private func retryIfNeeded() {
        guard session.connectedPeers.isEmpty else {
            print("[MPC] Retry skipped: already connected.")
            return
        }

        guard retryWorkItem == nil else {
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.retryWorkItem = nil

            guard self.session.connectedPeers.isEmpty else {
                print("[MPC] Retry fired but peers already connected.")
                return
            }

            print("[MPC] Retrying connection...")

            if self.isHostRole {
                self.startHostingAttempt()
            } else {
                self.startJoiningAttempt()
            }
        }

        retryWorkItem = workItem
        print("[MPC] Scheduling retry in \(retryDelaySeconds)s...")

        DispatchQueue.main.asyncAfter(deadline: .now() + retryDelaySeconds, execute: workItem)
    }

    // MARK: - Sending

    func sendPayloadToAll(_ payload: LycanSyncPayload) {
        guard !session.connectedPeers.isEmpty else { return }

        do {
            let data = try JSONEncoder().encode(payload)
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("[MPC] Failed to send payload to all peers: \(error)")
        }
    }

    func sendPayload(_ payload: LycanSyncPayload, toPeerName peerName: String) {
        guard let peer = session.connectedPeers.first(where: { $0.displayName == peerName }) else {
            print("[MPC] Cannot send payload. Peer '\(peerName)' is not connected.")
            return
        }

        do {
            let data = try JSONEncoder().encode(payload)
            try session.send(data, toPeers: [peer], with: .reliable)
        } catch {
            print("[MPC] Failed to send payload to '\(peerName)': \(error)")
        }
    }
}

// MARK: - Browser Delegate
extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        let advertisedCode = info?["roomCode"] ?? ""
        let wantedCode = targetRoomCode ?? ""

        print("[MPC] CLIENT: Found peer '\(peerID.displayName)', roomCode='\(advertisedCode)', want='\(wantedCode)'")

        guard !wantedCode.isEmpty else {
            print("[MPC] CLIENT: Empty wanted room code, skipping.")
            return
        }

        guard advertisedCode == wantedCode else {
            print("[MPC] CLIENT: Room code mismatch, skipping.")
            return
        }

        guard !session.connectedPeers.contains(peerID) else {
            print("[MPC] CLIENT: Already connected to this peer, skipping.")
            return
        }

        guard !invitedPeerNames.contains(peerID.displayName) else {
            print("[MPC] CLIENT: Already invited this peer, skipping.")
            return
        }

        invitedPeerNames.insert(peerID.displayName)

        print("[MPC] CLIENT: Match found. Inviting '\(peerID.displayName)'...")
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 30)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        print("[MPC] CLIENT: Lost peer '\(peerID.displayName)'")
        invitedPeerNames.remove(peerID.displayName)
    }

    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("[MPC] CLIENT: Failed to browse: \(error)")
        retryIfNeeded()
    }
}

// MARK: - Advertiser Delegate
extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        print("[MPC] HOST: Received invitation from '\(peerID.displayName)' -> accepting.")
        invitationHandler(true, session)
    }

    func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didNotStartAdvertisingPeer error: Error
    ) {
        print("[MPC] HOST: Failed to advertise: \(error)")
        retryIfNeeded()
    }
}

// MARK: - Session Delegate
extension MultipeerManager: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            switch state {
            case .notConnected:
                print("[MPC] '\(peerID.displayName)': NOT CONNECTED")
                self.invitedPeerNames.remove(peerID.displayName)
                self.onPeerDisconnected?(peerID.displayName)

                if self.session.connectedPeers.isEmpty {
                    self.retryIfNeeded()
                }

            case .connecting:
                print("[MPC] '\(peerID.displayName)': CONNECTING...")

            case .connected:
                print("[MPC] *** '\(peerID.displayName)': CONNECTED ***")
                self.cancelRetry()
                self.onPeerConnected?(peerID.displayName)

            @unknown default:
                print("[MPC] '\(peerID.displayName)': UNKNOWN STATE")
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        do {
            let payload = try JSONDecoder().decode(LycanSyncPayload.self, from: data)
            DispatchQueue.main.async {
                self.onDataReceived?(peerID.displayName, payload)
            }
        } catch {
            print("[MPC] Failed to decode incoming payload from '\(peerID.displayName)': \(error)")
        }
    }

    func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {}

    func session(
        _ session: MCSession,
        didReceiveCertificate certificate: [Any]?,
        fromPeer peerID: MCPeerID,
        certificateHandler: @escaping (Bool) -> Void
    ) {
        certificateHandler(true)
    }
}
