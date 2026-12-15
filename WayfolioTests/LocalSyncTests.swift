import Foundation
import SwiftData
import Testing
@testable import Wayfolio

/// Local-first behavior that needs no network: staging, tombstones, ownership and the wipe.
@MainActor
struct LocalSyncTests {
    let container: ModelContainer
    let context: ModelContext
    let observer: NSObjectProtocol

    init() throws {
        container = try ModelContainer(
            for: Adventure.self, Clue.self, PointLeg.self, Route.self, User.self, Waypoint.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = container.mainContext
        observer = SyncEngine.stageOnSave(context)
    }

    private func makeAdventure(owner: User) throws -> (Adventure, Route, Waypoint) {
        let adventure = Adventure(title: "Kyoto Walk", subtitle: nil, intro: "Temples\n#kyoto #walk",
                                  types: [.novel], owner: owner, creator: owner)
        context.insert(adventure)
        let route = Route(name: "Day 1", brief: nil, intro: nil, on: 1, in: adventure)
        context.insert(route)
        let schedule = Schedule(startHour: 9, startMinute: 0, endHour: 10, endMinute: 0)
        let waypoint = Waypoint(name: "Kinkaku-ji", schedule: schedule, latitude: 35.03, longitude: 135.72,
                                order: 0, route: route)
        context.insert(waypoint)
        try context.save()
        return (adventure, route, waypoint)
    }

    @Test func savesStageNewAndEditedRecordsAsDirty() throws {
        let me = User.ensureLocal(in: context)
        let (adventure, route, _) = try makeAdventure(owner: me)
        #expect(adventure.syncState == .dirty)
        #expect(adventure.fingerprint != nil)
        #expect(adventure.tags == ["kyoto", "walk"])

        // Pretend the server confirmed everything.
        for record in adventure.records { record.syncState = .synced }
        adventure.progressDirty = false
        try context.save()
        let mutation = route.mutationID

        route.title = "Day One"
        try context.save()
        #expect(route.syncState == .dirty)
        #expect(route.mutationID != mutation)
        #expect(adventure.syncState == .synced, "Editing a route must not dirty its adventure")
    }

    @Test func checkInsDirtyProgressButNotContent() throws {
        let me = User.ensureLocal(in: context)
        let (adventure, _, waypoint) = try makeAdventure(owner: me)
        for record in adventure.records { record.syncState = .synced }
        adventure.progressDirty = false
        try context.save()

        waypoint.isChecked = true
        try context.save()
        #expect(waypoint.syncState == .synced)
        #expect(adventure.progressDirty)
    }

    @Test func userDeletesAreHiddenTombstones() throws {
        let me = User.ensureLocal(in: context)
        let (adventure, route, waypoint) = try makeAdventure(owner: me)
        adventure.delete([route])
        #expect(adventure.routes.isEmpty)
        #expect(adventure.allRoutes.count == 1)
        #expect(route.syncState == .deleted)
        #expect(waypoint.deletedAt != nil, "Children of a deleted route are tombstoned too")

        adventure.tombstone()
        try context.save()
        let visible = try context.fetch(FetchDescriptor<Adventure>(predicate: #Predicate { $0.deletedAt == nil }))
        #expect(visible.isEmpty)
    }

    @Test func onlyTheCreatorCanEdit() throws {
        let me = User.ensureLocal(in: context)
        let author = User(uid: "author", nickname: "Author")
        context.insert(author)
        let (original, _, _) = try makeAdventure(owner: author)
        original.isPublished = true
        #expect(!original.canEdit, "Someone else's cached adventure is read-only")

        let copy = me.add(original)
        #expect(copy.isCopy)
        #expect(!copy.canEdit, "Added copies are read-only")
        copy.setDayCount(3)
        #expect(copy.dayCount == 1)

        let (mine, _, _) = try makeAdventure(owner: me)
        #expect(mine.canEdit)
        #expect(!mine.canPublish, "Guests cannot publish")
    }

    @Test func wipeRemovesAccountDataAndKeepsThePublicCache() throws {
        let me = User.ensureLocal(in: context)
        me.uid = "signed-in"
        let author = User(uid: "author", nickname: "Author")
        context.insert(author)
        let (published, _, _) = try makeAdventure(owner: author)
        published.isPublished = true
        let (_, _, _) = try makeAdventure(owner: me)
        let copy = me.add(published)
        me.pinnedAdventureIDs = [copy.id]
        try context.save()

        let engine = SyncEngine(container: container)
        try engine.wipeAccountData()

        let locals = try context.fetch(FetchDescriptor<User>(predicate: #Predicate { $0.isLocal }))
        #expect(locals.count == 1)
        #expect(locals.first?.uid == nil)
        #expect(locals.first?.pinnedAdventureIDs.isEmpty == true)
        let remaining = try context.fetch(FetchDescriptor<Adventure>())
        #expect(remaining.map(\.id) == [published.id])
        #expect(try context.fetchCount(FetchDescriptor<Route>()) == 1)
    }
}
