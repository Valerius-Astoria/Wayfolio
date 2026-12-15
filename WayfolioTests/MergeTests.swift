import Foundation
import SwiftData
import Testing
@testable import Wayfolio

/// Merging without a network: concurrent field edits and duplicate copies at sign-in.
@MainActor
struct MergeTests {
    // MARK: Three-way merge

    @Test func concurrentEditsToDifferentFieldsBothSurvive() throws {
        var base = Payload(id: UUID())
        base.title = "Day 1"
        base.subtitle = "Morning"
        var local = base
        local.title = "Day One"
        var remote = base
        remote.subtitle = "Afternoon"

        let merged = Payload.merge(local: local, remote: remote, base: base.encodedBase)
        #expect(merged.title == "Day One")
        #expect(merged.subtitle == "Afternoon")
    }

    @Test func theSameFieldKeepsTheLaterLocalWrite() throws {
        var base = Payload(id: UUID())
        base.title = "Old"
        var local = base
        local.title = "Local"
        var remote = base
        remote.title = "Remote"
        #expect(Payload.merge(local: local, remote: remote, base: base.encodedBase).title == "Local")
    }

    @Test func fieldsClearedRemotelyStayCleared() throws {
        var base = Payload(id: UUID())
        base.subtitle = "Morning"
        base.title = "Day"
        var local = base
        local.title = "Day One"
        var remote = base
        remote.subtitle = nil
        let merged = Payload.merge(local: local, remote: remote, base: base.encodedBase)
        #expect(merged.subtitle == nil)
        #expect(merged.title == "Day One")
    }

    @Test func checkInsFromBothDevicesAreKept() throws {
        let first = UUID().uuidString, second = UUID().uuidString
        var base = Payload(id: UUID())
        base.status = .started
        base.checks = [:]
        var local = base
        local.checks = [first: .init(checked: true)]
        var remote = base
        remote.checks = [second: .init(checked: true)]
        remote.status = .completed

        let merged = Payload.merge(local: local, remote: remote, base: base.encodedBase)
        #expect(Set(merged.checks?.keys ?? [:].keys) == [first, second])
        #expect(merged.status == .completed)
    }

    @Test func withoutABaseTheLocalRecordWins() throws {
        var local = Payload(id: UUID())
        local.title = "Local"
        var remote = local
        remote.title = "Remote"
        remote.subtitle = "Remote only"
        let merged = Payload.merge(local: local, remote: remote, base: nil)
        #expect(merged.title == "Local")
        #expect(merged.subtitle == nil)
    }

    // MARK: Copies at sign-in

    private static let sourceID = UUID()
    private static let stopIDs = [UUID(), UUID(), UUID()]

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Adventure.self, Clue.self, PointLeg.self, Route.self, User.self, Waypoint.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    /// The same published adventure, with stable ids, as any device would cache it.
    private func publishedOriginal(version: UUID, in context: ModelContext) throws -> Adventure {
        let author = User(uid: "author", nickname: "Author")
        author.isLocal = false
        context.insert(author)
        let original = Adventure(title: "Kyoto Walk", subtitle: nil, intro: "Temples", types: [.novel],
                                 owner: author, creator: author)
        original.id = Self.sourceID
        original.isPublished = true
        original.publishedVersion = version
        context.insert(original)
        let route = Route(name: "Day 1", brief: nil, intro: nil, on: 1, in: original)
        context.insert(route)
        for (index, id) in Self.stopIDs.enumerated() {
            let schedule = Schedule(startHour: 9 + index, startMinute: 0, endHour: 10 + index, endMinute: 0)
            let stop = Waypoint(name: "Stop \(index)", schedule: schedule, latitude: 35, longitude: 135,
                                order: index, route: route)
            stop.id = id
            context.insert(stop)
        }
        try context.save()
        return original
    }

    @Test func signInMergesMatchingCopiesAndKeepsOtherVersionsSeparate() async throws {
        let version = UUID()

        // The account's cloud state, built on a "device" that already synced it.
        let cloudContainer = try makeContainer()
        let cloud = cloudContainer.mainContext
        let account = User.ensureLocal(in: cloud)
        account.nickname = "Cloud Name"
        let accountCopy = account.add(try publishedOriginal(version: version, in: cloud))
        accountCopy.orderedWaypoints[2].isChecked = true
        try cloud.save()
        var rows = accountCopy.records.filter { $0.deletedAt == nil }.map(RecordDTO.init)
        rows.append(RecordDTO(progress: accountCopy))
        for index in rows.indices { rows[index].version = 10 }
        var profile = RecordDTO(account)
        profile.version = 10

        // A guest who added the same version, plus a newer one.
        let container = try makeContainer()
        let local = container.mainContext
        let guest = User.ensureLocal(in: local)
        let guestCopy = guest.add(try publishedOriginal(version: version, in: local))
        guestCopy.orderedWaypoints[0].isChecked = true
        guestCopy.status = .started
        // The author published again. Adding that version makes a separate copy.
        let original = try #require(guestCopy.creator.allCreatedAdventures.first { !$0.isCopy })
        let otherVersion = UUID()
        original.publishedVersion = otherVersion
        let separateCopy = guest.add(original)
        separateCopy.orderedWaypoints[1].isChecked = true
        guest.pinnedAdventureIDs = [guestCopy.id, separateCopy.id]
        try local.save()
        let separateID = separateCopy.id

        try await Replica(container).apply(uid: "account", profile: profile, adventures: [rows], attaching: true)

        let me = try #require(try ModelContext(container).fetch(FetchDescriptor<User>(predicate: #Predicate { $0.isLocal })).first)
        #expect(me.uid == "account")
        #expect(me.nickname == "Cloud Name", "Cloud profile fields win")
        let copies = me.myAdventures.filter(\.isCopy)
        #expect(copies.count == 2)

        let merged = try #require(copies.first { $0.publishedVersion == version })
        #expect(merged.id == accountCopy.id, "The account's copy is kept")
        #expect(merged.orderedWaypoints.map(\.isChecked) == [true, false, true], "Check-ins from both copies")
        #expect(merged.status == .started)
        #expect(merged.progressDirty, "The combined progress is pushed")

        let separate = try #require(copies.first { $0.publishedVersion == otherVersion })
        #expect(separate.id == separateID)
        #expect(separate.orderedWaypoints.map(\.isChecked) == [false, true, false], "A different version keeps its own progress")
        #expect(Set(me.pinnedAdventureIDs) == [merged.id, separateID], "Pins follow the merged copy")
    }
}
