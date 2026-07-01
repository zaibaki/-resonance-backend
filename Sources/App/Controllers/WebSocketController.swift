import Vapor
import Fluent
import JWT

public struct WebSocketController: RouteCollection, Sendable {
    public init() {}
    
    public func boot(routes: RoutesBuilder) throws {
        // Listening at /api/stream/sync
        routes.webSocket("api", "stream", "sync") { req, ws in
            Task {
                await self.handleConnection(req: req, ws: ws)
            }
        }
    }
    
    @Sendable
    private func handleConnection(req: Request, ws: WebSocket) async {
        let token: String? = req.query["token"]
        let userID: UUID
        
        if let token = token {
            do {
                let payload = try req.jwt.verify(token, as: UserPayload.self)
                guard let verifiedID = UUID(uuidString: payload.subject.value) else {
                    // Invalid UUID format
                    req.logger.error("Invalid user ID format in token subject: \(payload.subject.value)")
                    try? await ws.close(code: .policyViolation)
                    return
                }
                userID = verifiedID
            } catch {
                req.logger.error("JWT verification failed: \(error.localizedDescription)")
                try? await ws.close(code: .policyViolation)
                return
            }
        } else {
            // Fallback to guest/unauthenticated
            userID = UUID()
            req.logger.info("New guest connection initialized: \(userID)")
        }
        
        // Add connection to WebSocketManager
        req.webSocketManager.add(userID: userID, ws: ws)
        
        ws.onText { _, text in
            Task {
                await self.handleMessage(text, userID: userID, req: req)
            }
        }
        
        ws.onClose.whenComplete { _ in
            Task {
                let roomCode = req.webSocketManager.getRoomCode(for: userID)
                req.webSocketManager.remove(userID: userID)
                
                if let code = roomCode {
                    let leaveMsg = SyncMessage(event: "leave_room", roomCode: code)
                    req.webSocketManager.broadcast(message: leaveMsg, to: code)
                }
                req.logger.info("Connection closed for user: \(userID)")
            }
        }
    }
    
