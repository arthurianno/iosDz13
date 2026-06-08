//
//  MultipeerManager.swift
//  iosDz13
//
//  Created by Артур on 08.06.2026.
//

import Foundation
import MultipeerConnectivity
import UIKit
import Combine

class MultipeerManager: NSObject, ObservableObject {
    // The service type must match NSBonjourServices configured in build settings.
    // It must be 1-15 characters, only lowercase letters, numbers, and hyphens.
    private let serviceType = "iosdz13-chat"
    
    @Published var displayName: String {
        didSet {
            UserDefaults.standard.set(displayName, forKey: "displayName")
        }
    }
    
    @Published var availablePeers: [MCPeerID] = []
    @Published var connectedPeers: [MCPeerID] = []
    @Published var messages: [ChatMessage] = []
    
    @Published var isAdvertising = false {
        didSet {
            if isAdvertising {
                advertiser?.startAdvertisingPeer()
            } else {
                advertiser?.stopAdvertisingPeer()
            }
        }
    }
    
    @Published var isBrowsing = false {
        didSet {
            if isBrowsing {
                browser?.startBrowsingForPeers()
            } else {
                browser?.stopBrowsingForPeers()
                DispatchQueue.main.async {
                    self.availablePeers.removeAll()
                }
            }
        }
    }
    
    var myPeerID: MCPeerID
    var session: MCSession
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    
    override init() {
        let savedName = UserDefaults.standard.string(forKey: "displayName")
        let name = savedName ?? UIDevice.current.name
        self.displayName = name
        self.myPeerID = MCPeerID(displayName: name)
        self.session = MCSession(peer: self.myPeerID, securityIdentity: nil, encryptionPreference: .required)
        
        super.init()
        
        self.session.delegate = self
        
        self.advertiser = MCNearbyServiceAdvertiser(peer: self.myPeerID, discoveryInfo: nil, serviceType: self.serviceType)
        self.advertiser?.delegate = self
        
        self.browser = MCNearbyServiceBrowser(peer: self.myPeerID, serviceType: self.serviceType)
        self.browser?.delegate = self
    }
    
    func updateDisplayName(to newName: String) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != displayName else { return }
        
        let wasAdvertising = isAdvertising
        let wasBrowsing = isBrowsing
        
        // Stop current discovery services
        isAdvertising = false
        isBrowsing = false
        session.disconnect()
        
        // Update variables
        displayName = trimmed
        myPeerID = MCPeerID(displayName: trimmed)
        
        // Recreate session
        session = MCSession(peer: myPeerID, securityIdentity: nil, encryptionPreference: .required)
        session.delegate = self
        
        // Recreate advertiser and browser
        advertiser = MCNearbyServiceAdvertiser(peer: myPeerID, discoveryInfo: nil, serviceType: serviceType)
        advertiser?.delegate = self
        
        browser = MCNearbyServiceBrowser(peer: myPeerID, serviceType: serviceType)
        browser?.delegate = self
        
        // Clear old peer lists & messages
        DispatchQueue.main.async {
            self.availablePeers.removeAll()
            self.connectedPeers.removeAll()
            self.messages.removeAll()
        }
        
        // Restart if they were active
        isAdvertising = wasAdvertising
        isBrowsing = wasBrowsing
    }
    
    func invitePeer(_ peerID: MCPeerID) {
        browser?.invitePeer(peerID, to: session, withContext: nil, timeout: 30)
    }
    
    func sendMessage(_ text: String) {
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        let message = ChatMessage(id: UUID(), sender: displayName, text: trimmedText, timestamp: Date(), isFromMe: true)
        
        // We still save the message to our local message list immediately
        DispatchQueue.main.async {
            self.messages.append(message)
        }
        
        guard !session.connectedPeers.isEmpty else { return }
        
        do {
            let data = try JSONEncoder().encode(message)
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            print("Failed to send message: \(error.localizedDescription)")
        }
    }
    
    func disconnect() {
        isAdvertising = false
        isBrowsing = false
        session.disconnect()
        DispatchQueue.main.async {
            self.availablePeers.removeAll()
            self.connectedPeers.removeAll()
            self.messages.removeAll()
        }
    }
}

// MARK: - MCSessionDelegate
extension MultipeerManager: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            self.connectedPeers = session.connectedPeers
            // Remove from available list if connected, so we don't invite again
            if state == .connected {
                self.availablePeers.removeAll { $0 == peerID }
            }
        }
    }
    
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        do {
            var message = try JSONDecoder().decode(ChatMessage.self, from: data)
            // Received messages are from other peers, so isFromMe is false
            message = ChatMessage(id: message.id, sender: message.sender, text: message.text, timestamp: message.timestamp, isFromMe: false)
            DispatchQueue.main.async {
                self.messages.append(message)
            }
        } catch {
            print("Failed to decode message data: \(error.localizedDescription)")
            // Fallback to plain text if JSON decoding fails
            if let text = String(data: data, encoding: .utf8) {
                let message = ChatMessage(id: UUID(), sender: peerID.displayName, text: text, timestamp: Date(), isFromMe: false)
                DispatchQueue.main.async {
                    self.messages.append(message)
                }
            }
        }
    }
    
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {
        // Not used in this simple app
    }
    
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        // Not used
    }
    
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        // Not used
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate
extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Auto-accept connection requests for seamless simulator testing
        invitationHandler(true, self.session)
    }
    
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        print("Advertiser error: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isAdvertising = false
        }
    }
}

// MARK: - MCNearbyServiceBrowserDelegate
extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        // Don't show ourself (though Multipeer Connectivity handles this, double-checking never hurts)
        guard peerID != myPeerID else { return }
        
        DispatchQueue.main.async {
            if !self.availablePeers.contains(peerID) && !self.connectedPeers.contains(peerID) {
                self.availablePeers.append(peerID)
            }
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            self.availablePeers.removeAll { $0 == peerID }
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        print("Browser error: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.isBrowsing = false
        }
    }
}
