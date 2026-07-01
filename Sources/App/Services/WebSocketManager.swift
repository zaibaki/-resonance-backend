import Vapor
import NIOConcurrencyHelpers

public final class WebSocketManager: @unchecked Sendable {
    private let lock = NIOLock()
    private var connections: [UUID: WebSocket] = [:]
    private var userRooms: [UUID: String] = [:]
    
    public init() {}
    
    public func add(userID: UUID, ws: WebSocket) {
        lock.withLock {
            connections[userID] = ws
        }
    }
    
    public func remove(userID: UUID) {
        lock.withLock {
            _ = connections.removeValue(forKey: userID)
            _ = userRooms.removeValue(forKey: userID)
        }
    }
    
    public func join(userID: UUID, roomCode: String) {
        lock.withLock {
            userRooms[userID] = roomCode
        }
    }
    
    public func leave(userID: UUID) {
        lock.withLock {
            _ = userRooms.removeValue(forKey: userID)
        }
    }
    
    public func getRoomCode(for userID: UUID) -> String? {
        lock.withLock {
            userRooms[userID]
        }
    }
    
    public func getUserIDs(in roomCode: String) -> [UUID] {
        lock.withLock {
            userRooms.filter { $0.value == roomCode }.map { $0.key }
        }
    }
    
    public func broadcast(message: SyncMessage, to roomCode: String) {
        let activeConnections = lock.withLock { () -> [WebSocket] in
            let userIDs = userRooms.filter { $0.value == roomCode }.map { $0.key }
            return userIDs.compactMap { connections[$0] }
        }
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(message),
              let jsonString = String(data: data, encoding: .utf8) else {
            return
        }
        
        for ws in activeConnections {
            ws.send(jsonString)
        }
    }
    
    public func send(message: SyncMessage, to userID: UUID) {
        let ws = lock.withLock {
            connections[userID]
        }
        guard let ws = ws else { return }
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(message),
              let jsonString = String(data: data, encoding: .utf8) else {
            return
        }
        ws.send(jsonString)
    }
}

extension Application {
    private struct WebSocketManagerKey: StorageKey {
        typealias Value = WebSocketManager
    }
    
    public var webSocketManager: WebSocketManager {
        if let existing = storage[WebSocketManagerKey.self] {
            return existing
        }
        let new = WebSocketManager()
        storage[WebSocketManagerKey.self] = new
        return new
    }
}

extension Request {
    public var webSocketManager: WebSocketManager {
        application.webSocketManager
    }
}
