//
//  ContentView.swift
//  iosDz13
//
//  Created by Артур on 08.06.2026.
//

import SwiftUI
import MultipeerConnectivity

struct ContentView: View {
    @StateObject private var manager = MultipeerManager()
    @State private var messageText = ""
    @State private var nicknameInput = ""
    @State private var showSettings = false
    
    // Formatter for messages
    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter
    }()
    
    var body: some View {
        NavigationView {
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [Color(.systemGroupedBackground), Color(.secondarySystemGroupedBackground)]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // --- TOP STATUS / SETTINGS BAR ---
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Local Mesh Chat")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)
                                
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(manager.connectedPeers.isEmpty ? (manager.isAdvertising || manager.isBrowsing ? Color.orange : Color.red) : Color.green)
                                        .frame(width: 8, height: 8)
                                    
                                    Text(statusText)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Spacer()
                            
                            Button(action: {
                                nicknameInput = manager.displayName
                                withAnimation {
                                    showSettings.toggle()
                                }
                            }) {
                                Image(systemName: "person.crop.circle.badge.gearshape")
                                    .font(.title3)
                                    .foregroundColor(.blue)
                                    .padding(8)
                                    .background(Color.blue.opacity(0.1))
                                    .clipShape(Circle())
                            }
                        }
                        
                        // Expandable Nickname Settings
                        if showSettings {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Your Nickname")
                                    .font(.caption)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.secondary)
                                
                                HStack {
                                    TextField("Enter name...", text: $nicknameInput)
                                        .textFieldStyle(RoundedBorderTextFieldStyle())
                                        .autocorrectionDisabled()
                                    
                                    Button("Apply") {
                                        manager.updateDisplayName(to: nicknameInput)
                                        withAnimation {
                                            showSettings = false
                                        }
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .disabled(nicknameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || nicknameInput == manager.displayName)
                                }
                            }
                            .padding()
                            .background(Color(.tertiarySystemGroupedBackground))
                            .cornerRadius(12)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        
                        // Discovery Controls
                        HStack(spacing: 16) {
                            // Advertise Toggle
                            Toggle(isOn: $manager.isAdvertising) {
                                Label("Visible to Others", systemImage: "antenna.radiowaves.left.and.right")
                                    .font(.subheadline)
                            }
                            .toggleStyle(SwitchToggleStyle(tint: .blue))
                            .padding(10)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .cornerRadius(10)
                            
                            // Browse Toggle
                            Toggle(isOn: $manager.isBrowsing) {
                                Label("Search Nearby", systemImage: "magnifyingglass")
                                    .font(.subheadline)
                            }
                            .toggleStyle(SwitchToggleStyle(tint: .blue))
                            .padding(10)
                            .background(Color(.tertiarySystemGroupedBackground))
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .shadow(color: Color.black.opacity(0.05), radius: 5, y: 5)
                    
                    // --- DISCOVERED PEERS LIST ---
                    if manager.isBrowsing && !manager.availablePeers.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Discovered Nearby (Tap to connect)")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(manager.availablePeers, id: \.self) { peer in
                                        Button(action: {
                                            manager.invitePeer(peer)
                                        }) {
                                            HStack(spacing: 6) {
                                                Image(systemName: "personalhotspot")
                                                    .font(.caption)
                                                Text(peer.displayName)
                                                    .font(.subheadline)
                                                    .fontWeight(.medium)
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Color.blue.opacity(0.1))
                                            .foregroundColor(.blue)
                                            .cornerRadius(20)
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 20)
                                                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                                            )
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.03))
                    }
                    
                    // --- CHAT WINDOW ---
                    ScrollViewReader { scrollView in
                        ScrollView {
                            if manager.messages.isEmpty {
                                VStack(spacing: 12) {
                                    Spacer()
                                    Image(systemName: "bubble.left.and.bubble.right.fill")
                                        .font(.system(size: 60))
                                        .foregroundColor(.secondary.opacity(0.4))
                                    Text("No Messages")
                                        .font(.headline)
                                        .foregroundColor(.secondary)
                                    Text("Enable advertising and browsing on another device/simulator to connect and chat!")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, 40)
                                    Spacer()
                                }
                                .frame(minHeight: 300)
                            } else {
                                LazyVStack(spacing: 10) {
                                    ForEach(manager.messages) { message in
                                        MessageBubbleView(message: message, formatter: timeFormatter)
                                            .id(message.id)
                                    }
                                }
                                .padding()
                            }
                        }
                        .onChange(of: manager.messages.count) { _ in
                            if let lastMessage = manager.messages.last {
                                withAnimation {
                                    scrollView.scrollTo(lastMessage.id, anchor: .bottom)
                                }
                            }
                        }
                    }
                    
                    // --- BOTTOM INPUT BAR ---
                    VStack(spacing: 8) {
                        if manager.connectedPeers.isEmpty {
                            Text("⚠️ Connect to a peer to start messaging")
                                .font(.caption2)
                                .foregroundColor(.orange)
                                .padding(.top, 4)
                        } else {
                            HStack {
                                Text("Connected to: ")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                Text(manager.connectedPeers.map { $0.displayName }.joined(separator: ", "))
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            }
                            .padding(.top, 4)
                        }
                        
                        HStack(spacing: 10) {
                            TextField(manager.connectedPeers.isEmpty ? "No peers connected" : "Type a message...", text: $messageText)
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(24)
                                .disabled(manager.connectedPeers.isEmpty)
                                .onSubmit {
                                    sendMessage()
                                }
                            
                            Button(action: sendMessage) {
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundColor(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || manager.connectedPeers.isEmpty ? Color.gray : Color.blue)
                            }
                            .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || manager.connectedPeers.isEmpty)
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                    .padding(.top, 8)
                    .background(Color(.systemBackground))
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private var statusText: String {
        if !manager.connectedPeers.isEmpty {
            return "Connected (\(manager.connectedPeers.count))"
        }
        if manager.isAdvertising && manager.isBrowsing {
            return "Advertising & Searching..."
        }
        if manager.isAdvertising {
            return "Advertising (Visible)..."
        }
        if manager.isBrowsing {
            return "Searching Nearby..."
        }
        return "Offline (Disconnected)"
    }
    
    private func sendMessage() {
        let text = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        manager.sendMessage(text)
        messageText = ""
    }
}

struct MessageBubbleView: View {
    let message: ChatMessage
    let formatter: DateFormatter
    
    var body: some View {
        HStack {
            if message.isFromMe {
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text("Me")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    HStack(alignment: .bottom, spacing: 8) {
                        Text(formatter.string(from: message.timestamp))
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                        
                        Text(message.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(18)
                            .cornerRadius(4, corners: .bottomRight)
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    Text(message.sender)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    HStack(alignment: .bottom, spacing: 8) {
                        Text(message.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color(.secondarySystemFill))
                            .foregroundColor(.primary)
                            .cornerRadius(18)
                            .cornerRadius(4, corners: .bottomLeft)
                        
                        Text(formatter.string(from: message.timestamp))
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                    }
                }
                Spacer()
            }
        }
    }
}

// Utility extension to support rounding specific corners in SwiftUI
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners

    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

#Preview {
    ContentView()
}