    private func handleMessage(_ text: String, userID: UUID, req: Request) async {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        guard let data = text.data(using: .utf8),
              let message = try? decoder.decode(SyncMessage.self, from: data) else {
            await self.sendError("Invalid payload format", to: userID, on: req)
            return
        }
        
        switch message.event {
        case "ping":
            let response = SyncMessage(event: "pong")
            req.webSocketManager.send(message: response, to: userID)
            
        case "join_room":
            guard let roomCode = message.roomCode else {
                await self.sendError("Missing room code", to: userID, on: req)
                return
            }
            
            do {
                guard let room = try await Room.query(on: req.db)
                    .filter(\.$code == roomCode)
                    .first() else {
                    await self.sendError("Room not found", to: userID, on: req)
                    return
                }
                
                // Track user-room mapping
                req.webSocketManager.join(userID: userID, roomCode: roomCode)
                
                // Load track details if available
                try await room.$currentTrack.load(on: req.db)
                
                // Send current sync state to the joining user
                let joinConfirmation = SyncMessage(
                    event: "join_room",
                    roomCode: roomCode,
                    trackId: room.currentTrack?.id,
                    title: room.currentTrack?.title,
                    artist: room.currentTrack?.artist,
                    album: room.currentTrack?.album,
                    audioURL: room.currentTrack?.audioURL,
                    duration: room.currentTrack?.duration,
                    isPlaying: room.isPlaying,
                    elapsedTime: room.elapsedTime,
                    timestamp: room.lastStateUpdate
                )
                req.webSocketManager.send(message: joinConfirmation, to: userID)
                
                // Broadcast to other room members that someone joined
                let joinBroadcast = SyncMessage(event: "join_room", roomCode: roomCode)
                req.webSocketManager.broadcast(message: joinBroadcast, to: roomCode)
            } catch {
                req.logger.error("Failed to join room: \(error.localizedDescription)")
                await self.sendError("Failed to join room: \(error.localizedDescription)", to: userID, on: req)
            }
            
        case "leave_room":
            if let roomCode = req.webSocketManager.getRoomCode(for: userID) {
                req.webSocketManager.leave(userID: userID)
                let leaveMsg = SyncMessage(event: "leave_room", roomCode: roomCode)
                req.webSocketManager.broadcast(message: leaveMsg, to: roomCode)
            }
            
        case "sync_track":
            guard let roomCode = req.webSocketManager.getRoomCode(for: userID) else {
                await self.sendError("User not in a room", to: userID, on: req)
                return
            }
            
            do {
                guard let room = try await Room.query(on: req.db)
                    .filter(\.$code == roomCode)
                    .first() else {
                    await self.sendError("Room not found", to: userID, on: req)
                    return
                }
                
                let isHost = room.$host.id == userID
                guard isHost else {
                    await self.sendError("Only the host can sync the track", to: userID, on: req)
                    return
                }
                
                guard let trackId = message.trackId else {
                    await self.sendError("Missing track ID", to: userID, on: req)
                    return
                }
                
                guard let track = try await Track.find(trackId, on: req.db) else {
                    await self.sendError("Track not found", to: userID, on: req)
                    return
                }
                
                room.$currentTrack.id = trackId
                room.elapsedTime = 0.0
                room.lastStateUpdate = Date()
                try await room.update(on: req.db)
                
                let syncBroadcast = SyncMessage(
                    event: "sync_track",
                    roomCode: roomCode,
                    trackId: track.id,
                    title: track.title,
                    artist: track.artist,
                    album: track.album,
                    audioURL: track.audioURL,
                    duration: track.duration
                )
                req.webSocketManager.broadcast(message: syncBroadcast, to: roomCode)
            } catch {
                req.logger.error("Failed to sync track: \(error.localizedDescription)")
                await self.sendError("Failed to sync track: \(error.localizedDescription)", to: userID, on: req)
            }
            
        case "playback_state":
            guard let roomCode = req.webSocketManager.getRoomCode(for: userID) else {
                await self.sendError("User not in a room", to: userID, on: req)
                return
            }
            
            do {
                guard let room = try await Room.query(on: req.db)
                    .filter(\.$code == roomCode)
                    .first() else {
                    await self.sendError("Room not found", to: userID, on: req)
                    return
                }
                
                let isHost = room.$host.id == userID
                guard isHost else {
                    await self.sendError("Only the host can change playback state", to: userID, on: req)
                    return
                }
                
                guard let isPlaying = message.isPlaying,
                      let elapsedTime = message.elapsedTime,
                      let clientTimestamp = message.timestamp else {
                    await self.sendError("Missing playback state fields", to: userID, on: req)
                    return
                }
                
                let now = Date()
                let drift = now.timeIntervalSince(clientTimestamp)
                req.logger.info("Network drift calculated for room \(roomCode): \(drift) seconds")
                
                // Adjust elapsed time if currently playing to account for network transmission delay
                let adjustedElapsedTime = isPlaying ? (elapsedTime + drift) : elapsedTime
                
                room.isPlaying = isPlaying
                room.elapsedTime = adjustedElapsedTime
                room.lastStateUpdate = now
                try await room.update(on: req.db)
                
                let playbackBroadcast = SyncMessage(
                    event: "playback_state",
                    roomCode: roomCode,
                    isPlaying: isPlaying,
                    elapsedTime: adjustedElapsedTime,
                    timestamp: now
                )
                req.webSocketManager.broadcast(message: playbackBroadcast, to: roomCode)
            } catch {
                req.logger.error("Failed to update playback state: \(error.localizedDescription)")
                await self.sendError("Failed to update playback state: \(error.localizedDescription)", to: userID, on: req)
            }
            
        case "pong":
            // Keep-alive acknowledgment
            break
            
        default:
            await self.sendError("Unknown event type: \(message.event)", to: userID, on: req)
        }
    }
    
    private func sendError(_ text: String, to userID: UUID, on req: Request) async {
        let errorMsg = SyncMessage(event: "error", error: text)
        req.webSocketManager.send(message: errorMsg, to: userID)
    }
}
