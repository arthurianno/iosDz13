//
//  ChatMessage.swift
//  iosDz13
//
//  Created by Артур on 08.06.2026.
//

import Foundation

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let sender: String
    let text: String
    let timestamp: Date
    let isFromMe: Bool
}
